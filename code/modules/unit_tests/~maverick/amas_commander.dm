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
 * Directives on Delta with two engineers. The CE puts one on the supermatter and one on the solars, with the engine
 * still set to wait for the solars, and the engine engineer goes ahead anyway: the order beats that choice. The CE
 * reserves the supermatter and neither engineer touches it until it is released. A damaged crystal is reported as
 * such, Stand By stops a unit where it is, a met objective ends its directive, and Return to Automatic Duties lifts
 * it. Only engineering directives are offered, and the CMO can give Engineering no orders at all.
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
	var/waited = GLOB.amas.engine_waits_for_solars
	GLOB.amas.engine_waits_for_solars = TRUE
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

	// The engineer is offered the engineering directives and nothing internal
	var/list/offered = list()
	for(var/datum/amas_directive/directive as anything in amas_unit_directives(sm_engineer))
		offered += directive.type
	for(var/directive_type in list(/datum/amas_directive/start_supermatter, /datum/amas_directive/deploy_solars, /datum/amas_directive/restore_power, /datum/amas_directive/repair_damage, /datum/amas_directive/stand_by))
		TEST_ASSERT(directive_type in offered, "The engineer is not offered [directive_type].")

	// Someone from another department gets nowhere
	TEST_ASSERT_NULL(SSamas.issue_directive(cmo, "Test CMO", sm_engineer, /datum/amas_directive/start_supermatter), "The CMO gave an engineer a directive.")
	TEST_ASSERT_NULL(SSamas.reserve_for_crew(cmo, "Test CMO", DEPARTMENT_ENGINEERING, /datum/amas_directive/start_supermatter), "The CMO reserved the supermatter.")

	// The CE assigns the supermatter and the solars, one engineer each
	var/datum/amas_head_order/sm_order = SSamas.issue_directive(ce, "Test CE", sm_engineer, /datum/amas_directive/start_supermatter)
	var/datum/amas_head_order/solar_order = SSamas.issue_directive(ce, "Test CE", solar_engineer, /datum/amas_directive/deploy_solars)
	TEST_ASSERT_NOTNULL(sm_order, "The CE could not put an engineer on the supermatter.")
	TEST_ASSERT_NOTNULL(solar_order, "The CE could not put an engineer on the solars.")
	TEST_ASSERT_EQUAL(sm_order.state, AMAS_DIRECTIVE_ACKNOWLEDGED, "A new directive is not acknowledged.")
	sm_engineer.check_head_orders()
	solar_engineer.check_head_orders()
	TEST_ASSERT(istype(sm_engineer.current_task, /datum/amas_task/start_engine), "The engineer told to start the supermatter is [sm_engineer.current_task ? sm_engineer.current_task.describe() : "doing nothing"]. [sm_order.state]: [sm_order.blocker]")
	TEST_ASSERT_EQUAL(sm_order.state, AMAS_DIRECTIVE_IN_PROGRESS, "The supermatter directive is not in progress.")
	TEST_NOTICE(src, "Solar engineer: [solar_engineer.current_task ? solar_engineer.current_task.describe() : "nothing"]. [solar_order.state]: [solar_order.blocker]")
	TEST_ASSERT(solar_engineer.directed_to(solar_engineer.current_task) || solar_order.blocker, "The engineer told to do the solars neither took them up nor said why not.")
	TEST_ASSERT(!istype(solar_engineer.current_task, /datum/amas_task/start_engine), "The solar engineer went to the supermatter.")

	// Mid-task, the CE reserves the supermatter
	var/datum/amas_head_order/reservation = SSamas.reserve_for_crew(ce, "Test CE", DEPARTMENT_ENGINEERING, /datum/amas_directive/start_supermatter)
	TEST_ASSERT_NOTNULL(reservation, "The CE could not reserve the supermatter.")
	TEST_ASSERT(sm_engineer.check_head_orders(), "The engineer on the supermatter did not react to the reservation.")
	TEST_ASSERT(!istype(sm_engineer.current_task, /datum/amas_task/start_engine), "The engineer kept working the reserved supermatter.")
	for(var/datum/amas_brain/engineer as anything in engineers)
		engineer.next_head_order_check = 0
		engineer.check_head_orders()
		TEST_ASSERT(!istype(engineer.current_task, /datum/amas_task/start_engine), "[engineer.body] went back to the reserved supermatter on a directive.")
		var/datum/amas_task/found = engineer.find_task()
		TEST_ASSERT(!istype(found, /datum/amas_task/start_engine) && !istype(found, /datum/amas_task/choose_engine), "[engineer.body] picked the reserved supermatter up on its own.")
		qdel(found)
	TEST_ASSERT_EQUAL(sm_order.state, AMAS_DIRECTIVE_RESERVED, "The supermatter directive does not say the crew reserved it: [sm_order.blocker]")
	TEST_ASSERT(!SSamas.release_head_order(cmo, "Test CMO", reservation), "The CMO released Engineering's reservation.")

	// Released, the supermatter is the directed engineer's again
	TEST_ASSERT(SSamas.release_head_order(ce, "Test CE", reservation), "The CE could not release the reservation.")
	TEST_ASSERT(sm_engineer.check_head_orders(), "The supermatter engineer did not go back to the engine once it was released.")
	TEST_ASSERT(istype(sm_engineer.current_task, /datum/amas_task/start_engine), "Released, the supermatter engineer is [sm_engineer.current_task ? sm_engineer.current_task.describe() : "doing nothing"].")

	// A damaged crystal is the reason given, not a job name
	sm_engineer.end_task()
	crystal.damage = 10
	sm_engineer.next_head_order_check = 0
	sm_engineer.check_head_orders()
	TEST_ASSERT_EQUAL(sm_order.state, AMAS_DIRECTIVE_UNSAFE, "With the crystal damaged, the directive is [sm_order.state]: [sm_order.blocker]")
	TEST_ASSERT(findtext(sm_order.blocker, "damaged"), "The directive does not say the crystal is damaged: [sm_order.blocker]")
	TEST_ASSERT(sm_engineer.has_head_order(), "A damaged crystal ended the directive instead of holding it.")
	crystal.damage = 0

	// Return to Automatic Duties lifts it
	TEST_ASSERT(SSamas.release_head_order(ce, "Test CE", sm_order), "The CE could not cancel the supermatter directive.")
	TEST_ASSERT_EQUAL(sm_order.state, AMAS_DIRECTIVE_CANCELLED, "A cancelled directive says [sm_order.state].")
	TEST_ASSERT(!sm_engineer.has_head_order(), "The engineer is still under a cancelled directive.")

	// Stand By stops the unit where it is
	solar_engineer.end_task()
	solar_engineer.current_task = new /datum/amas_task/patrol(solar_engineer)
	var/datum/amas_head_order/standby = SSamas.issue_directive(ce, "Test CE", solar_engineer, /datum/amas_directive/stand_by)
	TEST_ASSERT_EQUAL(solar_order.state, AMAS_DIRECTIVE_CANCELLED, "A new directive did not supersede the old one.")
	solar_engineer.check_head_orders()
	TEST_ASSERT_NULL(solar_engineer.current_task, "Told to stand by, the engineer kept [solar_engineer.current_task?.describe()].")
	TEST_ASSERT(solar_engineer.standing_by(), "The engineer is not standing by.")

	// An objective that is met ends its directive as completed
	var/datum/amas_head_order/power_order = SSamas.issue_directive(ce, "Test CE", solar_engineer, /datum/amas_directive/restore_power)
	TEST_ASSERT_EQUAL(standby.state, AMAS_DIRECTIVE_CANCELLED, "Restore Power did not supersede Stand By.")
	var/datum/amas_watchdog/power/watchdog = SSamas.watchdogs[/datum/amas_watchdog/power]
	var/old_health = watchdog.health
	watchdog.health = 1
	solar_engineer.check_head_orders()
	watchdog.health = old_health
	TEST_ASSERT_EQUAL(power_order.state, AMAS_DIRECTIVE_COMPLETED, "With power fine, Restore Power is [power_order.state]: [power_order.blocker]")
	TEST_ASSERT(!solar_engineer.has_head_order(), "A completed directive is still on the engineer.")

	GLOB.amas.engine_waits_for_solars = waited
	for(var/datum/amas_brain/engineer as anything in engineers)
		qdel(engineer)
	for(var/datum/amas_head_order/order as anything in SSamas.head_orders)
		qdel(order)
	SSamas.head_orders.Cut()
