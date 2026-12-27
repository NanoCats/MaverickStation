/**
 * Ore vents: the mining units tap them when the station's silo runs short of something a vent can give.
 *
 * Leadership's direction, Dec 26: when no human miners are tapping vents, the units pick vents whose minerals match what
 * the silo lacks. Before they try, they work out how hard the vent is, from its size and the creatures it is known to send,
 * and only go in when the odds are very high. If the team on lavaland is too small, they ask the AMAS core for more miners.
 *
 * It works the way a miner team does it. A miner scans a vent with the mining scanner first, which shows what it holds.
 * To tap it, the team gathers round, one of them scans it again to start the drilling, and they hold off the waves
 * around the node drone until it finishes. Everything they know comes from the scan, the silo and their own guns.
 *
 * The odds are worked out like this. Each wave sends a few creatures, picked from the vent's list, and the next wave comes
 * once they are all dead. A wave lasts as long as the team takes to kill it, and the creatures hit someone the whole time.
 * The damage that adds up over every wave is held against what the team can take before its miners would go home, plus
 * part of the node drone's health. The closer the damage gets to that, the worse the odds.
 */

/datum/controller/subsystem/amas
	/// The vent tap under way on each lavaland level, by z as text
	var/list/vent_operations = list()
	/// When the miners on each level look at the vents again, by z as text
	var/list/next_vent_plan = list()
	/// Vents a tap failed at lately, as vent ref to the world.time it may be tried again
	var/list/vent_retry_at = list()
	/// Vents a miner is on the way to scan, as vent ref to the miner's weakref
	var/list/vent_scouts = list()
	/// What the miners last decided about the vents, for the status readout
	var/vent_note = "Not looked at yet"

/// The ore vent tap under way on a level, or null
/datum/controller/subsystem/amas/proc/vent_operation_on(z_level)
	var/datum/amas_vent_operation/operation = vent_operations["[z_level]"]
	if(QDELETED(operation))
		vent_operations -= "[z_level]"
		return null
	return operation

/// Writes down what the miners decided about the vents, and logs it when it changed
/datum/controller/subsystem/amas/proc/note_vents(note)
	if(note == vent_note)
		return
	vent_note = note
	log_game("AMAS: ore vents: [note]")

/// How much of each material the station wants in its silo before the units go after a vent for it, in sheets
/proc/amas_vent_material_wants()
	var/static/list/wants
	if(isnull(wants))
		wants = list(
			/datum/material/iron = 100,
			/datum/material/glass = 100,
			/datum/material/plasma = 50,
			/datum/material/silver = 25,
			/datum/material/gold = 25,
			/datum/material/titanium = 25,
			/datum/material/uranium = 15,
			/datum/material/diamond = 10,
			/datum/material/bluespace = 5,
		)
	return wants

/// How short the silo is of each material it wants, from 0 (enough) to 1 (none at all), as material type to shortfall
/proc/amas_silo_shortfall()
	. = list()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	var/list/wants = amas_vent_material_wants()
	for(var/material_type in wants)
		var/have = silo ? silo.materials.get_material_amount(material_type) / SHEET_MATERIAL_AMOUNT : 0
		var/short = clamp(1 - have / wants[material_type], 0, 1)
		if(short > 0)
			.[material_type] = short

/// How much a vent would help the silo, from 0 to 1: the share of its minerals the silo is short of, weighted by how short
/proc/amas_vent_need(obj/structure/ore_vent/vent, list/shortfall)
	var/total_weight = 0
	var/need = 0
	for(var/datum/material/mineral as anything in vent.mineral_breakdown)
		var/weight = vent.mineral_breakdown[mineral]
		total_weight += weight
		var/material_type = istype(mineral) ? mineral.type : mineral
		need += weight * (shortfall[material_type] || 0)
	return total_weight ? need / total_weight : 0

/// The materials a vent holds, by name, for logs
/proc/amas_vent_minerals(obj/structure/ore_vent/vent)
	var/list/names = list()
	for(var/datum/material/mineral as anything in vent.mineral_breakdown)
		names += istype(mineral) ? mineral.name : "[mineral]"
	return english_list(names)

/**
 * What a vent sends at the team: list(creatures per wave, waves, average health, average damage per second).
 * Worked out from the vent's size and its list of defenders, the way a miner reads it off the scan and knows the fauna.
 */
/proc/amas_vent_threat(obj/structure/ore_vent/vent)
	var/per_wave = max(1, round(vent.boulder_size / 5))
	var/total_health = 0
	var/total_dps = 0
	var/kinds = 0
	for(var/mob_type in vent.defending_mobs)
		var/health = 150
		var/damage = AMAS_VENT_DEFAULT_DAMAGE
		var/cooldown = 2 SECONDS
		if(ispath(mob_type, /mob/living/basic))
			var/mob/living/basic/kind = mob_type
			health = initial(kind.maxHealth)
			damage = initial(kind.melee_damage_upper)
			cooldown = initial(kind.melee_attack_cooldown)
		else if(ispath(mob_type, /mob/living/simple_animal))
			var/mob/living/simple_animal/kind = mob_type
			health = initial(kind.maxHealth)
			damage = initial(kind.melee_damage_upper)
		// Some fauna shoot or blast rather than bite. They still hurt, however soft their claws are.
		damage = max(damage, AMAS_VENT_DEFAULT_DAMAGE)
		total_health += health
		total_dps += damage / max(cooldown / (1 SECONDS), 0.5)
		kinds++
	if(!kinds)
		return list(per_wave, vent.wave_timer, 150, AMAS_VENT_DEFAULT_DAMAGE / 2)
	return list(per_wave, vent.wave_timer, total_health / kinds, total_dps / kinds)

/// Damage per second a kinetic accelerator lands, with its modkits, allowing for misses
/proc/amas_kinetic_dps(obj/item/gun/energy/recharge/kinetic_accelerator/gun)
	var/damage = 40
	var/recharge = 1.6 SECONDS
	if(gun)
		recharge = gun.recharge_time
		for(var/obj/item/borg/upgrade/modkit/damage/kit in gun.modkits)
			damage += kit.modifier
	return damage / max(recharge / (1 SECONDS), 0.2) * AMAS_VENT_HIT_RATE

/// What one miner brings to a vent: list(damage per second, health it can spend before it would leave)
/datum/amas_brain/mining/proc/vent_strength()
	var/spare = max(0, body.health - body.maxHealth * AMAS_VENT_RETURN_HEALTH)
	return list(amas_kinetic_dps(get_kinetic_gun()), spare)

/**
 * The odds, from 0 to 1, that a team taps a vent, with fresh_extra more miners like a new one from the core.
 * See the top of this file for how they are worked out.
 */
/proc/amas_vent_odds(obj/structure/ore_vent/vent, list/datum/amas_brain/mining/team, fresh_extra = 0)
	var/team_dps = 0
	var/pool = 0
	for(var/datum/amas_brain/mining/miner as anything in team)
		var/list/strength = miner.vent_strength()
		team_dps += strength[1]
		pool += strength[2]
	team_dps += fresh_extra * amas_kinetic_dps(null)
	pool += fresh_extra * AMAS_VENT_FRESH_HEALTH * (1 - AMAS_VENT_RETURN_HEALTH)
	if(team_dps <= 0)
		return 0
	var/drone_health = 300 + (vent.boulder_size / BOULDER_SIZE_SMALL) * 100
	pool += drone_health * AMAS_VENT_DRONE_SHARE
	var/list/threat = amas_vent_threat(vent)
	var/per_wave = threat[1]
	var/waves = threat[2]
	var/average_health = threat[3]
	var/average_dps = threat[4]
	// Every creature of a wave hits someone while the team kills the wave. Half of that, since they die one by one
	// and take a moment to close in.
	var/wave_time = per_wave * average_health / team_dps
	var/damage = waves * per_wave * average_dps * wave_time * 0.5
	if(pool <= 0)
		return 0
	return 1 / (1 + (damage / pool) ** 3)

/// Whether a player is mining, so the units leave the vents to them, as a crewmate would wait to see what they do
/proc/amas_players_tap_vents()
	if(SSamas.job_has_players(list(/datum/job/shaft_miner)))
		return TRUE
	for(var/obj/structure/ore_vent/vent as anything in SSore_generation.possible_vents)
		if(QDELETED(vent) || vent.tapped || isnull(vent.node))
			continue
		var/datum/amas_vent_operation/operation = SSamas.vent_operation_on(vent.z)
		if(operation?.vent != vent)
			return TRUE
	return FALSE

/// Whether a miner can stand next to a vent from the floor the miners reach from the outpost
/proc/amas_vent_reachable(obj/structure/ore_vent/vent, datum/amas_mining_frontier/frontier)
	if(isnull(frontier) || vent.z != frontier.z_level)
		return FALSE
	for(var/direction in GLOB.alldirs)
		var/turf/next = get_step(vent, direction)
		if(next && !isnull(frontier.reach[next]))
			return TRUE
	return FALSE

/// The frontier on the level a miner is on, or null when the level has no outpost dock
/datum/amas_brain/mining/proc/vent_frontier()
	var/obj/docking_port/stationary/outpost = amas_outpost_dock()
	if(isnull(outpost) || outpost.z != body.z)
		return null
	return SSamas.mining_frontier(body.z, get_turf(outpost))

/// The mining scanner a miner carries, which scans and starts a vent
/proc/amas_vent_scanner(mob/living/body)
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return locate(/obj/item/t_scanner/adv_mining_scanner) in unit.model?.modules
	return locate(/obj/item/t_scanner/adv_mining_scanner) in body.get_all_contents()

/// Whether a miner on lavaland is in shape to join a vent tap: on its lavaland shift, healthy and charged
/datum/amas_brain/mining/proc/fit_for_vent()
	if(QDELETED(body) || body.stat != STABLE || !is_mining_level(body.z))
		return FALSE
	var/datum/amas_task/mining_trip/trip = current_task
	if(!istype(trip) || !trip.on_shift())
		return FALSE
	if(body.health < body.maxHealth * AMAS_VENT_JOIN_HEALTH)
		return FALSE
	var/charge = get_charge_percent()
	return isnull(charge) || charge >= AMAS_VENT_JOIN_CHARGE

/// The miners on a level that could tap a vent right now
/proc/amas_vent_team_on(z_level)
	. = list()
	for(var/datum/amas_brain/mining/miner in SSamas.all_brains())
		if(miner.body?.z == z_level && miner.fit_for_vent())
			. += miner

/// Every mining unit AMAS has, anywhere, alive
/proc/amas_miner_count()
	. = 0
	for(var/datum/amas_brain/mining/miner in SSamas.all_brains())
		if(!QDELETED(miner.body) && miner.body.stat != DEAD && !miner.leaving)
			.++

/**
 * Looks at the vents near the outpost and decides whether to tap one. Run by whichever miner gets to it, once a minute
 * on each level. It starts a tap when the odds are very high, asks the core for more miners when more would make them
 * so, and otherwise waits, writing down why.
 */
/datum/controller/subsystem/amas/proc/plan_vent_operation(datum/amas_brain/mining/planner)
	var/z_key = "[planner.body.z]"
	if(world.time < next_vent_plan[z_key])
		return
	next_vent_plan[z_key] = world.time + AMAS_VENT_PLAN_INTERVAL
	if(vent_operation_on(planner.body.z))
		return
	if(amas_players_tap_vents())
		note_vents("Leaving the vents to the miners aboard")
		return
	var/list/shortfall = amas_silo_shortfall()
	if(!length(shortfall))
		note_vents("The silo has what it needs")
		return
	var/datum/amas_mining_frontier/frontier = planner.vent_frontier()
	var/list/team = amas_vent_team_on(planner.body.z)
	var/obj/structure/ore_vent/best
	var/best_need = 0
	for(var/obj/structure/ore_vent/vent as anything in SSore_generation.possible_vents)
		if(QDELETED(vent) || vent.tapped || !vent.discovered || vent.node || vent.z != planner.body.z)
			continue
		if(world.time < vent_retry_at[REF(vent)])
			continue
		if(!amas_vent_reachable(vent, frontier))
			continue
		var/need = amas_vent_need(vent, shortfall)
		if(need < AMAS_VENT_MIN_NEED)
			continue
		if(need > best_need)
			best_need = need
			best = vent
	if(isnull(best))
		note_vents("No scanned vent in reach has what the silo lacks")
		return
	var/odds = amas_vent_odds(best, team)
	if(odds >= AMAS_VENT_ODDS_NEEDED && length(team))
		var/datum/amas_vent_operation/operation = new(best, team, odds)
		vent_operations[z_key] = operation
		note_vents("Tapping [best] at [AREACOORD(best)] for [amas_vent_minerals(best)], [length(team)] miners, odds [round(odds * 100)]%")
		return
	// More miners like a fresh one from the core: how many would it take?
	for(var/extra in 1 to AMAS_VENT_TEAM_MAX - length(team))
		if(amas_vent_odds(best, team, extra) < AMAS_VENT_ODDS_NEEDED)
			continue
		// Some of them may already be on their way down, or upstairs between trips
		var/wanted = length(team) + extra
		if(amas_miner_count() < wanted)
			var/datum/amas_watchdog/materials/materials = watchdogs[/datum/amas_watchdog/materials]
			materials?.petition_for_vent(wanted, best)
			note_vents("[best] at [AREACOORD(best)] needs [wanted] miners for good odds; asked the core for more")
		else
			note_vents("[best] at [AREACOORD(best)] needs [wanted] miners for good odds; waiting for them to come down")
		return
	note_vents("[best] at [AREACOORD(best)] is too dangerous for now (odds [round(odds * 100)]% with [length(team)] miners); waiting for upgrades")

/// The nearest vent in reach that nobody has scanned yet, for a miner to go and scan, or null
/datum/amas_brain/mining/proc/vent_to_scan()
	if(isnull(amas_vent_scanner(body)) || amas_players_tap_vents())
		return null
	var/datum/amas_mining_frontier/frontier = vent_frontier()
	if(isnull(frontier))
		return null
	var/obj/structure/ore_vent/closest
	var/closest_distance = INFINITY
	for(var/obj/structure/ore_vent/vent as anything in SSore_generation.possible_vents)
		if(QDELETED(vent) || vent.discovered || vent.tapped || vent.z != body.z || skip_until[REF(vent)] > world.time)
			continue
		var/datum/weakref/scout_ref = SSamas.vent_scouts[REF(vent)]
		var/datum/amas_brain/mining/scout = scout_ref?.resolve()
		if(scout && scout != src && scout.fit_for_vent())
			continue
		if(!amas_vent_reachable(vent, frontier))
			continue
		var/distance = get_dist(body, vent)
		if(distance < closest_distance)
			closest_distance = distance
			closest = vent
	if(closest)
		SSamas.vent_scouts[REF(closest)] = WEAKREF(src)
	return closest

/**
 * One vent tap: the team, who starts the drill, and where each of them stands.
 *
 * Gathering: the team walks to the vent. Once they are all there, or the wait runs out and enough came, the leader
 * scans the vent to start it. Defending: they hold their spots round the node drone and fight the waves until the vent
 * is tapped or the drone is lost.
 */
/datum/amas_vent_operation
	var/obj/structure/ore_vent/vent
	/// The miners on the job
	var/list/datum/amas_brain/mining/team = list()
	/// The miner who starts the drill
	var/datum/amas_brain/mining/leader
	/// Where each miner stands, as brain to turf
	var/list/stand_spots = list()
	var/stage = AMAS_VENT_GATHER
	var/started_at
	var/drill_started_at
	/// The odds worked out when the tap was planned
	var/odds

/datum/amas_vent_operation/New(obj/structure/ore_vent/new_vent, list/new_team, new_odds)
	vent = new_vent
	team = new_team.Copy()
	odds = new_odds
	started_at = world.time
	pick_leader()
	for(var/datum/amas_brain/mining/miner as anything in team)
		miner.log_activity("Joining a team to tap [vent] for [amas_vent_minerals(vent)] (odds [round(odds * 100)]%).")

/datum/amas_vent_operation/Destroy()
	vent = null
	team = null
	leader = null
	stand_spots = null
	return ..()

/// The miner with a scanner who starts the drill
/datum/amas_vent_operation/proc/pick_leader()
	leader = null
	for(var/datum/amas_brain/mining/miner as anything in team)
		if(amas_vent_scanner(miner.body))
			leader = miner
			return

/// Ends the tap, writing down how it went
/datum/amas_vent_operation/proc/finish(result, success = FALSE)
	if(!success && vent)
		SSamas.vent_retry_at[REF(vent)] = world.time + AMAS_VENT_RETRY_TIME
	for(var/datum/amas_brain/mining/miner as anything in team)
		miner.log_activity("Vent tap over: [result].")
		if(success)
			miner.note_progress("Tapped [vent]")
	SSamas.note_vents(success ? "Tapped [vent] at [AREACOORD(vent)]" : "Gave up on [vent] at [AREACOORD(vent)]: [result]")
	if(vent)
		SSamas.vent_operations -= "[vent.z]"
	qdel(src)

/// Checks how the tap stands, dropping miners who left. Returns FALSE once it is over.
/datum/amas_vent_operation/proc/update()
	if(QDELETED(vent))
		finish("the vent is gone")
		return FALSE
	if(vent.tapped)
		finish("the vent is tapped", success = TRUE)
		return FALSE
	for(var/datum/amas_brain/mining/miner as anything in team.Copy())
		var/datum/amas_task/mining_trip/trip = miner.current_task
		if(QDELETED(miner) || QDELETED(miner.body) || miner.body.stat == DEAD || miner.body.z != vent.z || !istype(trip) || !trip.on_shift())
			team -= miner
			stand_spots -= miner
	if(stage == AMAS_VENT_DEFEND)
		// The drill stops when the node drone dies or is knocked off
		if(isnull(vent.node) && world.time - drill_started_at > AMAS_VENT_DRILL_WINDUP)
			finish("the node drone was lost")
			return FALSE
		if(!length(team))
			finish("nobody was left to defend the node drone")
			return FALSE
		return TRUE
	if(!length(team))
		finish("nobody was left to tap it")
		return FALSE
	if(isnull(leader) || !(leader in team))
		pick_leader()
		if(isnull(leader))
			finish("nobody had a scanner")
			return FALSE
	if(world.time - started_at > AMAS_VENT_GATHER_TIME)
		// Whoever came may still be enough
		var/list/present = list()
		for(var/datum/amas_brain/mining/miner as anything in team)
			if(get_dist(miner.body, vent) <= AMAS_VENT_STAND_RANGE + 1)
				present += miner
		if(amas_vent_odds(vent, present) < AMAS_VENT_ODDS_NEEDED)
			finish("the team did not come together")
			return FALSE
		team = present
		if(!(leader in team))
			pick_leader()
	return TRUE

/// Only healthy miners close enough to defend the drone count at drill start.
/datum/amas_vent_operation/proc/present_odds()
	var/list/ready = list()
	for(var/datum/amas_brain/mining/miner as anything in team)
		if(!QDELETED(miner) && miner.fit_for_vent() && miner.body.z == vent.z && get_dist(miner.body, vent) <= AMAS_VENT_STAND_RANGE + 1)
			ready += miner
	return amas_vent_odds(vent, ready)

/// Whether the whole team is at the vent, so the leader can start the drill
/datum/amas_vent_operation/proc/gathered()
	if(world.time - started_at > AMAS_VENT_GATHER_TIME)
		return TRUE
	for(var/datum/amas_brain/mining/miner as anything in team)
		if(get_dist(miner.body, vent) > AMAS_VENT_STAND_RANGE + 1)
			return FALSE
	return TRUE

/// The spot round the vent where a miner stands: open, safe and nobody else's, a step or two from the drone
/datum/amas_vent_operation/proc/stand_spot(datum/amas_brain/mining/miner)
	var/turf/spot = stand_spots[miner]
	if(spot && !spot.is_blocked_turf(exclude_mobs = TRUE) && amas_turf_is_safe(spot, miner.body))
		return spot
	var/list/taken = list()
	for(var/datum/amas_brain/mining/other as anything in stand_spots)
		if(other != miner)
			taken += stand_spots[other]
	var/turf/best
	var/best_distance = INFINITY
	for(var/turf/open/floor in RANGE_TURFS(AMAS_VENT_STAND_RANGE, vent))
		if(floor == get_turf(vent) || (floor in taken) || get_dist(floor, vent) < 2)
			continue
		if(floor.is_blocked_turf(exclude_mobs = TRUE) || !amas_turf_is_safe(floor, miner.body))
			continue
		var/distance = get_dist(miner.body, floor)
		if(distance < best_distance && miner.is_reachable(floor))
			best_distance = distance
			best = floor
	stand_spots[miner] = best
	return best

/**
 * Points a miner's trip at its part of the tap. Returns TRUE when the trip has something to do for the tap this tick.
 */
/datum/amas_vent_operation/proc/direct(datum/amas_task/mining_trip/trip, datum/amas_brain/mining/miner)
	if(!update() || !(miner in team))
		return FALSE
	trip.work_time = 0
	trip.dig_spot = null
	miner.digging_at = null
	if(stage == AMAS_VENT_GATHER && miner == leader && gathered())
		trip.target = vent
		trip.vent_role = AMAS_VENT_ROLE_START
		miner.set_doing("Starting the drill on [vent] ([miner.get_reason()])")
		return TRUE
	var/turf/spot = stand_spot(miner)
	if(isnull(spot))
		// Nowhere to stand yet, before the drill clears the rock: wait next to the vent itself
		trip.target = vent
		trip.vent_role = AMAS_VENT_ROLE_STAND
	else
		trip.target = spot
		trip.vent_role = AMAS_VENT_ROLE_STAND
	if(stage == AMAS_VENT_GATHER)
		miner.set_doing("Gathering at [vent] to tap it ([miner.get_reason()])")
	else
		miner.set_doing("Defending the node drone at [vent] ([miner.get_reason()])")
	return TRUE

/// The leader scans the vent to start the drill, the way a miner does
/datum/amas_vent_operation/proc/start_drill(mob/living/worker)
	if(stage != AMAS_VENT_GATHER || vent.tapped || vent.node)
		return
	// The team may have split up or lost a miner on the walk over, even before the gather timeout.
	if(amas_players_tap_vents())
		finish("leaving the vent to player miners")
		return
	if(!update() || leader?.body != worker || !gathered())
		return
	var/obj/item/scanner = amas_vent_scanner(worker)
	if(isnull(scanner) || !leader.fit_for_vent())
		finish("the lead miner is no longer ready")
		return
	odds = present_odds()
	if(odds < AMAS_VENT_ODDS_NEEDED)
		finish("the miners present no longer have good enough odds")
		return
	stage = AMAS_VENT_DEFEND
	drill_started_at = world.time
	worker.visible_message(span_notice("[worker] scans [vent] with [scanner] and starts the drill."), span_notice("You start the drill on [vent]."))
	log_game("AMAS: [worker.real_name] started tapping [vent] at [AREACOORD(vent)] with [length(team)] miners, odds [round(odds * 100)]%.")
	for(var/datum/amas_brain/mining/miner as anything in team)
		miner.log_activity("The drill on [vent] started. Holding off the waves round the node drone.")
	INVOKE_ASYNC(vent, TYPE_PROC_REF(/obj/structure/ore_vent, scan_and_confirm), worker)

/**
 * Scans a vent to show what it holds, as a miner's scan does: the vent is marked found, gets its GPS signal and
 * description, and the finder's account gets its points. The wait for the scan is the task's.
 */
/obj/structure/ore_vent/proc/amas_discover(mob/living/user)
	if(discovered)
		return
	discovered = TRUE
	balloon_alert(user, "vent scanned!")
	generate_description(user)
	AddComponent(/datum/component/gps, name)
	var/obj/item/card/id/user_id_card = user.get_idcard(TRUE)
	if(user_id_card?.registered_account)
		user_id_card.registered_account.mining_points += MINER_POINT_MULTIPLIER

/**
 * A unit starts the drill without the question a player is asked: it decided already, by its odds. Everything else
 * matches the parent, which this repeats because the question sits in the middle of it.
 */
/obj/structure/ore_vent/pre_wave_defense(mob/user, spawn_drone = TRUE, mech_scan = FALSE)
	if(isnull(SSamas.brain_of(user)))
		return ..()
	if(!can_interact(user) && !mech_scan)
		return FALSE
	Shake(duration = 3 SECONDS)
	if(spawn_drone)
		node = new /mob/living/basic/node_drone(loc)
		node.arrive(src)
		RegisterSignals(node, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOVABLE_MOVED), PROC_REF(handle_wave_conclusion))
	add_shared_particles(/particles/smoke/ash)
	for(var/i in 1 to 5)
		for(var/turf/rock in oview(i))
			if(istype(rock, /turf/closed/mineral))
				if(prob((i * 15) - 25))
					continue
				var/turf/closed/mineral/drillable = rock
				drillable.gets_drilled(user)
				if(prob(15))
					new /obj/effect/decal/cleanable/rubble(rock)
				continue
			if(istype(rock, /turf/open/misc/asteroid) && prob(10))
				new /obj/effect/decal/cleanable/rubble(rock)
				continue
			if(istype(rock, /turf/open/lava))
				if(prob((i * 15) - 35))
					continue
				var/obj/item/boulder/produced = produce_boulder(FALSE)
				var/obj/structure/lattice/catwalk/boulder/platform = produced.create_platform(rock, null, (wave_timer/5) * 75 SECONDS)
				if(!platform || !QDELETED(produced))
					qdel(produced)
					continue
				platform.alpha = 0
				platform.pixel_z = -16
				animate(platform, alpha = 255, time = 2 SECONDS, pixel_z = 0, easing = QUAD_EASING|EASE_OUT)
		sleep(0.6 SECONDS)
	return TRUE

/datum/amas_watchdog/materials
	/// Miners asked for to tap a vent, and until when the ask stands
	var/petition_bodies = 0
	var/petition_until = 0

/// The miners on lavaland ask the core for enough miners to tap a vent with good odds
/datum/amas_watchdog/materials/proc/petition_for_vent(wanted, obj/structure/ore_vent/vent)
	if(world.time < petition_until && petition_bodies >= wanted)
		return
	petition_bodies = min(wanted, AMAS_VENT_TEAM_MAX)
	petition_until = world.time + AMAS_VENT_PETITION_TIME
	log_game("AMAS: the miners asked for [petition_bodies] miners in all to tap [vent] at [AREACOORD(vent)].")

/// While the miners' ask stands, the core sends them, one a minute, up to the number asked for
/datum/amas_watchdog/materials/evaluate()
	if(petition_until && world.time >= petition_until)
		petition_until = 0
		petition_bodies = 0
		max_bodies = initial(max_bodies)
		grace_period = initial(grace_period)
	if(petition_until && staffed_count() < petition_bodies)
		max_bodies = max(initial(max_bodies), petition_bodies)
		grace_period = AMAS_VENT_PETITION_GRACE
		health = clamp(measure(), 0, 1)
		status_text += "; miners asked for to tap an ore vent"
		if(isnull(shortfall_started))
			shortfall_started = world.time - grace_period
		SSamas.report_shortfall(src)
		return
	return ..()

/datum/amas_watchdog/materials/get_status_line()
	return "[..()]; vents: [SSamas.vent_note]"

/**
 * The trip's part in the vents: a place on a tap team, a tap to plan, or a vent nobody has scanned to go and scan.
 * Returns TRUE when the trip has vent work this tick.
 */
/datum/amas_task/mining_trip/proc/vent_work()
	var/datum/amas_brain/mining/miner = brain
	if(!istype(miner))
		return FALSE
	var/datum/amas_vent_operation/operation = SSamas.vent_operation_on(miner.body.z)
	if(isnull(operation))
		SSamas.plan_vent_operation(miner)
		operation = SSamas.vent_operation_on(miner.body.z)
	if(operation && (miner in operation.team))
		return operation.direct(src, miner)
	// Hurt or low units dig instead
	if(!miner.fit_for_vent())
		return FALSE
	var/obj/structure/ore_vent/unscanned = miner.vent_to_scan()
	if(isnull(unscanned))
		return FALSE
	target = unscanned
	vent_role = AMAS_VENT_ROLE_SCAN
	work_time = 4 SECONDS
	dig_spot = null
	miner.digging_at = null
	miner.set_doing("Scanning [unscanned] near the lavaland outpost ([miner.get_reason()])")
	return TRUE

/// Does our part of the vent work once we are there
/datum/amas_task/mining_trip/proc/vent_job(mob/living/worker)
	var/obj/structure/ore_vent/vent = target
	switch(vent_role)
		if(AMAS_VENT_ROLE_SCAN)
			if(!istype(vent) || vent.discovered)
				return
			vent.amas_discover(worker)
			brain.log_activity("Scanned [vent]: it holds [amas_vent_minerals(vent)].")
			brain.note_progress("Scanned [vent]")
			log_game("AMAS: [worker.real_name] scanned [vent] at [AREACOORD(vent)], which holds [amas_vent_minerals(vent)].")
		if(AMAS_VENT_ROLE_START)
			var/datum/amas_vent_operation/operation = SSamas.vent_operation_on(worker.z)
			if(operation && istype(vent) && operation.vent == vent && operation.leader == brain)
				operation.start_drill(worker)
	vent_role = null
