/// A cyborg factory builds a working AMAS unit, and the unit's power jobs do what they say.
/datum/unit_test/amas_units

/datum/unit_test/amas_units/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	// A plain frame, since model frames start a transform animation that runs past the test
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	TEST_ASSERT_NOTNULL(unit, "The factory built nothing.")
	var/datum/amas_brain/brain = SSamas.units[unit]
	TEST_ASSERT(istype(brain, /datum/amas_brain/engineering), "The unit was not registered with its brain.")
	TEST_ASSERT_NULL(unit.connected_ai, "The unit linked to an AI.")
	TEST_ASSERT(findtext(unit.real_name, "AMAS ") == 1, "The unit was named [unit.real_name].")

	var/obj/machinery/power/smes/smes = allocate(/obj/machinery/power/smes, run_loc_floor_top_right)
	smes.input_attempt = FALSE
	smes.output_attempt = FALSE
	var/datum/amas_task/smes_setup/smes_task = new(brain)
	smes_task.target = smes
	smes_task.do_job(unit)
	TEST_ASSERT(smes.input_attempt && smes.output_attempt, "The SMES job did not turn input and output on.")
	TEST_ASSERT_EQUAL(smes.input_level, smes.input_level_max, "The SMES job did not set full input.")
	qdel(smes_task)

	var/obj/machinery/power/solar_control/console = allocate(/obj/machinery/power/solar_control, run_loc_floor_top_right)
	var/datum/amas_task/solar_tracking/solar_task = new(brain)
	solar_task.target = console
	solar_task.do_job(unit)
	TEST_ASSERT_NOTEQUAL(console.track, SOLAR_TRACK_OFF, "The solar job did not turn tracking on.")
	qdel(solar_task)

	qdel(unit)
	TEST_ASSERT(QDELETED(brain), "The brain outlived its unit.")
	TEST_ASSERT(!(unit in SSamas.units), "The unit stayed on the AMAS roster after deletion.")

/// A janitor automaton gets a brain and a place on the roster, notices a fresh mess, mops it up, and comes off the roster when it is deleted.
/datum/unit_test/amas_janitor_automaton

/datum/unit_test/amas_janitor_automaton/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(SSamas.automatons[automaton], brain, "The automaton was not put on the roster with its brain.")
	TEST_ASSERT(length(brain.get_path_access()), "The janitor automaton paths with no access at all.")

	var/turf/messy = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/effect/decal/cleanable/vomit/mess = new(messy)
	TEST_ASSERT(mess in GLOB.amas_messes, "A mess made during the round was not tracked.")

	var/datum/amas_task/clean_mess/task = new(brain)
	task.target = messy
	TEST_ASSERT(task.needs_job(messy), "The janitor did not see the mess as needing a mop.")
	task.do_job(automaton)
	TEST_ASSERT(QDELETED(mess), "The janitor job did not clean the mess.")
	TEST_ASSERT(!(mess in GLOB.amas_messes), "A cleaned mess stayed on the mess list.")
	qdel(task)

	TEST_ASSERT(!amas_is_observed(automaton), "A spot counted as watched with no players around.")

	qdel(automaton)
	TEST_ASSERT(QDELETED(brain), "The brain outlived its automaton.")
	TEST_ASSERT(!(automaton in SSamas.automatons), "The automaton stayed on the roster after deletion.")
