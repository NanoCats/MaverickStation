/datum/ai_controller/basic_controller/bot/mulebot/custom
	behavior_tree_json = "modular_~maverick/code/modules/mulebot_custom/mule_custom.bt.json"
	ai_movement = /datum/ai_movement/jps/bot/mule_custom

/// Movement for the custom mule. Long paths, and it starts from the route we already planned.
/datum/ai_movement/jps/bot/mule_custom
	max_pathing_attempts = 6
	maximum_length = 300

/datum/ai_movement/jps/bot/mule_custom/setup_moveloop(datum/ai_controller/controller, atom/current_movement_target, atom/movable/moving, delay, min_distance)
	var/list/planned_path = controller.blackboard[BB_MULE_CUSTOM_PLANNED_PATH]
	controller.clear_blackboard_key(BB_MULE_CUSTOM_PLANNED_PATH)
	return GLOB.move_manager.frustrations_move(moving,
		current_movement_target,
		delay,
		repath_delay = 0.5 SECONDS,
		max_path_length = maximum_length,
		minimum_distance = min_distance,
		access = controller.get_access(),
		simulated_only = !HAS_TRAIT(controller.pawn, TRAIT_SPACEWALK),
		subsystem = SSai_movement,
		diagonal_handling = diagonal_flags,
		extra_info = controller,
		initial_path = planned_path,
	)

#define JOB_STATE_PLAN "plan"
#define JOB_STATE_PLANNING "planning"
#define JOB_STATE_DIAGNOSE "diagnose"
#define JOB_STATE_MOVE "move"
#define JOB_STATE_STUCK "stuck"

/// How long without moving before we count as stuck
#define MULE_STUCK_TIME (20 SECONDS)
/// How often we try a new route while stuck
#define MULE_RETRY_TIME (10 SECONDS)
/// How often we repeat the help call
#define MULE_PING_TIME (60 SECONDS)
/// How long we wait for help on a delivery before giving up
#define MULE_GIVE_UP_TIME (3 MINUTES)
/// Longest route we'll plan, in tiles
#define MULE_MAX_ROUTE 300

/**
 * The whole trip as one leaf: plan a route, carry the pass it needs, drive, and fall back when
 * things go wrong. One instance per controller, so trip state lives on the node.
 */
/datum/bt_node/ai_behavior/mule_custom_job
	time_between_perform = 1 SECONDS
	/// TRUE for the trip home, FALSE for a delivery. Set from the BT json.
	var/going_home = FALSE

	/// Rungs left to try, in order (MULE_RUNG_*)
	var/list/rungs
	var/rung_index = 1
	/// Where the current rung wants us to go
	var/atom/current_target
	/// Name to use for {dest} in lines
	var/dest_name
	var/state
	/// Bumped every time we start or abandon a plan, so late pathfinder callbacks get ignored
	var/plan_token = 0
	/// Why the last rung didn't work
	var/last_reason
	var/movement_failed = FALSE
	var/turf/last_turf
	var/last_move_time = 0
	var/stuck_since = 0
	var/next_retry = 0
	var/next_ping = 0
	/// TRUE after a help call, until we start moving again
	var/called_for_help = FALSE

/datum/bt_node/ai_behavior/mule_custom_job/setup(datum/ai_controller/controller)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	if(!istype(mule))
		return FALSE
	if(going_home)
		rungs = list(MULE_RUNG_HOME)
		// The leg home after a delivery is the same trip. Pressing Return Home starts a recall.
		if(isnull(mule.trip) || mule.recalled)
			mule.begin_trip(mule.recalled ? MULE_TRIP_RECALL : MULE_TRIP_HOME, controller.blackboard[BB_MULEBOT_HOME_BEACON])
		mule.recalled = FALSE
	else if(mule.auto_deliver)
		rungs = list(MULE_RUNG_BEACON, MULE_RUNG_ROOM, MULE_RUNG_DOOR)
		mule.low_power_warned = FALSE
		mule.begin_trip(MULE_TRIP_AUTO_DELIVERY, mule.get_destination_name())
	else
		rungs = list(MULE_RUNG_BEACON)
		mule.low_power_warned = FALSE
		mule.begin_trip(mule.load ? MULE_TRIP_DELIVERY : MULE_TRIP_EMPTY, controller.blackboard[BB_MULEBOT_DESTINATION_BEACON])
	rung_index = 1
	state = JOB_STATE_PLAN
	last_reason = null
	called_for_help = FALSE
	stuck_since = 0
	RegisterSignal(mule, COMSIG_MOB_AI_MOVEMENT_FAILED, PROC_REF(on_movement_failed))
	return TRUE

/datum/bt_node/ai_behavior/mule_custom_job/finish_action(datum/ai_controller/controller, succeeded)
	plan_token++
	state = null
	current_target = null
	last_turf = null
	movement_failed = FALSE
	if(controller.pawn)
		var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
		mule.parking_target = null
		UnregisterSignal(controller.pawn, COMSIG_MOB_AI_MOVEMENT_FAILED)
	controller.ai_movement.stop_moving_towards(controller)
	return ..()

/datum/bt_node/ai_behavior/mule_custom_job/proc/on_movement_failed(datum/source)
	SIGNAL_HANDLER
	movement_failed = TRUE

/datum/bt_node/ai_behavior/mule_custom_job/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn

	if(!going_home)
		if(mule.auto_deliver && !mule.load)
			return give_up(controller, MULE_REASON_CRATE)
		// Nothing to carry and nowhere to go: nobody gave us this trip, so it ends quietly
		if(mule.trip && !mule.trip.assigned())
			mule.end_trip("nothing was assigned")
			mule.bot_reset()
			return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
		var/charge = mule.cell?.percent()
		if(!isnull(charge))
			if(charge <= MULE_LOW_POWER_WARN && !mule.low_power_warned)
				mule.low_power_warned = TRUE
				INVOKE_ASYNC(mule, TYPE_PROC_REF(/mob/living/basic/bot/mulebot/custom, mule_say), MULE_LINE_LOW_POWER)
			if(charge <= MULE_LOW_POWER_RETURN)
				INVOKE_ASYNC(mule, TYPE_PROC_REF(/mob/living/basic/bot/mulebot/custom, mule_say), MULE_LINE_LOW_POWER_HOME)
				head_home(controller)
				return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

	switch(state)
		if(JOB_STATE_PLAN)
			if(rung_index > length(rungs))
				return out_of_rungs(controller)
			var/min_dist = 0
			current_target = resolve_rung(controller, rungs[rung_index])
			if(isnull(current_target))
				rung_index++
				return AI_BEHAVIOR_DELAY
			mule.job_status = "Planning route"
			start_plan(controller, min_dist)
		if(JOB_STATE_PLANNING, JOB_STATE_DIAGNOSE)
			return AI_BEHAVIOR_DELAY
		if(JOB_STATE_MOVE)
			return tick_move(controller)
		if(JOB_STATE_STUCK)
			return tick_stuck(controller)
	return AI_BEHAVIOR_DELAY

// ---- Planning ----

/// Access the route planner may use. Base access plus the target department, never more.
/datum/bt_node/ai_behavior/mule_custom_job/proc/candidate_access(datum/ai_controller/controller, atom/target)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	var/list/candidate = mule.initial_access | mule.borrowed_access
	if(going_home)
		// The pass we came in with is what gets us back out
		return candidate | mule.trip_pass
	if(current_rung() == MULE_RUNG_DOOR)
		return candidate // hallways are public
	var/datum/job_department/dept = mule_custom_find_department(get_area(target))
	if(dept)
		candidate |= dept.department_access
	return candidate

/datum/bt_node/ai_behavior/mule_custom_job/proc/current_rung()
	return rung_index <= length(rungs) ? rungs[rung_index] : null

/datum/bt_node/ai_behavior/mule_custom_job/proc/start_plan(datum/ai_controller/controller, min_dist = 0)
	var/list/candidate = candidate_access(controller, current_target)
	var/token = ++plan_token
	state = JOB_STATE_PLANNING
	var/started = SSpathfinder.pathfind(controller.pawn, current_target, MULE_MAX_ROUTE, min_dist, candidate, TRUE, null, TRUE, DIAGONAL_REMOVE_ALL, list(CALLBACK(src, PROC_REF(on_plan_done), token, candidate)))
	if(!started && token == plan_token)
		on_plan_done(token, candidate, list())

/datum/bt_node/ai_behavior/mule_custom_job/proc/on_plan_done(token, list/candidate, list/path)
	if(token != plan_token || !running || state != JOB_STATE_PLANNING)
		return
	var/datum/ai_controller/controller = owning_controller
	var/mob/living/basic/bot/mulebot/custom/mule = controller?.pawn
	if(QDELETED(mule))
		return
	if(!length(path))
		last_reason = MULE_REASON_LOST
		rung_index++
		state = JOB_STATE_PLAN
		return
	// Only keep the access this exact route needs
	mule.trip_pass = mule_custom_route_pass(path, mule.initial_access | mule.borrowed_access, candidate)
	mule.apply_trip_access()
	controller.set_blackboard_key(BB_MULE_CUSTOM_PLANNED_PATH, path)
	movement_failed = FALSE
	controller.ai_movement.start_moving_towards(controller, current_target, 0)
	last_turf = get_turf(mule)
	last_move_time = world.time
	mule.job_status = going_home ? "Returning" : "Delivering to [dest_name]"
	state = JOB_STATE_MOVE

/// Works out which accesses a route needs: only the doors it actually passes through.
/proc/mule_custom_route_pass(list/path, list/base_access, list/candidate)
	var/list/pass = list()
	for(var/turf/step as anything in path)
		for(var/obj/machinery/door/door in step)
			if(door.check_access_list(base_access | pass))
				continue
			for(var/req in door.req_access)
				if(req in candidate)
					pass |= req
			for(var/req in door.req_one_access)
				if(req in candidate)
					pass |= req
					break
	return pass

/// Finds the department an area belongs to, by its main work area
/proc/mule_custom_find_department(area/place)
	if(!place)
		return null
	for(var/datum/job_department/dept as anything in SSjob.joinable_departments)
		if(dept.primary_work_area && ispath(place.type, dept.primary_work_area))
			return dept
		for(var/delivery_area in dept.department_delivery_areas)
			if(ispath(place.type, delivery_area))
				return dept
	return null

// ---- Rungs ----

/datum/bt_node/ai_behavior/mule_custom_job/proc/resolve_rung(datum/ai_controller/controller, rung)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	var/area/goal = mule.auto_goal_area
	switch(rung)
		if(MULE_RUNG_HOME)
			var/home_tag = controller.blackboard[BB_MULEBOT_HOME_BEACON]
			dest_name = home_tag
			var/obj/machinery/navbeacon/home = mule_custom_find_beacon(home_tag, mule.z)
			if(!home || mule.load || (mule.mulebot_delivery_flags & MULEBOT_AUTO_PICKUP_MODE))
				return home
			mule.parking_target = mule_custom_parking(mule, home)
			return mule.parking_target || home

		if(MULE_RUNG_BEACON)
			if(!mule.auto_deliver)
				var/dest_tag = controller.blackboard[BB_MULEBOT_DESTINATION_BEACON]
				dest_name = dest_tag
				var/obj/machinery/navbeacon/beacon = mule_custom_find_beacon(dest_tag, mule.z)
				if(!beacon)
					last_reason = MULE_REASON_LOST
				return beacon
			dest_name = mule.get_destination_name()
			var/found_one = FALSE
			for(var/obj/machinery/navbeacon/beacon as anything in GLOB.deliverybeacons)
				if(beacon.z != mule.z)
					continue
				// Some beacons sit just outside the department, across its receiving window.
				var/turf/drop = get_step(beacon, mule_custom_beacon_dir(beacon))
				if(!drop || !istype(get_area(drop), goal))
					continue
				found_one = TRUE
				if(mule_custom_drop_clear(drop, beacon))
					return beacon
			last_reason = found_one ? MULE_REASON_NO_DROP : MULE_REASON_LOST
			return null

		if(MULE_RUNG_ROOM)
			var/turf/best
			var/best_dist = INFINITY
			var/list/rooms = get_area_turfs(goal, mule.z)
			if(goal == /area/station/engineering)
				rooms = get_area_turfs(/area/station/engineering/main, mule.z) + get_area_turfs(/area/station/engineering/lobby, mule.z)
			for(var/turf/open/floor/spot in rooms)
				var/score = mule_custom_drop_spot_score(spot, mule)
				if(!isnull(score) && score < best_dist)
					best = spot
					best_dist = score
			if(!best)
				last_reason = MULE_REASON_NO_DROP
			return best

		if(MULE_RUNG_DOOR)
			var/datum/job_department/dept = mule_custom_find_department(GLOB.areas_by_type[goal])
			// The door of the room the crate is for, or the department's front rooms, before any door of the department.
			// Snapshot 81: engineering crates on Delta went to the tech storage door, the nearest engineering door to the bay.
			var/list/front_rooms = list(goal) | (dept?.department_delivery_areas || list())
			var/turf/best = mule_custom_door_drop(mule, front_rooms)
			if(best)
				return best
			var/family = dept?.primary_work_area || goal
			var/best_dist = INFINITY
			for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/airlock))
				if(door.z != mule.z)
					continue
				var/area/door_area = get_area(door)
				if(!ispath(door_area?.type, family))
					continue
				for(var/direction in GLOB.cardinals)
					var/turf/open/floor/outside = get_step(door, direction)
					if(!istype(outside))
						continue
					var/area/outside_area = get_area(outside)
					if(!ispath(outside_area?.type, /area/station/hallway))
						continue
					if(outside.is_blocked_turf(exclude_mobs = TRUE) || (locate(/obj/structure/closet) in outside))
						continue
					var/dist = get_dist(mule, outside)
					if(dist < best_dist)
						best = outside
						best_dist = dist
			if(!best)
				last_reason = MULE_REASON_LOST
			return best

	return null

/// The hallway tile outside the nearest airlock into one of these rooms, or null
/proc/mule_custom_door_drop(mob/living/basic/bot/mulebot/custom/mule, list/room_types)
	var/turf/best
	var/best_dist = INFINITY
	for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/airlock))
		if(door.z != mule.z)
			continue
		var/area/door_area = get_area(door)
		if(!is_path_in_list(door_area?.type, room_types))
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/open/outside = get_step(door, direction)
			if(!istype(outside) || isspaceturf(outside) || isgroundlessturf(outside))
				continue
			var/area/outside_area = get_area(outside)
			if(!ispath(outside_area?.type, /area/station/hallway))
				continue
			if(outside.is_blocked_turf(exclude_mobs = TRUE) || (locate(/obj/structure/closet) in outside))
				continue
			var/dist = get_dist(mule, outside)
			if(dist < best_dist)
				best = outside
				best_dist = dist
	return best

/**
 * Whether a crate can be pushed onto the drop square from the beacon. Only what stands on the edge facing the beacon is
 * in the way: a windoor or window on any other edge leaves the square open to the crate. Snapshot 147: Meta's
 * engineering drop square has a window along its south edge, the square read as blocked, and crates went to the
 * tech storage door instead.
 */
/// How far a dropped crate stays from the station's power storage, in tiles
#define MULE_POWER_STORAGE_CLEARANCE 3

/**
 * Scores a floor tile as a place to leave a crate inside a room: lower is better, null if it should not be used.
 * Tiles marked with a delivery, bot or box decal come first. Tiles near an SMES or its terminal are never used,
 * because on Meta and Delta the SMES bank shares Engineering's main area and crates ended up blocking it.
 */
/proc/mule_custom_drop_spot_score(turf/open/floor/spot, atom/from)
	if(spot.is_blocked_turf(exclude_mobs = TRUE) || (locate(/obj/structure/closet) in spot))
		return null
	for(var/obj/machinery/power/smes/battery in range(MULE_POWER_STORAGE_CLEARANCE, spot))
		return null
	for(var/obj/machinery/power/terminal/terminal in range(MULE_POWER_STORAGE_CLEARANCE, spot))
		if(istype(terminal.master, /obj/machinery/power/smes))
			return null
	var/score = get_dist(from, spot)
	if(turf_is_cargo_bay(spot))
		score -= 1000
	return score

#undef MULE_POWER_STORAGE_CLEARANCE

/proc/mule_custom_drop_clear(turf/drop, obj/machinery/navbeacon/beacon)
	if(!drop || (locate(/obj/structure/closet) in drop))
		return FALSE
	var/list/borders = list()
	for(var/atom/movable/border in drop)
		if((border.flags_1 & ON_BORDER_1) && border.dir != get_dir(drop, beacon))
			borders += border
	return !drop.is_blocked_turf(exclude_mobs = TRUE, ignore_atoms = borders)

/proc/mule_custom_find_beacon(beacon_tag, z_level)
	if(!beacon_tag)
		return null
	for(var/obj/machinery/navbeacon/beacon as anything in GLOB.deliverybeacons)
		if(beacon.location != beacon_tag)
			continue
		if(beacon.z == z_level)
			return beacon
	return null

/proc/mule_custom_beacon_dir(obj/machinery/navbeacon/beacon)
	var/load_direction = beacon.codes[NAVBEACON_DELIVERY_DIRECTION]
	if(!load_direction)
		return beacon.dir
	return text2num(load_direction)

// ---- Driving ----

/datum/bt_node/ai_behavior/mule_custom_job/proc/tick_move(datum/ai_controller/controller)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	if(QDELETED(current_target))
		state = JOB_STATE_PLAN
		return AI_BEHAVIOR_DELAY
	if(get_turf(mule) == get_turf(current_target))
		return arrive(controller)

	var/turf/here = get_turf(mule)
	if(here != last_turf)
		last_turf = here
		last_move_time = world.time
		mule.note_trip_step()
		// Moving again only counts once we are clear of where we got stuck, so one shuffle is no false all-clear
		if(called_for_help && mule.trip_freed())
			called_for_help = FALSE
			stuck_since = 0
			mule.job_status = going_home ? "Returning" : "Delivering to [dest_name]"
			mule.trip.stuck_announced = FALSE
			INVOKE_ASYNC(mule, TYPE_PROC_REF(/mob/living/basic/bot/mulebot/custom, mule_say), MULE_LINE_FREED)

	if(movement_failed || world.time - last_move_time > MULE_STUCK_TIME)
		enter_stuck(controller, MULE_REASON_BLOCKED)
		return AI_BEHAVIOR_DELAY

	if(!controller.ai_movement.moving_controllers[controller])
		controller.ai_movement.start_moving_towards(controller, current_target, 0)
	return AI_BEHAVIOR_DELAY

/datum/bt_node/ai_behavior/mule_custom_job/proc/enter_stuck(datum/ai_controller/controller, reason)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	controller.ai_movement.stop_moving_towards(controller)
	movement_failed = FALSE
	state = JOB_STATE_STUCK
	next_retry = world.time + MULE_RETRY_TIME
	mule.job_status = "Stuck: [reason]"
	if(!called_for_help)
		called_for_help = TRUE
		if(!stuck_since)
			stuck_since = world.time
		next_ping = world.time + MULE_PING_TIME
		// Said once until we are properly moving again, however many routes we try in between
		if(!mule.trip?.stuck_announced)
			if(mule.trip)
				mule.trip.stuck_announced = TRUE
				mule.trip.stuck_turf = get_turf(mule)
			mule.buzz(MULEBOT_MOOD_ANNOYED)
			INVOKE_ASYNC(mule, TYPE_PROC_REF(/mob/living/basic/bot/mulebot/custom, mule_say), MULE_LINE_STUCK, dest_name, reason)

/datum/bt_node/ai_behavior/mule_custom_job/proc/tick_stuck(datum/ai_controller/controller)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	if(!going_home && world.time - stuck_since > MULE_GIVE_UP_TIME)
		return give_up(controller, MULE_REASON_BLOCKED)
	if(world.time >= next_ping)
		next_ping = world.time + (going_home ? MULE_PING_TIME * 2 : MULE_PING_TIME)
		if(mule.trip && mule.trip.pings < MULE_MAX_PINGS)
			mule.trip.pings++
			INVOKE_ASYNC(mule, TYPE_PROC_REF(/mob/living/basic/bot/mulebot/custom, mule_say), MULE_LINE_STILL_STUCK)
	if(world.time >= next_retry)
		// Try again. If the route is gone entirely, start_plan moves us down to the next rung.
		state = JOB_STATE_PLAN
	return AI_BEHAVIOR_DELAY

/// Nothing left to try
/datum/bt_node/ai_behavior/mule_custom_job/proc/out_of_rungs(datum/ai_controller/controller)
	if(going_home)
		// Can't get home either. Park, keep asking for help, and keep retrying.
		rung_index = 1
		enter_stuck(controller, last_reason || MULE_REASON_LOST)
		return AI_BEHAVIOR_DELAY
	if(last_reason != MULE_REASON_LOST)
		return give_up(controller, last_reason)
	// No route at all. Find out if it's a locked door or a truly missing route, so the radio call is useful.
	diagnose(controller)
	return AI_BEHAVIOR_DELAY

/datum/bt_node/ai_behavior/mule_custom_job/proc/diagnose(datum/ai_controller/controller)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	var/atom/probe = mule.auto_goal_area ? mule_custom_any_turf(mule.auto_goal_area, mule.z) : mule_custom_find_beacon(controller.blackboard[BB_MULEBOT_DESTINATION_BEACON], mule.z)
	if(!probe)
		give_up(controller, MULE_REASON_LOST)
		return
	var/token = ++plan_token
	state = JOB_STATE_DIAGNOSE
	var/started = SSpathfinder.pathfind(mule, probe, MULE_MAX_ROUTE, 0, REGION_ACCESS_ALL_STATION, TRUE, null, TRUE, DIAGONAL_REMOVE_ALL, list(CALLBACK(src, PROC_REF(on_diagnose_done), token)))
	if(!started && token == plan_token)
		on_diagnose_done(token, list())

/datum/bt_node/ai_behavior/mule_custom_job/proc/on_diagnose_done(token, list/path)
	if(token != plan_token || !running || state != JOB_STATE_DIAGNOSE)
		return
	give_up(owning_controller, length(path) ? MULE_REASON_ACCESS : MULE_REASON_LOST)

/proc/mule_custom_any_turf(area_type, z_level)
	for(var/turf/open/floor/spot in get_area_turfs(area_type, z_level))
		return spot
	return null

// ---- Arriving ----

/datum/bt_node/ai_behavior/mule_custom_job/proc/arrive(datum/ai_controller/controller)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	controller.ai_movement.stop_moving_towards(controller)
	var/rung = current_rung()

	if(rung == MULE_RUNG_HOME)
		try_pickup(mule, current_target)
		// Back at home base only if we went somewhere
		if(mule.trip?.left_origin)
			mule.buzz(MULEBOT_MOOD_CHIME)
			INVOKE_ASYNC(mule, TYPE_PROC_REF(/mob/living/basic/bot/mulebot/custom, mule_say), MULE_LINE_HOME)
			mule.end_trip("back home")
		else
			mule.end_trip("already home")
		mule.bot_reset()
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

	if(mule.load)
		mule.buzz(MULEBOT_MOOD_CHIME)
		var/drop_dir = istype(current_target, /obj/machinery/navbeacon) ? mule_custom_beacon_dir(current_target) : null
		var/line = MULE_LINE_ARRIVED
		switch(rung)
			if(MULE_RUNG_ROOM)
				line = MULE_LINE_ROOM_DROP
			if(MULE_RUNG_DOOR)
				line = MULE_LINE_DOOR_DROP
		// Say it before unloading so {cargo} still has a name. INVOKE_ASYNC runs the line right away.
		INVOKE_ASYNC(mule, TYPE_PROC_REF(/mob/living/basic/bot/mulebot/custom, mule_say), line, dest_name)
		unload_keeping_pass(mule, drop_dir)
		if(mule.trip)
			mule.trip.cargo = null
			mule.trip.destination = mule.ai_controller.blackboard[BB_MULEBOT_HOME_BEACON]
	else
		try_pickup(mule, current_target)

	head_home(controller, current_target)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/// Unloading sets the mule idle, which revokes its pass. We still need the pass to leave.
/datum/bt_node/ai_behavior/mule_custom_job/proc/unload_keeping_pass(mob/living/basic/bot/mulebot/custom/mule, drop_dir)
	var/list/kept_pass = mule.trip_pass.Copy()
	var/list/kept_borrowed = mule.borrowed_access.Copy()
	mule.unload(drop_dir)
	mule.trip_pass = kept_pass
	mule.borrowed_access = kept_borrowed
	mule.apply_trip_access()

/mob/living/basic/bot/mulebot/custom
	/// Reserved for the homeward leg only, including the time spent pathfinding.
	var/turf/parking_target

/// Empty bots share a home beacon. Spread along clear floor without blocking a doorway or delivery square.
/proc/mule_custom_parking(mob/living/basic/bot/mulebot/custom/mule, obj/machinery/navbeacon/home)
	var/turf/best
	var/best_score = INFINITY
	var/list/taken = list()
	for(var/mob/living/basic/bot/mulebot/custom/returning in GLOB.bots_list)
		if(returning != mule && returning.parking_target)
			taken[returning.parking_target] = TRUE
	for(var/turf/open/floor/spot in range(5, home))
		if(taken[spot])
			continue
		if(get_area(spot) != get_area(home) || spot == get_turf(home) || spot == get_step(home, mule_custom_beacon_dir(home)))
			continue
		if(spot.is_blocked_turf() || locate(/obj/structure) in spot || locate(/obj/machinery) in spot || locate(/obj/machinery/door) in range(1, spot))
			continue
		if(amas_bay_marking(spot) || locate(/mob/living) in spot)
			continue
		var/score = get_dist(home, spot)
		for(var/mob/living/basic/bot/mulebot/other in range(1, spot))
			if(other != mule)
				score += 5
		if(score < best_score)
			best = spot
			best_score = score
	return best

/// Stock auto-pickup: grab a crate from the beacon's load spot
/datum/bt_node/ai_behavior/mule_custom_job/proc/try_pickup(mob/living/basic/bot/mulebot/custom/mule, atom/spot)
	if(mule.load || !(mule.mulebot_delivery_flags & MULEBOT_AUTO_PICKUP_MODE) || !istype(spot, /obj/machinery/navbeacon))
		return
	var/turf/pickup_turf = get_step(mule.loc, mule_custom_beacon_dir(spot))
	var/atom/movable/to_load
	if(mule.wires.is_cut(WIRE_LOADCHECK))
		for(var/atom/movable/thing in pickup_turf)
			if(!thing.anchored)
				to_load = thing
				break
	else
		to_load = locate(/obj/structure/closet/crate) in pickup_turf
	if(to_load?.Adjacent(mule))
		mule.load(to_load)
		if(mule.mulebot_delivery_flags & MULEBOT_REPORT_DELIVERY_MODE)
			mule.speak("Now loading [mule.load] at [RUNECHAT_BOLD("[get_area_name(mule)]")].", mule.radio_channel)

/// Ends a delivery: go home if we're set to, otherwise go idle
/datum/bt_node/ai_behavior/mule_custom_job/proc/head_home(datum/ai_controller/controller, atom/current_spot)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	var/home_tag = controller.blackboard[BB_MULEBOT_HOME_BEACON]
	var/obj/machinery/navbeacon/here_beacon = current_spot
	var/already_home = istype(here_beacon) && here_beacon.location == home_tag
	if((mule.mulebot_delivery_flags & MULEBOT_RETURN_MODE) && home_tag && !already_home)
		var/list/kept_pass = mule.trip_pass.Copy()
		mule.auto_deliver = FALSE
		mule.update_bot_mode(new_mode = BOT_GO_HOME)
		mule.trip_pass = kept_pass
		mule.apply_trip_access()
		return
	mule.end_trip("done")
	mule.bot_reset()

/datum/bt_node/ai_behavior/mule_custom_job/proc/give_up(datum/ai_controller/controller, reason)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	// No failed delivery for a trip nobody gave us
	if(mule.trip && !mule.trip.assigned())
		mule.end_trip("nothing was assigned")
		mule.clear_stale_destination()
		mule.bot_reset()
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	mule.buzz(MULEBOT_MOOD_SIGH)
	INVOKE_ASYNC(mule, TYPE_PROC_REF(/mob/living/basic/bot/mulebot/custom, mule_say), MULE_LINE_GIVE_UP, dest_name, reason)
	mule.clear_stale_destination()
	if(mule.trip)
		mule.trip.destination = controller.blackboard[BB_MULEBOT_HOME_BEACON]
	var/home_tag = controller.blackboard[BB_MULEBOT_HOME_BEACON]
	if(home_tag)
		var/list/kept_pass = mule.trip_pass.Copy()
		mule.auto_deliver = FALSE
		mule.update_bot_mode(new_mode = BOT_GO_HOME)
		mule.trip_pass = kept_pass
		mule.apply_trip_access()
	else
		mule.end_trip("gave up: [reason]")
		mule.bot_reset()
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

#undef JOB_STATE_PLAN
#undef JOB_STATE_PLANNING
#undef JOB_STATE_DIAGNOSE
#undef JOB_STATE_MOVE
#undef JOB_STATE_STUCK
#undef MULE_STUCK_TIME
#undef MULE_RETRY_TIME
#undef MULE_PING_TIME
#undef MULE_GIVE_UP_TIME
#undef MULE_MAX_ROUTE
