/// A component whose pipenet was already torn down (an explosion took the pipes first)
/// lets its gas out into the room instead of runtiming on the missing pipenet.
/datum/unit_test/relocate_airs_torn_pipenet

/datum/unit_test/relocate_airs_torn_pipenet/Run()
	var/obj/machinery/atmospherics/components/binary/pump/pump = allocate(/obj/machinery/atmospherics/components/binary/pump)
	var/obj/machinery/atmospherics/pipe/smart/pipe = allocate(/obj/machinery/atmospherics/pipe/smart)
	pump.nodes[1] = pipe
	pump.parents[1] = null
	var/datum/gas_mixture/inside = pump.airs[1]
	inside.assert_gas(/datum/gas/nitrogen)
	inside.gases[/datum/gas/nitrogen][MOLES] = 50
	var/turf/open/floor = get_turf(pump)
	var/moles_before = floor.air.total_moles()
	pump.relocate_airs()
	pump.nodes[1] = null
	TEST_ASSERT(floor.air.total_moles() > moles_before, "The gas did not reach the room")
	floor.remove_air(floor.air.total_moles() - moles_before)
