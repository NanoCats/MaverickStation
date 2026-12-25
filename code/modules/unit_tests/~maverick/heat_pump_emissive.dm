/// Every mode a running heat pump can show needs an emissive state, or each one logs a missing icon state.
/datum/unit_test/heat_pump_emissive

/datum/unit_test/heat_pump_emissive/Run()
	var/obj/machinery/space_heater/heat_pump/pump = allocate(/obj/machinery/space_heater/heat_pump)
	for(var/mode in list("standby", "heat", "cool"))
		TEST_ASSERT(icon_exists(pump.icon, "[pump.base_icon_state]-[mode]-emissive"), "The heat pump has no emissive state for [mode] mode.")
		pump.on = TRUE
		pump.mode = mode
		pump.update_appearance()
		TEST_ASSERT_EQUAL(pump.icon_state, "[pump.base_icon_state]-[mode]", "The heat pump shows the wrong state in [mode] mode.")
	TEST_ASSERT(icon_exists(pump.icon, "[pump.base_icon_state]-off"), "The heat pump lost its off state.")
	TEST_ASSERT(icon_exists(pump.icon, "[pump.base_icon_state]-open"), "The heat pump lost its open panel state.")
	pump.on = FALSE
