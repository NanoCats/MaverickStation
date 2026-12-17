#define TRIP_OUTBOUND 1
#define TRIP_MINING 2
#define TRIP_INBOUND 3
#define TRIP_DONE 4

#define TRAVEL_WAIT 1
#define TRAVEL_BOARD 2
#define TRAVEL_SEND 3

/// The shuttle id and dock ids mining units travel with
#define AMAS_MINING_SHUTTLE "mining"
#define AMAS_MINING_HOME_DOCK "mining_home"
#define AMAS_MINING_AWAY_DOCK "mining_away"

/**
 * The mining cyborg: rides the mining shuttle to lavaland, digs ore near the outpost and brings it home to the ore redemption machine.
 *
 * It recharges before every trip, since there are no chargers on lavaland, and comes home early when its cell runs low,
 * when it is hurt or when its satchel is full, and it waits out ash storms indoors at the outpost. It is a slow, careful miner: it leaves rock near
 * live fauna alone, and only fights what hits it or comes for it, backing off while its kinetic accelerator recharges.
 *
 * Shaft miner automatons run the same brain and carry a kinetic accelerator of their own.
 */
/datum/amas_brain/mining
	name = "Mining unit"
	department = DEPARTMENT_CARGO
	task_types = list(
		/datum/amas_task/recharge/before_trip,
		/datum/amas_task/deliver_ore,
		/datum/amas_task/mining_trip,
		/datum/amas_task/patrol,
	)
	/// Creatures that hit us lately, as weakref to the world.time of the last hit
	var/list/grudges = list()
	/// When this lavaland stay began, kept across tasks so an interrupted dig does not restart the clock
	var/lavaland_since
	/// The last creature we logged backing off from, so it is logged once
	var/datum/weakref/last_logged_threat

/datum/amas_brain/mining/Destroy()
	grudges = null
	last_logged_threat = null
	return ..()

/datum/amas_brain/mining/setup_body()
	. = ..()
	if(iscyborg(body))
		return
	var/mob/living/carbon/human/miner = body
	if(!istype(miner) || locate(/obj/item/gun/energy/recharge/kinetic_accelerator) in miner.get_all_contents())
		return
	var/obj/item/gun/energy/recharge/kinetic_accelerator/gun = new(miner)
	var/obj/item/pack = miner.back
	if(!pack?.atom_storage?.attempt_insert(gun, miner, messages = FALSE) && !miner.put_in_hands(gun))
		gun.forceMove(miner.drop_location())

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

/// Whether this wildlife means us harm: it hit us lately, or it has picked us as its target
/datum/amas_brain/mining/proc/is_threat(mob/living/creature)
	if(creature.stat == DEAD || !amas_is_wildlife(creature))
		return FALSE
	var/hit_at = grudges[WEAKREF(creature)]
	if(hit_at && world.time - hit_at < AMAS_MINER_GRUDGE_TIME)
		return TRUE
	return creature.ai_controller?.blackboard[BB_CURRENT_TARGET] == body

/// Whether a creature hit us in the last few seconds
/datum/amas_brain/mining/proc/hit_us_just_now(mob/living/creature)
	var/hit_at = grudges[WEAKREF(creature)]
	return hit_at && world.time - hit_at < 5 SECONDS

/// The closest wildlife in sight that means us harm, or null
/datum/amas_brain/mining/proc/closest_threat()
	var/mob/living/closest
	var/closest_distance = INFINITY
	for(var/mob/living/creature in oview(AMAS_MINER_WATCH_RANGE, body))
		if(!is_threat(creature))
			continue
		var/distance = get_dist(body, creature)
		if(distance < closest_distance)
			closest_distance = distance
			closest = creature
	return closest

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

/// Fires the kinetic accelerator at a threat once our reflexes allow. Returns TRUE if it fires now or very soon.
/datum/amas_brain/mining/proc/shoot_at(mob/living/threat)
	return shoot_with(get_kinetic_gun(), threat, "(AMAS mining unit defending itself)")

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

/// Live wildlife on a level within range of a spot, so we can leave rock near it alone
/proc/amas_wildlife_around(turf/spot, range)
	. = list()
	for(var/mob/living/creature as anything in GLOB.mob_living_list)
		if(creature.z != spot.z || creature.stat == DEAD || get_dist(creature, spot) > range || !amas_is_wildlife(creature))
			continue
		. += creature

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
	if(islava(checked))
		var/turf/open/lava/lava = checked
		if(!lava.is_safe())
			return FALSE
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
	satchel.melee_attack_chain(worker, redemption)
	var/delivered = load - brain.get_ore_load()
	if(delivered <= 0)
		return
	worker.visible_message(span_notice("[worker] empties [worker.p_their()] ore satchel into [redemption]."))
	brain.log_activity("Delivered [delivered] ore to [get_area_name(redemption, TRUE)].")
	log_game("AMAS: [worker.real_name] delivered [delivered] ore to [redemption] at [AREACOORD(redemption)].")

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
	/// When we reached lavaland
	var/arrived_at
	/// Set once the satchel refused more ore
	var/satchel_full = FALSE
	/// Why we are heading home, logged once
	var/return_reason
	/// What we last logged while travelling, so waiting is logged once
	var/last_travel_note
	/// Where we are backing off to from a threat
	var/turf/retreat_spot
	/// Whether we are waiting out a storm indoors
	var/sheltering = FALSE
	/// Set once the outpost's boulder line was looked at this trip, so a line someone switched off stays off
	var/line_checked = FALSE
	/// Parts of the boulder line we already tried to switch on this trip, so one without power is not tried forever
	var/list/obj/machinery/line_tried = list()

/datum/amas_task/mining_trip/Destroy()
	dig_spot = null
	line_tried = null
	retreat_spot = null
	return ..()

/datum/amas_task/mining_trip/pick_target()
	if(isnull(amas_mining_shuttle()) || isnull(amas_find_dock(AMAS_MINING_HOME_DOCK)) || isnull(amas_find_dock(AMAS_MINING_AWAY_DOCK)))
		return FALSE
	var/mob/living/body = brain.body
	if(is_station_level(body.z))
		if(brain.get_ore_load() >= AMAS_MINER_LOAD)
			return FALSE
		var/charge = brain.get_charge_percent()
		if(!isnull(charge) && charge < AMAS_MINER_START_CHARGE)
			return FALSE
		// A storm is no reason to stay home: the trip takes a while and the outpost has a roof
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
	update_target()
	if(leg != TRIP_DONE && is_mining_level(brain.body.z))
		stay_safe()
	return !isnull(target) && leg != TRIP_DONE

/// A dig stops the moment anything hits us
/datum/amas_task/mining_trip/can_keep_working()
	var/datum/amas_brain/mining/miner = brain
	if(!istype(miner))
		return TRUE
	return world.time - miner.last_hit_at > 1 SECONDS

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
	if(isnull(threat))
		return
	var/distance = get_dist(miner.body, threat)
	var/fired = FALSE
	if(distance <= AMAS_MINER_FIRE_RANGE)
		fired = miner.shoot_at(threat)
	if(leg != TRIP_MINING)
		return
	work_time = 0
	var/should_back_off = (distance <= AMAS_MINER_BACKOFF_RANGE && !fired) || (distance > AMAS_MINER_FIRE_RANGE && miner.hit_us_just_now(threat))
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
	// Hold our ground and face it
	target = get_turf(miner.body)
	miner.set_doing("Holding off [threat] near the lavaland outpost ([miner.get_reason()])")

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
	if(leg == TRIP_MINING)
		var/reason = get_return_reason()
		if(isnull(reason) && shelter_from_storm())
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
			if(dig_spot)
				target = dig_spot
				work_time = AMAS_MINER_DIG_TIME
				return
			reason = "no reachable ore left near the outpost"
		return_reason = reason
		brain.log_activity("Heading home: [reason].")
		dig_spot = null
		leg = TRIP_INBOUND
	if(leg == TRIP_INBOUND)
		if(!travel_toward(AMAS_MINING_HOME_DOCK))
			if(isnull(target) && is_mining_level(brain.body.z))
				// No console or shuttle we can use right now. Wait by the dock rather than wander off, and try again each tick.
				var/obj/docking_port/stationary/outpost = amas_find_dock(AMAS_MINING_AWAY_DOCK)
				if(outpost?.z == brain.body.z)
					set_travel(get_turf(outpost), TRAVEL_WAIT, null, "Waiting at the outpost dock for a ride home")
			return
		brain.log_activity("Back on the station with [brain.get_ore_load()] ore.")
		var/datum/amas_brain/mining/miner = brain
		if(istype(miner))
			miner.lavaland_since = null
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
	if(!(get_area(spot) in storm.impacted_areas))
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
		var/distance = get_dist(body, spot)
		if(distance < best_distance)
			best_distance = distance
			best = spot
	return best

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

	if(body.z == destination.z && (!aboard || docked_at == dock_id))
		return TRUE

	if(aboard)
		if(shuttle_idle && docked_at != dock_id)
			var/obj/machinery/computer/shuttle/console = find_console(onboard = TRUE)
			if(console)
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
/datum/amas_task/mining_trip/proc/find_console(onboard, atom/near)
	var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
	var/mob/living/body = brain.body
	var/obj/machinery/computer/shuttle/closest
	var/closest_distance = INFINITY
	for(var/obj/machinery/computer/shuttle/mining/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/shuttle/mining))
		if(console.shuttleId != AMAS_MINING_SHUTTLE || console.z != body.z || !console.is_operational || !brain.is_reachable(console))
			continue
		if((get_area(console) in shuttle.shuttle_areas) != onboard)
			continue
		var/distance = get_dist(near || body, console)
		if(distance < closest_distance)
			closest_distance = distance
			closest = console
	return closest

/// An open floor tile aboard the shuttle to step onto
/datum/amas_task/mining_trip/proc/find_seat(obj/docking_port/mobile/shuttle)
	var/mob/living/body = brain.body
	var/turf/closest
	var/closest_distance = INFINITY
	for(var/area/shuttle_area as anything in shuttle.shuttle_areas)
		for(var/turf/open/floor in shuttle_area.get_turfs_from_all_zlevels())
			if(floor.z != body.z || floor.is_blocked_turf(exclude_mobs = FALSE) || !brain.is_reachable(floor))
				continue
			var/distance = get_dist(body, floor)
			if(distance < closest_distance)
				closest_distance = distance
				closest = floor
	return closest

/// Why the unit should stop mining and head home, or null to keep going
/datum/amas_task/mining_trip/proc/get_return_reason()
	var/mob/living/body = brain.body
	if(satchel_full || brain.get_ore_load() >= AMAS_MINER_LOAD)
		return "satchel full"
	var/charge = brain.get_charge_percent()
	if(!isnull(charge) && charge < AMAS_MINER_RETURN_CHARGE)
		return "cell at [charge]%"
	if(body.health < body.maxHealth * AMAS_MINER_RETURN_HEALTH)
		return "damaged"
	if(world.time - arrived_at > AMAS_MINER_TRIP_TIME)
		return "shift on lavaland over"
	return null

/**
 * The next rock to drill near the outpost.
 *
 * Ore we can reach comes first. When all the ore nearby is buried, we drill the reachable rock closest to the nearest ore and tunnel in.
 * Gibtonite and reinforced rock are left alone.
 */
/datum/amas_task/mining_trip/proc/pick_dig_spot()
	var/obj/docking_port/stationary/outpost = amas_find_dock(AMAS_MINING_AWAY_DOCK)
	var/mob/living/body = brain.body
	if(isnull(outpost) || outpost.z != body.z)
		return null
	var/list/ore_rocks = list()
	var/list/exposed_rocks = list()
	var/list/wildlife = amas_wildlife_around(get_turf(outpost), AMAS_MINER_RANGE + AMAS_MINER_FAUNA_BUFFER)
	for(var/turf/closed/mineral/rock in RANGE_TURFS(AMAS_MINER_RANGE, get_turf(outpost)))
		if(istype(rock, /turf/closed/mineral/gibtonite) || istype(rock, /turf/closed/mineral/strong) || !brain.is_reachable(rock))
			continue
		// A careful miner leaves rock near live wildlife alone
		var/too_close = FALSE
		for(var/mob/living/creature as anything in wildlife)
			if(get_dist(creature, rock) <= AMAS_MINER_FAUNA_BUFFER)
				too_close = TRUE
				break
		if(too_close)
			continue
		var/has_ore = rock.mineral_type && rock.mineral_amt > 0
		if(has_ore)
			ore_rocks += rock
		if(!amas_rock_is_exposed(rock, body))
			continue
		exposed_rocks += rock
		if(has_ore)
			exposed_rocks[rock] = TRUE

	var/turf/closed/mineral/best
	var/best_distance = INFINITY
	for(var/turf/closed/mineral/rock as anything in exposed_rocks)
		if(!exposed_rocks[rock])
			continue
		var/distance = get_dist(body, rock)
		if(distance < best_distance)
			best_distance = distance
			best = rock
	if(best)
		return best

	// Tunnel toward the closest buried ore
	var/turf/closed/mineral/goal
	best_distance = INFINITY
	for(var/turf/closed/mineral/rock as anything in ore_rocks)
		var/distance = get_dist(body, rock)
		if(distance < best_distance)
			best_distance = distance
			goal = rock
	if(isnull(goal))
		return null
	best_distance = INFINITY
	for(var/turf/closed/mineral/rock as anything in exposed_rocks)
		var/distance = get_dist(rock, goal) * 100 + get_dist(body, rock)
		if(distance < best_distance)
			best_distance = distance
			best = rock
	return best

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
		if(istype(target, /obj/machinery))
			start_boulder_line(worker, target)
			return
		dig(worker)
		return
	switch(travel_action)
		if(TRAVEL_BOARD)
			if(get_turf(worker) != target)
				worker.Move(target, get_dir(worker, target))
		if(TRAVEL_SEND)
			var/obj/machinery/computer/shuttle/console = target
			var/result = console.send_shuttle(send_to, worker)
			// Matches SHUTTLE_CONSOLE_SUCCESS, which is local to the shuttle console file
			if(result == "success")
				playsound(console, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
				if(send_to == AMAS_MINING_AWAY_DOCK)
					worker.say(brain.amas_line("mining_depart"))
				brain.log_activity("Sent the mining shuttle toward [send_to == AMAS_MINING_HOME_DOCK ? "the station" : "the lavaland outpost"].")
				log_game("AMAS: [worker.real_name] sent the mining shuttle toward [send_to] using [console] at [AREACOORD(console)].")
			travel_action = TRAVEL_WAIT

/**
 * The next part of the outpost's boulder line to switch on, the way a miner does on the way down: the conveyor that
 * carries boulders to the refinery and smelter first, then the boulder retrieval matrix that pulls them in.
 * The refinery and smelter work by themselves once boulders reach them.
 */
/datum/amas_task/mining_trip/proc/boulder_line_to_start()
	var/z_level = brain.body.z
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
	brain.log_activity("Switched on [machine] at [get_area_name(machine, TRUE)].")
	log_game("AMAS: [worker.real_name] switched on [machine] at [AREACOORD(machine)].")

/// Drills the current rock, then picks up the ore around us
/datum/amas_task/mining_trip/proc/dig(mob/living/worker)
	if(target != dig_spot || !istype(dig_spot))
		return
	var/turf/closed/mineral/rock = dig_spot
	dig_spot = null
	rock.gets_drilled(worker)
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

#undef TRIP_OUTBOUND
#undef TRIP_MINING
#undef TRIP_INBOUND
#undef TRIP_DONE
#undef TRAVEL_WAIT
#undef TRAVEL_BOARD
#undef TRAVEL_SEND
#undef AMAS_MINING_SHUTTLE
#undef AMAS_MINING_HOME_DOCK
#undef AMAS_MINING_AWAY_DOCK
