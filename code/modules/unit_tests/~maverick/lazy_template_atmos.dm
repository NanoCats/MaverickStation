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

/// A damaged passive vent should wait for a real volume before exchanging gas.
/datum/unit_test/maverick_vent_equalization

/datum/unit_test/maverick_vent_equalization/Run()
	var/datum/gas_mixture/pipe = allocate(/datum/gas_mixture)
	var/datum/gas_mixture/room = allocate(/datum/gas_mixture)
	room.moles[/datum/gas/oxygen] = 20
	room.temperature = T20C
	pipe.temperature = T20C
	pipe.volume = 0
	TEST_ASSERT(!pipe.equalize(room) && !room.equalize(pipe), "Zero-volume vent transferred gas.")
	TEST_ASSERT_EQUAL(room.moles[/datum/gas/oxygen], 20, "A disconnected vent consumed oxygen.")
	pipe.volume = room.volume
	room.temperature = 0
	pipe.temperature = 0
	TEST_ASSERT(!pipe.equalize(room), "Invalid temperature allowed a pressure transfer.")
	room.temperature = T20C
	pipe.temperature = T20C
	TEST_ASSERT(pipe.equalize(room), "Reconnected vent failed to equalize.")
	TEST_ASSERT_EQUAL(pipe.moles[/datum/gas/oxygen], 10, "Equal volumes failed to split the gas evenly.")

/// A space neighbour already processed this cycle goes straight to the late-share pass.
/datum/unit_test/maverick_late_share

/datum/unit_test/maverick_late_share/Run()
	var/turf/open/source = run_loc_floor_bottom_left
	var/turf/open/neighbor = get_step(source, EAST)
	var/list/old_adjacent = source.atmos_adjacent_turfs
	var/old_late = neighbor.run_later
	var/old_cycle = neighbor.current_cycle
	var/old_source_cycle = source.current_cycle
	var/source_archive = source.archived_cycle
	var/neighbor_archive = neighbor.archived_cycle
	var/source_ticker = source.significant_share_ticker
	var/neighbor_ticker = neighbor.significant_share_ticker
	var/old_pressure = source.pressure_difference
	var/old_direction = source.pressure_direction
	var/was_pressurized = (source in SSair.high_pressure_delta)
	var/old_air = source.air
	var/old_other = neighbor.air
	var/datum/excited_group/old_group = source.excited_group
	source.excited_group = null
	source.air = allocate(/datum/gas_mixture/turf)
	neighbor.air = allocate(/datum/gas_mixture/turf)
	source.air.temperature = T20C
	neighbor.air.temperature = T20C
	source.air.moles[/datum/gas/oxygen] = 30
	source.atmos_adjacent_turfs = list(neighbor)
	neighbor.run_later = TRUE
	neighbor.current_cycle = SSair.times_fired + 1
	neighbor.archive()
	source.process_cell(neighbor.current_cycle)
	var/datum/excited_group/created = source.excited_group
	var/shared = source.air.last_share > MINIMUM_MOLES_DELTA_TO_MOVE
	created?.garbage_collect()
	source.excited_group = old_group
	source.atmos_adjacent_turfs = old_adjacent
	source.air = old_air
	neighbor.air = old_other
	neighbor.current_cycle = old_cycle
	source.current_cycle = old_source_cycle
	source.archived_cycle = source_archive
	neighbor.archived_cycle = neighbor_archive
	source.significant_share_ticker = source_ticker
	neighbor.significant_share_ticker = neighbor_ticker
	source.pressure_difference = old_pressure
	source.pressure_direction = old_direction
	if(!was_pressurized)
		SSair.high_pressure_delta -= source
	neighbor.run_later = old_late
	TEST_ASSERT(shared && created, "A significant late share did not keep the venting tile active.")
