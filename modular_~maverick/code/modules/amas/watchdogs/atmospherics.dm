/**
 * Watches for fires and air alarms on the station and sends an atmos tech to deal with them. Any fire, any room
 * with its fire alarm going and any air alarm at hazard level is trouble: one is a shortfall, more is worse.
 */
/datum/amas_watchdog/atmospherics
	name = "Atmospherics"
	dispatch_job = /datum/job/atmospheric_technician
	dispatch_automaton_brain = /datum/amas_brain/atmospherics/automaton
	// Atmospheric technicians are automatons. An admin can still build an atmospherics cyborg by hand.
	dispatch_unit_model = null
	dispatch_brain = /datum/amas_brain/atmospherics
	unit_chance = 0
	grace_period = 1 MINUTES
	max_bodies = 2

/datum/amas_watchdog/atmospherics/measure()
	var/fires = 0
	for(var/obj/effect/hotspot/hotspot as anything in SSair.hotspots)
		if(!QDELETED(hotspot) && is_station_level(hotspot.z))
			fires++
	var/fire_alarms = 0
	for(var/area_type in GLOB.the_station_areas)
		var/area/room = GLOB.areas_by_type[area_type]
		if(room?.fire)
			fire_alarms++
	var/air_alarms = 0
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		if(alarm.danger_level >= AIR_ALARM_ALERT_HAZARD && is_station_level(alarm.z) && amas_is_kept_area(get_area(alarm)) && !(alarm.machine_stat & (NOPOWER|BROKEN)))
			air_alarms++
	if(!fires && !fire_alarms && !air_alarms)
		status_text = "No fires or air alarms"
		return 1
	status_text = "[fires] burning [fires == 1 ? "tile" : "tiles"], [fire_alarms] fire [fire_alarms == 1 ? "alarm" : "alarms"], [air_alarms] air [air_alarms == 1 ? "alarm" : "alarms"]"
	// One alarm is already a shortfall. A fire counts more than an alarm.
	return max(0, 0.45 - 0.05 * (fire_alarms + air_alarms) - (fires ? 0.2 : 0))
