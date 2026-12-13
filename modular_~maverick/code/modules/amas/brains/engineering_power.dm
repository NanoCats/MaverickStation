/// The longest run of missing cable an engineering unit will lay to hook up a solar array
#define AMAS_CABLE_GAP_MAX 40
/// How far from its control console a solar array can be and still count as that console's array
#define AMAS_SOLAR_ARRAY_RANGE 50

/**
 * Finds the shortest run of tiles that would join a powernet to any of a list of other powernets with cable.
 *
 * Works on the default cable layer, the one a plain cable coil lays. Walls and open space without a catwalk
 * are never crossed, and the run never touches a third powernet, so a unit cannot short something unrelated
 * into the array. Returns the tiles to lay cable on, in order from the first net outwards, or null.
 */
/proc/amas_find_cable_gap(datum/powernet/from_net, list/datum/powernet/to_nets, max_length = AMAS_CABLE_GAP_MAX)
	if(isnull(from_net) || !length(to_nets))
		return null
	var/list/came_from = list()
	var/list/depth = list()
	var/list/queue = list()
	for(var/obj/structure/cable/cable as anything in from_net.cables)
		if(!(cable.cable_layer & CABLE_LAYER_2))
			continue
		var/turf/start = get_turf(cable)
		if(isnull(start) || came_from[start])
			continue
		came_from[start] = start
		depth[start] = 0
		queue += start
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || came_from[next])
				continue
			var/datum/powernet/found_net
			for(var/obj/structure/cable/cable in next)
				if(cable.cable_layer & CABLE_LAYER_2)
					found_net = cable.powernet
					break
			if(found_net)
				if(!(found_net in to_nets))
					continue
				// Joined up. Walk back to the first net for the tiles that need cable.
				var/list/gap = list()
				var/turf/step_back = current
				while(came_from[step_back] != step_back)
					gap.Insert(1, step_back)
					step_back = came_from[step_back]
				return gap
			if(depth[current] >= max_length || isclosedturf(next) || !next.can_have_cabling())
				continue
			came_from[next] = current
			depth[next] = depth[current] + 1
			queue += next
	return null

/// The powernets of solar panels and trackers near a console that no console controls yet
/proc/amas_loose_solar_nets(obj/machinery/power/solar_control/console)
	var/list/nets = list()
	for(var/obj/machinery/power/solar/panel as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar))
		if(panel.z != console.z || panel.control || isnull(panel.powernet) || panel.powernet == console.powernet || (panel.machine_stat & BROKEN))
			continue
		if(get_dist(panel, console) > AMAS_SOLAR_ARRAY_RANGE)
			continue
		nets |= panel.powernet
	return nets

/**
 * The way from solid floor out to the first tile of a cable gap, for gaps that sit out on space catwalks.
 * Walks back from the gap over catwalks and floor until it reaches a floor tile that is not open space.
 * Returns the tiles to walk, starting on that floor tile and ending next to the gap, or null if there is no way.
 */
/proc/amas_catwalk_approach(turf/gap_start, max_length = AMAS_CABLE_GAP_MAX)
	if(!isspaceturf(gap_start))
		return list()
	var/list/came_from = list()
	var/list/depth = list()
	came_from[gap_start] = gap_start
	depth[gap_start] = 0
	var/list/queue = list(gap_start)
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || came_from[next] || !isopenturf(next) || next.is_blocked_turf(exclude_mobs = TRUE))
				continue
			if(isspaceturf(next) && !(locate(/obj/structure/lattice) in next))
				continue
			came_from[next] = current
			depth[next] = depth[current] + 1
			if(!isspaceturf(next))
				var/list/approach = list()
				var/turf/step_back = next
				while(step_back != gap_start)
					approach += step_back
					step_back = came_from[step_back]
				return approach
			if(depth[next] < max_length)
				queue += next
	return null

/**
 * Hooks a solar array up to its control console when the cable between them was never laid, as on some maps.
 *
 * The unit walks to the gap and lays the cable one tile at a time from its own coil, so the job costs real cable and
 * anyone watching sees it done. Gaps out on space catwalks get walked tile by tile, then the unit walks back the same way.
 * Under a floor tile the cable goes beneath the tile, as a person would after prying it.
 * Then it links the panels and tracker to the console and sets it tracking.
 */
/datum/amas_task/wire_solars
	name = "Wiring up a solar array"
	work_time = 1 SECONDS
	continuous = TRUE
	/// The console whose array we are wiring
	var/datum/weakref/console_ref
	/// Every tile still to visit, in order: the walk out over catwalks, then the tiles that need cable
	var/list/turf/route = list()
	/// The tiles that still need cable
	var/list/turf/gap = list()
	/// Where we stepped from out on the catwalks, so we can walk back
	var/list/turf/walk_back = list()

/datum/amas_task/wire_solars/Destroy()
	route = null
	gap = null
	walk_back = null
	return ..()

/datum/amas_task/wire_solars/pick_target()
	if(isnull(get_coil()))
		return FALSE
	var/closest_distance = INFINITY
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(!is_station_level(console.z) || console.z != brain.body.z || (console.machine_stat & BROKEN) || isnull(console.powernet))
			continue
		console.search_for_connected()
		if(length(console.connected_panels))
			continue
		var/list/turf/found_gap = amas_find_cable_gap(console.powernet, amas_loose_solar_nets(console))
		if(!length(found_gap))
			continue
		var/list/turf/approach = amas_catwalk_approach(found_gap[1])
		if(isnull(approach))
			continue
		var/list/turf/found_route = approach + found_gap
		if(!brain.is_reachable(found_route[1]))
			continue
		var/distance = get_dist(brain.body, found_route[1])
		if(distance >= closest_distance)
			continue
		closest_distance = distance
		console_ref = WEAKREF(console)
		gap = found_gap
		route = found_route
		target = found_route[1]
	return !isnull(target)

/// Sets up the job on a gap found elsewhere, for an admin order or a test
/datum/amas_task/wire_solars/proc/set_job(obj/machinery/power/solar_control/console, list/turf/found_gap)
	console_ref = WEAKREF(console)
	gap = found_gap.Copy()
	route = (amas_catwalk_approach(found_gap[1]) || list()) + found_gap
	target = route[1]

/datum/amas_task/wire_solars/still_needed()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	if(QDELETED(console) || (console.machine_stat & BROKEN))
		return length(walk_back) > 0
	if(length(gap))
		return !isnull(get_coil())
	return length(route) || length(walk_back)

/datum/amas_task/wire_solars/describe()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	return "wiring up the solar array at [console ? get_area_name(console, TRUE) : "nowhere"]"

/// The cable coil the body carries, or null
/datum/amas_task/wire_solars/proc/get_coil()
	for(var/obj/item/stack/cable_coil/coil in brain.body.get_all_contents())
		if(coil.get_amount() >= 1)
			return coil
	return null

/// Whether a tile already has cable on the default layer
/datum/amas_task/wire_solars/proc/is_wired(turf/spot)
	for(var/obj/structure/cable/cable in spot)
		if(cable.cable_layer & CABLE_LAYER_2)
			return TRUE
	return FALSE

/// Steps the body onto a tile next to it. Out on a catwalk there is nothing to push off but the catwalk itself.
/datum/amas_task/wire_solars/proc/step_onto(mob/living/worker, turf/spot)
	if(!worker.Move(spot, get_dir(worker, spot)) && get_turf(worker) != spot)
		worker.forceMove(spot)

/**
 * Moves along the route a tile at a time once we stand next to it: onto catwalks on the way out, and onto each new
 * piece of cable while more lie ahead. A tile that still needs cable is left for do_job. Walks back when it is all done.
 */
/datum/amas_task/wire_solars/act_from_range(mob/living/worker)
	if(!length(route))
		if(!length(walk_back))
			return FALSE
		var/turf/back = walk_back[length(walk_back)]
		walk_back.len--
		step_onto(worker, back)
		return TRUE
	if(!worker.Adjacent(target) && get_turf(worker) != target)
		return FALSE
	if((target in gap) && !is_wired(target))
		return FALSE
	gap -= target
	route -= target
	if(!length(route))
		finish_wiring(worker)
		return TRUE
	var/turf/here = get_turf(worker)
	if(isspaceturf(here) || isspaceturf(target) || isspaceturf(route[1]))
		walk_back += here
	step_onto(worker, target)
	target = route[1]
	return TRUE

/datum/amas_task/wire_solars/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts laying cable."))

/datum/amas_task/wire_solars/do_job(mob/living/worker)
	var/obj/item/stack/cable_coil/coil = get_coil()
	var/turf/spot = target
	if(isnull(coil) || !isturf(spot) || is_wired(spot))
		return
	var/obj/structure/cable/new_cable = new /obj/structure/cable(spot)
	var/datum/powernet/new_net = new()
	new_net.add_cable(new_cable)
	for(var/direction in GLOB.cardinals)
		new_cable.mergeConnectedNetworks(direction)
	new_cable.mergeConnectedNetworksOnTurf()
	coil.use(1)
	playsound(spot, 'sound/items/deconstruct.ogg', 25, TRUE)

/// Links the array to its console once the cable is down, and sets the console tracking
/datum/amas_task/wire_solars/proc/finish_wiring(mob/living/worker)
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	if(QDELETED(console))
		return
	console.search_for_connected()
	if(!length(console.connected_panels))
		brain.log_activity("Laid cable to the solar array at [get_area_name(console, TRUE)], but no panels connected.")
		return
	if(console.connected_tracker)
		console.track = SOLAR_TRACK_AUTO
		console.connected_tracker.sun_update(SSsun, SSsun.azimuth)
	else
		console.track = SOLAR_TRACK_TIMED
	console.update_appearance()
	brain.log_activity("Wired [length(console.connected_panels)] solar panels to the console at [get_area_name(console, TRUE)].")
	log_game("AMAS: [worker.real_name] wired the solar array to [console] at [AREACOORD(console)].")

#undef AMAS_CABLE_GAP_MAX
#undef AMAS_SOLAR_ARRAY_RANGE
