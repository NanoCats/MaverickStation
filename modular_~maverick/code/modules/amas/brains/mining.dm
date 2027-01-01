#define TRIP_OUTBOUND 1
#define TRIP_MINING 2
#define TRIP_INBOUND 3
#define TRIP_DONE 4

#define TRAVEL_WAIT 1
#define TRAVEL_BOARD 2
#define TRAVEL_SEND 3
#define TRAVEL_DISEMBARK 4

/// The shuttle id and dock ids mining units travel with
#define AMAS_MINING_SHUTTLE "mining"
#define AMAS_MINING_HOME_DOCK "mining_home"
#define AMAS_MINING_AWAY_DOCK "mining_away"

/**
 * The mining cyborg: rides the mining shuttle to lavaland, digs ore near the outpost and brings it home to the ore redemption machine.
 *
 * It recharges before every trip, since there are no chargers on lavaland, and comes home early when its cell runs low,
 * when it is hurt or when its satchel is full, and it waits out ash storms indoors at the outpost. It strip mines: it drills the
 * closest rock, and plain rock sometimes turns up ore as well. It keeps its distance from other miners so two never share a tunnel.
 * It hunts lavaland fauna that comes near, shooting from range and backing off while its kinetic accelerator recharges,
 * and spends the mining points its ore earns on modkits for that accelerator at the mining order console.
 *
 * Shaft miner automatons run the same brain and carry a kinetic accelerator of their own.
 */
/datum/amas_brain/mining
	// Dedicated miners retry departures where they stopped, even without an observer.
	can_doze = FALSE
	name = "Mining unit"
	department = DEPARTMENT_CARGO
	task_types = list(
		/datum/amas_task/recharge/before_trip,
		/datum/amas_task/deliver_ore,
		/datum/amas_task/deliver_chest,
		/datum/amas_task/upgrade_kinetic_gun,
		/datum/amas_task/mining_trip,
	)
	/// Creatures that hit us lately, as weakref to the world.time of the last hit
	var/list/grudges = list()
	/// The creature we are holding our ground against, when we started, and its health then
	var/datum/weakref/standoff_ref
	var/standoff_since = 0
	var/standoff_health = 0
	/// Creatures we gave up a standoff with, and when we look at them again
	var/list/standoff_ignore = list()
	/// When this lavaland stay began, kept across tasks so an interrupted dig does not restart the clock
	var/lavaland_since
	/// The last creature we logged backing off from, so it is logged once
	var/datum/weakref/last_logged_threat
	/// The rock we are drilling now, so other miners keep away from it
	var/turf/closed/mineral/digging_at
	/// Mining points our delivered ore earned, waiting to be spent on modkits
	var/mining_points = 0
	/// world.time we may set out for lavaland again after a trip that ended badly
	var/next_trip_at = 0
	/// Ore handed in at the redemption machine this round
	var/ore_delivered = 0
	/// Trips to lavaland and back this round
	var/trips_done = 0
	/// Why the last trip ended
	var/last_return_reason
	/// The last creature we logged going after, so it is logged once
	var/datum/weakref/last_logged_prey

/datum/amas_brain/mining/Destroy()
	grudges = null
	last_logged_threat = null
	last_logged_prey = null
	digging_at = null
	return ..()

/datum/amas_brain/mining/setup_body()
	. = ..()
	if(iscyborg(body))
		tag_gps()
		return
	var/mob/living/carbon/human/miner = body
	if(!istype(miner) || locate(/obj/item/gun/energy/recharge/kinetic_accelerator) in miner.get_all_contents())
		return
	var/obj/item/gun/energy/recharge/kinetic_accelerator/gun = new(miner)
	var/obj/item/pack = miner.back
	if(!pack?.atom_storage?.attempt_insert(gun, miner, messages = FALSE) && !miner.put_in_hands(gun))
		gun.forceMove(miner.drop_location())

/**
 * A mining cyborg's built in GPS goes on under its own name, like MINE-687, so the crew can find it on the map
 * the way they find each other.
 */
/datum/amas_brain/mining/proc/tag_gps()
	var/mob/living/silicon/robot/unit = body
	var/obj/item/gps/gps = locate() in unit.model?.modules
	if(isnull(gps))
		return
	var/datum/component/gps/item/signal = gps.GetComponent(/datum/component/gps/item)
	if(isnull(signal))
		return
	var/tag = replacetext(unit.real_name, "AMAS ", "")
	signal.gpstag = tag
	signal.tracking = TRUE
	gps.name = "[initial(gps.name)] ([tag])"

/// Remembers what hit us, so we fight back and back off from it
/datum/amas_brain/mining/on_body_attacked(datum/source, atom/attacker, attack_flags)
	. = ..()
	if(!isliving(attacker) || attacker == body)
		return
	var/datum/weakref/attacker_ref = WEAKREF(attacker)
	if(isnull(grudges[attacker_ref]))
		log_activity("Attacked by [attacker].")
	grudges[attacker_ref] = world.time

/// Whether a creature is wildlife: a mob run by the game, not by a player
/proc/amas_is_wildlife(mob/living/creature)
	if(creature.client || creature.mind)
		return FALSE
	// A monkey run by its own AI is an animal, not a suspect. It gets put down if it turns on people, not booked.
	if(ismonkey(creature) && creature.ai_controller)
		return TRUE
	return isbasicmob(creature) || isanimal(creature)

/// Whether a creature is put down rather than booked: wildlife, or a monster even with a player behind it
/proc/amas_is_creature(mob/living/creature)
	return amas_is_wildlife(creature) || !isnull(amas_monster_of(creature))

/// Whether we fight this wildlife: it hit us lately, it has picked us as its target, or it is lavaland fauna close enough to hunt
/datum/amas_brain/mining/proc/is_threat(mob/living/creature)
	if(creature.stat == DEAD || !amas_is_wildlife(creature))
		return FALSE
	var/hit_at = grudges[WEAKREF(creature)]
	if(hit_at && world.time - hit_at < AMAS_MINER_GRUDGE_TIME)
		return TRUE
	// A pet can target a unit for a friendly interaction. Only aggressive
	// raptors count as threats before they actually land a hit.
	if(istype(creature, /mob/living/basic/raptor) && !istype(creature.ai_controller, /datum/ai_controller/basic_controller/raptor/aggressive))
		return FALSE
	// A standoff that went nowhere: leave it be for a while, unless it comes for us
	if(world.time < standoff_ignore[WEAKREF(creature)] && creature.ai_controller?.blackboard[BB_CURRENT_TARGET] != body)
		return FALSE
	if(creature.ai_controller?.blackboard[BB_CURRENT_TARGET] == body)
		return TRUE
	return is_prey(creature)

/// Whether a creature is lavaland fauna we go after before it comes for us: mining wildlife close by on lavaland, but never a megafauna
/datum/amas_brain/mining/proc/is_prey(mob/living/creature)
	if(creature.stat == DEAD || !amas_is_wildlife(creature) || !is_mining_level(body.z))
		return FALSE
	if(istype(creature, /mob/living/basic/raptor) || !creature.has_faction(FACTION_MINING) || istype(creature, /mob/living/simple_animal/hostile/megafauna))
		return FALSE
	return get_dist(body, creature) <= AMAS_MINER_HUNT_RANGE

/// Where the other miners on our level are and the rocks they are drilling, so we dig somewhere else
/datum/amas_brain/mining/proc/other_miner_spots()
	. = list()
	for(var/datum/amas_brain/mining/other in SSamas.all_brains())
		if(other == src || QDELETED(other.body) || other.body.stat == DEAD || other.body.z != body.z)
			continue
		. += get_turf(other.body)
		if(other.digging_at)
			. += other.digging_at

/// Whether a creature hit us in the last few seconds
/datum/amas_brain/mining/proc/hit_us_just_now(mob/living/creature)
	var/hit_at = grudges[WEAKREF(creature)]
	return hit_at && world.time - hit_at < 5 SECONDS

/**
 * Whether holding our ground against this creature has gone on too long for nothing: it has not been hurt and has not
 * hit us. Then we leave it alone for a while and get back to work. Returns TRUE when we gave up on it.
 */
/datum/amas_brain/mining/proc/standoff_going_nowhere(mob/living/threat)
	var/datum/weakref/threat_ref = WEAKREF(threat)
	if(standoff_ref != threat_ref || threat.health < standoff_health || hit_us_just_now(threat))
		standoff_ref = threat_ref
		standoff_since = world.time
		standoff_health = threat.health
		return FALSE
	if(world.time - standoff_since < AMAS_MINER_STANDOFF_TIME)
		return FALSE
	standoff_ignore[threat_ref] = world.time + AMAS_MINER_STANDOFF_IGNORE
	standoff_ref = null
	log_activity("Holding off [threat] got nowhere. Leaving it be and getting back to work.")
	return TRUE

/// The closest wildlife in sight that means us harm, or null
/datum/amas_brain/mining/proc/closest_threat()
	var/mob/living/closest
	var/closest_distance = INFINITY
	for(var/mob/living/creature in oview(AMAS_MINER_WATCH_RANGE, body))
		if(!is_threat(creature))
			continue
		// Fauna on the far side of a window or a rock is no fight until it comes round, unless it is already hitting us
		if(!hit_us_just_now(creature) && !amas_clear_shot(body, creature))
			continue
		var/distance = get_dist(body, creature)
		// Do not chase a goldgrub while a goliath is closing in.
		if(!amas_fauna_can_hurt(creature))
			distance += AMAS_MINER_WATCH_RANGE + 1
		// A legion's skulls keep coming while the legion lives. Go for the legion, and swat a skull only when it is on us.
		// Snapshot 81: mining cyborgs shot at skulls while the legion behind them made more and wore them down.
		else if(istype(creature, /mob/living/basic/mining/legion_brood) && distance > 1 && amas_legion_in_sight(body))
			distance += AMAS_MINER_WATCH_RANGE + 1
		if(distance < closest_distance)
			closest_distance = distance
			closest = creature
	return closest

/// Whether a living legion is in sight with a clear shot at it
/proc/amas_legion_in_sight(mob/living/watcher)
	for(var/mob/living/basic/mining/legion/legion in oview(AMAS_MINER_WATCH_RANGE, watcher))
		if(legion.stat != DEAD && amas_clear_shot(watcher, legion))
			return TRUE
	return FALSE

/// The kinetic accelerator we fight with. An automaton takes it in hand.
/datum/amas_brain/mining/proc/get_kinetic_gun()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return locate(/obj/item/gun/energy/recharge/kinetic_accelerator) in unit.model?.modules
	var/obj/item/gun/energy/recharge/kinetic_accelerator/gun = locate() in body.held_items
	if(gun)
		return gun
	gun = locate() in body.get_all_contents()
	if(isnull(gun) || !body.put_in_hands(gun))
		return null
	return gun

/// Do not put away the accelerator to weld while the miner is trying to escape a melee attacker.
/datum/amas_brain/mining/check_repairs()
	// At the home dock the trip still owns the airlock exit. A repair job
	// cannot route to Robotics from inside a cycling shuttle.
	var/datum/amas_task/mining_trip/trip = current_task
	if(istype(trip))
		if(iscyborg(body.pulling))
			return
		if(trip.leg == TRIP_INBOUND)
			var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
			if(shuttle && (get_area(body) in shuttle.shuttle_areas))
				return
	if(is_mining_level(body.z) && (istype(current_task, /datum/amas_task/flee) || (istype(current_task, /datum/amas_task/mining_trip) && world.time < last_fight_at + 5 SECONDS)))
		return
	return ..()

/// Fires the kinetic accelerator at a threat once our reflexes allow. Returns TRUE if it fires now or very soon.
/datum/amas_brain/mining/proc/shoot_at(mob/living/threat)
	var/hit_at = grudges[WEAKREF(threat)]
	var/defending = (hit_at && world.time - hit_at < AMAS_MINER_GRUDGE_TIME) || threat.ai_controller?.blackboard[BB_CURRENT_TARGET] == body
	return shoot_with(get_kinetic_gun(), threat, defending ? "(AMAS mining unit defending itself)" : "(AMAS mining unit hunting fauna)")

/**
 * Whether a creature can hurt us at all: something with no attack of its own, like a goldworm, is only ever prey.
 * A creature that shoots counts, whatever its claws do.
 */
/proc/amas_fauna_can_hurt(mob/living/creature)
	if(creature.GetComponent(/datum/component/ranged_attacks))
		return TRUE
	if(isbasicmob(creature))
		var/mob/living/basic/basic = creature
		return basic.melee_damage_upper > 0
	if(istype(creature, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/hostile = creature
		return hostile.ranged || hostile.melee_damage_upper > 0
	return TRUE

/// How hard a creature hits in melee
/proc/amas_fauna_melee(mob/living/creature)
	if(isbasicmob(creature))
		var/mob/living/basic/basic = creature
		return basic.melee_damage_upper
	if(isanimal(creature))
		var/mob/living/simple_animal/animal = creature
		return animal.melee_damage_upper
	return 0

/**
 * Whether we step back from a creature, the way a good miner fights: never from something that cannot hurt us,
 * and not from an ordinary creature while we are in good shape, since a mining unit is built and allowed to fight.
 * We kite a heavy hitter like a goliath while the accelerator charges, and give ground to anything once we are hurt.
 */
/datum/amas_brain/mining/proc/should_back_off_from(mob/living/threat, distance, fired)
	if(!amas_fauna_can_hurt(threat))
		return FALSE
	var/hurt = body.health < body.maxHealth * AMAS_MINER_STAND_HEALTH
	if(distance <= AMAS_MINER_BACKOFF_RANGE && ((hurt && (!fired || distance <= 1)) || istype(threat, /mob/living/basic/raptor) || amas_fauna_melee(threat) >= AMAS_MINER_HEAVY_HITTER))
		return TRUE
	// Shot at from further than we can shoot back: close in, unless we are hurt
	if(distance > AMAS_MINER_FIRE_RANGE && hit_us_just_now(threat))
		return hurt
	return FALSE

/// A safer tile nearby to back off to: away from the threat and, where we can, toward the outpost
/datum/amas_brain/mining/proc/find_retreat_spot(mob/living/threat)
	var/obj/docking_port/stationary/outpost = amas_find_dock(AMAS_MINING_AWAY_DOCK)
	var/threat_distance = get_dist(body, threat)
	var/turf/best
	var/best_score = -INFINITY
	for(var/turf/open/spot in RANGE_TURFS(AMAS_MINER_RETREAT_RANGE, get_turf(body)))
		var/distance = get_dist(spot, threat)
		if(distance <= threat_distance || spot.is_blocked_turf() || !amas_turf_is_safe(spot, body) || !is_reachable(spot))
			continue
		var/score = distance * 3 - get_dist(body, spot)
		if(outpost?.z == spot.z)
			score -= get_dist(spot, outpost)
		if(score > best_score)
			best_score = score
			best = spot
	return best

/// A storm that hurts anyone caught outside, coming or raging on a level, or null
/proc/amas_storm_on_level(z_level)
	for(var/datum/weather/storm as anything in SSweather.processing)
		if(!(storm.weather_flags & WEATHER_MOBS) || storm.stage >= WIND_DOWN_STAGE)
			continue
		if(z_level in storm.impacted_z_levels)
			return storm
	return null

/// The ore satchel the body carries
/datum/amas_brain/proc/get_ore_satchel()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return locate(/obj/item/storage/bag/ore) in unit.model?.modules
	return locate(/obj/item/storage/bag/ore) in body.get_all_contents()

/// How much ore the body carries
/datum/amas_brain/proc/get_ore_load()
	var/obj/item/storage/bag/ore/satchel = get_ore_satchel()
	if(isnull(satchel))
		return 0
	var/total = 0
	for(var/obj/item/stack/ore/ore in satchel.contents)
		total += ore.amount
	return total

/// An empty landing pad is a crush hazard even while stranded or recalled.
/// Keep walking out until the miner is actually clear, including the last tile.
/datum/amas_brain/mining/think()
	if(isturf(body.loc) && !body.buckled && !body.pulledby && (is_mining_level(body.z) || is_station_level(body.z)))
		var/obj/docking_port/stationary/pad = amas_find_dock(is_mining_level(body.z) ? AMAS_MINING_AWAY_DOCK : AMAS_MINING_HOME_DOCK)
		if(pad && pad.is_in_shuttle_bounds(body) && !pad.get_docked())
			if(move_loop && isturf(path_for) && clear_of_pad(pad, path_for))
				return
			var/turf/exit = nearest_by_route(AMAS_MINER_ROUTE_STEPS, CALLBACK(src, PROC_REF(clear_of_pad), pad))
			if(exit)
				set_doing("Clearing the mining shuttle landing pad")
				if(get_dist(body, exit) <= 1)
					stop_moving()
					body.Move(exit, get_dir(body, exit))
				else
					path_to(exit)
				return
	return ..()

/datum/amas_brain/mining/proc/clear_of_pad(obj/docking_port/stationary/pad, turf/spot)
	return isopenturf(spot) && !pad.is_in_shuttle_bounds(spot) && !isspaceturf(spot) && !spot.is_blocked_turf(exclude_mobs = FALSE) && !(locate(/obj/machinery/door) in spot) && is_reachable(spot) && amas_turf_is_safe(spot, body)

/// The station's mining shuttle, or null on maps without one. Unlike SSshuttle.getShuttle() this does not warn when it is missing.
/proc/amas_mining_shuttle()
	for(var/obj/docking_port/mobile/port as anything in SSshuttle.mobile_docking_ports)
		if(port.shuttle_id == AMAS_MINING_SHUTTLE)
			return port
	return null

/// A stationary dock by id, or null
/proc/amas_find_dock(dock_id)
	for(var/obj/docking_port/stationary/port as anything in SSshuttle.stationary_docking_ports)
		if(port.shuttle_id == dock_id)
			return port
	return null

/// Whether an AMAS body can walk across this turf without falling in or burning: no open lava and no chasms
/proc/amas_turf_is_safe(turf/checked, mob/living/walker)
	if(SSamas?.active_vines && (locate(/obj/structure/spacevine) in checked))
		return FALSE
	if(islava(checked))
		var/turf/open/lava/lava = checked
		if(!lava.is_safe())
			return FALSE
	// Open space is safe for a unit flying its suit's jetpack, like an officer going out after someone
	if(isspaceturf(checked) && amas_flying(walker))
		return TRUE
	return checked.can_cross_safely(walker)

/**
 * A cyborg sits in a charger until it is nearly full before a lavaland trip.
 * There are no chargers on lavaland, so it starts each trip with plenty of charge.
 */
/datum/amas_task/recharge/before_trip
	start_below = AMAS_MINER_START_CHARGE

/**
 * Empties the ore satchel into the ore redemption machine, which smelts it into the station's ore silo.
 */
/datum/amas_task/deliver_ore
	name = "Delivering ore"
	work_time = 2 SECONDS
	shared_target = TRUE

/datum/amas_task/deliver_ore/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/mineral/ore_redemption)

/datum/amas_task/deliver_ore/pick_target()
	if(!brain.get_ore_load())
		return FALSE
	return ..()

/datum/amas_task/deliver_ore/needs_job(obj/machinery/mineral/ore_redemption/redemption)
	return redemption.is_operational && !redemption.panel_open && brain.get_ore_load() > 0

/datum/amas_task/deliver_ore/describe()
	return "delivering ore to [get_area_name(target, TRUE)]"

/datum/amas_task/deliver_ore/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts emptying [worker.p_their()] ore satchel into [target]."))

/datum/amas_task/deliver_ore/do_job(mob/living/worker)
	var/obj/machinery/mineral/ore_redemption/redemption = target
	var/obj/item/storage/bag/ore/satchel = brain.get_ore_satchel()
	if(isnull(satchel))
		return
	var/load = brain.get_ore_load()
	var/points_before = redemption.points
	satchel.melee_attack_chain(worker, redemption)
	var/delivered = load - brain.get_ore_load()
	if(delivered <= 0)
		return
	worker.visible_message(span_notice("[worker] empties [worker.p_their()] ore satchel into [redemption]."))
	brain.log_activity("Delivered [delivered] ore to [get_area_name(redemption, TRUE)].")
	brain.note_progress("Delivered [delivered] ore")
	// Claim the points our own ore earned, the way a miner swipes their ID, to spend on accelerator upgrades
	var/datum/amas_brain/mining/miner = brain
	var/earned = round(redemption.points - points_before)
	if(istype(miner))
		miner.ore_delivered += delivered
	if(istype(miner) && earned > 0)
		redemption.points -= earned
		miner.mining_points += earned
		brain.log_activity("Claimed [earned] mining points, [miner.mining_points] saved.")
	log_game("AMAS: [worker.real_name] delivered [delivered] ore to [redemption] at [AREACOORD(redemption)].")

/obj/structure/closet/crate/necropolis
	/// Set once a mining unit has taken this chest in tow or brought it home, so no other unit goes for it
	var/amas_claimed = FALSE

/**
 * Drags a tendril's chest brought back from lavaland to the mining office, by the ore redemption machine, and leaves
 * it there unopened for the crew. What is inside is theirs to find.
 */
/datum/amas_task/deliver_chest
	name = "Delivering a necropolis chest"
	work_time = 1 SECONDS
	shared_target = TRUE

/datum/amas_task/deliver_chest/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/mineral/ore_redemption)

/datum/amas_task/deliver_chest/pick_target()
	if(!istype(brain.body.pulling, /obj/structure/closet/crate/necropolis) || !is_station_level(brain.body.z))
		return FALSE
	return ..()

/datum/amas_task/deliver_chest/needs_job(obj/machinery/mineral/ore_redemption/redemption)
	return is_station_level(redemption.z) && istype(brain.body.pulling, /obj/structure/closet/crate/necropolis)

/datum/amas_task/deliver_chest/still_needed()
	return ..() && istype(brain.body.pulling, /obj/structure/closet/crate/necropolis)

/datum/amas_task/deliver_chest/describe()
	return "bringing a necropolis chest to [get_area_name(target, TRUE)]"

/datum/amas_task/deliver_chest/do_job(mob/living/worker)
	var/obj/structure/closet/crate/necropolis/chest = worker.pulling
	if(!istype(chest))
		return
	worker.stop_pulling()
	worker.visible_message(span_notice("[worker] leaves [chest] by [target]."))
	worker.say("Necropolis chest recovered from lavaland. Left unopened in [amas_spoken_place(target)].")
	brain.log_activity("Brought [chest] home to [get_area_name(target, TRUE)].")
	brain.note_progress("Brought a necropolis chest home")
	log_game("AMAS: [worker.real_name] brought [chest] from lavaland to [AREACOORD(chest)].")

/// The modkits a mining unit buys for its accelerator, in order, each with what it costs at the mining order console. It goes round again while there is room.
/datum/amas_globals/var/list/miner_modkits = list(
	/obj/item/borg/upgrade/modkit/damage = /datum/orderable_item/accelerator/damage::cost_per_order,
	/obj/item/borg/upgrade/modkit/cooldown = /datum/orderable_item/accelerator/cooldown::cost_per_order,
	/obj/item/borg/upgrade/modkit/range = /datum/orderable_item/accelerator/range::cost_per_order,
)

/// The next modkit this accelerator takes from the shopping list, or null when it has no room left for any
/proc/amas_next_modkit(obj/item/gun/energy/recharge/kinetic_accelerator/gun)
	if(isnull(gun))
		return null
	var/list/counts = list()
	for(var/obj/item/borg/upgrade/modkit/kit as anything in gun.modkits)
		counts[kit.type] = (counts[kit.type] || 0) + 1
	// The kind we have fewest of comes next, in list order on a tie
	var/best_type
	var/best_count = INFINITY
	for(var/kit_type in GLOB.amas.miner_modkits)
		var/obj/item/borg/upgrade/modkit/kit_path = kit_type
		if(gun.get_remaining_mod_capacity() < initial(kit_path.cost) || is_type_in_list(kit_type, gun.disabled_modkits))
			continue
		var/have = counts[kit_type] || 0
		if(have < best_count)
			best_count = have
			best_type = kit_type
	return best_type

/**
 * Spends saved mining points on a modkit at the mining order console and fits it to the kinetic accelerator.
 * The console normally ships its orders; the unit is only seen buying at the console and fitting the kit, and the points are really spent.
 */
/datum/amas_task/upgrade_kinetic_gun
	name = "Upgrading the kinetic accelerator"
	work_time = 4 SECONDS
	shared_target = TRUE

/datum/amas_task/upgrade_kinetic_gun/get_candidates()
	var/datum/amas_brain/mining/miner = brain
	if(!istype(miner))
		return list()
	var/kit_type = amas_next_modkit(miner.get_kinetic_gun())
	if(isnull(kit_type) || miner.mining_points < GLOB.amas.miner_modkits[kit_type])
		return list()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/order_console/mining)

/datum/amas_task/upgrade_kinetic_gun/needs_job(obj/machinery/computer/order_console/mining/console)
	return console.is_operational

/datum/amas_task/upgrade_kinetic_gun/describe()
	return "buying an accelerator modkit in [get_area_name(target, TRUE)]"

/datum/amas_task/upgrade_kinetic_gun/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] taps through [target]."))

/datum/amas_task/upgrade_kinetic_gun/do_job(mob/living/worker)
	var/datum/amas_brain/mining/miner = brain
	var/obj/item/gun/energy/recharge/kinetic_accelerator/gun = miner.get_kinetic_gun()
	var/kit_type = amas_next_modkit(gun)
	if(isnull(kit_type))
		return
	var/cost = GLOB.amas.miner_modkits[kit_type]
	if(miner.mining_points < cost)
		return
	var/obj/item/borg/upgrade/modkit/kit = new kit_type(get_turf(worker))
	if(!kit.install(gun, null, TRUE))
		qdel(kit)
		brain.log_activity("Could not fit [initial(kit.name)] to [gun].")
		return
	miner.mining_points -= cost
	gun.update_appearance()
	playsound(worker, 'sound/items/tools/screwdriver.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] buys \a [kit] at [target] and fits it to [gun]."))
	brain.log_activity("Spent [cost] mining points on \a [kit] for [gun], [miner.mining_points] left.")
	log_game("AMAS: [worker.real_name] bought [kit] for [cost] mining points at [AREACOORD(target)] and fitted it to [gun].")

/**
 * One trip to lavaland and back, in three legs.
 *
 * Out: call the mining shuttle if it is away, board it and send it to the outpost.
 * Mining: drill ore near the outpost and pick it up, tunnelling through plain rock to reach ore that is buried.
 * Home: board the shuttle again and send it back to the station. The ore is delivered by the delivery task afterwards.
 *
 * It uses the shuttle consoles like crew do, so the trip shows up in the shuttle logs, and it waits its turn while the shuttle is in use.
 */
/datum/amas_task/mining_trip
	name = "Mining on lavaland"
	continuous = TRUE
	/// Which leg of the trip we are on
	var/leg = TRIP_OUTBOUND
	/// What to do once we reach the current travel target: wait, step aboard, or use the console
	var/travel_action
	/// The dock we are sending the shuttle to when travel_action is TRAVEL_SEND
	var/send_to
	/// The rock we are drilling, kept until it is gone so a timed dig always works on the same rock
	var/turf/closed/mineral/dig_spot
	/// The floor tile we drill dig_spot from
	var/turf/dig_stand
	/// When we reached lavaland
	var/arrived_at
	/// Set once the satchel refused more ore
	var/satchel_full = FALSE
	/// Why we are heading home, logged once
	var/return_reason
	/// The miner being recovered. Shuttle movement can break the pull link.
	var/datum/weakref/rescue_ref
	var/turf/robotics_floor
	var/next_rescue_check = 0
	/// What we last logged while travelling, so waiting is logged once
	var/last_travel_note
	/// When we started holding the shuttle for another miner on their way to it, or 0
	var/holding_since = 0
	/// Where we are backing off to from a threat
	var/turf/retreat_spot
	/// Whether we are waiting out a storm indoors
	var/sheltering = FALSE
	/// The tendril we went after this trip, so one that sends us home damaged is left alone afterwards
	var/datum/weakref/tendril_fought
	/// Set once the outpost's boulder line was looked at this trip, so a line someone switched off stays off
	var/line_checked = FALSE
	/// Parts of the boulder line we already tried to switch on this trip, so one without power is not tried forever
	var/list/obj/machinery/line_tried = list()
	/// Our part in an ore vent tap or scan this tick, or null
	var/vent_role

/datum/amas_task/mining_trip/Destroy()
	dig_spot = null
	dig_stand = null
	line_tried = null
	retreat_spot = null
	return ..()

/datum/amas_brain/proc/mining_departure_hold()
	if(isnull(amas_mining_shuttle()) || isnull(amas_find_dock(AMAS_MINING_HOME_DOCK)) || isnull(amas_find_dock(AMAS_MINING_AWAY_DOCK)))
		return "Mining shuttle or dock missing"
	if(!is_station_level(body.z))
		return null
	if(amas_evac_called())
		return "Evacuation called"
	if(get_ore_load() >= AMAS_MINER_LOAD)
		return "Waiting to unload ore"
	var/charge = get_charge_percent()
	if(!isnull(charge) && charge < AMAS_MINER_START_CHARGE)
		return "Need [AMAS_MINER_START_CHARGE]% charge to depart"
	if(body.health < body.maxHealth * AMAS_MINER_RETURN_HEALTH)
		return "Need repairs before departure"
	var/datum/amas_brain/mining/miner = src
	if(istype(miner) && world.time < miner.next_trip_at)
		return "Retrying in [DisplayTimeText(miner.next_trip_at - world.time)] after finding no accessible rock"
	return null

/datum/amas_brain/mining/go_home()
	stop_moving()
	if(!reported_idle || !hold_reason || world.time >= hold_checked_at + AMAS_HOLD_RECHECK_TIME)
		reported_idle = TRUE
		hold_checked_at = world.time
		hold_code = null
		hold_reason = mining_departure_hold() || work_on_hold() || "Waiting for a reachable mining destination"
		set_doing(hold_reason)

/datum/amas_task/mining_trip/pick_target()
	if(brain.mining_departure_hold())
		return FALSE
	var/mob/living/body = brain.body
	if(is_station_level(body.z))
		leg = TRIP_OUTBOUND
	else if(is_mining_level(body.z))
		// A body left on lavaland, by a reset, an interrupted dig or a lost shuttle, picks up from where it is
		leg = TRIP_MINING
		arrived_at = get_lavaland_since()
	else
		leg = TRIP_INBOUND
	update_target()
	return !isnull(target)

/datum/amas_task/mining_trip/still_needed()
	if(leg == TRIP_DONE)
		return FALSE
	// Called for evacuation before the shuttle left the station: the trip is off
	if(leg == TRIP_OUTBOUND && amas_evac_called() && is_station_level(brain.body.z))
		brain.log_activity("Called off the mining trip: the evacuation shuttle is coming.")
		return FALSE
	update_target()
	if(leg != TRIP_DONE && is_mining_level(brain.body.z))
		stay_safe()
	return !isnull(target) && leg != TRIP_DONE

/datum/amas_task/mining_trip/on_end(mob/living/worker)
	var/datum/amas_brain/mining/miner = brain
	if(istype(miner))
		miner.digging_at = null
	if(worker?.pulling && worker.pulling == rescue_ref?.resolve())
		worker.stop_pulling()

/// A dig stops the moment anything hits us
/datum/amas_task/mining_trip/can_keep_working()
	var/datum/amas_brain/mining/miner = brain
	if(!istype(miner))
		return TRUE
	return world.time - miner.last_hit_at > 1 SECONDS

/// A trip runs long by design, but a trip that digs nothing and gets nowhere is stuck
/datum/amas_task/mining_trip/watches_progress()
	return TRUE

/// Riding or waiting for the shuttle and sitting out a storm take as long as they take
/datum/amas_task/mining_trip/is_waiting()
	return sheltering || vent_role == AMAS_VENT_ROLE_STAND || (leg != TRIP_MINING && travel_action == TRAVEL_WAIT)

/datum/amas_task/mining_trip/action_key()
	return "[leg]|[travel_action]|[send_to]|[REF(target)]"

/// Whether the trip is on its lavaland shift, digging or ready to, and not heading home
/datum/amas_task/mining_trip/proc/on_shift()
	return leg == TRIP_MINING && isnull(return_reason)

/// The lavaland outpost's dock
/proc/amas_outpost_dock()
	return amas_find_dock(AMAS_MINING_AWAY_DOCK)

/// When this lavaland stay began. Only mining brains remember it across tasks.
/datum/amas_task/mining_trip/proc/get_lavaland_since()
	var/datum/amas_brain/mining/miner = brain
	if(!istype(miner))
		return world.time
	if(isnull(miner.lavaland_since))
		miner.lavaland_since = world.time
	return miner.lavaland_since

/**
 * Keeps the miner out of trouble on lavaland.
 *
 * Wildlife that hit us or is coming for us gets shot once it is in range. While the accelerator recharges we back away
 * from anything close, and we back out of reach of anything hitting us from further than we can shoot.
 * Otherwise we stop digging and hold our ground until the threat is gone. On the way home we only shoot and keep walking.
 */
/datum/amas_task/mining_trip/proc/stay_safe()
	var/datum/amas_brain/mining/miner = brain
	if(!istype(miner))
		return
	// An accelerator only charges in hand, so an automaton carries it ready the whole time it is down here
	miner.get_kinetic_gun()
	var/mob/living/threat = miner.closest_threat()
	// In squad mode we back each other up: a squadmate's fight nearby is ours too
	if(isnull(threat) && leg == TRIP_MINING && SSamas.squad_mode("mining"))
		threat = miner.squadmate_threat()
	if(isnull(threat))
		return
	if(leg == TRIP_INBOUND && !miner.hit_us_just_now(threat) && threat.ai_controller?.blackboard[BB_CURRENT_TARGET] != miner.body)
		return
	if(leg == TRIP_MINING && istype(threat, /mob/living/basic/mining/tendril))
		miner.last_fight_at = world.time
		fight_tendril(threat)
		return
	var/distance = get_dist(miner.body, threat)
	// We are in a fight: the combat indicator goes up
	miner.last_fight_at = world.time
	var/fired = FALSE
	if(distance <= AMAS_MINER_FIRE_RANGE)
		fired = miner.shoot_at(threat)
	// Keep firing on the way home. Never walk back off a shuttle to kite or chase.
	if(leg != TRIP_MINING)
		var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
		if(leg == TRIP_INBOUND && !(get_area(miner.body) in shuttle?.shuttle_areas) && miner.should_back_off_from(threat, distance, fired))
			var/turf/escape = miner.find_retreat_spot(threat)
			if(escape)
				set_travel(escape, TRAVEL_BOARD, null, "Evading [threat] on the way home")
		return
	work_time = 0
	var/should_back_off = miner.should_back_off_from(threat, distance, fired)
	var/turf/spot
	if(should_back_off)
		// Keep heading for the same spot while it still takes us away, so we do not dither
		if(retreat_spot && get_turf(miner.body) != retreat_spot && get_dist(retreat_spot, threat) > distance)
			spot = retreat_spot
		else
			spot = miner.find_retreat_spot(threat)
	retreat_spot = spot
	if(spot)
		target = spot
		var/datum/weakref/threat_ref = WEAKREF(threat)
		if(miner.last_logged_threat != threat_ref)
			miner.last_logged_threat = threat_ref
			miner.log_activity("Backing off from [threat].")
		miner.set_doing("Backing off from [threat] near the lavaland outpost ([miner.get_reason()])")
		return
	// Out of reach: go after it, whether we hunt it or it shoots at us from where it stands
	if(distance > AMAS_MINER_FIRE_RANGE)
		target = get_turf(threat)
		var/datum/weakref/prey_ref = WEAKREF(threat)
		if(miner.last_logged_prey != prey_ref)
			miner.last_logged_prey = prey_ref
			miner.log_activity("Going after [threat].")
		miner.set_doing("Hunting [threat] near the lavaland outpost ([miner.get_reason()])")
		return
	// Hold our ground and face it, but not forever. Round 70: a miner borg held off a legion for ten minutes that never
	// came closer and never got hurt, and dug nothing the whole time.
	if(miner.standoff_going_nowhere(threat))
		return
	target = get_turf(miner.body)
	miner.set_doing("Holding off [threat] near the lavaland outpost ([miner.get_reason()])")

/**
 * How miners take down a tendril (Aeri, Dec 31: a pair of mining borgs should beat one lousy tendril).
 *
 * Round 176 showed why they lost. A tendril hits for 20, so the usual rule had them back off from it at two tiles, and
 * they fired from three, dancing in and out along the lines its tentacle lash sweeps. Then they broke off damaged and
 * the tendril healed back up while they were home for repairs. Now a miner stands three tiles out, off the eight lines
 * the lash covers, and keeps shooting. It steps to another such spot when spikes are coming up under it or a chaser
 * is close. Only a pair goes after one: a second healthy miner on lavaland has to be there to join in.
 */
/datum/amas_task/mining_trip/proc/fight_tendril(mob/living/basic/mining/tendril/tendril)
	var/datum/amas_brain/mining/miner = brain
	var/turf/here = get_turf(miner.body)
	work_time = 0
	if(get_dist(here, tendril) <= AMAS_MINER_FIRE_RANGE)
		miner.shoot_at(tendril)
	var/turf/spot = amas_tendril_firing_spot(tendril, miner, here)
	if(spot && spot != here)
		target = spot
		miner.set_doing("Moving to shoot [tendril] from a safe angle ([miner.get_reason()])")
		return
	target = here
	var/datum/weakref/prey_ref = WEAKREF(tendril)
	if(miner.last_logged_prey != prey_ref)
		miner.last_logged_prey = prey_ref
		miner.log_activity("Shooting [tendril] from a safe angle.")
	miner.set_doing("Shooting [tendril] near the lavaland outpost ([miner.get_reason()])")

/// Where to stand against a tendril: three tiles out, off its lash lines, with nothing coming up underfoot. Keeps a good spot we are on.
/proc/amas_tendril_firing_spot(mob/living/basic/mining/tendril/tendril, datum/amas_brain/mining/miner, turf/here)
	var/turf/middle = get_turf(tendril)
	if(amas_tendril_spot_ok(here, middle, miner))
		return here
	var/turf/best
	for(var/turf/open/spot in RANGE_TURFS(AMAS_MINER_FIRE_RANGE, middle))
		if(!amas_tendril_spot_ok(spot, middle, miner) || !miner.is_reachable(spot))
			continue
		if(isnull(best) || get_dist(here, spot) < get_dist(here, best))
			best = spot
	return best

/// Whether a tile is a safe place to shoot a tendril from
/proc/amas_tendril_spot_ok(turf/spot, turf/middle, datum/amas_brain/mining/miner)
	if(!isopenturf(spot) || spot.z != middle.z)
		return FALSE
	var/dx = abs(spot.x - middle.x)
	var/dy = abs(spot.y - middle.y)
	if(max(dx, dy) != AMAS_MINER_FIRE_RANGE || dx == 0 || dy == 0 || dx == dy)
		return FALSE
	if(spot.is_blocked_turf() || !amas_turf_is_safe(spot, miner.body))
		return FALSE
	for(var/obj/effect/temp_visual/danger in range(1, spot))
		if(istype(danger, /obj/effect/temp_visual/effect_trail/tendril_chaser) || (danger.loc == spot && (istype(danger, /obj/effect/temp_visual/spike_stab) || istype(danger, /obj/effect/temp_visual/telegraphing))))
			return FALSE
	return TRUE

/// Whether another mining unit on this lavaland is healthy enough to join us against a tendril
/datum/amas_task/mining_trip/proc/tendril_partner()
	for(var/datum/amas_brain/mining/other in SSamas.all_brains())
		if(other == brain || QDELETED(other.body) || other.body.z != brain.body.z || other.body.stat != STABLE)
			continue
		var/datum/amas_task/mining_trip/trip = other.current_task
		if(!istype(trip) || trip.leg != TRIP_MINING)
			continue
		if(other.body.health >= other.body.maxHealth * AMAS_MINER_TENDRIL_HEALTH)
			return other
	return null

/datum/amas_task/mining_trip/describe()
	switch(leg)
		if(TRIP_OUTBOUND)
			return "taking the mining shuttle to lavaland"
		if(TRIP_MINING)
			return "mining near the lavaland outpost, carrying [brain.get_ore_load()] ore"
		if(TRIP_INBOUND)
			return "taking the mining shuttle home with [brain.get_ore_load()] ore"
	return "finishing a mining trip"

/// Picks the target for the leg we are on, moving to the next leg when one is done
/datum/amas_task/mining_trip/proc/update_target()
	if(leg == TRIP_OUTBOUND)
		if(!travel_toward(AMAS_MINING_AWAY_DOCK))
			return
		leg = TRIP_MINING
		var/datum/amas_brain/mining/miner = brain
		if(istype(miner))
			miner.lavaland_since = null
		arrived_at = get_lavaland_since()
		brain.log_activity("Arrived at the lavaland outpost.")
		brain.note_progress("Arrived at the lavaland outpost")
	if(leg == TRIP_MINING)
		var/reason = get_return_reason()
		if(iscyborg(brain.body) && (!reason || reason == "satchel full" || reason == "shift on lavaland over") && !amas_evac_called() && !amas_storm_on_level(brain.body.z))
			if(fetch_miner())
				return
			if(brain.body.pulling && brain.body.pulling == rescue_ref?.resolve())
				reason = "recovering a fallen miner"
		if(isnull(reason) && shelter_from_storm())
			return
		// A tendril's chest comes home with us, and we head home the moment we have it in tow
		if(isnull(reason) && istype(brain.body.pulling, /obj/structure/closet/crate/necropolis))
			reason = "bringing a necropolis chest home"
		vent_role = null
		if(isnull(reason) && vent_work())
			return
		if(isnull(reason))
			var/obj/structure/closet/crate/necropolis/chest = find_tendril_chest()
			if(chest)
				target = chest
				work_time = 1 SECONDS
				brain.set_doing("Fetching [chest] near the lavaland outpost ([brain.get_reason()])")
				return
			var/mob/living/basic/mining/tendril/tendril = find_tendril()
			if(tendril)
				tendril_fought = WEAKREF(tendril)
				target = get_turf(tendril)
				work_time = 0
				brain.set_doing("Going after [tendril] near the lavaland outpost ([brain.get_reason()])")
				return
		// The outpost's boulder line runs while we dig, so the boulders it pulls in get refined too
		if(isnull(reason) && !line_checked)
			var/obj/machinery/machine = boulder_line_to_start()
			if(machine)
				target = machine
				work_time = 1 SECONDS
				return
			line_checked = TRUE
		if(isnull(reason))
			if(QDELETED(dig_spot) || !istype(dig_spot))
				dig_spot = pick_dig_spot()
				var/datum/amas_brain/mining/digger = brain
				if(istype(digger))
					digger.digging_at = dig_spot
			if(dig_spot)
				target = dig_spot
				work_time = AMAS_MINER_DIG_TIME
				return
			reason = "no rock left in reach of the outpost"
		return_reason = reason
		brain.log_activity("Heading home: [reason].")
		if(reason == "damaged")
			SSamas.note_setback("mining", "[brain.body] sent home damaged")
		// A tendril that beat us stays off every miner's list for a good while. Round 176: two miners lost to the same
		// tendril by the outpost on trip after trip, with a few seconds of digging between the repairs.
		var/mob/living/basic/mining/tendril/beaten_by = tendril_fought?.resolve()
		// Only one still in good shape counts as too much: a tendril we left on its last legs is for our partner to finish
		if(reason == "damaged" && beaten_by && beaten_by.stat != DEAD && beaten_by.health > beaten_by.maxHealth * 0.5)
			SSamas.tendrils_too_strong[REF(beaten_by)] = world.time + AMAS_MINER_TENDRIL_LOSS_SKIP
			brain.log_activity("[beaten_by] is too much for us. Leaving it alone for now.")
		dig_spot = null
		var/datum/amas_brain/mining/miner = brain
		if(istype(miner))
			miner.digging_at = null
			if(reason == "no rock left in reach of the outpost")
				miner.next_trip_at = world.time + AMAS_MINER_TRIP_COOLDOWN
			else
				miner.next_trip_at = 0
		leg = TRIP_INBOUND
	if(leg == TRIP_INBOUND)
		var/mob/living/silicon/robot/casualty = rescue_ref?.resolve()
		if(casualty && casualty.stat != DEAD)
			if(brain.body.pulling == casualty)
				brain.body.stop_pulling()
			rescue_ref = null
		else if(casualty && brain.body.pulling != casualty)
			if(!brain.body.pulling && !casualty.pulledby && isturf(casualty.loc) && brain.body.z == casualty.z)
				if(brain.body.Adjacent(casualty))
					brain.body.start_pulling(casualty)
				else if(istype(get_area(casualty), /area/shuttle) && get_area(brain.body) == get_area(casualty) && brain.is_reachable(casualty))
					set_travel(casualty, TRAVEL_WAIT, null, "Reconnecting tow to [casualty]")
					return
			if(brain.body.pulling != casualty)
				rescue_ref = null
		if(!travel_toward(AMAS_MINING_HOME_DOCK))
			if(isnull(target) && is_mining_level(brain.body.z))
				// No console or shuttle we can use right now. Wait by the dock rather than wander off, and try again each tick.
				var/obj/docking_port/stationary/outpost = amas_find_dock(AMAS_MINING_AWAY_DOCK)
				if(outpost?.z == brain.body.z)
					set_travel(get_turf(outpost), TRAVEL_WAIT, null, "Waiting at the outpost dock for a ride home")
			return
		if(rescue_ref && casualty && brain.body.pulling == casualty)
			if(!robotics_floor)
				robotics_floor = find_robotics_floor()
			if(robotics_floor && brain.is_reachable(robotics_floor) && !amas_in_robotics(casualty) && get_turf(brain.body) != robotics_floor)
				set_travel(robotics_floor, TRAVEL_DISEMBARK, null, "Returning [casualty] to Robotics")
				return
			brain.body.stop_pulling()
			brain.log_activity("Left [casualty] for repairs in [get_area_name(casualty, TRUE)].")
			rescue_ref = null
		brain.log_activity("Back on the station with [brain.get_ore_load()] ore.")
		brain.note_progress("Back on the station with [brain.get_ore_load()] ore")
		var/datum/amas_brain/mining/miner = brain
		if(istype(miner))
			miner.lavaland_since = null
			miner.trips_done++
			miner.last_return_reason = return_reason
		leg = TRIP_DONE
		target = null

/**
 * Waits out a storm indoors, the way miners duck into the outpost. Returns TRUE while sheltering.
 *
 * Ash storms come every few minutes and blow over in one or two, so heading home for one would end every trip early.
 */
/datum/amas_task/mining_trip/proc/shelter_from_storm()
	var/datum/weather/storm = amas_storm_on_level(brain.body.z)
	if(isnull(storm))
		if(sheltering)
			sheltering = FALSE
			brain.log_activity("The storm blew over, back to work.")
		return FALSE
	var/turf/spot = get_turf(brain.body)
	if(!(get_area(spot) in storm.impacted_areas) && !amas_by_a_door(spot))
		target = spot
	else
		target = find_shelter(storm)
		if(isnull(target))
			return FALSE // Nowhere to hide: keep working and come home hurt if it comes to that
	work_time = 0
	dig_spot = null
	if(!sheltering)
		sheltering = TRUE
		brain.log_activity("Sheltering from \the [storm.name] in the outpost.")
		brain.body.say(brain.amas_line("storm"))
	brain.set_doing("Sheltering from \the [storm.name] in the lavaland outpost ([brain.get_reason()])")
	return TRUE

/// The closest covered floor near the outpost that a storm does not reach, off the shuttle so it cannot fly away with us
/datum/amas_task/mining_trip/proc/find_shelter(datum/weather/storm)
	var/obj/docking_port/stationary/outpost = amas_find_dock(AMAS_MINING_AWAY_DOCK)
	var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
	var/mob/living/body = brain.body
	var/turf/best
	var/best_distance = INFINITY
	var/turf/center = outpost?.z == body.z ? get_turf(outpost) : get_turf(body)
	for(var/turf/open/spot in RANGE_TURFS(AMAS_MINER_RANGE, center))
		var/area/place = get_area(spot)
		if((place in storm.impacted_areas) || (shuttle && (place in shuttle.shuttle_areas)))
			continue
		if(spot.is_blocked_turf() || !amas_turf_is_safe(spot, body) || !brain.is_reachable(spot))
			continue
		// Never in a doorway or right by one: a miner standing in an airlock holds it open and lets the outpost's air out
		if(amas_by_a_door(spot))
			continue
		var/distance = get_dist(body, spot)
		if(distance < best_distance)
			best_distance = distance
			best = spot
	return best

/// Whether a tile has a door on it or next to it
/proc/amas_by_a_door(turf/spot)
	if(locate(/obj/machinery/door) in spot)
		return TRUE
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(spot, direction)
		if(next && (locate(/obj/machinery/door/airlock) in next))
			return TRUE
	return FALSE

/**
 * Works out the next step toward a dock and points the target at it.
 * Returns TRUE once we are there: on that dock's level, off the shuttle or on it while it sits at that dock.
 */
/datum/amas_task/mining_trip/proc/travel_toward(dock_id)
	work_time = 0
	var/mob/living/body = brain.body
	var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
	var/obj/docking_port/stationary/destination = amas_find_dock(dock_id)
	if(isnull(shuttle) || isnull(destination))
		target = null
		return FALSE
	var/docked_at = shuttle.getDockedId()
	var/shuttle_idle = shuttle.mode == SHUTTLE_IDLE
	var/aboard = (get_area(body) in shuttle.shuttle_areas)

	if(body.z == destination.z && !aboard)
		return TRUE

	// Docked where we are going: arriving is not the same as getting off. Step off before the trip counts as done.
	if(aboard && body.z == destination.z && docked_at == dock_id)
		var/turf/exit = find_exit(shuttle, destination)
		if(exit)
			set_travel(exit, TRAVEL_DISEMBARK, null, "Getting off the mining shuttle")
		else
			// The dock's airlock is still cycling, or someone stands in the way: wait aboard and look again
			set_travel(get_turf(body), TRAVEL_WAIT, null, "Waiting to get off the mining shuttle")
		return FALSE

	if(aboard)
		if(shuttle_idle && docked_at != dock_id)
			// Another miner on its way to catch the same ride: hold the shuttle a little for them, as a crewmate would
			var/datum/amas_brain/mining/coming = miner_coming_aboard(shuttle, dock_id)
			if(coming)
				if(!holding_since)
					holding_since = world.time
				if(world.time - holding_since < AMAS_MINER_HOLD_SHUTTLE)
					set_travel(get_turf(body), TRAVEL_WAIT, null, "Holding the mining shuttle for [coming.body.real_name]")
					return FALSE
			var/obj/machinery/computer/shuttle/console = find_console(onboard = TRUE)
			if(console)
				holding_since = 0
				set_travel(console, TRAVEL_SEND, dock_id, "Sending the mining shuttle to [destination.name]")
				return FALSE
		// In transit or recharging: sit tight
		set_travel(get_turf(body), TRAVEL_WAIT, null, "Riding the mining shuttle")
		return FALSE

	// We are on the wrong side and not aboard. Board if the shuttle is here, otherwise call it.
	var/obj/docking_port/stationary/near_dock = get_dock_on_level(body.z)
	if(isnull(near_dock))
		target = null
		return FALSE
	if(docked_at == near_dock.shuttle_id)
		var/turf/seat = find_seat(shuttle)
		if(seat)
			set_travel(seat, TRAVEL_BOARD, null, "Boarding the mining shuttle")
			return FALSE
	var/obj/machinery/computer/shuttle/console = find_console(onboard = FALSE, near = near_dock)
	if(isnull(console))
		target = null
		return FALSE
	if(shuttle_idle && docked_at != near_dock.shuttle_id)
		set_travel(console, TRAVEL_SEND, near_dock.shuttle_id, "Calling the mining shuttle")
	else
		set_travel(console, TRAVEL_WAIT, null, "Waiting for the mining shuttle")
	return FALSE

/datum/amas_task/mining_trip/proc/set_travel(atom/new_target, action, dock_id, note)
	target = new_target
	travel_action = action
	send_to = dock_id
	if(note != last_travel_note)
		last_travel_note = note
		brain.set_doing("[note] ([brain.get_reason()])")

/// The mining dock on a level: the station dock on the station, the outpost dock on lavaland
/datum/amas_task/mining_trip/proc/get_dock_on_level(z_level)
	for(var/dock_id in list(AMAS_MINING_HOME_DOCK, AMAS_MINING_AWAY_DOCK))
		var/obj/docking_port/stationary/dock = amas_find_dock(dock_id)
		if(dock?.z == z_level)
			return dock
	return null

/**
 * The closest mining shuttle console on our level, either on the shuttle or off it. Off the shuttle, near is the dock,
 * so we use the console by the dock like the miners do, not one that happens to be closer, like the one in the QM's office.
 */
/// Another miner on this level, not aboard yet, heading for the same ride as us
/datum/amas_task/mining_trip/proc/miner_coming_aboard(obj/docking_port/mobile/shuttle, dock_id)
	for(var/datum/amas_brain/mining/other in SSamas.all_brains())
		if(other == brain || QDELETED(other.body) || other.body.stat == DEAD || other.body.z != brain.body.z)
			continue
		if(get_area(other.body) in shuttle.shuttle_areas)
			continue
		var/datum/amas_task/mining_trip/their_trip = other.current_task
		if(!istype(their_trip))
			continue
		// Going the same way we are: out to lavaland, or home
		var/their_dock = their_trip.leg == TRIP_OUTBOUND ? AMAS_MINING_AWAY_DOCK : (their_trip.leg == TRIP_INBOUND ? AMAS_MINING_HOME_DOCK : null)
		if(their_dock == dock_id)
			return other
	return null

/datum/amas_task/mining_trip/proc/find_console(onboard, atom/near)
	var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
	var/mob/living/body = brain.body
	var/obj/machinery/computer/shuttle/closest
	var/closest_distance = INFINITY
	for(var/obj/machinery/computer/shuttle/mining/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/shuttle/mining))
		if(console.shuttleId != AMAS_MINING_SHUTTLE || console.z != body.z || !console.is_operational || !brain.is_reachable(console))
			continue
		// A console behind a counter, like the one in Delta's mining office, is out of reach however close it is
		if(!brain.can_work_from_open_side(console))
			continue
		if((get_area(console) in shuttle.shuttle_areas) != onboard)
			continue
		var/distance = get_dist(near || body, console)
		if(distance < closest_distance)
			closest_distance = distance
			closest = console
	return closest

/**
 * An open floor tile aboard the docked shuttle to step onto. Close to the shuttle, it is the closest one by a real route
 * through the dock and its airlocks. Further off, it is the closest one by distance, to head that way and look again.
 */
/datum/amas_task/mining_trip/proc/find_seat(obj/docking_port/mobile/shuttle)
	var/mob/living/body = brain.body
	// Close by, the nearest spot by a real route. A shuttle just through a wall can still be a long walk round,
	// so with no route found in reach we fall back to the closest spot and let the pathfinder find the way.
	if(get_dist(body, shuttle) <= AMAS_MINER_ROUTE_STEPS)
		var/turf/by_route = brain.nearest_by_route(AMAS_MINER_ROUTE_STEPS * 2, CALLBACK(src, PROC_REF(seat_ok), shuttle))
		if(by_route)
			return by_route
	var/turf/closest
	var/closest_distance = INFINITY
	for(var/area/shuttle_area as anything in shuttle.shuttle_areas)
		for(var/turf/open/floor in shuttle_area.get_turfs_from_all_zlevels())
			if(floor.z != body.z || !seat_ok(shuttle, floor))
				continue
			var/distance = get_dist(body, floor)
			if(distance < closest_distance)
				closest_distance = distance
				closest = floor
	return closest

/// Whether a tile is open floor aboard the shuttle with room to stand
/datum/amas_task/mining_trip/proc/seat_ok(obj/docking_port/mobile/shuttle, turf/spot)
	return isopenturf(spot) && (get_area(spot) in shuttle.shuttle_areas) && brain.is_reachable(spot) && amas_turf_is_safe(spot, brain.body) && !spot.is_blocked_turf(exclude_mobs = FALSE) && isnull(locate(/obj/machinery/door) in spot)

/**
 * Where to step off the docked shuttle: the closest safe floor off it, by a real route from where we stand, around the
 * dock it sits at. The route goes through the dock's airlocks, waiting on one that cycles, like anyone would.
 * Null while no such floor is in reach, like when someone blocks the way.
 */
/datum/amas_task/mining_trip/proc/find_exit(obj/docking_port/mobile/shuttle, obj/docking_port/stationary/dock)
	var/list/bounds = dock.return_coords()
	return brain.nearest_by_route(AMAS_MINER_ROUTE_STEPS, CALLBACK(src, PROC_REF(exit_ok), shuttle, bounds))

/// Whether a tile is safe floor off the shuttle, by the dock and clear to stand on
/datum/amas_task/mining_trip/proc/exit_ok(obj/docking_port/mobile/shuttle, list/bounds, turf/spot)
	if(!isopenturf(spot) || isspaceturf(spot) || (get_area(spot) in shuttle.shuttle_areas))
		return FALSE
	var/reach = AMAS_MINER_EXIT_RANGE
	if(spot.x < min(bounds[1], bounds[3]) - reach || spot.x > max(bounds[1], bounds[3]) + reach || spot.y < min(bounds[2], bounds[4]) - reach || spot.y > max(bounds[2], bounds[4]) + reach)
		return FALSE
	if(spot.is_blocked_turf(exclude_mobs = FALSE) || !isnull(locate(/obj/machinery/door) in spot))
		return FALSE
	return brain.is_reachable(spot) && amas_turf_is_safe(spot, brain.body)

/// Why the unit should stop mining and head home, or null to keep going
/datum/amas_task/mining_trip/proc/get_return_reason()
	var/mob/living/body = brain.body
	// On a vent tap the team stays till it is done, unless a miner is badly hurt or nearly flat
	var/datum/amas_vent_operation/operation = SSamas.vent_operation_on(body.z)
	var/on_vent = operation && (brain in operation.team)
	var/charge = brain.get_charge_percent()
	if(!isnull(charge) && charge < (on_vent ? AMAS_VENT_RETURN_CHARGE : AMAS_MINER_RETURN_CHARGE))
		return "cell at [charge]%"
	if(body.health < body.maxHealth * (on_vent ? AMAS_VENT_RETURN_HEALTH : AMAS_MINER_RETURN_HEALTH))
		return "damaged"
	if(!on_vent && (satchel_full || brain.get_ore_load() >= AMAS_MINER_LOAD))
		return "satchel full"
	if(!on_vent && world.time - arrived_at > AMAS_MINER_TRIP_TIME)
		return "shift on lavaland over"
	if(amas_evac_called())
		return "the evacuation shuttle is coming"
	return null

/**
 * A tendril within reach of the outpost that we can walk to, to go and destroy, the way miners clear them for their
 * chests. Only while we are in good shape: a hurt or low unit digs instead.
 */
/datum/amas_task/mining_trip/proc/find_tendril()
	var/mob/living/body = brain.body
	if(body.health < body.maxHealth * AMAS_MINER_TENDRIL_HEALTH)
		return null
	// Never alone: a tendril is a job for a pair
	var/datum/amas_brain/mining/partner = tendril_partner()
	if(isnull(partner))
		return null
	var/obj/docking_port/stationary/outpost = amas_find_dock(AMAS_MINING_AWAY_DOCK)
	if(isnull(outpost) || outpost.z != body.z)
		return null
	var/mob/living/basic/mining/tendril/best
	for(var/mob/living/basic/mining/tendril/tendril in range(AMAS_MINER_TENDRIL_RANGE, get_turf(outpost)))
		if(tendril.stat == DEAD || brain.skip_until[REF(tendril)] > world.time || SSamas.tendrils_too_strong[REF(tendril)] > world.time)
			continue
		if(isnull(best) || get_dist(body, tendril) < get_dist(body, best))
			best = tendril
	if(best && !brain.is_reachable(get_turf(best)))
		// Walled off by lava or rock: leave it for a while rather than try to walk there over and over
		brain.skip_until[REF(best)] = world.time + 5 MINUTES
		return null
	if(best && !amas_tendril_winnable(best, 2))
		return null
	if(best && tendril_fought?.resolve() != best)
		brain.log_activity("Sized up [best]: about [round(amas_tendril_fight_time(best, 2) / 10)] seconds of shooting for two of us. Going in with [partner.body].")
	return best

/// A tendril's chest lying unopened near us that nobody else is bringing home
/datum/amas_task/mining_trip/proc/find_tendril_chest()
	var/mob/living/body = brain.body
	for(var/obj/structure/closet/crate/necropolis/chest in range(AMAS_MINER_WATCH_RANGE, body))
		if(chest.opened || chest.pulledby || chest.amas_claimed || brain.skip_until[REF(chest)] > world.time)
			continue
		if(!brain.is_reachable(get_turf(chest)))
			continue
		return chest
	return null

/// A chest in tow comes aboard before the shuttle leaves: dragged in behind us onto a free tile of the shuttle next to us
/datum/amas_task/mining_trip/proc/pull_chest_aboard(mob/living/worker)
	var/obj/structure/closet/crate/necropolis/chest = worker.pulling
	var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
	if(!istype(chest) || isnull(shuttle) || (get_area(chest) in shuttle.shuttle_areas))
		return
	for(var/turf/open/spot in orange(1, worker))
		if((get_area(spot) in shuttle.shuttle_areas) && !spot.is_blocked_turf(source_atom = chest))
			chest.forceMove(spot)
			worker.start_pulling(chest)
			worker.visible_message(span_notice("[worker] hauls [chest] aboard."))
			return

/// Check nearby AMAS miners at a bounded cadence. Do not race another rescuer or enter a fight.
/datum/amas_task/mining_trip/proc/fetch_miner()
	var/datum/amas_brain/mining/miner = brain
	if(!istype(miner) || miner.body.pulling || miner.body.health < miner.body.maxHealth * AMAS_MINER_RETURN_HEALTH)
		return FALSE
	var/mob/living/silicon/robot/fallen = rescue_ref?.resolve()
	if(!fallen && world.time < next_rescue_check)
		return FALSE
	next_rescue_check = world.time + 5 SECONDS
	if(miner.closest_threat())
		rescue_ref = null
		return FALSE
	var/best = AMAS_MINER_RANGE + 1
	fallen = null
	for(var/mob/living/silicon/robot/unit as anything in SSamas.units)
		if(unit.z != miner.body.z || unit.stat != DEAD || unit.pulledby || unit.buckled || !isturf(unit.loc) || !istype(unit.model, /obj/item/robot_model/miner))
			continue
		var/distance = get_dist(miner.body, unit)
		if(distance >= best || !amas_can_reboot(unit) || !miner.is_reachable(unit) || !amas_turf_is_safe(get_turf(unit), miner.body))
			continue
		var/unsafe = FALSE
		for(var/mob/living/beast in oview(AMAS_MINER_FIRE_RANGE, unit))
			if(amas_is_wildlife(beast) && beast.stat != DEAD && amas_fauna_can_hurt(beast) && (miner.is_threat(beast) || HAS_TRAIT(beast, TRAIT_MINING_AGGRO) || amas_is_dangerous_wildlife(beast, TRUE)))
				unsafe = TRUE
				break
		if(unsafe)
			continue
		best = distance
		fallen = unit
	if(!fallen)
		rescue_ref = null
		return FALSE
	rescue_ref = WEAKREF(fallen)
	vent_role = null
	target = fallen
	work_time = 0
	brain.set_doing("Recovering [fallen] for Robotics")
	return TRUE

/// Choose the same open workshop floor as a damaged unit reporting for service.
/datum/amas_task/mining_trip/proc/find_robotics_floor()
	var/datum/amas_task/seek_repair/repair = new(brain)
	var/turf/spot
	if(repair.pick_target())
		spot = get_turf(repair.target)
	qdel(repair)
	return spot

/// Takes a tendril's chest in tow, to drag back to the station
/datum/amas_task/mining_trip/proc/take_chest(mob/living/worker, obj/structure/closet/crate/necropolis/chest)
	if(QDELETED(chest) || chest.opened || chest.pulledby || !worker.Adjacent(chest))
		return
	worker.start_pulling(chest)
	if(worker.pulling != chest)
		brain.skip_until[REF(chest)] = world.time + 2 MINUTES
		return
	chest.amas_claimed = TRUE
	worker.visible_message(span_notice("[worker] hooks onto [chest] to tow it home."))
	brain.log_activity("Took [chest] in tow to bring back to the station.")
	brain.note_progress("Took a necropolis chest in tow")

/**
 * The next rock to drill: the best one on the mining frontier, the rock a miner can stand next to from the outpost.
 * Also notes the floor tile to drill it from, which is where the miner walks to.
 */
/datum/amas_task/mining_trip/proc/pick_dig_spot()
	dig_stand = null
	var/obj/docking_port/stationary/outpost = amas_find_dock(AMAS_MINING_AWAY_DOCK)
	var/mob/living/body = brain.body
	if(isnull(outpost) || outpost.z != body.z)
		return null
	var/datum/amas_mining_frontier/frontier = SSamas.mining_frontier(body.z, get_turf(outpost))
	if(isnull(frontier))
		return null
	var/datum/amas_brain/mining/miner = brain
	var/list/others = istype(miner) ? miner.other_miner_spots() : list()
	var/list/choice = frontier.pick_for(brain, others)
	if(isnull(choice))
		return null
	dig_stand = choice[2]
	return choice[1]

/// The miner walks to the floor it drills from, not to whichever side of the rock its path happens to reach first
/datum/amas_task/mining_trip/interaction_spot(atom/thing)
	if(thing == dig_spot && dig_stand)
		return dig_stand
	return null

/// Ore that plain rock sometimes turns up while a mining unit strip mines, by weight. Lavaland's own ore spread, less gibtonite.
/datum/amas_globals/var/list/strip_mining_finds = list(
	/obj/item/stack/ore/bluespace_crystal = 1,
	/obj/item/stack/ore/diamond = 2,
	/obj/item/stack/ore/gold = 8,
	/obj/item/stack/ore/iron = 16,
	/obj/item/stack/ore/plasma = 10,
	/obj/item/stack/ore/silver = 8,
	/obj/item/stack/ore/titanium = 11,
	/obj/item/stack/ore/uranium = 7,
)

/// Whether a rock has a safe open tile next to it to stand on while drilling
/proc/amas_rock_is_exposed(turf/closed/mineral/rock, mob/living/miner)
	for(var/direction in GLOB.cardinals)
		var/turf/open/next = get_step(rock, direction)
		if(istype(next) && !next.is_blocked_turf() && amas_turf_is_safe(next, miner))
			return TRUE
	return FALSE

/datum/amas_task/mining_trip/start_job(mob/living/worker)
	if(leg != TRIP_MINING || target != dig_spot)
		return
	playsound(worker, 'sound/items/weapons/drill.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] starts drilling into [target]."))

/datum/amas_task/mining_trip/do_job(mob/living/worker)
	if(leg == TRIP_MINING)
		if(iscyborg(target) && target == rescue_ref?.resolve())
			var/mob/living/silicon/robot/fallen = target
			if(fallen.stat == DEAD && !fallen.pulledby && !worker.pulling && worker.Adjacent(fallen))
				worker.start_pulling(fallen)
				if(worker.pulling != fallen)
					brain.skip_until[REF(fallen)] = world.time + 1 MINUTES
					rescue_ref = null
				else
					brain.log_activity("Taking [fallen] home for repairs.")
			return
		if(vent_role)
			vent_job(worker)
			return
		if(istype(target, /obj/machinery))
			start_boulder_line(worker, target)
			return
		if(istype(target, /obj/structure/closet/crate/necropolis))
			take_chest(worker, target)
			return
		dig(worker)
		return
	switch(travel_action)
		if(TRAVEL_WAIT)
			if(!worker.pulling && (locate(/obj/machinery/door/airlock) in get_turf(worker)))
				brain.step_aside(list())
		if(TRAVEL_BOARD, TRAVEL_DISEMBARK)
			if(get_turf(worker) != target && !worker.Move(target, get_dir(worker, target)))
				// Someone or something is on that spot: try another one aboard instead of walking into it again
				brain.skip_until[REF(target)] = world.time + 20 SECONDS
				brain.log_activity("Could not step [travel_action == TRAVEL_DISEMBARK ? "off the shuttle" : "aboard"] at [AREACOORD(target)], trying another spot.")
		if(TRAVEL_SEND)
			var/mob/living/silicon/robot/fallen = rescue_ref?.resolve()
			var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
			if(fallen && worker.pulling == fallen && shuttle && !(get_area(fallen) in shuttle.shuttle_areas))
				for(var/turf/open/seat in orange(1, worker))
					if((get_area(seat) in shuttle.shuttle_areas) && amas_turf_is_safe(seat, worker) && worker.Move(seat, get_dir(worker, seat)))
						break
				return
			pull_chest_aboard(worker)
			var/obj/machinery/computer/shuttle/console = target
			var/result = console.send_shuttle(send_to, worker)
			// Matches SHUTTLE_CONSOLE_SUCCESS, which is local to the shuttle console file
			if(result == "success")
				playsound(console, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
				worker.visible_message(span_notice("[worker] sends the mining shuttle [send_to == AMAS_MINING_HOME_DOCK ? "to the station" : "to the outpost"] from [console]."), span_notice("You send the mining shuttle from [console]."))
				if(send_to == AMAS_MINING_AWAY_DOCK)
					worker.say(brain.amas_line("mining_depart"))
				brain.log_activity("Sent the mining shuttle toward [send_to == AMAS_MINING_HOME_DOCK ? "the station" : "the lavaland outpost"].")
				brain.note_progress("Sent the mining shuttle")
				log_game("AMAS: [worker.real_name] sent the mining shuttle toward [send_to] using [console] at [AREACOORD(console)].")
			travel_action = TRAVEL_WAIT

/**
 * The next part of the outpost's boulder line to switch on, the way a miner does on the way down: the conveyor that
 * carries boulders to the refinery and smelter first, then the boulder retrieval matrix that pulls them in.
 * The refinery and smelter work by themselves once boulders reach them.
 */
/datum/amas_task/mining_trip/proc/boulder_line_to_start()
	var/z_level = brain.body.z
	// One miner starts the line. Snapshot 189: both went for the same lever and swapped places in front of it over and over.
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		var/datum/amas_task/mining_trip/trip = other.current_task
		if(other != brain && istype(trip) && trip.work_time && (istype(trip.target, /obj/machinery/conveyor_switch) || istype(trip.target, /obj/machinery/brm)))
			return null
	for(var/obj/machinery/brm/matrix as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/brm))
		if(matrix.z != z_level || matrix.panel_open || !matrix.anchored || !matrix.is_operational || (matrix in line_tried))
			continue
		for(var/obj/machinery/conveyor_switch/lever in range(AMAS_BOULDER_SWITCH_RANGE, matrix))
			// A position of 0 is off
			if(!lever.position && !(lever in line_tried) && brain.is_reachable(lever))
				return lever
		if(!matrix.toggled_on && brain.is_reachable(matrix))
			return matrix
	return null

/// Switches on one part of the boulder line
/datum/amas_task/mining_trip/proc/start_boulder_line(mob/living/worker, obj/machinery/machine)
	line_tried += machine
	target = null
	if(istype(machine, /obj/machinery/conveyor_switch))
		var/obj/machinery/conveyor_switch/lever = machine
		if(lever.position)
			return
		if(iscyborg(worker))
			lever.attack_robot(worker)
		else
			lever.attack_hand(worker)
		if(!lever.position)
			return
		// Only what really happened is shown to whoever is watching
		worker.visible_message(span_notice("[worker] pulls [lever]."), span_notice("You pull [lever]."))
	else if(istype(machine, /obj/machinery/brm))
		var/obj/machinery/brm/matrix = machine
		if(matrix.toggled_on)
			return
		if(iscyborg(worker))
			matrix.attack_robot_secondary(worker)
		else
			matrix.attack_hand_secondary(worker)
		if(!matrix.toggled_on)
			return
		worker.visible_message(span_notice("[worker] switches on [matrix]."), span_notice("You switch on [matrix]."))
	brain.log_activity("Switched on [machine] at [get_area_name(machine, TRUE)].")
	log_game("AMAS: [worker.real_name] switched on [machine] at [AREACOORD(machine)].")

/// Drills the current rock, then picks up the ore around us
/datum/amas_task/mining_trip/proc/dig(mob/living/worker)
	if(target != dig_spot || !istype(dig_spot))
		return
	var/turf/closed/mineral/rock = dig_spot
	dig_spot = null
	var/datum/amas_brain/mining/miner = brain
	if(istype(miner))
		miner.digging_at = null
	// Plain rock turns up a little ore now and then, so strip mining pays as it goes
	if(!(rock.mineral_type && rock.mineral_amt > 0) && prob(AMAS_MINER_ORE_CHANCE))
		var/obj/item/stack/ore/found_type = pick_weight(amas_needed_ore_weights(GLOB.amas.strip_mining_finds))
		var/obj/item/stack/ore/found = new found_type(rock, rand(1, 3))
		brain.log_activity("Turned up [found.amount] [found.name] in plain rock.")
	var/turf/rock_turf = rock
	rock.gets_drilled(worker)
	var/datum/amas_mining_frontier/frontier = SSamas.mining_frontiers["[rock_turf.z]"]
	if(frontier)
		frontier.opened(rock_turf)
		frontier.dug++
	brain.note_progress("Drilled rock at [rock_turf.x], [rock_turf.y]")
	if(iscyborg(worker))
		var/mob/living/silicon/robot/unit = worker
		unit.cell?.use(unit.cell.maxcharge * 0.005)
	collect_ore(worker)

/// Puts loose ore next to us into the satchel
/datum/amas_task/mining_trip/proc/collect_ore(mob/living/worker)
	var/obj/item/storage/bag/ore/satchel = brain.get_ore_satchel()
	if(isnull(satchel))
		satchel_full = TRUE
		return
	for(var/obj/item/stack/ore/ore in range(1, worker))
		if(!isturf(ore.loc))
			continue
		if(!satchel.atom_storage.attempt_insert(ore, worker, messages = FALSE))
			satchel_full = TRUE
			return

/// Only override a cycling pair that has a live docking connection to the mining shuttle.
/// Leave the pump registered. Its undock handler secure-closes the external doors.
/obj/machinery/door/airlock/proc/amas_miner_may_unbolt(mob/living/worker)
	if(!iscyborg(worker) || worker.client || !istype(SSamas.brain_of(worker), /datum/amas_brain/mining))
		return FALSE
	if(!cycle_pump || !cycle_pump.is_operational || isnull(cycle_pump.docked_side_pressure) || !hasPower() || welded || seal)
		return FALSE
	var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
	if(!shuttle || shuttle.mode != SHUTTLE_IDLE || shuttle.z != z || !(shuttle.getDockedId() in list(AMAS_MINING_HOME_DOCK, AMAS_MINING_AWAY_DOCK)))
		return FALSE
	if(!(src in cycle_pump.external_airlocks) && !(src in cycle_pump.internal_airlocks))
		return FALSE
	for(var/obj/machinery/door/airlock/outer as anything in cycle_pump.external_airlocks)
		if(!outer.shuttledocked || ((src in cycle_pump.external_airlocks) && outer != src))
			continue
		for(var/obj/machinery/door/airlock/other in orange(2, outer))
			if(other.shuttledocked && ((get_area(outer) in shuttle.shuttle_areas) != (get_area(other) in shuttle.shuttle_areas)))
				return TRUE
	return FALSE

/obj/machinery/door/airlock/proc/amas_miner_open(mob/living/worker)
	if(!density || !locked || operating || !amas_miner_may_unbolt(worker) || !allowed(worker) || worker.z != z || get_dist(worker, src) > 1)
		return FALSE
	// Never expose a pressurized chamber to a breached docking port.
	if(cycle_pump.airlocks_animating || cycle_pump.on || cycle_pump.docked_side_pressure < HAZARD_LOW_PRESSURE)
		return FALSE
	var/turf/chamber = get_turf(cycle_pump)
	if(!chamber || chamber.return_air()?.return_pressure() < HAZARD_LOW_PRESSURE)
		return FALSE
	unbolt()
	INVOKE_ASYNC(src, PROC_REF(open), DEFAULT_DOOR_CHECKS, worker)
	addtimer(CALLBACK(src, PROC_REF(amas_finish_boarding)), 3 SECONDS)
	return TRUE

/obj/machinery/door/airlock/proc/amas_finish_boarding()
	if(!cycle_pump || welded || seal || (locked && density))
		return
	if(operating)
		addtimer(CALLBACK(src, PROC_REF(amas_finish_boarding)), 1 SECONDS)
		return
	if(!density && isnull(cycle_pump.docked_side_pressure) && (src in cycle_pump.external_airlocks))
		secure_close(TRUE)
		return
	if(locked)
		return
	if(!density)
		close()
	if(QDELETED(src) || !cycle_pump)
		return
	if(density)
		bolt()
	else
		addtimer(CALLBACK(src, PROC_REF(amas_finish_boarding)), 2 SECONDS)

#undef TRIP_OUTBOUND
#undef TRIP_MINING
#undef TRIP_INBOUND
#undef TRIP_DONE
#undef TRAVEL_WAIT
#undef TRAVEL_BOARD
#undef TRAVEL_SEND
#undef TRAVEL_DISEMBARK
#undef AMAS_MINING_SHUTTLE
#undef AMAS_MINING_HOME_DOCK
#undef AMAS_MINING_AWAY_DOCK

/datum/controller/subsystem/amas
	/// Tendrils that sent a miner home damaged, by REF(), with the world.time miners may try them again
	var/list/tendrils_too_strong = list()

/**
 * How long a number of miners need to shoot a tendril down, in deciseconds: each kinetic accelerator shot does 40 every
 * two seconds or so, and a tendril heals only after 30 seconds untouched, so steady fire is what counts.
 */
/proc/amas_tendril_fight_time(mob/living/basic/mining/tendril/tendril, shooters)
	return round(tendril.health / max(1, shooters * AMAS_MINER_KA_DPS)) SECONDS

/// Whether that many miners can shoot a tendril down in the time a fight with one can sensibly last
/proc/amas_tendril_winnable(mob/living/basic/mining/tendril/tendril, shooters)
	return amas_tendril_fight_time(tendril, shooters) <= AMAS_MINER_TENDRIL_FIGHT_TIME

/// What a squadmate near us is fighting right now, so we can join in, or null
/datum/amas_brain/mining/proc/squadmate_threat()
	for(var/datum/amas_brain/mining/other in SSamas.all_brains())
		if(other == src || QDELETED(other.body) || other.body.z != body.z || other.body.stat != STABLE)
			continue
		if(world.time > other.last_fight_at + 3 SECONDS || get_dist(body, other.body) > AMAS_SQUAD_RANGE)
			continue
		var/mob/living/their_threat = other.closest_threat()
		if(their_threat && is_reachable(get_turf(their_threat)))
			if(last_logged_prey != WEAKREF(their_threat))
				log_activity("Backing up [other.body] against [their_threat].")
			return their_threat
	return null

/// The material an ore refines into, for weighing what the silo is short of
/proc/amas_ore_material(ore_type)
	var/static/list/materials = list(
		/obj/item/stack/ore/iron = /datum/material/iron,
		/obj/item/stack/ore/glass = /datum/material/glass,
		/obj/item/stack/ore/plasma = /datum/material/plasma,
		/obj/item/stack/ore/silver = /datum/material/silver,
		/obj/item/stack/ore/gold = /datum/material/gold,
		/obj/item/stack/ore/titanium = /datum/material/titanium,
		/obj/item/stack/ore/uranium = /datum/material/uranium,
		/obj/item/stack/ore/diamond = /datum/material/diamond,
		/obj/item/stack/ore/bluespace_crystal = /datum/material/bluespace,
	)
	for(var/kind in materials)
		if(ispath(ore_type, kind))
			return materials[kind]
	return null

/**
 * Ore weights leaning toward what the silo is short of. Snapshot 189: "it doesn't matter if you have 200 sheets if
 * they're not the sheets you need." An ore the silo wants none of keeps its usual weight. One it has none of counts
 * three times over.
 */
/proc/amas_needed_ore_weights(list/weights)
	var/list/shortfall = amas_silo_shortfall()
	var/list/leaning = list()
	for(var/ore_type in weights)
		var/short = shortfall[amas_ore_material(ore_type)] || 0
		leaning[ore_type] = max(1, round(weights[ore_type] * (1 + 2 * short)))
	return leaning
