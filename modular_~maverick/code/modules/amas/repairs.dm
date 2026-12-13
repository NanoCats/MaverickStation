/**
 * Units look after themselves. One that has taken a beating, below half its health, stops what it is doing once the
 * fight is over and walks to Robotics, where it waits on a table or bed for the roboticist. Robotics sees a damaged
 * machine waiting and calls a roboticist if nobody is there. Security goes to the brig infirmary instead while a brig
 * physician is on duty. A unit nobody repairs for a long while gives up waiting and goes back to work.
 */
/datum/amas_brain
	/// world.time we next look at our own damage
	var/next_repair_check = 0
	/// world.time we stop waiting for repairs that never came, so we do not walk straight back
	var/repairs_skipped_until = 0

/// Sends us to Robotics when we are badly damaged and not in the middle of a fight
/datum/amas_brain/proc/check_repairs()
	if(world.time < next_repair_check || world.time < repairs_skipped_until || leaving)
		return
	next_repair_check = world.time + AMAS_REPAIR_CHECK_TIME
	if(body.health >= body.maxHealth * AMAS_SEEK_REPAIR_HEALTH || istype(src, /datum/amas_brain/robotics))
		return
	if(current_task?.ordered || istype(current_task, /datum/amas_task/seek_repair) || istype(current_task, /datum/amas_task/report_for_repairs) || istype(current_task, /datum/amas_task/recharge))
		return
	if(istype(current_task, /datum/amas_task/arrest) || istype(current_task, /datum/amas_task/cull_wildlife) || istype(current_task, /datum/amas_task/defend_self) || istype(current_task, /datum/amas_task/flee) || closest_hostile())
		return
	if(istype(src, /datum/amas_brain/security) && amas_brig_physician_on_duty(body))
		return
	var/datum/amas_task/seek_repair/repair = new(src)
	if(!repair.pick_target())
		qdel(repair)
		return
	body.say(amas_line("repairs"), forced = "AMAS repairs")
	log_activity("Badly damaged ([round(body.health / body.maxHealth * 100)]%). Going to Robotics.")
	give_task(repair)

/// Walks to Robotics and waits on a table or bed for the roboticist
/datum/amas_task/seek_repair
	name = "Getting repaired"
	continuous = TRUE
	/// When we started waiting, to give up on repairs nobody comes to do
	var/waiting_since

/datum/amas_task/seek_repair/pick_target()
	var/mob/living/body = brain.body
	var/atom/best
	var/best_score = INFINITY
	for(var/area_type in GLOB.the_station_areas)
		if(!ispath(area_type, /area/station/science/robotics))
			continue
		var/area/robotics = GLOB.areas_by_type[area_type]
		if(isnull(robotics) || !amas_in_robotics(robotics))
			continue
		for(var/turf/open/floor/spot in robotics.get_turfs_from_all_zlevels())
			if(spot.z != body.z || amas_spot_taken(spot, body, null) || !brain.is_reachable(spot))
				continue
			var/on_bed = !isnull(locate(/obj/structure/table/optable) in spot) || !isnull(locate(/obj/structure/bed) in spot)
			if(!on_bed && spot.is_blocked_turf())
				continue
			var/score = get_dist(body, spot) - (on_bed ? 20 : 0)
			if(score < best_score)
				best_score = score
				best = spot
	target = best
	return !isnull(target)

/datum/amas_task/seek_repair/still_needed()
	var/mob/living/body = brain.body
	if(QDELETED(target) || body.health >= body.maxHealth * AMAS_REPAIRED_HEALTH)
		return FALSE
	if(waiting_since && world.time - waiting_since > AMAS_REPAIR_WAIT_LIMIT)
		brain.log_activity("Nobody came to repair me. Back to work.")
		brain.repairs_skipped_until = world.time + AMAS_REPAIR_WAIT_LIMIT
		return FALSE
	return TRUE

/datum/amas_task/seek_repair/do_job(mob/living/worker)
	if(get_turf(worker) != target)
		worker.Move(target, get_dir(worker, target))
	if(isnull(waiting_since))
		waiting_since = world.time
		brain.set_doing("Waiting for repairs in [get_area_name(target, TRUE)] ([brain.get_reason()])")

/datum/amas_task/seek_repair/describe()
	return "getting repaired in [get_area_name(target, TRUE)]"

/datum/amas_task/seek_repair/brief()
	return "Getting repaired ([get_area_name(target, TRUE)])"
