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

/// The janitor and medical watchdogs can build cyborgs, a janitor unit mops, and a patrol unit walks the department its model belongs to
/datum/unit_test/amas_borg_models

/datum/unit_test/amas_borg_models/Run()
	var/datum/amas_watchdog/cleanliness/cleanliness = SSamas.watchdogs[/datum/amas_watchdog/cleanliness]
	TEST_ASSERT_EQUAL(cleanliness.dispatch_brain, /datum/amas_brain/janitor/unit, "The cleanliness watchdog builds no janitor units.")
	TEST_ASSERT_NOTNULL(cleanliness.dispatch_automaton_brain, "The cleanliness watchdog stopped sending janitor automatons.")
	var/datum/amas_watchdog/medical/medical = SSamas.watchdogs[/datum/amas_watchdog/medical]
	TEST_ASSERT_EQUAL(medical.dispatch_brain, /datum/amas_brain/medical/unit, "The medical watchdog builds no medical units.")
	for(var/watchdog_type in SSamas.watchdogs)
		var/datum/amas_watchdog/watchdog = SSamas.watchdogs[watchdog_type]
		TEST_ASSERT(!watchdog.dispatch_unit_model || ispath(watchdog.dispatch_brain, /datum/amas_brain), "[watchdog.name] builds cyborgs with no brain for them.")
	var/datum/amas_watchdog/security/security = SSamas.watchdogs[/datum/amas_watchdog/security]
	TEST_ASSERT_EQUAL(security.dispatch_brain, /datum/amas_brain/security/unit, "The security watchdog builds no security units.")
	for(var/model_type in GLOB.amas_patrol_models)
		TEST_ASSERT(!ispath(model_type, /mob/living/silicon/robot/model/security), "Security cyborgs are offered as plain patrol units, without a security brain.")

	// Plain frames switched over without the animation, since the model subtypes keep transforming after the test ends
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/janitor = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/janitor/unit)
	janitor.model.transform_to(/obj/item/robot_model/janitor, forced = TRUE, transform = FALSE)
	var/datum/amas_brain/janitor/unit/janitor_brain = SSamas.units[janitor]
	TEST_ASSERT(istype(janitor_brain), "The janitor unit was not registered with its brain.")
	janitor_brain.paused = TRUE
	var/turf/messy = get_step(run_loc_floor_bottom_left, EAST)
	var/obj/effect/decal/cleanable/blood/mess = new(messy)
	var/datum/amas_task/clean_mess/task = new(janitor_brain)
	TEST_ASSERT(task.needs_job(messy), "The janitor unit did not see the mess as work.")
	task.target = messy
	task.do_job(janitor)
	TEST_ASSERT(QDELETED(mess), "The janitor unit did not clean the mess.")
	qdel(task)

	var/mob/living/silicon/robot/scientist = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/patrol_unit)
	scientist.model.transform_to(/obj/item/robot_model/sci, forced = TRUE, transform = FALSE)
	var/datum/amas_brain/patrol_unit/patrol_brain = SSamas.units[scientist]
	patrol_brain.paused = TRUE
	patrol_brain.setup_body()
	TEST_ASSERT_EQUAL(patrol_brain.department, DEPARTMENT_SCIENCE, "A science patrol unit does not walk science.")

	qdel(janitor)
	qdel(scientist)

