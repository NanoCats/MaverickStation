/// Atmos machines made while a lazy template loads wait until the load is done before they process
/datum/unit_test/lazy_template_atmos_hold

/datum/unit_test/lazy_template_atmos_hold/Run()
	SSair.lazy_template_loads++
	var/obj/machinery/atmospherics/components/binary/pump/on/pump = allocate(/obj/machinery/atmospherics/components/binary/pump/on)
	var/held = (pump in SSair.held_template_machines)
	var/processing_early = pump.atmos_processing
	SSair.lazy_template_loads--
	SSair.release_template_machines()

	TEST_ASSERT(held, "A pump made during a lazy template load was not held back")
	TEST_ASSERT(!processing_early, "A pump made during a lazy template load started processing before the load finished")
	TEST_ASSERT(pump.atmos_processing, "A held pump did not start processing once the lazy template load finished")
	TEST_ASSERT(!length(SSair.held_template_machines), "Machines are still held after the lazy template load finished")
