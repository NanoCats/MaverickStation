/**
 * AMAS units count as crew for the storyteller.
 *
 * Events and antagonists check the active population before they roll. On a station run mostly by automatons and cyborgs,
 * counting only people would keep nearly every event locked away. A unit counts the same way a person would: alive, and
 * for the department counts, on a station level and not in the dorms. A body someone has taken control of is already
 * counted as that player, so it is skipped here.
 */
/datum/controller/subsystem/gamemode
	/// Of active_players, how many are automatons. The rest less amas_cyborg_players are people.
	var/amas_automaton_players = 0
	/// Of active_players, how many are AMAS cyborgs
	var/amas_cyborg_players = 0
	/// Of active_crew, how many are automatons. The rest less amas_cyborg_crew are people.
	var/amas_automaton_crew = 0
	/// Of active_crew, how many are AMAS cyborgs
	var/amas_cyborg_crew = 0

/datum/controller/subsystem/gamemode/update_crew_infos()
	. = ..()
	amas_automaton_players = 0
	amas_cyborg_players = 0
	amas_automaton_crew = 0
	amas_cyborg_crew = 0
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/mob/living/body = brain.body
		if(QDELETED(body) || body.stat == DEAD || body.client)
			continue
		var/is_cyborg = iscyborg(body)
		active_players++
		if(is_cyborg)
			amas_cyborg_players++
		else
			amas_automaton_players++
		var/datum/job/role = brain.job
		if(isnull(role) || !(role.job_flags & JOB_CREW_MEMBER))
			continue
		if(engaged_role_play_check(body, station = TRUE, dorms = TRUE))
			continue
		active_crew++
		if(is_cyborg)
			amas_cyborg_crew++
		else
			amas_automaton_crew++
		if(role.departments_bitflags & DEPARTMENT_BITFLAG_COMMAND)
			head_crew++
		if(role.departments_bitflags & DEPARTMENT_BITFLAG_ENGINEERING)
			eng_crew++
		if(role.departments_bitflags & DEPARTMENT_BITFLAG_MEDICAL)
			med_crew++
		if(role.departments_bitflags & DEPARTMENT_BITFLAG_SECURITY)
			sec_crew++
			sec_antag_cap += role.sec_antag_cap

#ifdef UNIT_TESTS
/// Unit tests run inside a live round. Random events would land on top of them, so the test round keeps the storyteller that runs none.
/datum/controller/subsystem/gamemode/set_storyteller(passed_type, forced, force_ckey)
	return ..(/datum/storyteller/extended, forced, force_ckey)
#endif
