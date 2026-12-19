/// A head's "I've got it" makes their units drop that job and leave it alone, and a stand down sends them away
/datum/unit_test/amas_commander_orders

/datum/unit_test/amas_commander_orders/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/janitor, run_loc_floor_bottom_left)
	var/datum/amas_brain/janitor/unit/brain = new(unit, run_loc_floor_bottom_left, null)
	brain.paused = TRUE
	TEST_ASSERT_EQUAL(brain.department, DEPARTMENT_SERVICE, "The janitor borg is not in Service.")
	var/datum/amas_task/clean_mess/mopping = new(brain)
	mopping.target = run_loc_floor_bottom_left
	brain.current_task = mopping
	SSamas.give_head_order(DEPARTMENT_SERVICE, AMAS_HEAD_ORDER_HANDS_OFF, /datum/amas_task/clean_mess, "Test Head")
	TEST_ASSERT_NOTNULL(SSamas.hands_off(DEPARTMENT_SERVICE, /datum/amas_task/clean_mess), "The hands off order did not stick.")
	TEST_ASSERT(brain.check_head_orders(), "The janitor borg kept mopping after the head said they had it.")
	TEST_ASSERT_NULL(brain.current_task, "The janitor borg still has the mopping job.")
	SSamas.lift_head_order(DEPARTMENT_SERVICE, /datum/amas_task/clean_mess, "Test Head")
	TEST_ASSERT_NULL(SSamas.hands_off(DEPARTMENT_SERVICE, /datum/amas_task/clean_mess), "Lifting the order did not lift it.")
	SSamas.give_head_order(DEPARTMENT_SERVICE, AMAS_HEAD_ORDER_FIRST, /datum/amas_task/clean_mess, "Test Head")
	TEST_ASSERT_EQUAL(SSamas.jobs_first(DEPARTMENT_SERVICE), list(/datum/amas_task/clean_mess), "The do first order did not stick.")
	SSamas.lift_head_order(DEPARTMENT_SERVICE, /datum/amas_task/clean_mess, "Test Head")
	TEST_ASSERT(/datum/amas_task/clean_mess in amas_department_jobs(DEPARTMENT_SERVICE), "Mopping is not listed among Service's jobs.")

	SSamas.stand_down(DEPARTMENT_SERVICE, "Test Head")
	TEST_ASSERT(brain.leaving, "The janitor borg did not leave when Service stood down.")
	TEST_ASSERT(!SSamas.can_dispatch_for(DEPARTMENT_SERVICE), "AMAS would still send units to a stood down department.")
	SSamas.call_back(DEPARTMENT_SERVICE, "Test Head")
	TEST_ASSERT(!SSamas.is_stood_down(DEPARTMENT_SERVICE), "Calling the units back did not end the stand down.")
	qdel(brain)

/// Heads command their own department, the Captain and HoP every one, and every head's PDA has the app
/datum/unit_test/amas_commander_access

/datum/unit_test/amas_commander_access/Run()
	TEST_ASSERT_EQUAL(amas_commanded_departments(list(ACCESS_CE)), list(DEPARTMENT_ENGINEERING), "The CE does not command Engineering alone.")
	TEST_ASSERT(!length(amas_commanded_departments(list(ACCESS_ENGINEERING))), "An engineer can command AMAS units.")
	TEST_ASSERT_EQUAL(length(amas_commanded_departments(list(ACCESS_CAPTAIN))), 6, "The Captain does not command every department.")
	var/obj/item/modular_computer/pda/crew/heads/ce/pda = allocate(/obj/item/modular_computer/pda/crew/heads/ce)
	TEST_ASSERT_NOTNULL(locate(/datum/computer_file/program/amas_commander) in pda.stored_files, "The CE's PDA has no AMAS Commander app.")
