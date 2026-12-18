/**
 * The meteor shield, when the station is given it as a goal.
 *
 * CentCom's Station Shield goal unlocks the shield satellite crate at cargo. With the goal set and not yet met,
 * and no satellites on the station or on their way, an engineering automaton walks to a cargo request console
 * and requests a crate on the cargo budget, the way a crew member would. Cargo still has to approve it.
 *
 * Once the crate is aboard, engineers open it and drag each satellite to an airlock that opens onto space,
 * at least AMAS_SHIELD_SAT_SPACING tiles from the others. They cycle the airlock, push the satellite out
 * through the outer door and switch it on from the doorway, then shut the door behind them.
 * Airlocks at shuttle docks are left alone, so no shuttle lands on a satellite.
 */

/// The station shield goal when it is set and not met yet, and its crate can be ordered. Null otherwise.
/proc/amas_shield_goal()
	var/datum/station_goal/station_shield/goal = SSstation.get_station_goal(/datum/station_goal/station_shield)
	if(isnull(goal) || goal.completed || goal.get_coverage() >= goal.coverage_goal)
		return null
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/engineering/shield_sat]
	if(isnull(pack) || ((pack.order_flags & ORDER_SPECIAL) && !(pack.order_flags & ORDER_SPECIAL_ENABLED)))
		return null
	return goal

/// Whether a shield satellite crate is already requested or ordered
/proc/amas_shield_sats_on_order()
	for(var/datum/supply_order/order as anything in SSshuttle.request_list + SSshuttle.shopping_list)
		if(order.pack?.type == /datum/supply_pack/engineering/shield_sat)
			return TRUE
	return FALSE

/// Whether a shield satellite that is not switched on exists anywhere, loose, crated or on its way in
/proc/amas_shield_sats_waiting()
	for(var/obj/machinery/satellite/meteor_shield/sat as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/satellite/meteor_shield))
		if(!sat.active)
			return TRUE
	return FALSE

/// The closed crate a shield satellite sits in, or null
/proc/amas_shield_sat_crate(obj/machinery/satellite/meteor_shield/sat)
	return istype(sat.loc, /obj/structure/closet/crate) ? sat.loc : null

/datum/controller/subsystem/amas
	/// Shield satellite crates engineers requested this shift
	var/shield_sat_requests = 0
	/// Airlocks that open onto space, each a list of the door, the space tile, the chamber tile and the tile behind it
	var/list/space_airlocks
	/// world.time the airlock list is built again
	var/space_airlocks_refresh = 0

/**
 * Where a satellite goes out through an airlock: the airlock, the space tile outside it, and the two floor tiles
 * of its chamber, nearest the door first. Null if this airlock is no good for it.
 *
 * The chamber has to be two tiles long with another door past it, so opening the outer door vents nothing
 * but the chamber, and so the engineer can stand behind the satellite and push it out.
 */
/proc/amas_shield_launch_spot(obj/machinery/door/airlock/door)
	var/turf/door_turf = get_turf(door)
	if(isnull(door_turf) || !istype(get_area(door_turf), /area/station) && !istype(get_area(door_turf), /area/misc/testroom))
		return null
	for(var/out_dir in GLOB.cardinals)
		var/turf/space = get_step(door_turf, out_dir)
		if(!isspaceturf(space) || space.is_blocked_turf())
			continue
		var/back_dir = REVERSE_DIR(out_dir)
		var/turf/chamber = get_step(door_turf, back_dir)
		var/turf/behind = get_step(chamber, back_dir)
		if(!amas_launch_floor(chamber) || !amas_launch_floor(behind))
			continue
		var/turf/past = get_step(behind, back_dir)
		if(!(locate(/obj/machinery/door) in past) && !(locate(/obj/machinery/door) in get_step(past, back_dir)))
			continue
		return list(door, space, chamber, behind)
	return null

/// A plain floor tile in an airlock chamber: open, no door, nothing solid fixed on it
/proc/amas_launch_floor(turf/spot)
	if(!isopenturf(spot) || isspaceturf(spot) || isgroundlessturf(spot) || (locate(/obj/machinery/door) in spot))
		return FALSE
	for(var/atom/movable/thing in spot)
		if(thing.density && thing.anchored)
			return FALSE
	return TRUE

/// Whether a spot in space is where a docked shuttle would sit
/proc/amas_in_shuttle_dock(turf/spot)
	for(var/obj/docking_port/stationary/port as anything in SSshuttle.stationary_docking_ports)
		if(port.z != spot.z)
			continue
		var/list/coords = port.return_coords()
		if(spot.x >= min(coords[1], coords[3]) - 1 && spot.x <= max(coords[1], coords[3]) + 1 && spot.y >= min(coords[2], coords[4]) - 1 && spot.y <= max(coords[2], coords[4]) + 1)
			return TRUE
	return FALSE

/// Every station airlock a satellite could go out through, built again every so often as the station changes
/datum/controller/subsystem/amas/proc/get_space_airlocks()
	if(!isnull(space_airlocks) && world.time < space_airlocks_refresh)
		return space_airlocks
	space_airlocks = list()
	space_airlocks_refresh = world.time + AMAS_SHIELD_SAT_AIRLOCK_REFRESH
	for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/airlock))
		if(!is_station_level(door.z))
			continue
		var/list/spot = amas_shield_launch_spot(door)
		if(spot && !amas_in_shuttle_dock(spot[2]))
			space_airlocks += list(spot)
	return space_airlocks

/// Whether a space tile is far enough from every other shield satellite, out already or on its way out
/proc/amas_shield_spot_spaced(turf/space, obj/machinery/satellite/meteor_shield/moving, datum/amas_brain/asking)
	for(var/obj/machinery/satellite/meteor_shield/sat as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/satellite/meteor_shield))
		if(sat == moving || !sat.active || sat.z != space.z)
			continue
		if(get_dist(sat, space) < AMAS_SHIELD_SAT_SPACING)
			return FALSE
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other == asking)
			continue
		var/datum/amas_task/deploy_shield_sat/task = other.current_task
		if(istype(task) && task.launch && task.launch[2] != space && get_dist(task.launch[2], space) < AMAS_SHIELD_SAT_SPACING)
			return FALSE
	return TRUE

/**
 * Requests a crate of shield satellites at a cargo request console, on the cargo budget.
 */
/datum/amas_task/request_shield_sats
	name = "Requesting shield satellites"
	work_time = 4 SECONDS

/datum/amas_task/request_shield_sats/get_candidates()
	if(!ishuman(brain.body) || SSamas.shield_sat_requests >= AMAS_SHIELD_SAT_REQUESTS || !amas_shield_sats_needed())
		return list()
	. = list()
	for(var/obj/machinery/computer/cargo/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/cargo))
		if(console.requestonly && !console.is_express)
			. += console

/datum/amas_task/request_shield_sats/needs_job(obj/machinery/computer/cargo/console)
	return console.is_operational && amas_shield_sats_needed()

/// Whether the goal wants satellites and none are aboard, ordered or still to go up
/proc/amas_shield_sats_needed()
	return !isnull(amas_shield_goal()) && !amas_shield_sats_on_order() && !amas_shield_sats_waiting()

/datum/amas_task/request_shield_sats/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] taps through [target]'s supply requests."))

/datum/amas_task/request_shield_sats/do_job(mob/living/carbon/human/worker)
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/engineering/shield_sat]
	var/datum/station_goal/station_shield/goal = amas_shield_goal()
	if(isnull(pack) || isnull(goal))
		return
	var/obj/item/card/id/id_card = worker.get_idcard(TRUE)
	var/datum/supply_order/order = new(
		pack = pack,
		orderer = id_card?.registered_name || worker.real_name,
		orderer_rank = worker.get_assignment(hand_first = TRUE),
		orderer_ckey = null,
		reason = "Station Shield goal: the satellites go up outside the station.",
		paying_account = null,
		charge_on_purchase = TRUE,
	)
	SSshuttle.request_list += order
	SSamas.shield_sat_requests++
	aas_config_announce(/datum/aas_config_entry/cargo_orders_announcement, list("AMOUNT" = 1), target, list(RADIO_CHANNEL_SUPPLY), "Single Order")
	brain.log_activity("Requested [pack.name] at [target] for the Station Shield goal.")
	log_game("AMAS: [worker.real_name] requested [pack.name] at [AREACOORD(target)] for the Station Shield goal.")

/datum/amas_task/request_shield_sats/callout_line()
	return "Requesting shield satellites from cargo for the Station Shield."

/datum/amas_task/request_shield_sats/describe()
	return "requesting shield satellites at [get_area_name(target, TRUE)]"

#define SHIELD_SAT_FETCH 1
#define SHIELD_SAT_HAUL 2

/**
 * Puts a shield satellite up outside the station: opens its crate, drags it to an airlock that opens onto space,
 * pushes it out and switches it on.
 */
/datum/amas_task/deploy_shield_sat
	name = "Putting up a shield satellite"
	continuous = TRUE
	/// The satellite we are moving
	var/obj/machinery/satellite/meteor_shield/sat
	/// Where it goes out: the airlock, the space tile, the chamber tile and the tile behind it
	var/list/launch
	var/stage = SHIELD_SAT_FETCH
	/// Steps at the airlock that went wrong
	var/tries = 0
	/// Set while the push out through the airlock is under way
	var/launching = FALSE
	/// Which step of the last push out went wrong, for the logs
	var/fail_reason

/datum/amas_task/deploy_shield_sat/Destroy()
	sat = null
	launch = null
	return ..()

/datum/amas_task/deploy_shield_sat/get_candidates()
	if(isnull(amas_shield_goal()))
		return list()
	. = list()
	for(var/obj/machinery/satellite/meteor_shield/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/satellite/meteor_shield))
		if(candidate.active)
			continue
		var/obj/structure/closet/crate/crate = amas_shield_sat_crate(candidate)
		if(crate)
			. |= crate
		else
			. += candidate

/datum/amas_task/deploy_shield_sat/needs_job(atom/movable/candidate)
	if(!isturf(candidate.loc) || istype(get_area(candidate), /area/shuttle))
		return FALSE
	if(istype(candidate, /obj/structure/closet/crate))
		var/obj/structure/closet/crate/crate = candidate
		return !crate.opened && !crate.anchored && !crate.locked && (locate(/obj/machinery/satellite/meteor_shield) in crate)
	var/obj/machinery/satellite/meteor_shield/candidate_sat = candidate
	if(!istype(candidate_sat) || candidate_sat.active || isspaceturf(candidate_sat.loc))
		return FALSE
	if(candidate_sat.pulledby && candidate_sat.pulledby != brain.body)
		return FALSE
	return !isnull(find_launch(candidate_sat))

/datum/amas_task/deploy_shield_sat/pick_target()
	. = ..()
	if(.)
		stage = SHIELD_SAT_FETCH
		sat = istype(target, /obj/machinery/satellite/meteor_shield) ? target : null

/datum/amas_task/deploy_shield_sat/claim_key()
	return sat || target

/// The nearest airlock this satellite can go out through, spaced from the others, or null
/datum/amas_task/deploy_shield_sat/proc/find_launch(obj/machinery/satellite/meteor_shield/moving)
	var/list/best
	var/best_dist = INFINITY
	for(var/list/spot as anything in SSamas.get_space_airlocks())
		var/obj/machinery/door/airlock/door = spot[1]
		var/turf/space = spot[2]
		if(QDELETED(door) || door.z != moving.z || !isspaceturf(space) || space.is_blocked_turf())
			continue
		if(!door.allowed(brain.body))
			continue
		if(!brain.is_reachable(door) || !amas_shield_spot_spaced(space, moving, brain))
			continue
		var/dist = get_dist(moving, door)
		if(dist < best_dist)
			best_dist = dist
			best = spot
	return best

/datum/amas_task/deploy_shield_sat/still_needed()
	if(launching)
		return TRUE
	if(QDELETED(target))
		return FALSE
	if(stage == SHIELD_SAT_HAUL)
		if(QDELETED(sat) || sat.active || sat.pulledby != brain.body || tries > AMAS_SHIELD_SAT_TRIES || !launch)
			return FALSE
		var/turf/space = launch[2]
		return isspaceturf(space) && !space.is_blocked_turf()
	return !isnull(amas_shield_goal()) && needs_job(target)

/datum/amas_task/deploy_shield_sat/do_job(mob/living/worker)
	if(launching)
		return
	if(stage == SHIELD_SAT_FETCH)
		fetch(worker)
	else
		INVOKE_ASYNC(src, PROC_REF(launch_sat), worker)

/// We are next to the crate or the satellite: open the crate, or take hold of the satellite and head for an airlock
/datum/amas_task/deploy_shield_sat/proc/fetch(mob/living/worker)
	if(istype(target, /obj/structure/closet/crate))
		var/obj/structure/closet/crate/crate = target
		if(!crate.open(worker))
			brain.log_activity("Could not open [crate].")
			brain.skip_until[REF(crate)] = world.time + AMAS_CANCEL_SKIP_TIME
			target = null
			return
		sat = locate(/obj/machinery/satellite/meteor_shield) in get_turf(crate)
		target = sat
		return
	sat = target
	launch = find_launch(sat)
	if(isnull(launch))
		target = null
		return
	worker.start_pulling(sat)
	if(worker.pulling != sat)
		brain.log_activity("Could not get a grip on [sat].")
		brain.skip_until[REF(sat)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	stage = SHIELD_SAT_HAUL
	tries = 0
	target = launch[1]
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/**
 * At the airlock with the satellite in tow: get behind it, cycle the airlock, push it out and switch it on.
 * Each step that goes wrong counts toward AMAS_SHIELD_SAT_TRIES, and the next tick tries again from where things stand.
 */
/datum/amas_task/deploy_shield_sat/proc/launch_sat(mob/living/worker)
	var/obj/machinery/door/airlock/door = launch[1]
	var/turf/space = launch[2]
	var/turf/chamber = launch[3]
	var/turf/behind = launch[4]
	launching = TRUE
	brain.working = TRUE
	. = push_out(worker, door, space, chamber, behind)
	brain.working = FALSE
	launching = FALSE
	if(QDELETED(src) || QDELETED(brain))
		return
	if(.)
		target = null // Done: still_needed lets go of the task
		return
	if(++tries > AMAS_SHIELD_SAT_TRIES)
		brain.log_activity("Could not get [sat] out through [door] ([fail_reason]). Leaving it there.")
		amas_note("SAT STUCK [amas_note_who(worker)] could not get a shield satellite out through [amas_note_where(door)]: [fail_reason]")
		brain.skip_until[REF(sat)] = world.time + AMAS_GIVE_UP_BACKOFF
		worker.stop_pulling()

/// The steps of the launch. Returns TRUE once the satellite is out and switched on.
/datum/amas_task/deploy_shield_sat/proc/push_out(mob/living/worker, obj/machinery/door/airlock/door, turf/space, turf/chamber, turf/behind)
	// Stand in the chamber next to the outer door with the satellite behind us
	if(get_turf(worker) != chamber)
		worker.Move(chamber, get_dir(worker, chamber))
		return push_fail("not in the chamber yet")
	if(worker.pulling != sat)
		worker.start_pulling(sat, supress_message = TRUE) // Only returns TRUE for mobs, so check pulling instead
	if(worker.pulling != sat)
		return push_fail("could not take hold of it")
	if(get_turf(sat) != behind)
		if(sat.Adjacent(worker))
			worker.Move_Pulled(behind)
		if(get_turf(sat) != behind)
			return push_fail("it is not behind")
	// The airlock cycles: the inner door shuts before the outer one opens, so only the chamber vents
	var/inward = get_dir(chamber, behind)
	var/turf/past = get_step(behind, inward)
	var/obj/machinery/door/inner = (locate(/obj/machinery/door) in past) || (locate(/obj/machinery/door) in get_step(past, inward))
	if(inner && !inner.density)
		inner.close()
		sleep(1 SECONDS)
		if(QDELETED(inner) || !inner.density)
			return push_fail("inner door would not shut")
	if(door.density)
		if(!door.try_to_activate_door(worker))
			return push_fail("outer door would not open")
		for(var/i in 1 to 16)
			if(QDELETED(door) || !door.density)
				break
			sleep(0.5 SECONDS)
		if(QDELETED(door) || door.density)
			return push_fail("outer door did not open")
	// Squeeze past it, so it is between us and the open door
	worker.visible_message(span_notice("[worker] squeezes past [sat] and gets behind it."))
	worker.stop_pulling()
	worker.forceMove(behind)
	sat.forceMove(chamber)
	worker.start_pulling(sat, supress_message = TRUE)
	if(worker.pulling != sat)
		return push_fail("could not take hold again")
	sleep(0.5 SECONDS)
	// Push it into the doorway, follow it, push it out
	if(!worker.Move_Pulled(get_turf(door)) || get_turf(sat) != get_turf(door))
		return push_fail("could not push it into the doorway")
	sleep(0.3 SECONDS)
	worker.Move(chamber, get_dir(worker, chamber))
	// Shoving it two tiles ahead let go of it, so take hold again from right behind it
	if(get_turf(worker) == chamber && worker.pulling != sat)
		worker.start_pulling(sat, supress_message = TRUE)
	if(get_turf(worker) != chamber || worker.pulling != sat || !worker.Move_Pulled(space) || get_turf(sat) != space)
		return push_fail("could not push it out")
	worker.stop_pulling()
	worker.visible_message(span_notice("[worker] pushes [sat] out through [door]."))
	sleep(0.3 SECONDS)
	// Switch it on from the doorway
	worker.Move(get_turf(door), get_dir(worker, door))
	if(get_turf(worker) == get_turf(door) && !sat.active)
		sat.toggle(worker) // The meteor shield's toggle returns nothing when it works, so check active instead
	if(get_turf(worker) != get_turf(door) || !sat.active)
		return push_fail("could not switch it on")
	brain.log_activity("Put [sat] up outside [get_area_name(chamber, TRUE)].")
	log_game("AMAS: [worker.real_name] put up a meteor shield satellite at [AREACOORD(space)].")
	// Back in, and shut the outer door. The last of the chamber's air can push us back into the doorway, so keep at it.
	for(var/i in 1 to 6)
		if(get_turf(worker) == chamber || QDELETED(worker))
			break
		worker.Move(chamber, get_dir(worker, chamber))
		if(get_turf(worker) != chamber)
			sleep(0.5 SECONDS)
	if(!QDELETED(door) && !door.density)
		door.close()
	return TRUE

/datum/amas_task/deploy_shield_sat/proc/push_fail(reason)
	var/mob/living/body = brain?.body
	var/turf/door_spot = get_turf(launch?[1])
	fail_reason = "[reason], worker [get_dist(body, door_spot)] and satellite [get_dist(sat, door_spot)] tiles from the door[sat?.pulledby == body ? "" : ", not held"]"
	return FALSE

/datum/amas_task/deploy_shield_sat/on_end(mob/living/worker)
	if(!QDELETED(sat) && worker?.pulling == sat)
		worker.stop_pulling()

/datum/amas_task/deploy_shield_sat/callout_line()
	return "Putting up a meteor shield satellite."

/datum/amas_task/deploy_shield_sat/describe()
	if(stage == SHIELD_SAT_HAUL && launch)
		return "taking a shield satellite out through [get_area_name(launch[1], TRUE)]"
	if(istype(target, /obj/structure/closet/crate))
		return "unpacking shield satellites in [get_area_name(target, TRUE)]"
	return "fetching a shield satellite from [get_area_name(target, TRUE)]"

#undef SHIELD_SAT_FETCH
#undef SHIELD_SAT_HAUL
