/// AmpCheck runs on a PDA and reads the consoles on its Z level: power monitoring
/// consoles and modular computers with AmpCheck installed.
/datum/unit_test/ampcheck_pda

/datum/unit_test/ampcheck_pda/Run()
	var/obj/item/modular_computer/pda/pda = allocate(/obj/item/modular_computer/pda)
	var/obj/machinery/computer/monitor/monitor_console = allocate(/obj/machinery/computer/monitor)
	var/obj/machinery/modular_computer/preset/engineering/modular_console = allocate(/obj/machinery/modular_computer/preset/engineering)
	var/obj/machinery/modular_computer/preset/research/other_console = allocate(/obj/machinery/modular_computer/preset/research)
	var/datum/computer_file/program/power_monitor/ampcheck = new
	TEST_ASSERT(pda.store_file(ampcheck), "Could not install AmpCheck on a PDA")
	TEST_ASSERT(ampcheck.is_supported_by_hardware(pda.hardware_flag), "AmpCheck refuses to run on a PDA")
	TEST_ASSERT(ampcheck.is_remote(), "AmpCheck on a PDA reads the wire under it instead of a console")

	var/list/consoles = ampcheck.get_remote_consoles()
	TEST_ASSERT(monitor_console in consoles, "AmpCheck on a PDA did not list a power monitoring console")
	TEST_ASSERT(modular_console in consoles, "AmpCheck on a PDA did not list a modular computer running AmpCheck")
	TEST_ASSERT(!(other_console in consoles), "AmpCheck on a PDA listed a modular computer without AmpCheck")

	monitor_console.set_is_operational(TRUE)
	ampcheck.select_console(monitor_console)
	TEST_ASSERT_EQUAL(ampcheck.get_remote_console(), monitor_console, "AmpCheck on a PDA lost the selected console")
	TEST_ASSERT_EQUAL(ampcheck.get_powernet(), monitor_console.get_powernet(), "AmpCheck on a PDA did not read the console's powernet")
	var/list/data = ampcheck.ui_data()
	TEST_ASSERT_EQUAL(data["selected"], REF(monitor_console), "AmpCheck on a PDA did not report the selected console")
	TEST_ASSERT(data["history"] == monitor_console.history, "AmpCheck on a PDA did not show the console's feed")

	monitor_console.set_is_operational(FALSE)
	TEST_ASSERT_NULL(ampcheck.get_remote_console(), "AmpCheck on a PDA read a console that is offline")

	modular_console.set_is_operational(TRUE)
	ampcheck.select_console(modular_console)
	var/datum/computer_file/program/power_monitor/console_program = ampcheck.get_console_program(modular_console)
	TEST_ASSERT_NOTNULL(console_program, "The engineering console has no AmpCheck")
	TEST_ASSERT_EQUAL(ampcheck.get_remote_console(), modular_console, "AmpCheck on a PDA lost the selected modular computer")
	TEST_ASSERT_EQUAL(ampcheck.get_powernet(), console_program.get_powernet(), "AmpCheck on a PDA did not read the modular computer's powernet")
