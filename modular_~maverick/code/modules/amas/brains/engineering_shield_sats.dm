/// Engineering prepares one free crate before normal meteor waves become eligible.
/// The Station Shield goal and severe warnings can also justify a paid Cargo request.
/// The station shield goal when it is set and not met yet, and its crate can be ordered. Null otherwise.
/proc/amas_shield_goal()
	var/datum/station_goal/station_shield/goal = SSstation.get_station_goal(/datum/station_goal/station_shield)
	if(isnull(goal) || goal.completed || goal.get_coverage() >= goal.coverage_goal)
		return null
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/engineering/shield_sat]
	if(isnull(pack) || ((pack.order_flags & ORDER_SPECIAL) && !(pack.order_flags & ORDER_SPECIAL_ENABLED)))
		return null
	return goal

/datum/controller/subsystem/amas
	/// Set once severe meteors were declared this shift: CentCom backs shield satellites even with no Station Shield goal
	var/meteor_shields_authorized = FALSE

/**
 * Severe meteors declared: CentCom authorizes shield satellites, goal or not, and the engineers put them up as fast as
 * cargo can get them aboard. Leadership's direction, Dec 25.
 */
/datum/round_event/meteor_wave/announce(fake)
	. = ..()
	if(fake || !(wave_name in list("threatening", "catastrophic")) || SSamas.meteor_shields_authorized)
		return
	SSamas.meteor_shields_authorized = TRUE
	priority_announce("Given the severity of the incoming meteors, Central Command has authorized the purchase of meteor shield satellites. Cargo and engineering should get them up as soon as possible.", "Meteor Shield Authorization")
	log_game("AMAS: severe meteors ([wave_name]) declared, shield satellites authorized.")

/proc/amas_active_shields()
	var/active = 0
	for(var/obj/machinery/satellite/meteor_shield/sat as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/satellite/meteor_shield))
		if(sat.active && is_station_level(sat.z))
			active++
	return active

/// Keep deploying the other satellites from the first crate after the first goes online.
/proc/amas_shields_wanted(elapsed = world.time - SSticker.round_start_time)
	if(amas_shield_goal())
		return TRUE
	if(SSamas.meteor_shields_authorized)
		return amas_active_shields() < AMAS_SHIELD_SAT_EMERGENCY_COUNT
	return elapsed >= 20 MINUTES && amas_active_shields() < 3

/// Whether a shield satellite crate is already requested or ordered
/proc/amas_shield_sats_on_order()
	for(var/datum/supply_order/order as anything in SSshuttle.request_list + SSshuttle.shopping_list)
		if(order.pack?.type == /datum/supply_pack/engineering/shield_sat)
			return TRUE
	return FALSE

/// Whether a shield satellite that is not switched on exists anywhere, loose, crated or on its way in
/proc/amas_shield_sats_waiting()
	for(var/obj/machinery/satellite/meteor_shield/sat as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/satellite/meteor_shield))
		if(sat.active)
			continue
		var/turf/spot = get_turf(sat)
		if(!spot)
			continue
		// A shipment in transit counts, but an abandoned satellite in space or on another level cannot be deployed.
		if(SSshuttle.supply && (get_area(spot) in SSshuttle.supply.shuttle_areas))
			return TRUE
		if(!is_station_level(spot.z) || isspaceturf(spot) || istype(get_area(spot), /area/shuttle))
			continue
		var/obj/structure/closet/crate/crate = amas_shield_sat_crate(sat)
		if(sat.loc == spot || (crate && crate.loc == spot && !crate.locked && !crate.anchored && !crate.opened))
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
		if(istype(task) && task.launch && task.launch[2] != space && get_dist(amas_shield_final_spot(task.launch), space) < AMAS_SHIELD_SAT_SPACING)
			return FALSE
	return TRUE

/// The core submits an ordinary request. Cargo retains approval and payment authority.
/datum/controller/subsystem/amas/proc/request_supplies(datum/supply_pack/pack, reason)
	if(!core_online() || !ai_core.is_operational || !pack)
		return FALSE
	var/datum/supply_order/order = new(
		pack = pack,
		orderer = ai_core.name,
		orderer_rank = "AMAS Core",
		orderer_ckey = null,
		reason = reason,
		paying_account = null,
		charge_on_purchase = TRUE,
	)
	SSshuttle.request_list += order
	aas_config_announce(/datum/aas_config_entry/cargo_orders_announcement, list("AMOUNT" = 1), ai_core, list(RADIO_CHANNEL_SUPPLY), "Single Order")
	log_game("AMAS: [ai_core] requested [pack.name] for [reason].")
	return TRUE

/proc/amas_shield_sats_needed(elapsed = world.time - SSticker.round_start_time)
	if(!amas_shields_wanted(elapsed) || amas_shield_sats_on_order() || amas_shield_sats_waiting())
		return FALSE
	return SSamas.meteor_shields_authorized || amas_shield_goal() || (!SSamas.shield_sat_requests && !amas_active_shields())

/datum/controller/subsystem/amas
	var/next_shield_console_check = 0

/datum/controller/subsystem/amas/proc/check_shield_request(elapsed = world.time - SSticker.round_start_time, list/consoles)
	if(shield_sat_requests >= AMAS_SHIELD_SAT_REQUESTS || !core_online() || !ai_core.is_operational)
		return FALSE
	var/urgent = meteor_shields_authorized || amas_shield_goal()
	if(!urgent && (elapsed < 20 MINUTES || world.time < next_shield_console_check || shield_sat_requests))
		return FALSE
	if(!amas_shield_sats_needed(elapsed))
		return FALSE
	if(!urgent)
		next_shield_console_check = world.time + 30 SECONDS
	if(isnull(consoles))
		consoles = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer)
	for(var/obj/machinery/modular_computer/console as anything in consoles)
		if(!is_station_level(console.z) || !istype(get_area(console), /area/station))
			continue
		var/datum/computer_file/program/department_order/program = amas_order_program(console)
		if(program?.amas_order_shields())
			shield_sat_requests++
			return TRUE
	if(!urgent)
		return FALSE
	var/reason = meteor_shields_authorized ? "severe meteors authorized by Central Command" : "the Station Shield goal"
	if(!request_supplies(SSshuttle.supply_packs[/datum/supply_pack/engineering/shield_sat], reason))
		return FALSE
	shield_sat_requests++
	return TRUE

/// Do not strand a unit outside midway through a solar walk. Interrupt routine work indoors only.
/datum/amas_brain/engineering/check_urgent()
	. = ..()
	var/bomb_warning = SSamas.bomb_room && world.time < SSamas.bomb_warning_until
	if((!SSamas.meteor_shields_authorized && !bomb_warning) || !current_task || current_task.ordered || current_task.head_order || body.pulling || !istype(get_area(body), /area/station) || isspaceturf(get_turf(body)))
		return
	if(!istype(current_task, /datum/amas_task/wire_solars) && !istype(current_task, /datum/amas_task/patrol) && !istype(current_task, /datum/amas_task/fix_floor) && !istype(current_task, /datum/amas_task/replace_light))
		return
	if(world.time < next_better_task_check)
		return
	next_better_task_check = world.time + AMAS_BETTER_TASK_CHECK_TIME
	if(bomb_warning)
		var/datum/amas_task/bomb_squad_response/response = new(src)
		if(response.pick_target())
			give_task(response)
			return
		qdel(response)
	if(!SSamas.meteor_shields_authorized || !amas_shields_wanted() || !amas_shield_sats_waiting())
		return
	var/datum/amas_task/deploy_shield_sat/deploy = new(src)
	if(!deploy.pick_target() || !is_reachable(deploy.target))
		qdel(deploy)
		return
	end_task()
	current_task = deploy
	took_task(deploy)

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
	if(!amas_shields_wanted())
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

/**
 * The airlock this satellite goes out through, or null. Each airlock is spaced from the others.
 *
 * The places that keep the station working come first: the supermatter's space-facing side, the armory
 * and the cargo shuttle dock. Each gets the usable airlock nearest it, until a satellite covers it. After those, the airlock
 * farthest from the satellites already up, so the shield spreads over the most hull. Nearest to us breaks ties.
 */
/datum/amas_task/deploy_shield_sat/proc/find_launch(obj/machinery/satellite/meteor_shield/moving)
	var/list/usable = list()
	for(var/list/spot as anything in SSamas.get_space_airlocks())
		var/obj/machinery/door/airlock/door = spot[1]
		var/turf/space = spot[2]
		if(QDELETED(door) || door.z != moving.z || !isspaceturf(space) || space.is_blocked_turf())
			continue
		if(!door.allowed(brain.body))
			continue
		if(!amas_shield_spot_spaced(space, moving, brain))
			continue
		usable += list(spot)
	if(!length(usable))
		return null
	// A strategic place first, nearest airlock to it
	for(var/turf/place as anything in amas_shield_strategic_places(moving.z))
		if(amas_shield_place_covered(place, brain))
			continue
		var/list/closest
		var/closest_dist = INFINITY
		for(var/list/spot as anything in usable)
			var/dist = get_dist(spot[2], place)
			if(dist < closest_dist && dist <= AMAS_SHIELD_SAT_STRATEGIC_REACH && brain.is_reachable(spot[1]))
				closest_dist = dist
				closest = spot
		if(closest)
			// Too far out to guard it from the doorway: tow it along the hull to a spot that does
			var/turf/tow_to = closest_dist > AMAS_SHIELD_SAT_TOW_MIN ? amas_shield_tow_spot(closest[2], place, moving, brain) : null
			// Close enough: still clear of the doorway, where it covers the most hull while guarding the place
			tow_to ||= amas_shield_cover_spot(closest[2], moving, brain, place)
			return closest + list(tow_to)
	// Then spread out: farthest from the satellites already up or on their way
	var/list/best
	var/best_gap = -1
	var/best_dist = INFINITY
	for(var/list/spot as anything in usable)
		var/gap = amas_shield_gap(spot[2], moving, brain)
		var/dist = get_dist(moving, spot[1])
		if(gap < best_gap || (gap == best_gap && dist >= best_dist))
			continue
		if(!brain.is_reachable(spot[1]))
			continue
		best_gap = gap
		best_dist = dist
		best = spot
	return best ? best + list(amas_shield_cover_spot(best[2], moving, brain)) : null

/**
 * The places a meteor hit would cost the station the most, on this z level, most important first: the supermatter,
 * the cargo shuttle's dock and the armory. Worked out from the map, so it holds on any station.
 */
/proc/amas_shield_strategic_places(z_level)
	. = list()
	var/turf/engine
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		if(crystal.z == z_level && istype(get_area(crystal), /area/station))
			engine = get_turf(crystal)
			break
	// Before the engine is set up there is no crystal yet, but its room is already there
	engine ||= amas_area_middle(/area/station/engineering/supermatter, z_level)
	if(engine)
		. += engine
	var/turf/armory = amas_area_middle(/area/station/security/armory, z_level)
	if(armory)
		. += armory
	var/obj/docking_port/stationary/cargo_dock = SSshuttle.getDock("cargo_home")
	if(cargo_dock?.z == z_level)
		. += get_turf(cargo_dock)

/// The middle of an area's turfs on a z level, or null if it has none there
/proc/amas_area_middle(area_type, z_level)
	var/total_x = 0
	var/total_y = 0
	var/count = 0
	for(var/area/place as anything in get_areas(area_type))
		for(var/turf/spot as anything in place.get_turfs_by_zlevel(z_level))
			total_x += spot.x
			total_y += spot.y
			count++
	if(!count)
		return null
	return locate(round(total_x / count), round(total_y / count), z_level)

/// Whether a satellite already covers this place, or one is on its way to an airlock that will
/proc/amas_shield_place_covered(turf/place, datum/amas_brain/asking)
	for(var/obj/machinery/satellite/meteor_shield/sat as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/satellite/meteor_shield))
		if(sat.active && sat.z == place.z && get_dist(sat, place) <= AMAS_SHIELD_SAT_STRATEGIC_REACH)
			return TRUE
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other == asking)
			continue
		var/datum/amas_task/deploy_shield_sat/task = other.current_task
		if(istype(task) && task.launch && get_dist(amas_shield_final_spot(task.launch), place) <= AMAS_SHIELD_SAT_STRATEGIC_REACH)
			return TRUE
	return FALSE

/// How far a space tile is from the nearest satellite already up or on its way out. Far is good.
/proc/amas_shield_gap(turf/space, obj/machinery/satellite/meteor_shield/moving, datum/amas_brain/asking)
	. = world.maxx + world.maxy
	for(var/obj/machinery/satellite/meteor_shield/sat as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/satellite/meteor_shield))
		if(sat != moving && sat.active && sat.z == space.z)
			. = min(., get_dist(sat, space))
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other == asking)
			continue
		var/datum/amas_task/deploy_shield_sat/task = other.current_task
		if(istype(task) && task.launch)
			. = min(., get_dist(amas_shield_final_spot(task.launch), space))

/// Where a launch leaves its satellite: the tow spot if it has one, or the space tile outside the airlock
/proc/amas_shield_final_spot(list/launch)
	if(length(launch) >= 5 && launch[5])
		return launch[5]
	return launch[2]

/**
 * A spot in open space, close along the hull, as near a strategic place as a satellite can get from this airlock.
 * Searched over space tiles only, so the satellite really can get there from the doorway. Null if none is nearer.
 */
/proc/amas_shield_tow_spot(turf/start, turf/place, obj/machinery/satellite/meteor_shield/moving, datum/amas_brain/asking)
	var/list/seen = list()
	seen[start] = TRUE
	var/list/queue = list(start)
	var/turf/best
	var/best_dist = get_dist(start, place)
	var/index = 1
	while(index <= length(queue) && index <= AMAS_SHIELD_SAT_TOW_SEARCH)
		var/turf/spot = queue[index++]
		var/dist = get_dist(spot, place)
		if(dist < best_dist && amas_shield_hugs_hull(spot) && !spot.is_blocked_turf() && !amas_in_shuttle_dock(spot) && amas_shield_spot_spaced(spot, moving, asking))
			best_dist = dist
			best = spot
		for(var/step_dir in GLOB.cardinals)
			var/turf/next = get_step(spot, step_dir)
			if(isnull(next) || seen[next] || !isspaceturf(next))
				continue
			seen[next] = TRUE
			queue += next
	return best

/**
 * A spot out along the hull, reached over space from the tile outside an airlock, where a satellite covers the most hull
 * that no other satellite covers yet, clear of the doorway. With place given, only spots that still guard it. Null if
 * none beats the doorway. Snapshot 81: a satellite went up right outside an airlock, covering half as much hull as it
 * could and sitting in the way of the door.
 */
/proc/amas_shield_cover_spot(turf/start, obj/machinery/satellite/meteor_shield/moving, datum/amas_brain/asking, turf/place)
	var/range = initial(moving.kill_range)
	var/list/seen = list()
	seen[start] = TRUE
	var/list/queue = list(start)
	var/turf/best
	// A spot clear of the door that covers as much as the doorway still beats the doorway
	var/best_score = amas_shield_new_cover(start, range, moving, asking) - 1
	var/index = 1
	while(index <= length(queue) && index <= AMAS_SHIELD_SAT_COVER_SEARCH)
		var/turf/spot = queue[index++]
		if(spot != start && get_dist(spot, start) >= AMAS_SHIELD_SAT_DOOR_CLEARANCE && (isnull(place) || get_dist(spot, place) <= AMAS_SHIELD_SAT_STRATEGIC_REACH) \
			&& amas_shield_hugs_hull(spot) && !spot.is_blocked_turf() && !amas_in_shuttle_dock(spot) && !amas_shield_by_airlock(spot) && amas_shield_spot_spaced(spot, moving, asking))
			var/score = amas_shield_new_cover(spot, range, moving, asking)
			if(score > best_score)
				best_score = score
				best = spot
		for(var/step_dir in GLOB.cardinals)
			var/turf/next = get_step(spot, step_dir)
			if(isnull(next) || seen[next] || !isspaceturf(next))
				continue
			seen[next] = TRUE
			queue += next
		if(index % 50 == 0)
			CHECK_TICK
	return best

/// How many hull tiles a satellite at this spot would cover that no other satellite, up or on its way, covers already
/proc/amas_shield_new_cover(turf/spot, range, obj/machinery/satellite/meteor_shield/moving, datum/amas_brain/asking)
	var/list/others = list()
	for(var/obj/machinery/satellite/meteor_shield/sat as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/satellite/meteor_shield))
		if(sat != moving && sat.active && sat.z == spot.z && get_dist(sat, spot) <= range * 2)
			others += get_turf(sat)
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other == asking)
			continue
		var/datum/amas_task/deploy_shield_sat/task = other.current_task
		if(istype(task) && task.launch)
			var/turf/other_spot = amas_shield_final_spot(task.launch)
			if(other_spot?.z == spot.z && get_dist(other_spot, spot) <= range * 2)
				others += other_spot
	. = 0
	for(var/turf/near as anything in RANGE_TURFS(range, spot))
		if(isspaceturf(near) || !istype(get_area(near), /area/station) || !amas_is_hull_tile(near))
			continue
		var/covered = FALSE
		for(var/turf/other_spot as anything in others)
			if(get_dist(other_spot, near) <= range)
				covered = TRUE
				break
		if(!covered)
			.++

/// A station tile with space right beside it: the hull a meteor hits first
/proc/amas_is_hull_tile(turf/spot)
	for(var/step_dir in GLOB.cardinals)
		if(isspaceturf(get_step(spot, step_dir)))
			return TRUE
	return FALSE

/// Whether an airlock stands within a couple of tiles, so a satellite there would be in the way of the door
/proc/amas_shield_by_airlock(turf/spot)
	for(var/obj/machinery/door/airlock/door in range(AMAS_SHIELD_SAT_DOOR_CLEARANCE - 1, spot))
		return TRUE
	return FALSE

/// Whether a space tile sits within a couple of tiles of the station's hull
/proc/amas_shield_hugs_hull(turf/spot)
	for(var/turf/near as anything in RANGE_TURFS(AMAS_SHIELD_SAT_HULL_GAP, spot))
		if(!isspaceturf(near) && istype(get_area(near), /area/station))
			return TRUE
	return FALSE

/// Whether a player or a ghost could see this spot
/proc/amas_spot_watched(turf/spot)
	for(var/mob/watcher as anything in SSspatial_grid.orthogonal_range_search(spot, SPATIAL_GRID_CONTENTS_TYPE_CLIENTS, AMAS_DOZE_RANGE))
		return TRUE
	return FALSE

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
	return amas_shields_wanted() && needs_job(target)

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
	var/turf/tow_to = length(launch) >= 5 ? launch[5] : null
	if(tow_to && get_turf(worker) == get_turf(door) && !sat.active && tow_out(worker, space, tow_to))
		brain.log_activity("Towed [sat] along the hull and put it up near [get_area_name(tow_to, TRUE)].")
		log_game("AMAS: [worker.real_name] towed a meteor shield satellite out to [AREACOORD(tow_to)].")
	else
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

/**
 * Takes the satellite out along the hull to its tow spot and switches it on there. AMAS units do not fly yet, so this
 * is done only while nobody can see the doorway or the spot, as the shortcut rule allows: it takes as long as the
 * trip would, and the satellite really ends up there. With someone watching, it goes up at the doorway instead.
 */
/datum/amas_task/deploy_shield_sat/proc/tow_out(mob/living/worker, turf/space, turf/tow_to)
	if(amas_spot_watched(space) || amas_spot_watched(tow_to))
		return shove_out(worker, space, tow_to)
	brain.log_activity("Towing [sat] out along the hull toward [get_area_name(tow_to, TRUE)].")
	sleep(min(get_dist(space, tow_to) * AMAS_SHIELD_SAT_TOW_TILE_TIME, AMAS_SHIELD_SAT_TOW_MAX_TIME))
	if(QDELETED(sat) || QDELETED(worker) || sat.active || get_turf(sat) != space || !isspaceturf(tow_to) || tow_to.is_blocked_turf())
		return FALSE
	if(amas_spot_watched(space) || amas_spot_watched(tow_to))
		return FALSE
	sat.forceMove(tow_to)
	sat.toggle()
	return sat.active

/**
 * With someone watching, a shove from the doorway does it for real: the satellite drifts across open space to the spot
 * and is switched on as it gets there, which anchors it. Only along a straight line of open space, so it never fetches up
 * against the hull halfway. Otherwise it goes up at the doorway, as before.
 */
/datum/amas_task/deploy_shield_sat/proc/shove_out(mob/living/worker, turf/space, turf/tow_to)
	if(!amas_shield_clear_drift(space, tow_to))
		return FALSE
	worker.visible_message(span_notice("[worker] gives [sat] a hard shove out toward [get_area_name(tow_to, TRUE)]."))
	sat.throw_at(tow_to, get_dist(space, tow_to), 1, worker, spin = FALSE)
	var/give_up_at = world.time + get_dist(space, tow_to) * 2 SECONDS + 3 SECONDS
	while(!QDELETED(sat) && sat.throwing && world.time < give_up_at)
		sleep(0.2 SECONDS)
	if(QDELETED(sat) || sat.active || !isspaceturf(get_turf(sat)) || get_dist(sat, tow_to) > 1)
		return FALSE
	sat.toggle()
	return sat.active

/// Whether every tile on the straight line between two space tiles is open space with nothing in the way
/proc/amas_shield_clear_drift(turf/from, turf/to_spot)
	for(var/turf/spot as anything in get_line(from, to_spot))
		if(spot != from && (!isspaceturf(spot) || spot.is_blocked_turf()))
			return FALSE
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
