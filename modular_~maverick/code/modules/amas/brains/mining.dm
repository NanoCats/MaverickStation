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
 * when it is hurt, or when its satchel is full. It shoots lavaland fauna that comes close with its kinetic accelerator.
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

/datum/amas_task/mining_trip/Destroy()
	dig_spot = null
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
		leg = TRIP_OUTBOUND
	else if(is_mining_level(body.z))
		// A body left on lavaland, by a reset or a lost shuttle, picks up from where it is
		leg = TRIP_MINING
		arrived_at = world.time
	else
		leg = TRIP_INBOUND
	update_target()
	return !isnull(target)

/datum/amas_task/mining_trip/still_needed()
	if(leg == TRIP_DONE)
		return FALSE
	if(is_mining_level(brain.body.z))
		defend(brain.body)
	update_target()
	return !isnull(target) && leg != TRIP_DONE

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
		arrived_at = world.time
		brain.log_activity("Arrived at the lavaland outpost.")
	if(leg == TRIP_MINING)
		var/reason = get_return_reason()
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
			return
		brain.log_activity("Back on the station with [brain.get_ore_load()] ore.")
		leg = TRIP_DONE
		target = null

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
	var/obj/machinery/computer/shuttle/console = find_console(onboard = FALSE)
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

/// The closest mining shuttle console on our level, either on the shuttle or off it
/datum/amas_task/mining_trip/proc/find_console(onboard)
	var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
	var/mob/living/body = brain.body
	var/obj/machinery/computer/shuttle/closest
	var/closest_distance = INFINITY
	for(var/obj/machinery/computer/shuttle/mining/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/shuttle/mining))
		if(console.shuttleId != AMAS_MINING_SHUTTLE || console.z != body.z || !console.is_operational || !brain.is_reachable(console))
			continue
		if((get_area(console) in shuttle.shuttle_areas) != onboard)
			continue
		var/distance = get_dist(body, console)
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
	if(body.health < body.maxHealth * 0.5)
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
	for(var/turf/closed/mineral/rock in RANGE_TURFS(AMAS_MINER_RANGE, get_turf(outpost)))
		if(istype(rock, /turf/closed/mineral/gibtonite) || istype(rock, /turf/closed/mineral/strong) || !brain.is_reachable(rock))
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
					worker.say(pick("Off to the rock pile!", "Mining shuttle departing for the outpost.", "Heading down to dig. Back soon!"))
				brain.log_activity("Sent the mining shuttle toward [send_to == AMAS_MINING_HOME_DOCK ? "the station" : "the lavaland outpost"].")
				log_game("AMAS: [worker.real_name] sent the mining shuttle toward [send_to] using [console] at [AREACOORD(console)].")
			travel_action = TRAVEL_WAIT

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

/// Shoots lavaland fauna that comes close with the kinetic accelerator
/datum/amas_task/mining_trip/proc/defend(mob/living/worker)
	if(!iscyborg(worker))
		return
	var/mob/living/silicon/robot/unit = worker
	var/obj/item/gun/energy/recharge/kinetic_accelerator/gun = locate() in unit.model?.modules
	if(isnull(gun) || !gun.can_shoot())
		return
	var/mob/living/closest
	var/closest_distance = INFINITY
	for(var/mob/living/basic/mining/fauna in oview(AMAS_MINER_DEFEND_RANGE, worker))
		if(fauna.stat == DEAD)
			continue
		var/distance = get_dist(worker, fauna)
		if(distance < closest_distance)
			closest_distance = distance
			closest = fauna
	if(isnull(closest))
		return
	worker.face_atom(closest)
	if(gun.try_fire_gun(closest, worker))
		log_combat(worker, closest, "shot at", gun, "(AMAS mining unit defending itself)")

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
