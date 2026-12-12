/**
 * Automaton dispatch: when a function runs short and there is no cyborg for it,
 * an automaton for the right job comes in on the arrivals shuttle like any other new hire.
 *
 * Admins can also hire and fire automatons by hand, and set a headcount AMAS keeps for a job.
 */

/// Sends an automaton for the watchdog's function. Returns the automaton, or null if none was sent.
/datum/controller/subsystem/amas/proc/dispatch_automaton(datum/amas_watchdog/watchdog)
	if(isnull(watchdog.dispatch_automaton_brain) || isnull(watchdog.dispatch_job))
		return null
	if(watchdog.has_active_body())
		return null
	var/datum/job/job = SSjob.get_job_type(watchdog.dispatch_job)
	if(isnull(job))
		return null
	var/mob/living/carbon/human/automaton = hire_automaton(job, null, watchdog, watchdog.dispatch_automaton_brain)
	if(automaton)
		log_game("AMAS: sent [automaton.real_name] ([job.title]) for [watchdog.name] ([watchdog.status_text]).")
	return automaton

/**
 * Brings an automaton aboard for a job and starts its brain.
 *
 * With no spot given, it turns up at an arrivals spot nobody can see and is announced like any new hire.
 * Returns the automaton, or null if there was nowhere to put it.
 */
/datum/controller/subsystem/amas/proc/hire_automaton(datum/job/job, turf/spot, datum/amas_watchdog/assignment, brain_type)
	var/announce = isnull(spot)
	if(isnull(spot))
		spot = pick_arrival_turf()
	if(isnull(spot))
		log_game("AMAS: wanted to bring in a [job.title], but there was no arrivals spot out of sight of the crew.")
		return null
	var/mob/living/carbon/human/automaton = create_amas_automaton(spot, job)
	brain_type ||= amas_brain_for_job(job)
	new brain_type(automaton, spot, assignment, job)
	if(announce)
		aas_config_announce(/datum/aas_config_entry/arrival, list("PERSON" = automaton.real_name, "RANK" = job.title))
	log_game("AMAS: [automaton.real_name] ([job.title]) came aboard at [AREACOORD(spot)].")
	return automaton

/// Living automatons in this job that are not on their way out
/datum/controller/subsystem/amas/proc/get_staff(job_type)
	var/list/staff = list()
	for(var/mob/living/carbon/human/automaton as anything in automatons)
		var/datum/amas_brain/brain = automatons[automaton]
		if(isnull(brain) || brain.leaving || automaton.stat == DEAD)
			continue
		var/datum/job/job = SSjob.get_job(automaton.job)
		if(job?.type == job_type)
			staff += brain
	return staff

/**
 * Keeps each job an admin set a headcount for at that headcount.
 *
 * One automaton comes or goes per job per check, so a big change takes a few checks to fill. Bodies on an admin order stay.
 */
/datum/controller/subsystem/amas/proc/keep_headcounts()
	for(var/job_type in headcount_targets)
		var/datum/job/job = SSjob.get_job_type(job_type)
		if(isnull(job))
			continue
		var/target = headcount_targets[job_type]
		var/list/staff = get_staff(job_type)
		if(length(staff) < target)
			if(can_dispatch_for(amas_job_department(job)))
				hire_automaton(job)
		else if(length(staff) > target)
			for(var/datum/amas_brain/brain as anything in staff)
				if(!brain.current_task?.ordered)
					brain.recall("headcount for [job.title] lowered to [target]")
					break

/// Sets how many automatons AMAS keeps in a job. 0 or less clears it, and AMAS goes back to staffing by need.
/datum/controller/subsystem/amas/proc/set_headcount(job_type, count)
	if(count <= 0)
		headcount_targets -= job_type
		return
	headcount_targets[job_type] = count

/**
 * A spot where a new hire would step off the shuttle that no player can see, so the automaton is simply there when someone looks.
 *
 * Crew arrive on the Interlink, which automatons cannot walk from, so they turn up in the station's arrivals hallway instead,
 * as if they just got off the ferry. Arrivals seats on the station itself are used first, for maps that have them. Null if there is no spot.
 */
/datum/controller/subsystem/amas/proc/pick_arrival_turf()
	var/list/candidates = list()
	for(var/atom/tracker as anything in SSjob.latejoin_trackers)
		var/turf/seat = get_turf(tracker)
		if(seat && is_station_level(seat.z) && is_free_arrival_turf(seat))
			candidates += seat
	if(!length(candidates))
		var/area/arrivals = GLOB.areas_by_type[/area/station/hallway/secondary/entry]
		for(var/turf/open/floor/spot in arrivals?.get_turfs_from_all_zlevels())
			if(is_station_level(spot.z) && is_free_arrival_turf(spot))
				candidates += spot
	if(length(candidates))
		return pick(candidates)
	return null

/// An open, unblocked, unwatched turf
/datum/controller/subsystem/amas/proc/is_free_arrival_turf(turf/spot)
	return !spot.is_blocked_turf(exclude_mobs = FALSE) && !amas_is_observed(spot)

/**
 * Whether a living player can see this spot.
 *
 * Automatons cheat a little, but never in front of anyone: they arrive, leave and skip ahead only where nobody is looking.
 * Ghosts and other automatons do not count.
 */
/proc/amas_is_observed(atom/spot)
	var/turf/spot_turf = get_turf(spot)
	if(isnull(spot_turf))
		return FALSE
	for(var/mob/living/viewer in viewers(world.view, spot_turf))
		if(viewer.client && viewer.stat != DEAD && !(viewer in SSamas.automatons))
			return TRUE
	return FALSE
