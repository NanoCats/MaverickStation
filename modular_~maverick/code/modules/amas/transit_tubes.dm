/**
 * AMAS bodies ride transit tubes, the way crew and player borgs do.
 *
 * The pathfinder only walks, so a place like the AI satellite, cut off from the station by space with a tube line in
 * between, looked unreachable and units there sat idle. When a walk to a target finds no path, the brain looks for a
 * tube trip: board at the station nearest the body, ride to the station on the same line nearest the target, and walk
 * the rest. Boarding and getting off go through the station the same way a person does: step in from the boarding side
 * while it is open, and step out once the pod stops and the doors open.
 */
/datum/amas_globals/var/list/tube_stations = list()

/obj/structure/transit_tube/station/Initialize(mapload)
	. = ..()
	GLOB.amas.tube_stations += src

/obj/structure/transit_tube/station/Destroy()
	GLOB.amas.tube_stations -= src
	return ..()

/// Where someone stands to board this station
/obj/structure/transit_tube/station/proc/amas_board_spot()
	return get_step(src, REVERSE_DIR(boarding_dir))

/**
 * Every station a pod leaving this one can reach, following the tubes the way a pod does: straight on, or the one
 * exit a junction leads to, and stopping at the next station.
 */
/obj/structure/transit_tube/station/proc/amas_linked_stations()
	. = list()
	var/list/to_visit = list(src)
	var/list/visited = list()
	while(length(to_visit))
		var/obj/structure/transit_tube/station/from = to_visit[length(to_visit)]
		to_visit.len--
		if(visited[from])
			continue
		visited[from] = TRUE
		for(var/launch_dir in from.tube_dirs)
			var/obj/structure/transit_tube/station/reached = amas_follow_tube(from, launch_dir)
			if(reached && !visited[reached])
				. |= reached
				to_visit += reached
	. -= src

/// Follows a tube from a station in a direction, and returns the next station a pod would stop at, or null
/proc/amas_follow_tube(obj/structure/transit_tube/station/from, launch_dir)
	var/obj/structure/transit_tube/current = from
	var/direction = launch_dir
	for(var/i in 1 to AMAS_TUBE_MAX_LENGTH)
		var/next_dir = current.get_exit(direction)
		if(!next_dir)
			return null
		var/obj/structure/transit_tube/next_tube
		for(var/obj/structure/transit_tube/tube in get_step(current, next_dir))
			if(tube.has_entrance(next_dir))
				next_tube = tube
				break
		if(isnull(next_tube))
			return null
		if(istype(next_tube, /obj/structure/transit_tube/station))
			return next_tube
		current = next_tube
		direction = next_dir
	return null

/// A tube trip planned for one target: board here, ride, get off there, then walk on
/datum/amas_tube_trip
	var/datum/weakref/board_ref
	var/datum/weakref/exit_ref
	/// REF() of the target this trip is for
	var/target_key
	/// world.time we got in a pod, or null while still walking to the station
	var/boarded_at

/datum/amas_tube_trip/New(obj/structure/transit_tube/station/board, obj/structure/transit_tube/station/exit, atom/target)
	board_ref = WEAKREF(board)
	exit_ref = WEAKREF(exit)
	target_key = REF(target)

/**
 * A tube trip that gets the body to a target it cannot walk to, or null.
 *
 * A tube only helps when the target stands on a different island from us: a stretch of floor cut off by space, like the
 * AI satellite. Walking failures inside one island come from doors, barricades or something in the way, and a tube
 * trip there only carries the unit off to the far end of the line and back (round 70: engineers riding to the
 * satellite and back for every wall on the station). So the trip boards at the reachable station nearest the body,
 * and gets off at a linked station on the target's island. With none, there is no trip.
 */
/datum/amas_brain/proc/plan_tube_trip(atom/target)
	var/turf/here = get_turf(body)
	var/turf/there = get_turf(target)
	if(isnull(here) || isnull(there) || here.z != there.z)
		return null
	var/list/island = amas_island_from(there, here)
	// Same island, or too big to tell: walking is the answer, not the tube
	if(isnull(island) || island[here])
		return null
	var/obj/structure/transit_tube/station/board
	for(var/obj/structure/transit_tube/station/station as anything in GLOB.amas.tube_stations)
		if(station.z != here.z || island[station.amas_board_spot()] || !is_reachable(station.amas_board_spot()))
			continue
		if(isnull(board) || get_dist(here, station) < get_dist(here, board))
			board = station
	if(isnull(board))
		return null
	var/obj/structure/transit_tube/station/exit
	for(var/obj/structure/transit_tube/station/station as anything in board.amas_linked_stations())
		if(!island[station.amas_board_spot()])
			continue
		if(isnull(exit) || get_dist(there, station) < get_dist(there, exit))
			exit = station
	if(isnull(exit))
		return null
	return new /datum/amas_tube_trip(board, exit, target)

/**
 * The floor connected to a turf without crossing space or walls, doors counted as open, as an assoc list of turfs.
 * Stops early and returns null once it runs into stop_at (that turf shares the island) or grows past
 * AMAS_ISLAND_SEARCH_TILES (too big to tell). Only the answer for a turf that is not on the island is ever a list.
 */
/proc/amas_island_from(turf/start, turf/stop_at)
	var/list/seen = list()
	seen[start] = TRUE
	var/list/queue = list(start)
	var/index = 1
	while(index <= length(queue))
		if(index > AMAS_ISLAND_SEARCH_TILES)
			return null
		var/turf/spot = queue[index]
		index++
		if(spot == stop_at)
			// Our own turf is on the island. Say so with a list that holds it, so the caller reads it the same way.
			var/list/same = list()
			same[stop_at] = TRUE
			return same
		for(var/dir in GLOB.cardinals)
			var/turf/next = get_step(spot, dir)
			if(isnull(next) || !isnull(seen[next]))
				continue
			// Walls and space are remembered as looked at, but they are not part of the island
			if(isclosedturf(next) || isspaceturf(next) || isopenspaceturf(next))
				seen[next] = FALSE
				continue
			seen[next] = TRUE
			queue += next
		if(index % 2000 == 0)
			CHECK_TICK
	return seen

/// The walk to a target found no path. Tries a tube trip before counting it as a failure.
/datum/amas_brain/proc/path_failed(atom/target)
	// No route our own ID opens: plan again, this time counting on the core to open doors for us (see amas_core_doors_planned)
	if(!isnull(target) && core_doors_target != REF(target))
		core_doors_target = REF(target)
		stop_moving()
		path_to(target)
		return
	if(request_route_door(target))
		return
	if(tube_trip)
		var/obj/structure/transit_tube/station/board = tube_trip.board_ref.resolve()
		// Could not even reach the station we meant to board at
		if(isnull(board) || target == board.amas_board_spot())
			unreachable[REF(target)] = AMAS_MAX_PATH_FAILURES
			QDEL_NULL(tube_trip)
			stop_moving()
			if(current_task?.target)
				give_up(current_task.target)
			return
	else if(tube_trips_tried[REF(target)] < AMAS_MAX_TUBE_TRIPS)
		tube_trip = plan_tube_trip(target)
		// No trip helps with this one until we give up on it, so the island search is not repeated on every failed path
		if(!tube_trip)
			tube_trips_tried[REF(target)] = AMAS_MAX_TUBE_TRIPS
		if(tube_trip)
			tube_trips_tried[REF(target)] += 1
			var/obj/structure/transit_tube/station/exit = tube_trip.exit_ref.resolve()
			log_activity("No path on foot to [target]. Taking the transit tube to [get_area_name(exit, TRUE)].")
			stop_moving()
			return
	// No tube either, as when it is broken: fly out through an airlock if we can
	if(!tube_trip && try_space_route(target))
		return
	give_up(target)

/// Walks to the station, gets in a pod, or waits for one. Called in place of the walk while a trip is planned.
/datum/amas_brain/proc/work_tube_trip()
	var/obj/structure/transit_tube/station/board = tube_trip.board_ref.resolve()
	// A dispenser's pod opens on arrival and drops us off, so having boarded means the ride is over
	if(QDELETED(board) || tube_trip.boarded_at)
		QDEL_NULL(tube_trip)
		return
	var/turf/spot = board.amas_board_spot()
	if(get_turf(body) != spot)
		set_doing("Heading for the transit tube ([get_area_name(board, TRUE)])")
		if(get_dist(body, spot) <= 1)
			stop_moving()
			body.Move(spot, get_dir(body, spot))
		else
			path_to(spot)
		return
	stop_moving()
	body.setDir(board.boarding_dir)
	if(board.pod_moving)
		set_doing("Waiting for the transit tube")
		return
	if(istype(board, /obj/structure/transit_tube/station/dispenser))
		INVOKE_ASYNC(board, TYPE_PROC_REF(/atom, Bumped), body)
		return
	var/obj/structure/transit_tube_pod/pod = locate() in board.loc
	if(isnull(pod) || pod.moving)
		set_doing("Waiting for the transit tube")
		return
	if(board.open_status == STATION_TUBE_CLOSED)
		board.open_animation()
		return
	if(board.open_status == STATION_TUBE_OPEN)
		board.Bumped(body)

/// In a pod: wait for our stop, then step out. Returns TRUE while riding.
/datum/amas_brain/proc/ride_tube()
	var/obj/structure/transit_tube_pod/pod = body.loc
	if(!istype(pod))
		return FALSE
	stop_moving()
	if(tube_trip && isnull(tube_trip.boarded_at))
		tube_trip.boarded_at = world.time
		log_activity("Boarded the transit tube.")
	set_doing("Riding the transit tube")
	if(pod.moving)
		return TRUE
	var/obj/structure/transit_tube/station/station = locate() in pod.loc
	if(isnull(station) || station.pod_moving)
		return TRUE
	var/obj/structure/transit_tube/station/exit = tube_trip?.exit_ref.resolve()
	// Off at our stop, or at any stop if the trip was lost or is taking far too long
	var/our_stop = isnull(exit) || station == exit || world.time - tube_trip.boarded_at > AMAS_TUBE_RIDE_LIMIT
	if(!our_stop)
		return TRUE
	if(station.open_status == STATION_TUBE_CLOSED)
		station.open_animation()
		return TRUE
	if(station.open_status != STATION_TUBE_OPEN)
		return TRUE
	body.forceMove(station.loc)
	pod.update_appearance()
	body.Move(station.amas_board_spot(), REVERSE_DIR(station.boarding_dir))
	log_activity("Got off the transit tube at [get_area_name(station, TRUE)].")
	QDEL_NULL(tube_trip)
	return TRUE
