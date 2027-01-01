/**
 * Crew antagonist events only pick station crew. Aeri, Dec 31: her ERT officer was offered a spy role. The candidate list
 * goes by the crew manifest, and a player who joined as crew and later took an ERT body still had their crew record,
 * so the event offered the role to the ERT body. Anyone now on an outside team, or in a body with no station job, is left out.
 */
/datum/round_event_control/antagonist/get_candidates()
	. = ..()
	if(!islist(.))
		return
	var/list/candidates = .
	for(var/mob/candidate as anything in candidates.Copy())
		if(amas_outside_team_member(candidate))
			candidates -= candidate

/// Whether this mob is on an outside team rather than the station crew: an ERT, or a job with no place on the station
/proc/amas_outside_team_member(mob/candidate)
	var/datum/mind/mind = candidate?.mind
	if(isnull(mind))
		return FALSE
	if(mind.has_antag_datum(/datum/antagonist/ert))
		return TRUE
	var/datum/job/job = mind.assigned_role
	return job && !(job.job_flags & JOB_CREW_MEMBER)
