/**
 * Runs a solar array's power past its SMES straight into the grid during a blackout (Aeri, Jan 1: "you can bypass the
 * SMES device to put solar directly into the grid when the station is relying on just solars in an emergency").
 * A drained SMES between an array and the station holds back what the array makes while it charges, so an engineer
 * lays a short cable from the array's side to the grid's side, the way a crew member bridges it by hand. The SMES stays
 * on the joined net as a battery, so the bypass is left in place after the blackout.
 */
/datum/amas_task/wire_solars/grid_tie/smes_bypass
	name = "Running solar past an SMES"

/// How long a bypass cable may be: it only goes round the SMES
#define AMAS_SMES_BYPASS_MAX 6
/// An SMES at or under this charge, out of the 5 its charge display shows, is too drained to pass solar on well
#define AMAS_SMES_BYPASS_CHARGE 1

/**
 * The grid SMES that stands between a solar array and the rooms, when it is the array's only way to them and too drained
 * or broken to pass the power on. Null when the array reaches an APC itself, or its SMES is charged.
 */
/proc/amas_solar_bypass_smes(obj/machinery/power/solar_control/console)
	var/datum/powernet/net = console.powernet
	if(isnull(net) || amas_net_powers_rooms(net))
		return null
	for(var/obj/machinery/power/terminal/terminal in net.nodes)
		var/obj/machinery/power/smes/smes = terminal.master
		if(!istype(smes) || isnull(smes.powernet) || smes.powernet == net || !amas_net_powers_rooms(smes.powernet))
			continue
		if((smes.machine_stat & BROKEN) || !length(smes.component_parts) || smes.chargedisplay() <= AMAS_SMES_BYPASS_CHARGE)
			return smes
	return null

/datum/amas_task/wire_solars/grid_tie/smes_bypass/pick_target()
	if(!SSamas.power_recovery || isnull(get_coil()))
		return FALSE
	var/closest_distance = INFINITY
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(console.z != brain.body.z || !is_station_level(console.z) || (console.machine_stat & BROKEN) || console_claimed(console))
			continue
		var/list/turf/found_gap = find_gap(console)
		if(!length(found_gap) || !brain.is_reachable(found_gap[1]))
			continue
		var/distance = get_dist(brain.body, found_gap[1])
		if(distance >= closest_distance)
			continue
		closest_distance = distance
		console_ref = WEAKREF(console)
		gap = found_gap
		route = found_gap.Copy()
		target = found_gap[1]
	return !isnull(target)

/datum/amas_task/wire_solars/grid_tie/smes_bypass/find_gap(obj/machinery/power/solar_control/console)
	var/obj/machinery/power/smes/smes = amas_solar_bypass_smes(console)
	if(isnull(smes) || isnull(get_coil()))
		return null
	var/list/turf/found_gap = amas_find_cable_gap(console.powernet, list(smes.powernet), AMAS_SMES_BYPASS_MAX)
	if(!length(found_gap))
		SSamas.power_search_misses["[name]: no short way round the SMES"] += 1
		return null
	return found_gap

/datum/amas_task/wire_solars/grid_tie/smes_bypass/finish_wiring(mob/living/worker)
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	if(QDELETED(console) || !amas_net_powers_rooms(console.powernet))
		return
	brain.log_activity("Ran the [get_area_name(console, TRUE)] solar array past its SMES, straight into the grid.")
	log_game("AMAS: [worker.real_name] bypassed the SMES for [console] at [AREACOORD(console)].")

/datum/amas_task/wire_solars/grid_tie/smes_bypass/describe()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	return "running the solar array at [console ? get_area_name(console, TRUE) : "nowhere"] past its SMES"

/datum/amas_task/wire_solars/grid_tie/smes_bypass/callout_line()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	return console ? "Bypassing the [get_area_name(console, TRUE)] SMES. Solar goes straight to the grid." : null

#undef AMAS_SMES_BYPASS_MAX
#undef AMAS_SMES_BYPASS_CHARGE
