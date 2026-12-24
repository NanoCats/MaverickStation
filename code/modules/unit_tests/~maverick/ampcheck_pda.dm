/// AmpCheck runs on a PDA and reads a power monitoring console on its Z level.
/datum/unit_test/ampcheck_pda

/datum/unit_test/ampcheck_pda/Run()
	var/obj/item/modular_computer/pda/pda = allocate(/obj/item/modular_computer/pda)
	var/obj/machinery/computer/monitor/console = allocate(/obj/machinery/computer/monitor)
	var/datum/computer_file/program/power_monitor/ampcheck = new
	TEST_ASSERT(pda.store_file(ampcheck), "Could not install AmpCheck on a PDA")
	TEST_ASSERT(ampcheck.is_supported_by_hardware(pda.hardware_flag), "AmpCheck refuses to run on a PDA")
	TEST_ASSERT(ampcheck.is_remote(), "AmpCheck on a PDA reads the wire under it instead of a console")
	TEST_ASSERT(console in ampcheck.get_remote_consoles(), "AmpCheck on a PDA did not list a console on its Z level")

	console.set_is_operational(TRUE)
	ampcheck.remote_console_ref = WEAKREF(console)
	TEST_ASSERT_EQUAL(ampcheck.get_remote_console(), console, "AmpCheck on a PDA lost the selected console")
	TEST_ASSERT_EQUAL(ampcheck.get_powernet(), console.get_powernet(), "AmpCheck on a PDA did not read the console's powernet")
	var/list/data = ampcheck.ui_data()
	TEST_ASSERT_EQUAL(data["selected"], REF(console), "AmpCheck on a PDA did not report the selected console")
	TEST_ASSERT(data["history"] == console.history, "AmpCheck on a PDA did not show the console's feed")

	console.set_is_operational(FALSE)
	TEST_ASSERT_NULL(ampcheck.get_remote_console(), "AmpCheck on a PDA read a console that is offline")
