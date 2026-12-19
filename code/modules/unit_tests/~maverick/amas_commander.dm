/// Only a department's own head, the Captain or the Head of Personnel may give its units orders, and every head's PDA has the app
/datum/unit_test/amas_commander_access

/datum/unit_test/amas_commander_access/Run()
	var/list/ce_departments = amas_commanded_departments(list(ACCESS_CE))
	TEST_ASSERT(length(ce_departments) == 1 && (DEPARTMENT_ENGINEERING in ce_departments), "The CE does not command Engineering alone.")
	TEST_ASSERT(!length(amas_commanded_departments(list(ACCESS_ENGINEERING))), "An engineer can command AMAS units.")
	TEST_ASSERT_EQUAL(length(amas_commanded_departments(list(ACCESS_CAPTAIN))), 6, "The Captain does not command every department.")
	var/obj/item/modular_computer/pda/crew/heads/ce/pda = allocate(/obj/item/modular_computer/pda/crew/heads/ce)
	TEST_ASSERT_NOTNULL(locate(/datum/computer_file/program/amas_commander) in pda.stored_files, "The CE's PDA has no AMAS Commander app.")

/**
 * The acceptance test from the brief, on Delta with two engineers. The CE puts one on the supermatter and one on the
 * solars, then reserves the supermatter while the first is at it. Neither engineer goes near it until the CE releases
 * it, and then the engine is theirs to work again. The CMO cannot give Engineering any of these orders.
 */
/datum/unit_test/amas_commander_engine_delta

/datum/unit_test/amas_commander_engine_delta/Run()
	var/obj/machinery/engine_choice/beacon = locate() in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice)
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(isnull(crystal) && beacon)
		beacon.do_deploy(get_turf(beacon), "Supermatter Crystal")
		crystal = GLOB.main_supermatter_engine
	if(isnull(crystal))
		TEST_NOTICE(src, "This map has no supermatter, so there is nothing to test.")
		return
	GLOB.amas.engine_waits_for_solars = FALSE
	SSamas.forget_engine_plan()
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/list/datum/amas_brain/engineering/automaton/engineers = list()
	for(var/i in 1 to 2)
		var/turf/stand = get_step(get_turf(crystal), NORTH)
		var/mob/living/carbon/human/engineer = create_amas_automaton(stand, engineer_job)
		allocated += engineer
		var/datum/amas_brain/engineering/automaton/brain = new(engineer, stand, null, engineer_job)
		brain.paused = TRUE
		engineers += brain
	var/datum/amas_brain/engineering/automaton/sm_engineer = engineers[1]
	var/datum/amas_brain/engineering/automaton/solar_engineer = engineers[2]
	var/list/ce = list(ACCESS_CE)
	var/list/cmo = list(ACCESS_CMO)

	// Someone from another department gets nowhere
	TEST_ASSERT_NULL(SSamas.issue_head_order(cmo, "Test CMO", DEPARTMENT_ENGINEERING, AMAS_HEAD_ORDER_PRIORITY, /datum/amas_task/start_engine, null, sm_engineer), "The CMO gave an engineer an order.")
	TEST_ASSERT_NULL(SSamas.issue_head_order(cmo, "Test CMO", DEPARTMENT_ENGINEERING, AMAS_HEAD_ORDER_RESERVE, null, crystal), "The CMO reserved the supermatter.")

	// The CE assigns the supermatter and the solars, one engineer each
	var/datum/amas_head_order/sm_order = SSamas.issue_head_order(ce, "Test CE", DEPARTMENT_ENGINEERING, AMAS_HEAD_ORDER_PRIORITY, /datum/amas_task/start_engine, null, sm_engineer)
	var/datum/amas_head_order/solar_order = SSamas.issue_head_order(ce, "Test CE", DEPARTMENT_ENGINEERING, AMAS_HEAD_ORDER_PRIORITY, /datum/amas_task/wire_solars, null, solar_engineer)
	TEST_ASSERT_NOTNULL(sm_order, "The CE could not put an engineer on the supermatter.")
	TEST_ASSERT_NOTNULL(solar_order, "The CE could not put an engineer on the solars.")
	sm_engineer.check_head_orders()
	solar_engineer.check_head_orders()
	TEST_ASSERT(istype(sm_engineer.current_task, /datum/amas_task/start_engine), "The engineer told to start the supermatter is [sm_engineer.current_task ? sm_engineer.current_task.describe() : "doing nothing"]. [sm_order.blocker]")
	TEST_NOTICE(src, "Solar engineer: [solar_engineer.current_task ? solar_engineer.current_task.describe() : "nothing"]. [solar_order.blocker]")
	TEST_ASSERT(istype(solar_engineer.current_task, /datum/amas_task/wire_solars) || solar_order.blocker, "The engineer told to do the solars neither took them up nor said why not.")
	TEST_ASSERT(!istype(solar_engineer.current_task, /datum/amas_task/start_engine), "The solar engineer went to the supermatter.")

	// Mid-task, the CE reserves the supermatter
	var/datum/amas_head_order/reservation = SSamas.issue_head_order(ce, "Test CE", DEPARTMENT_ENGINEERING, AMAS_HEAD_ORDER_RESERVE, null, crystal)
	TEST_ASSERT_NOTNULL(reservation, "The CE could not reserve the supermatter.")
	TEST_ASSERT(sm_engineer.check_head_orders(), "The engineer on the supermatter did not react to the reservation.")
	TEST_ASSERT(!istype(sm_engineer.current_task, /datum/amas_task/start_engine), "The engineer kept working the reserved supermatter.")
	for(var/datum/amas_brain/engineer as anything in engineers)
		engineer.next_head_order_check = 0
		engineer.check_head_orders()
		TEST_ASSERT(!istype(engineer.current_task, /datum/amas_task/start_engine), "[engineer.body] went back to the reserved supermatter on an order.")
		var/datum/amas_task/found = engineer.find_task()
		TEST_ASSERT(!istype(found, /datum/amas_task/start_engine), "[engineer.body] picked the reserved supermatter up on its own.")
		qdel(found)
	TEST_ASSERT(findtext(sm_order.blocker, "reserved"), "The supermatter engineer's order does not say it is held back: [sm_order.blocker]")
	TEST_ASSERT(!SSamas.release_head_order(cmo, "Test CMO", reservation), "The CMO released Engineering's reservation.")

	// Released, the supermatter is engineering's again
	TEST_ASSERT(SSamas.release_head_order(ce, "Test CE", reservation), "The CE could not release the reservation.")
	TEST_ASSERT(sm_engineer.check_head_orders(), "The supermatter engineer did not go back to the engine once it was released.")
	TEST_ASSERT(istype(sm_engineer.current_task, /datum/amas_task/start_engine), "Released, the supermatter engineer is [sm_engineer.current_task ? sm_engineer.current_task.describe() : "doing nothing"].")
	// Its own order lifted too, it works the engine on its own
	TEST_ASSERT(SSamas.release_head_order(ce, "Test CE", sm_order), "The CE could not release the supermatter order.")
	sm_engineer.end_task()
	var/datum/amas_task/start_engine/on_its_own = new(sm_engineer)
	TEST_ASSERT(on_its_own.pick_target() && isnull(SSamas.reservation_over(DEPARTMENT_ENGINEERING, on_its_own)), "With every order released, the engine is still off limits.")
	qdel(on_its_own)
	SSamas.release_head_order(ce, "Test CE", solar_order)
	TEST_ASSERT(!length(SSamas.orders_for(DEPARTMENT_ENGINEERING)), "Orders are left over after releasing them all.")
	for(var/datum/amas_brain/engineer as anything in engineers)
		qdel(engineer)
