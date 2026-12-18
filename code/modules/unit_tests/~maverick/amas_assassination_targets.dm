/// The Syndicate's assassination squad can mark an AMAS automaton, so a lone player is not always the target (Aeri)
/datum/unit_test/amas_assassination_targets

/datum/unit_test/amas_assassination_targets/Run()
	if(!is_station_level(run_loc_floor_bottom_left.z))
		return
	var/datum/round_event_control/syndicate_assassination_attempt/control = allocate(/datum/round_event_control/syndicate_assassination_attempt)
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/janitor(automaton, run_loc_floor_bottom_left, null, janitor)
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
