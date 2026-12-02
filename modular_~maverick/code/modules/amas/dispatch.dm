/**
 * Automaton dispatch: when a function runs short and there is no cyborg for it,
 * an automaton for the right job comes in on the arrivals shuttle like any other new hire.
 */

/// Sends an automaton for the watchdog's function. Returns the automaton, or null if none was sent.
/datum/controller/subsystem/amas/proc/dispatch_automaton(datum/amas_watchdog/watchdog)
	if(isnull(watchdog.dispatch_automaton_brain) || isnull(watchdog.dispatch_job))
		return null
	for(var/mob/living/carbon/human/automaton as anything in automatons)
		var/datum/amas_brain/brain = automatons[automaton]
		if(brain?.assignment == watchdog && automaton.stat != DEAD && !brain.leaving)
			return null
	var/turf/arrival = pick_arrival_turf()
	if(isnull(arrival))
		log_game("AMAS: shortfall in [watchdog.name], but there was no unwatched arrivals seat to send an automaton to.")
		return null
	var/datum/job/job = SSjob.get_job_type(watchdog.dispatch_job)
	if(isnull(job))
		return null
	var/mob/living/carbon/human/automaton = create_amas_automaton(arrival, job)
	new watchdog.dispatch_automaton_brain(automaton, arrival, watchdog)
	aas_config_announce(/datum/aas_config_entry/arrival, list("PERSON" = automaton.real_name, "RANK" = job.title))
	log_game("AMAS: sent [automaton.real_name] ([job.title]) for [watchdog.name] ([watchdog.status_text]), arriving at [AREACOORD(arrival)].")
	return automaton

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
