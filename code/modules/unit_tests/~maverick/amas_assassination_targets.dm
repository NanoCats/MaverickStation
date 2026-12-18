/// The Syndicate's assassination squad can mark an AMAS automaton, so a lone player is not always the target (Aeri)
/datum/unit_test/amas_assassination_targets

/datum/unit_test/amas_assassination_targets/Run()
	// The test room is on its own level, off the station, so this test works on a real station floor outside the dorms
	var/turf/open/here
	for(var/i in 1 to 20)
		var/turf/open/candidate = get_safe_random_station_turf_equal_weight()
		if(candidate && !is_type_in_list(get_area(candidate), GLOB.expected_erp_areas))
			here = candidate
			break
	if(isnull(here))
		TEST_NOTICE(src, "This map has no safe station floor, so assassination targets were not checked.")
		return
	var/datum/round_event_control/syndicate_assassination_attempt/control = allocate(/datum/round_event_control/syndicate_assassination_attempt)
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(here, janitor)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/janitor(automaton, here, null, janitor)
	brain.paused = TRUE
	TEST_ASSERT(automaton in assassination_candidates(), "An automaton on the station could not be marked for death.")
	TEST_ASSERT(automaton in control_victims(control), "The assassination squad never picked the automaton.")
	automaton.add_faction(ROLE_SYNDICATE)
	TEST_ASSERT(!(automaton in control_victims(control)), "The squad would go after an automaton on the Syndicate's side.")
	automaton.remove_faction(ROLE_SYNDICATE)
	brain.leaving = TRUE
	TEST_ASSERT(!(automaton in assassination_candidates()), "An automaton on its way off the station could still be marked for death.")
	brain.leaving = FALSE
	automaton.death()
	TEST_ASSERT(!(automaton in assassination_candidates()), "A dead automaton could still be marked for death.")
	qdel(brain)

/// Every victim the squad could pick, from many tries
/datum/unit_test/amas_assassination_targets/proc/control_victims(datum/round_event_control/syndicate_assassination_attempt/control)
	. = list()
	for(var/i in 1 to 20)
		. |= control.find_victim()
