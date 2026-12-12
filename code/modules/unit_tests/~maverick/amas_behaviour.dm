/// An engineering automaton gets its light replacer, lights that break during the round are tracked, and the light job refits them, refilling from glass.
/datum/unit_test/amas_light_replacement

/datum/unit_test/amas_light_replacement/Run()
	var/datum/job/engineer = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, engineer)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/engineering/automaton(automaton, run_loc_floor_bottom_left, null, engineer)
	TEST_ASSERT_EQUAL(brain.department, DEPARTMENT_ENGINEERING, "The engineering automaton works for [brain.department].")
	var/obj/item/lightreplacer/replacer = locate() in automaton.get_all_contents()
	TEST_ASSERT_NOTNULL(replacer, "The engineering automaton came without a light replacer.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/stack/sheet/glass) in automaton.get_all_contents(), "The engineering automaton came without glass.")

	var/obj/machinery/light/light = allocate(/obj/machinery/light, run_loc_floor_top_right)
	light.break_light_tube(skip_sound_and_sparks = TRUE)
	TEST_ASSERT(light in GLOB.amas_dark_lights, "A light broken during the round was not tracked.")

	var/datum/amas_task/replace_light/task = new(brain)
	task.target = light
	replacer.uses = 0
	task.do_job(automaton)
	TEST_ASSERT_EQUAL(light.status, LIGHT_OK, "The light job did not refit the light, even with glass to refill the replacer.")
	TEST_ASSERT(!(light in GLOB.amas_dark_lights), "A refitted light stayed on the dark light list.")
	qdel(task)

/// A medical automaton notices crew in critical condition, treats them, and leaves automatons to the roboticists
/datum/unit_test/amas_medical_treatment

/datum/unit_test/amas_medical_treatment/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	patient.mind_initialize()
	TEST_ASSERT(!amas_needs_treatment(patient), "A healthy person counted as needing treatment.")
	patient.adjust_brute_loss(80)
	patient.adjust_oxy_loss(40)
	TEST_ASSERT(patient.stat >= SOFT_CRIT, "The patient did not go critical. Stat [patient.stat], health [patient.health].")
	TEST_ASSERT(amas_needs_treatment(patient), "A critical patient did not count as needing treatment.")

	var/datum/job/doctor = SSjob.get_job_type(/datum/job/doctor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, doctor)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/medical(automaton, run_loc_floor_bottom_left, null, doctor)
	var/datum/amas_task/treat_patient/task = new(brain)
	task.target = patient
	var/damage_before = patient.get_total_damage()
	task.do_job(automaton)
	TEST_ASSERT(patient.get_total_damage() < damage_before, "Treatment healed nothing.")
	qdel(task)

	automaton.mind_initialize()
	automaton.adjust_brute_loss(80)
	automaton.adjust_oxy_loss(40)
	TEST_ASSERT(!amas_needs_treatment(automaton), "A broken automaton counted as a patient.")

/// Admin switches: orders, cancel, pause, department pause and reset all do what the control panel says they do
/datum/unit_test/amas_admin_controls

/datum/unit_test/amas_admin_controls/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left, null, janitor)

	var/datum/amas_task/move_to/order = new(brain)
	order.target = run_loc_floor_top_right
	brain.give_task(order, ordered = TRUE)
	TEST_ASSERT_EQUAL(brain.current_task, order, "The order did not become the current task.")
	TEST_ASSERT_EQUAL(brain.get_reason(), "admin order", "An ordered task gave the reason [brain.get_reason()].")
	TEST_ASSERT(findtext(brain.doing_text, "admin order"), "The doing line did not say it was an admin order: [brain.doing_text].")

	var/obj/effect/decal/cleanable/vomit/mess = allocate(/obj/effect/decal/cleanable/vomit, run_loc_floor_top_right)
	var/datum/amas_task/clean_mess/mop = new(brain)
	mop.target = mess
	brain.give_task(mop)
	TEST_ASSERT(QDELETED(order), "The old order outlived the task that replaced it.")
	brain.cancel_task()
	TEST_ASSERT_NULL(brain.current_task, "Cancelling left a task in place.")
	TEST_ASSERT(!brain.is_reachable(mess), "A cancelled task's target was not left alone.")

	brain.paused = TRUE
	TEST_ASSERT(brain.is_paused(), "A paused body did not count as paused.")
	brain.process(1)
	TEST_ASSERT_NULL(brain.current_task, "A paused body picked up a task.")
	TEST_ASSERT_EQUAL(brain.doing_text, "Paused by an admin", "A paused body said it was doing: [brain.doing_text].")
	brain.paused = FALSE

	SSamas.paused_departments[brain.department] = TRUE
	TEST_ASSERT(brain.is_paused(), "Pausing a body's department did not pause the body.")
	TEST_ASSERT(!SSamas.can_dispatch_for(brain.department), "A paused department could still be sent new staff.")
	SSamas.paused_departments -= brain.department
	TEST_ASSERT(!brain.is_paused(), "Unpausing the department left the body paused.")

	brain.unreachable[REF(run_loc_floor_top_right)] = AMAS_MAX_PATH_FAILURES
	brain.reset()
	TEST_ASSERT(brain.is_reachable(mess) && brain.is_reachable(run_loc_floor_top_right), "A reset did not clear give-ups and skips.")
	TEST_ASSERT(length(brain.activity_log), "Nothing was written to the activity log.")

/// A recalled automaton that is already home and out of sight leaves at once, and a watchdog stops counting it
/datum/unit_test/amas_recall

/datum/unit_test/amas_recall/Run()
	var/datum/amas_watchdog/cleanliness/watchdog = SSamas.watchdogs[/datum/amas_watchdog/cleanliness]
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left, watchdog, janitor)
	TEST_ASSERT(watchdog.has_active_body(), "The watchdog did not see the automaton sent for it.")
	TEST_ASSERT_NULL(SSamas.dispatch_automaton(watchdog), "AMAS sent a second janitor while one was on duty.")
	TEST_ASSERT(brain in SSamas.get_staff(/datum/job/janitor), "The janitor was not counted as janitorial staff.")

	brain.recall("unit test")
	TEST_ASSERT(QDELETED(automaton), "A recalled automaton standing at home out of sight did not leave.")
	TEST_ASSERT(!watchdog.has_active_body(), "The watchdog still counted an automaton that left.")

/// Hiring by job picks the right brain, and lowering a headcount sends the extra staff home
/datum/unit_test/amas_staffing

/datum/unit_test/amas_staffing/Run()
	var/datum/job/doctor = SSjob.get_job_type(/datum/job/doctor)
	var/mob/living/carbon/human/first = SSamas.hire_automaton(doctor, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/second = SSamas.hire_automaton(doctor, run_loc_floor_top_right)
	allocated += first
	allocated += second
	TEST_ASSERT(istype(SSamas.automatons[first], /datum/amas_brain/medical), "A hired doctor did not get the medical brain.")
	TEST_ASSERT_EQUAL(length(SSamas.get_staff(/datum/job/doctor)), 2, "Hired doctors were not counted as staff.")

	var/datum/job/clown = SSjob.get_job_type(/datum/job/clown)
	var/mob/living/carbon/human/filler = SSamas.hire_automaton(clown, run_loc_floor_bottom_left)
	allocated += filler
	TEST_ASSERT(istype(SSamas.automatons[filler], /datum/amas_brain/generic), "A job with no AMAS work did not get the generic brain.")

	SSamas.set_headcount(/datum/job/doctor, 1)
	SSamas.keep_headcounts()
	var/leaving = 0
	for(var/mob/living/carbon/human/doctor_body as anything in list(first, second))
		var/datum/amas_brain/doctor_brain = SSamas.automatons[doctor_body]
		if(QDELETED(doctor_body) || doctor_brain?.leaving)
			leaving++
	TEST_ASSERT_EQUAL(leaving, 1, "Lowering the doctor headcount to 1 sent [leaving] of 2 doctors home.")
	SSamas.set_headcount(/datum/job/doctor, 0)
	TEST_ASSERT(!(/datum/job/doctor in SSamas.headcount_targets), "A headcount of 0 was not cleared.")

/// A cyborg climbs into a charger and gets out again when the task ends
/datum/unit_test/amas_recharge

/datum/unit_test/amas_recharge/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	allocated += unit
	var/datum/amas_brain/brain = SSamas.units[unit]
	var/obj/machinery/recharge_station/charger = allocate(/obj/machinery/recharge_station, run_loc_floor_top_right)
	unit.cell.charge = unit.cell.maxcharge * 0.1
	TEST_ASSERT(brain.get_charge_percent() < AMAS_RECHARGE_START, "Setting the cell to 10% read as [brain.get_charge_percent()]%.")

	var/datum/amas_task/recharge/task = new(brain)
	task.target = charger
	brain.give_task(task)
	task.do_job(unit)
	TEST_ASSERT_EQUAL(unit.loc, charger, "The unit did not climb into the charger.")
	TEST_ASSERT_EQUAL(charger.occupant, unit, "The charger did not take the unit in.")
	unit.cell.charge = unit.cell.maxcharge
	TEST_ASSERT(!task.still_needed(), "A full cell still wanted charging.")
	brain.finish_task()
	TEST_ASSERT(isturf(unit.loc), "The unit stayed in the charger after charging.")

/// The control panel lists a body with what it is doing, and shows its task list and log once picked
/datum/unit_test/amas_control_panel

/datum/unit_test/amas_control_panel/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left, null, janitor)
	brain.log_activity("Test entry.")

	var/datum/amas_panel/panel = allocate(/datum/amas_panel)
	var/list/data = panel.ui_data(null)
	var/list/row
	for(var/list/unit as anything in data["units"])
		if(unit["ref"] == REF(automaton))
			row = unit
	TEST_ASSERT_NOTNULL(row, "The panel did not list the automaton.")
	TEST_ASSERT_EQUAL(row["job"], janitor.title, "The panel listed the wrong job.")
	TEST_ASSERT(length(row["doing"]), "The panel row had no doing line.")
	TEST_ASSERT_NULL(data["selected"], "Something was selected before anyone clicked.")
	TEST_ASSERT(length(data["jobs"]), "The panel listed no jobs.")

	panel.selected_ref = REF(automaton)
	data = panel.ui_data(null)
	var/list/details = data["selected"]
	TEST_ASSERT_NOTNULL(details, "Picking the automaton did not show its details.")
	TEST_ASSERT_EQUAL(length(details["tasks"]), length(brain.task_types), "The task list did not match the brain's tasks.")
	var/found_entry = FALSE
	for(var/line in details["log"])
		if(findtext(line, "Test entry."))
			found_entry = TRUE
	TEST_ASSERT(found_entry, "The activity log in the panel was missing an entry.")

	qdel(automaton)
	data = panel.ui_data(null)
	TEST_ASSERT_NULL(data["selected"], "A deleted body stayed selected.")
