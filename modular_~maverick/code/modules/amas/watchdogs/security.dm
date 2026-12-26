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
	roundstart_bodies = 2
	max_bodies = 3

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
	var/wanted_text = wanted ? ", [wanted] wanted [wanted == 1 ? "person" : "people"] at large" : ""
	var/officers = amas_officers_on_duty()
	// Someone out killing people needs more than one officer. Round 70: Aeri walked the station on four stars for
	// nine minutes while the only officer standing was one already down in crit.
	var/needed = amas_officers_needed()
	if(officers >= needed)
		status_text = "[officers] AMAS [officers == 1 ? "officer" : "officers"] on duty[wanted_text]"
		return 1
	status_text = officers ? "[officers] of [needed] AMAS officers needed on duty[wanted_text]" : "No security on duty[wanted_text]"
	return officers / needed

/**
 * While someone violent is at large the call goes out fast and brings more officers. Otherwise a lost officer is
 * replaced at the usual pace, so a quiet round does not fill up with security.
 */
/datum/amas_watchdog/security/evaluate()
	var/violent = amas_violent_threat()
	grace_period = violent ? AMAS_SECURITY_VIOLENT_GRACE : initial(grace_period)
	max_bodies = violent ? AMAS_SECURITY_VIOLENT_MAX : initial(max_bodies)
	if(violent && next_extra_dispatch > world.time + grace_period)
		next_extra_dispatch = world.time + grace_period
	return ..()

/// The worst stars on anyone violent at large right now, or 0
/proc/amas_violent_threat()
	. = 0
	for(var/datum/amas_wanted/entry as anything in SSamas.wanted)
		if(!entry.active || entry.jailed || entry.stars < AMAS_ASSAULT_STARS_MAX)
			continue
		var/mob/living/person = entry.get_person()
		if(person && amas_is_neutralized(person))
			continue
		. = max(., entry.stars)

/// How many AMAS officers security wants on duty: one for a quiet station, more while someone violent is at large
/proc/amas_officers_needed()
	var/stars = amas_violent_threat()
	if(!stars)
		return 1
	return min(AMAS_SECURITY_VIOLENT_MAX, stars - 1)

/// AMAS security bodies keeping the peace right now: up and able, not leaving, not emagged, not in for repairs, and not a MaxTac squad passing through
/proc/amas_officers_on_duty()
	. = 0
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(!istype(brain, /datum/amas_brain/security) || istype(brain, /datum/amas_brain/security/enforcer))
			continue
		if(QDELETED(brain.body) || brain.body.stat != STABLE || brain.leaving || brain.emag_master_ref)
			continue
		// An officer down for the count, or waiting in Robotics or the brig infirmary to be fixed, keeps no peace
		if(HAS_TRAIT(brain.body, TRAIT_INCAPACITATED) || istype(brain.current_task, /datum/amas_task/seek_repair) || istype(brain.current_task, /datum/amas_task/report_for_repairs))
			continue
		.++

/// Watches for hurt officers and prisoners in security, and dead criminals and officers lying out, and sends a brig physician. Stands down while a player brig physician is aboard.
/datum/amas_watchdog/brig_medical
	name = "Brig medical"
	dispatch_job = /datum/job/security_medic
	dispatch_automaton_brain = /datum/amas_brain/paramedic/brig_physician
	grace_period = 2 MINUTES

/datum/amas_watchdog/brig_medical/measure()
	if(SSamas.job_has_players(list(/datum/job/security_medic)))
		status_text = "A brig physician is on duty"
		return 1
	var/patients = length(amas_brig_patients())
	var/bodies = 0
	for(var/mob/living/carbon/human/body as anything in amas_dead_crew())
		if(!amas_leave_dead(body) && (amas_is_criminal(body) || amas_is_officer(body)))
			bodies++
	var/hurt_officers = 0
	for(var/mob/living/body as anything in SSamas.automatons + SSamas.units)
		if(istype(SSamas.brain_of(body), /datum/amas_brain/security) && body.stat != DEAD && body.health < body.maxHealth * AMAS_SEC_REPORT_HEALTH)
			hurt_officers++
	var/total = patients + bodies + hurt_officers
	status_text = total ? "[patients] to treat, [bodies] to revive, [hurt_officers] hurt officers" : "Security is in one piece"
	return total ? 0 : 1
