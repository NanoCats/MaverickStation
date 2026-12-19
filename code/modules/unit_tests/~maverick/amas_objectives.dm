/// An automaton on the manifest can be an antagonist's target. Killing it completes the objective, and it is never written off as AFK.
/datum/unit_test/amas_objective_target

/datum/unit_test/amas_objective_target/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	var/mob/living/carbon/human/body = janitor.body
	allocated += body
	janitor.paused = TRUE
	var/datum/mind/stand_in = SSamas.objective_minds[body]
	TEST_ASSERT_NOTNULL(stand_in, "An automaton on the manifest got no mind for objectives to aim at.")
	TEST_ASSERT_NULL(body.mind, "The automaton wears its stand-in mind, so it would pass for a player.")
	TEST_ASSERT_EQUAL(stand_in.current, body, "The stand-in mind does not follow the automaton's body.")
	TEST_ASSERT(istype(stand_in.assigned_role, /datum/job/janitor), "The stand-in mind does not carry the automaton's job.")
	TEST_ASSERT(stand_in in get_crewmember_minds(), "The automaton is missing from the crew minds objectives pick targets from.")

	var/datum/objective/assassinate/hit = new
	allocated += hit
	TEST_ASSERT(hit.is_valid_target(stand_in), "A living automaton is not a valid objective target.")
	hit.target = stand_in
	TEST_ASSERT(!considered_afk(stand_in), "An automaton counts as AFK because it has no client.")
	TEST_ASSERT(!hit.check_completion(), "An objective to kill a living automaton already counts as done.")
	body.death()
	TEST_ASSERT(hit.check_completion(), "Killing the target automaton did not complete the objective.")
	GLOB.manifest.remove(body.real_name)

/// An automaton that leaves the station alive is out of reach, like crew in cryo, so objectives aimed at it let go of it
/datum/unit_test/amas_objective_target_leaves

/datum/unit_test/amas_objective_target_leaves/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	var/mob/living/carbon/human/body = janitor.body
	janitor.paused = TRUE
	var/datum/mind/stand_in = SSamas.objective_minds[body]
	TEST_ASSERT_NOTNULL(stand_in, "An automaton on the manifest got no mind for objectives to aim at.")
	var/datum/objective/assassinate/hit = new
	allocated += hit
	hit.target = stand_in
	GLOB.manifest.remove(body.real_name)
	amas_remove_body(body)
	TEST_ASSERT(hit.target != stand_in, "An objective still aims at an automaton that left the station.")
	TEST_ASSERT(!(body in SSamas.objective_minds), "A deleted automaton kept its place in the stand-in minds.")
	TEST_ASSERT_NULL(stand_in.current, "A stand-in mind still holds a deleted body.")
