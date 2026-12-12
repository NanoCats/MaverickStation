/**
 * Watches whether anyone keeps the peace: player security, or an AMAS officer already on duty.
 * With nobody there, AMAS sends a security cyborg or an officer automaton. At roundstart with no security players it
 * sends one straight away, so a quiet round still has someone to call.
 */
/datum/amas_watchdog/security
	name = "Security"
	dispatch_job = /datum/job/security_officer
	dispatch_automaton_brain = /datum/amas_brain/security
	dispatch_unit_model = /mob/living/silicon/robot/model/security
	dispatch_brain = /datum/amas_brain/security/unit
	unit_chance = 50
	grace_period = 5 MINUTES
	warmup = 10 MINUTES
	roundstart_staffing = TRUE

/datum/amas_watchdog/security/measure()
	if(SSamas.department_has_players(DEPARTMENT_BITFLAG_SECURITY))
		if(SSamas.security_failing())
			status_text = "Security is on duty, but trouble is going unanswered: [english_list(SSamas.unanswered_names)]"
			return 0
		status_text = "Security is on duty"
		return 1
	var/wanted = 0
	for(var/datum/amas_wanted/entry as anything in SSamas.wanted)
		if(entry.active && entry.stars >= 2)
			wanted++
	status_text = wanted ? "No security on duty, [wanted] wanted [wanted == 1 ? "person" : "people"] at large" : "No security on duty"
	return 0
