/**
 * Station events that use the alert banner and station notice system, so it is more than an assault alarm:
 * * The supply shuttle: a station notice when cargo calls it in. It is dropped if the shuttle docks before its turn.
 * * The evacuation shuttle: a blue countdown to its arrival, kept in step with the shuttle's own timer, taken down when
 *   it docks or is recalled. It sits under an assault and over a routine condition.
 * * A grid check: a steady "station power failure" banner until every station APC is back, under anything pressing.
 *
 * None of them plays music or flashes. The words live in presets.dm.
 */

/// Where the supply shuttle docks on the station
#define ALERT_SUPPLY_STATION_DOCK "cargo_home"
/// How often a power failure banner checks whether the power is back
#define ALERT_POWER_CHECK_INTERVAL (5 SECONDS)
/// How far the evacuation countdown may drift from the shuttle's timer before it is corrected
#define ALERT_EVAC_DRIFT (2 SECONDS)

// The supply shuttle

/obj/docking_port/mobile/supply/request(obj/docking_port/stationary/S)
	. = ..()
	if(alert_inbound_to_station())
		show_alert_notice_preset("supply_inbound", relevant = CALLBACK(src, PROC_REF(alert_inbound_to_station)))

/// Whether the supply shuttle is on its way to the station right now
/obj/docking_port/mobile/supply/proc/alert_inbound_to_station()
	return (mode == SHUTTLE_IGNITING || mode == SHUTTLE_CALL) && destination?.shuttle_id == ALERT_SUPPLY_STATION_DOCK

/obj/docking_port/mobile/supply/initiate_docking(obj/docking_port/stationary/new_dock, force = FALSE)
	. = ..()
	if(. == DOCKING_SUCCESS && getDockedId() == ALERT_SUPPLY_STATION_DOCK)
		clear_alert_notice("supply_inbound")

// The evacuation shuttle

/obj/docking_port/mobile/emergency/check()
	. = ..()
	alert_sync_eta()

/// Keeps the evacuation countdown in step with the shuttle: up while it flies to the station, down otherwise
/obj/docking_port/mobile/emergency/proc/alert_sync_eta()
	var/datum/alert_banner/banner = SSamas.alert_banners["evac_eta"]
	if(mode != SHUTTLE_CALL)
		if(banner)
			clear_alert_banner("evac_eta")
		return
	var/arrives_at = world.time + timeLeft(1)
	if(banner && abs(banner.countdown_end - arrives_at) <= ALERT_EVAC_DRIFT)
		return
	show_alert_preset("evac_eta", countdown = timeLeft(1))

// Power failures

/datum/round_event/grid_check/start()
	. = ..()
	show_alert_preset("power_failure")
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(alert_check_power_failure)), ALERT_POWER_CHECK_INTERVAL)

/// Whether any station APC is still in a forced power failure
/proc/alert_power_failure_ongoing()
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(is_station_level(apc.z) && !COOLDOWN_FINISHED(apc, failure_timer))
			return TRUE
	return FALSE

/// Takes the power failure banner down once the power is back, else looks again in a moment
/proc/alert_check_power_failure()
	if(isnull(SSamas.alert_banners["power_failure"]))
		return
	if(alert_power_failure_ongoing())
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(alert_check_power_failure)), ALERT_POWER_CHECK_INTERVAL)
		return
	clear_alert_banner("power_failure")

#undef ALERT_SUPPLY_STATION_DOCK
#undef ALERT_POWER_CHECK_INTERVAL
#undef ALERT_EVAC_DRIFT
