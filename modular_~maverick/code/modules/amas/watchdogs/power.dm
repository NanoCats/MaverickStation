/// The share of APCs on mains, with every grid SMES fed, at which the station counts as powered
#define AMAS_POWER_APCS_FINE 0.95

/**
 * Watches whether the station really has power: solar arrays wired up and making power, SMES units being fed,
 * and APCs running off the grid. It checks results, not switches, so a console set to track with no panels
 * wired to it does not count. A station running fine on any engine counts as powered, unwired solars or not.
 */
/datum/amas_watchdog/power
	name = "Power"
	dispatch_job = /datum/job/station_engineer
	dispatch_unit_model = /mob/living/silicon/robot/model/engineering
	dispatch_brain = /datum/amas_brain/engineering
	shortfall_threshold = 1
	grace_period = 5 MINUTES
	roundstart_bodies = 2
	max_bodies = 2

/datum/amas_watchdog/power/measure()
	SSamas.update_power_recovery()
	var/arrays_total = 0
	var/arrays_working = 0
	var/solar_output = 0
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(!is_station_level(console.z) || (console.machine_stat & BROKEN))
			continue
		arrays_total++
		if(length(console.connected_panels) && console.track != SOLAR_TRACK_OFF && console.lastgen > 0)
			arrays_working++
			solar_output += console.lastgen
	var/smes_total = 0
	var/smes_fed = 0
	for(var/obj/machinery/power/smes/smes as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/smes))
		if(!is_station_level(smes.z) || isnull(smes.terminal) || (smes.machine_stat & BROKEN) || !amas_smes_feeds_grid(smes))
			continue
		smes_total++
		if(smes.input_attempt && smes.output_attempt && smes.terminal.powernet?.avail > 0)
			smes_fed++
	var/apcs_total = 0
	var/apcs_powered = 0
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(!is_station_level(apc.z) || (apc.machine_stat & BROKEN))
			continue
		apcs_total++
		if(apc.main_status == APC_HAS_POWER)
			apcs_powered++
	status_text = "[arrays_working] of [arrays_total] solar arrays making power ([display_power(solar_output)]), [smes_fed] of [smes_total] SMES getting power in, [apcs_powered] of [apcs_total] APCs on mains"
	if(SSamas.power_recovery)
		status_text += ". Building generation ([display_power(SSamas.station_generation)] made, [display_power(SSamas.station_demand)] drawn): [SSamas.power_recovery_reason]"
	// A station with every grid SMES fed and its APCs on mains has power, whatever runs it. Unwired solars alone are
	// no shortfall: engineers on duty still wire them, but AMAS does not announce a power failure that is not there.
	if(apcs_total && apcs_powered >= apcs_total * AMAS_POWER_APCS_FINE && smes_fed >= smes_total)
		return 1
	var/list/scores = list()
	if(arrays_total)
		scores += arrays_working / arrays_total
	if(smes_total)
		scores += smes_fed / smes_total
	if(apcs_total)
		scores += apcs_powered / apcs_total
	if(!length(scores))
		return 1
	var/sum = 0
	for(var/score in scores)
		sum += score
	return sum / length(scores)

#undef AMAS_POWER_APCS_FINE
