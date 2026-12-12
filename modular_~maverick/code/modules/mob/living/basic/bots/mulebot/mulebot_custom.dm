/**
 * Maverick custom MULEbot.
 *
 * A MULEbot that runs Auto Deliver crates on its own: it fetches a tagged crate from the cargo
 * bay, carries it down a delivery ladder, drops it off and drives home. Mapped MULEbots are
 * swapped for this type at mapload (see the Initialize override below), so the stock type and the
 * GHOULbot easter egg stay as they are.
 *
 * Delivery ladder, first that works wins:
 * 1. a delivery navbeacon in the goal room (or, for manifest crates, in the department)
 * 2. a free spot in the goal room, the room where a departmental crate unlocks
 * 3. a hallway spot just outside the department
 * 4. back to the cargo bay, with a radio report saying why
 *
 * While carrying, the MULE holds a one-time pass: only the accesses on the crate's own lock and
 * the doors of the goal room. bot_reset() takes it away again.
 */
/// Every custom MULEbot, for cargo automatons checking whether anyone can carry a crate.
GLOBAL_LIST_EMPTY(custom_mulebots)

/mob/living/basic/bot/mulebot/custom
	desc = "A Multiple Utility Load Effector bot. This one can run Auto Deliver crates from the cargo bay on its own."
	// The swap already rolled for a GHOULbot, so this type never rolls again.
	replacement_chance = 0
	/// Where the current delivery job stands, one of the MULE_JOB_* defines.
	var/job_stage = MULE_JOB_NONE
	/// The crate this job is about.
	var/obj/structure/closet/crate/job_crate
	/// Delivery ladder stops for the current job: navbeacons or turfs, best first.
	var/list/job_stops
	/// Which stop of job_stops we are driving to.
	var/job_stop_index = 0
	/// Why the crate came back, for the radio report.
	var/job_report
	/// Accesses lent for this job only.
	var/list/pass_access
	/// Where the MULE started, used to get home when it has no home beacon.
	var/turf/home_turf
	/// TRUE while the MULE itself is closing a job, so its own bot_reset is not read as an interruption.
	var/closing_job = FALSE
	COOLDOWN_DECLARE(scan_cooldown)
	COOLDOWN_DECLARE(help_cooldown)
	COOLDOWN_DECLARE(chatter_cooldown)

/mob/living/basic/bot/mulebot/custom/Initialize(mapload, mapped_suffix, mapped_home, mapped_name)
	if(mapped_suffix)
		suffix = mapped_suffix
	if(mapped_home)
		home_destination = mapped_home
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	if(mapped_name && mapped_name != initial(name))
		name = mapped_name
	home_turf = get_turf(src)
	GLOB.custom_mulebots += src
	RegisterSignal(src, COMSIG_MOB_AI_MOVEMENT_FAILED, PROC_REF(on_movement_failed))
	RegisterSignal(src, COMSIG_BOT_RESET, PROC_REF(on_bot_reset))
	addtimer(CALLBACK(src, PROC_REF(job_tick)), 2 SECONDS, TIMER_LOOP | TIMER_DELETE_ME)

/mob/living/basic/bot/mulebot/custom/Destroy()
	GLOB.custom_mulebots -= src
	if(job_stage != MULE_JOB_NONE)
		release_crate()
	job_crate = null
	job_stops = null
	home_turf = null
	return ..()

/mob/living/basic/bot/mulebot/custom/examine(mob/user)
	. = ..()
	var/datum/component/mule_auto_delivery/tag = job_crate?.GetComponent(/datum/component/mule_auto_delivery)
	switch(job_stage)
		if(MULE_JOB_FETCH)
			. += span_notice("Its display reads: <i>picking up [job_crate].</i>")
		if(MULE_JOB_DELIVER)
			. += span_notice("Its display reads: <i>delivering to [tag ? tag.department_name : "a department"].</i>")
		if(MULE_JOB_RETURN)
			. += span_notice("Its display reads: <i>returning to the cargo bay.</i>")

// --- Speed fix ---------------------------------------------------------------------------------
// Upstream bots set the speed var on login and logout without touching the movespeed modifier,
// so the wired motor speed and the real speed can drift apart. Hacked player MULEs used to lose
// their motor speed this way. This MULE puts the wired speed back after each of those events.

/// Sets the movement speed from the motor wires.
/mob/living/basic/bot/mulebot/custom/proc/refresh_motor_speed()
	var/new_speed = 3
	if(wires?.is_cut(WIRE_MOTOR1))
		new_speed = 1
	else if(wires?.is_cut(WIRE_MOTOR2))
		new_speed = 2
	else if(client)
		new_speed = 2 // upstream gives player bots a small boost on stock motors
	set_varspeed(new_speed)

/mob/living/basic/bot/mulebot/custom/Login()
	. = ..()
	refresh_motor_speed()

/mob/living/basic/bot/mulebot/custom/Logout()
	. = ..()
	refresh_motor_speed()

/mob/living/basic/bot/mulebot/custom/hitby(atom/movable/hitting_atom, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	. = ..()
	if(!QDELETED(src))
		refresh_motor_speed()

// --- Emag ---------------------------------------------------------------------------------------

/mob/living/basic/bot/mulebot/custom/emag_act(mob/user, obj/item/card/emag/emag_card)
	. = ..()
	if(bot_access_flags & BOT_COVER_EMAGGED)
		full_hack(user)

/// An emagged MULE is fully hacked: top speed, no safeties, no cargo checks.
/mob/living/basic/bot/mulebot/custom/proc/full_hack(mob/user)
	if(job_stage != MULE_JOB_NONE)
		abort_job()
	for(var/wire in list(WIRE_LOADCHECK, WIRE_AVOIDANCE, WIRE_MOTOR1))
		if(!wires.is_cut(wire))
			wires.cut(wire, user)
	if(wires.is_cut(WIRE_MOTOR2)) // both motor wires cut means no motor at all
		wires.cut(WIRE_MOTOR2, user)
	refresh_motor_speed()
	update_appearance()
	audible_message(span_danger("[src]'s motors let out a wild whine!"))

// --- Job loop -----------------------------------------------------------------------------------

/// Returns TRUE if this MULE may take or keep an Auto Deliver job.
/mob/living/basic/bot/mulebot/custom/proc/can_run_jobs()
	if(stat == DEAD || client || mind || paicard)
		return FALSE
	if(!(bot_mode_flags & BOT_MODE_ON) || (bot_access_flags & BOT_COVER_EMAGGED) || !has_power())
		return FALSE
	return TRUE

/// Runs every two seconds: looks for work when idle, and keeps a running job on track.
/mob/living/basic/bot/mulebot/custom/proc/job_tick()
	if(QDELETED(src))
		return
	if(!can_run_jobs())
		if(job_stage != MULE_JOB_NONE)
			abort_job()
		return
	switch(job_stage)
		if(MULE_JOB_NONE)
			if(mode != BOT_IDLE || load || !COOLDOWN_FINISHED(src, scan_cooldown))
				return
			COOLDOWN_START(src, scan_cooldown, MULE_JOB_SCAN_COOLDOWN)
			var/obj/structure/closet/crate/crate = find_job_crate()
			if(crate)
				start_job(crate)
		if(MULE_JOB_FETCH)
			if(QDELETED(job_crate) || job_crate.opened || !isturf(job_crate.loc) || !job_crate.GetComponent(/datum/component/mule_auto_delivery))
				abort_job()
				return
			var/atom/target = ai_controller.blackboard[BB_MULEBOT_TRAVEL_TARGET]
			if(isnull(target) || get_dist(target, job_crate) > 1) // someone moved the crate
				var/turf/spot = get_fetch_spot(job_crate)
				if(isnull(spot))
					abort_job(MULE_CRATE_RETRY_DELAY)
					return
				set_travel(spot)
		if(MULE_JOB_DELIVER, MULE_JOB_RETURN)
			if(isnull(ai_controller.blackboard[BB_MULEBOT_TRAVEL_TARGET]))
				resume_travel()

/// Finds the nearest Auto Deliver crate in the cargo bay (or on the docked supply shuttle) that no other MULE is working on.
/mob/living/basic/bot/mulebot/custom/proc/find_job_crate()
	var/obj/structure/closet/crate/best
	var/best_dist = INFINITY
	for(var/obj/structure/closet/crate/crate as anything in GLOB.mule_auto_delivery_crates)
		if(crate.opened || !isturf(crate.loc) || crate.z != z || crate.anchored)
			continue
		if(!mule_in_pickup_area(crate))
			continue
		var/datum/component/mule_auto_delivery/tag = crate.GetComponent(/datum/component/mule_auto_delivery)
		if(!tag?.is_available() || (locate(/mob) in crate))
			continue
		var/dist = get_dist(src, crate)
		if(dist < best_dist)
			best = crate
			best_dist = dist
	return best

/// Claims a crate and drives to it. Returns TRUE if the job started.
/mob/living/basic/bot/mulebot/custom/proc/start_job(obj/structure/closet/crate/crate)
	var/datum/component/mule_auto_delivery/tag = crate.GetComponent(/datum/component/mule_auto_delivery)
	if(isnull(tag))
		return FALSE
	var/turf/spot = get_fetch_spot(crate)
	if(isnull(spot))
		tag.release(MULE_CRATE_RETRY_DELAY)
		return FALSE
	tag.claim(src)
	job_crate = crate
	job_stage = MULE_JOB_FETCH
	job_report = null
	RegisterSignal(crate, COMSIG_QDELETING, PROC_REF(on_crate_deleted))
	update_bot_mode(new_mode = BOT_DELIVER)
	set_travel(spot)
	chatter(pick("I'm on the case!", "Ooh, a package!", "Special delivery, coming up!", "Leave it to me!"))
	return TRUE

/// A free floor tile next to the crate that the MULE can stop on, nearest first.
/mob/living/basic/bot/mulebot/custom/proc/get_fetch_spot(obj/structure/closet/crate/crate)
	var/turf/best
	var/best_dist = INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/spot = get_step(crate, direction)
		if(!mule_spot_is_free(spot))
			continue
		var/dist = get_dist(src, spot)
		if(dist < best_dist)
			best = spot
			best_dist = dist
	return best

/// Returns TRUE if a MULE can stop on this turf and drop a crate there.
/mob/living/basic/bot/mulebot/custom/proc/mule_spot_is_free(turf/spot)
	if(!isopenturf(spot) || isspaceturf(spot) || isgroundlessturf(spot))
		return FALSE
	if(spot == get_turf(src))
		return TRUE
	if(locate(/obj/machinery/door) in spot)
		return FALSE
	return !spot.is_blocked_turf(exclude_mobs = TRUE, source_atom = src)

/mob/living/basic/bot/mulebot/custom/proc/set_travel(atom/target)
	ai_controller.set_blackboard_key(BB_MULEBOT_TRAVEL_TARGET, target)

/// Puts the current stop back as the travel target, after something cleared it.
/mob/living/basic/bot/mulebot/custom/proc/resume_travel()
	if(job_stage == MULE_JOB_RETURN)
		set_travel(get_home_target())
		return
	if(job_stop_index > 0 && job_stop_index <= length(job_stops))
		var/atom/stop = job_stops[job_stop_index]
		if(!QDELETED(stop))
			set_travel(stop)
			return
	next_stop()

/// Called by the delivery behaviour when the MULE reaches its travel target during a job.
/mob/living/basic/bot/mulebot/custom/proc/on_job_arrival()
	switch(job_stage)
		if(MULE_JOB_FETCH)
			arrive_at_crate()
		if(MULE_JOB_DELIVER)
			arrive_at_stop()
		if(MULE_JOB_RETURN)
			arrive_home()

/mob/living/basic/bot/mulebot/custom/proc/arrive_at_crate()
	if(QDELETED(job_crate) || job_crate.opened || !job_crate.Adjacent(src))
		abort_job()
		return
	load(job_crate)
	if(load != job_crate)
		abort_job(MULE_CRATE_RETRY_DELAY)
		return
	var/datum/component/mule_auto_delivery/tag = job_crate.GetComponent(/datum/component/mule_auto_delivery)
	if(isnull(tag))
		abort_job()
		return
	job_stage = MULE_JOB_DELIVER
	grant_pass(tag)
	build_stops(tag)
	job_stop_index = 0
	next_stop()

/// Drives to the next rung of the delivery ladder, or gives up and heads home.
/mob/living/basic/bot/mulebot/custom/proc/next_stop()
	job_stop_index++
	if(job_stop_index > length(job_stops))
		give_up_delivery()
		return
	update_bot_mode(new_mode = BOT_DELIVER)
	set_travel(job_stops[job_stop_index])

/mob/living/basic/bot/mulebot/custom/proc/arrive_at_stop()
	if(isnull(load))
		start_return()
		return
	var/atom/stop = job_stops[job_stop_index]
	var/drop_dir
	if(istype(stop, /obj/machinery/navbeacon))
		var/obj/machinery/navbeacon/beacon = stop
		drop_dir = text2num(beacon.codes[NAVBEACON_DELIVERY_DIRECTION]) || beacon.dir
	var/datum/component/mule_auto_delivery/tag = job_crate?.GetComponent(/datum/component/mule_auto_delivery)
	var/crate_name = load.name
	unload(drop_dir)
	if(tag)
		tag.enabled = FALSE
		tag.release()
	buzz(MULEBOT_MOOD_CHIME)
	speak("Delivered [crate_name] to [RUNECHAT_BOLD("[get_area_name(src)]")][tag ? " for [tag.department_name]" : ""].", radio_channel)
	start_return()

/// The ladder ran out: tell cargo why and bring the crate back.
/mob/living/basic/bot/mulebot/custom/proc/give_up_delivery()
	var/datum/component/mule_auto_delivery/tag = job_crate?.GetComponent(/datum/component/mule_auto_delivery)
	var/department = tag ? tag.department_name : "the department"
	job_report = length(job_stops) ? "no open way into [department]" : "no drop-off spot found for [department]"
	buzz(MULEBOT_MOOD_SIGH)
	speak("Could not deliver [load ? load.name : "the crate"]: [job_report]. Bringing it back to the cargo bay.", radio_channel)
	start_return()

/mob/living/basic/bot/mulebot/custom/proc/start_return()
	job_stage = MULE_JOB_RETURN
	update_bot_mode(new_mode = BOT_GO_HOME)
	set_travel(get_home_target())

/// The home navbeacon if the MULE has one, otherwise the tile it started on.
/mob/living/basic/bot/mulebot/custom/proc/get_home_target()
	var/home_tag = ai_controller.blackboard[BB_MULEBOT_HOME_BEACON]
	if(home_tag)
		for(var/obj/machinery/navbeacon/beacon as anything in GLOB.deliverybeacons)
			if(beacon.location == home_tag && beacon.z == z)
				return beacon
	return home_turf || get_turf(src)

/mob/living/basic/bot/mulebot/custom/proc/arrive_home()
	if(load)
		var/crate_name = load.name
		unload()
		release_crate(MULE_CRATE_RETRY_DELAY)
		speak("Returned [crate_name] to [RUNECHAT_BOLD("[get_area_name(src)]")]. Reason: [job_report || "the delivery was stopped"].", radio_channel)
	else
		chatter(pick("Back to base!", "Another job well done!", "Ready for the next one!"))
	close_job()

// --- Ladder and pass ----------------------------------------------------------------------------

/// Builds the delivery ladder for a crate.
/mob/living/basic/bot/mulebot/custom/proc/build_stops(datum/component/mule_auto_delivery/tag)
	job_stops = list()
	var/area/goal = tag.get_goal_area()
	if(isnull(goal))
		return
	// 1. Delivery beacons. A departmental crate only unlocks in its goal room, so only beacons there count.
	var/list/goal_beacons = list()
	var/list/department_beacons = list()
	for(var/obj/machinery/navbeacon/beacon as anything in GLOB.deliverybeacons)
		if(beacon.z != z)
			continue
		var/area/beacon_area = get_area(beacon)
		if(beacon_area.type == tag.goal_area_type)
			goal_beacons += beacon
		else if(tag.needs_manifest && (beacon_area.type in tag.department_area_types))
			department_beacons += beacon
	job_stops += goal_beacons
	job_stops += department_beacons
	// 2. A free spot in the goal room, nearest the MULE so it stays near the entrance.
	var/turf/room_spot = find_room_spot(goal)
	if(room_spot)
		job_stops += room_spot
	// 3. A hallway spot just outside the department.
	var/turf/hall_spot = find_hallway_spot(goal, room_spot)
	if(hall_spot)
		job_stops += hall_spot

/mob/living/basic/bot/mulebot/custom/proc/find_room_spot(area/goal)
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/spot as anything in goal.get_turfs_by_zlevel(z))
		if(!mule_spot_is_free(spot) || spot == get_turf(src))
			continue
		var/dist = get_dist(src, spot)
		if(dist < best_dist)
			best = spot
			best_dist = dist
	return best

/mob/living/basic/bot/mulebot/custom/proc/find_hallway_spot(area/goal, turf/centre)
	if(isnull(centre))
		var/list/goal_turfs = goal.get_turfs_by_zlevel(z)
		if(!length(goal_turfs))
			return null
		centre = goal_turfs[1]
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/spot as anything in RANGE_TURFS(MULE_HALLWAY_SEARCH_RANGE, centre))
		if(!istype(get_area(spot), /area/station/hallway) || !mule_spot_is_free(spot))
			continue
		var/dist = get_dist(centre, spot)
		if(dist < best_dist)
			best = spot
			best_dist = dist
	return best

/// Lends the MULE only what it needs for this crate: the crate's own lock and the doors of the department rooms.
/mob/living/basic/bot/mulebot/custom/proc/grant_pass(datum/component/mule_auto_delivery/tag)
	var/static/list/never_lend = list(ACCESS_ARMORY, ACCESS_CAPTAIN, ACCESS_AI_UPLOAD, ACCESS_VAULT, ACCESS_HOS)
	var/list/pass = list()
	if(job_crate)
		pass |= job_crate.req_access || list()
		pass |= job_crate.req_one_access || list()
	var/list/seen_doors = list()
	for(var/area_type in list(tag.goal_area_type) + tag.department_area_types)
		var/area/room = GLOB.areas_by_type[area_type]
		if(isnull(room))
			continue
		for(var/turf/room_turf as anything in room.get_turfs_by_zlevel(z))
			for(var/turf/check as anything in list(room_turf) + get_adjacent_open_turfs(room_turf))
				for(var/obj/machinery/door/airlock/door in check)
					if(seen_doors[door])
						continue
					seen_doors[door] = TRUE
					pass |= door.req_access || list()
					pass |= door.req_one_access || list()
	pass -= never_lend
	pass -= access_card.access
	pass -= null
	pass_access = pass
	// Straight onto the list: the simple bot card has no wildcard slots for department access,
	// and bot_reset() rebuilds the list from initial_access afterwards anyway.
	access_card.access |= pass

/// Lets go of the crate's claim so another MULE can try it, optionally after a delay.
/mob/living/basic/bot/mulebot/custom/proc/release_crate(skip_for = 0)
	if(isnull(job_crate))
		return
	UnregisterSignal(job_crate, COMSIG_QDELETING)
	var/datum/component/mule_auto_delivery/tag = job_crate.GetComponent(/datum/component/mule_auto_delivery)
	tag?.release(skip_for)

/// Ends a job normally. bot_reset takes the pass away and clears the travel target.
/mob/living/basic/bot/mulebot/custom/proc/close_job()
	release_crate()
	clear_job_vars()
	closing_job = TRUE
	bot_reset()
	closing_job = FALSE

/// Ends a job early. The crate stays where it is, loaded or not.
/mob/living/basic/bot/mulebot/custom/proc/abort_job(skip_for = 0, reset = TRUE)
	release_crate(skip_for)
	clear_job_vars()
	if(reset)
		closing_job = TRUE
		bot_reset()
		closing_job = FALSE

/mob/living/basic/bot/mulebot/custom/proc/clear_job_vars()
	job_stage = MULE_JOB_NONE
	job_crate = null
	job_stops = null
	job_stop_index = 0
	pass_access = null

// --- Signals ------------------------------------------------------------------------------------

/mob/living/basic/bot/mulebot/custom/proc/on_crate_deleted(datum/source)
	SIGNAL_HANDLER
	if(source == job_crate)
		job_crate = null

/// Someone stopped, summoned or switched off the MULE: drop the job, keep any loaded crate.
/mob/living/basic/bot/mulebot/custom/proc/on_bot_reset(datum/source)
	SIGNAL_HANDLER
	if(closing_job || job_stage == MULE_JOB_NONE)
		return
	abort_job(reset = FALSE)

/mob/living/basic/bot/mulebot/custom/proc/on_movement_failed(datum/source)
	SIGNAL_HANDLER
	if(closing_job || job_stage == MULE_JOB_NONE)
		return
	INVOKE_ASYNC(src, PROC_REF(handle_movement_failed))

/mob/living/basic/bot/mulebot/custom/proc/handle_movement_failed()
	switch(job_stage)
		if(MULE_JOB_FETCH)
			abort_job(MULE_CRATE_RETRY_DELAY)
		if(MULE_JOB_DELIVER)
			next_stop()
		if(MULE_JOB_RETURN)
			call_for_help("getting back to the cargo bay")

/mob/living/basic/bot/mulebot/custom/handle_buzzing(datum/move_loop/has_target/jps/frustrations/source, frustration_counter)
	. = ..()
	if(job_stage == MULE_JOB_NONE)
		return
	if(frustration_counter >= source.maximum_frustrations)
		INVOKE_ASYNC(src, PROC_REF(call_for_help), "a blocked path")
	else if(prob(30))
		INVOKE_ASYNC(src, PROC_REF(chatter), pick("Excuse me!", "Coming through!", "Beep beep!", "Pardon me, package coming through!"))

/mob/living/basic/bot/mulebot/custom/handle_loop_movement(atom/movable/source, atom/oldloc, dir, forced)
	. = ..()
	if(mode == BOT_BLOCKED && job_stage != MULE_JOB_NONE)
		update_bot_mode(new_mode = job_stage == MULE_JOB_RETURN ? BOT_GO_HOME : BOT_DELIVER)

// --- Talking ------------------------------------------------------------------------------------

/// Radios cargo for help, at most once a minute.
/mob/living/basic/bot/mulebot/custom/proc/call_for_help(condition)
	if(!COOLDOWN_FINISHED(src, help_cooldown))
		return
	COOLDOWN_START(src, help_cooldown, MULE_HELP_COOLDOWN)
	buzz(MULEBOT_MOOD_ANNOYED)
	speak("I need help! Problem with [condition] at [RUNECHAT_BOLD("[get_area_name(src)]")]!", radio_channel)

/// Says a flavour line out loud, never on the radio.
/mob/living/basic/bot/mulebot/custom/proc/chatter(line)
	if(!COOLDOWN_FINISHED(src, chatter_cooldown))
		return
	COOLDOWN_START(src, chatter_cooldown, MULE_CHATTER_COOLDOWN)
	speak(line)

// --- Hooks into upstream ------------------------------------------------------------------------

/// Mapped stock MULEbots are swapped for the custom kind. The GHOULbot roll in the parent still happens first.
/mob/living/basic/bot/mulebot/Initialize(mapload)
	var/mapped_suffix = suffix
	var/mapped_home = home_destination
	var/mapped_name = name
	. = ..()
	if(. == INITIALIZE_HINT_QDEL || !mapload || type != /mob/living/basic/bot/mulebot)
		return
	new /mob/living/basic/bot/mulebot/custom(loc, mapped_suffix, mapped_home, mapped_name)
	return INITIALIZE_HINT_QDEL

/// A custom MULE on a job handles its own pickups and drop-offs.
/datum/bt_node/ai_behavior/handle_delivery/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/basic/bot/mulebot/custom/mule = controller.pawn
	if(istype(mule) && mule.job_stage != MULE_JOB_NONE)
		mule.on_job_arrival()
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
	return ..()
