/**
 * Air alarms after a blast, worked the way a player atmos tech or AI works them. (Aeri's notes, Dec 30.)
 *
 * The AMAS core watches the Canary. When a blast sets off alarms, it reports the place on the engineering channel and
 * asks atmos to check it out. Then each blasted room's air alarm gets the mode the room needs:
 * - Off while the room is still open to space and the Canary shows its air alarm, so its vents and scrubbers stop
 *   pushing the station's air out through the hole.
 * - Refill once the engineers have sealed it and the air is still thin, until it is back near one atmosphere.
 * - Filtering again after that, the normal mode.
 *
 * The core sets the mode from its console while it is up and no player AI is on duty, as an AI does. Otherwise an atmos
 * tech walks to the alarm and sets it by hand, and stays to switch Refill off once the room is full, because Refill
 * pushes rooms toward three atmospheres. An alarm a player set to some other mode is left alone.
 */
/datum/controller/subsystem/amas
	/// Air alarms an AMAS unit or the core set, as alarm to the mode it set
	var/list/obj/machinery/airalarm/alarm_modes_set = list()
	/// Blasts the core already reported, as epicenter to TRUE
	var/list/turf/blast_reports = list()
	/// Whether the core's two second watch over rooms it is refilling is running
	var/refill_watch_running = FALSE
	/// The rooms the cleanup zones reach, see amas_blasted_rooms()
	var/list/area/blasted_rooms = list()
	var/blasted_rooms_at = -1

/// The mode a room's air alarm should be in after a blast, or null to leave it as it is
/proc/amas_alarm_mode_wanted(obj/machinery/airalarm/alarm)
	if(QDELETED(alarm) || (alarm.machine_stat & (NOPOWER|BROKEN)) || !is_station_level(alarm.z))
		return null
	var/area/room = get_area(alarm)
	if(!istype(room, /area/station) || !amas_room_meant_for_air(room))
		return null
	var/current = alarm.selected_mode?.type
	var/ours = SSamas.alarm_modes_set[alarm]
	// Only rooms a blast reached. Atmospherics itself runs open to space on some maps, and its alarm is not ours to touch.
	if(!ours && !amas_blasted_rooms()[room])
		return null
	if(current != ours)
		// Somebody changed it since we did: theirs to run
		if(ours)
			SSamas.alarm_modes_set -= alarm
		ours = null
		if(current != /datum/air_alarm_mode/filtering)
			return null
	var/turf/spot = get_turf(alarm)
	var/datum/gas_mixture/air = spot.return_air()
	var/pressure = air ? air.return_pressure() : 0
	if(!amas_room_sealed(spot))
		// Open to space and the Canary knows it: stop feeding air through the hole
		if(current != /datum/air_alarm_mode/off && SSamas.canary_shows(ALARM_ATMOS, room))
			return /datum/air_alarm_mode/off
		return null
	// Only a room that has stayed sealed for a while gets its air back
	if(!amas_room_sealed_steady(spot))
		return null
	switch(ours)
		if(/datum/air_alarm_mode/refill)
			if(pressure >= ONE_ATMOSPHERE * AMAS_ALARM_REFILL_DONE)
				return /datum/air_alarm_mode/filtering
			return null
		if(/datum/air_alarm_mode/off)
			if(pressure < ONE_ATMOSPHERE * AMAS_ALARM_REFILL_BELOW && amas_room_vents_can_fill(room))
				return /datum/air_alarm_mode/refill
			return /datum/air_alarm_mode/filtering
	if(pressure < ONE_ATMOSPHERE * AMAS_ALARM_REFILL_BELOW && amas_room_vents_can_fill(room))
		return /datum/air_alarm_mode/refill
	return null

/// The rooms the current cleanup zones reach, worked out once a tick, as area to TRUE
/proc/amas_blasted_rooms()
	if(SSamas.blasted_rooms_at == world.time)
		return SSamas.blasted_rooms
	SSamas.blasted_rooms_at = world.time
	SSamas.blasted_rooms = list()
	for(var/turf/epicenter as anything in SSamas.cleanup_zones)
		for(var/turf/spot as anything in RANGE_TURFS(SSamas.cleanup_zones[epicenter], epicenter))
			SSamas.blasted_rooms[spot.loc] = TRUE
	return SSamas.blasted_rooms

/// Whether a room has a vent with air behind it to give, so Refill would do something
/proc/amas_room_vents_can_fill(area/room)
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in room.air_vents)
		var/datum/gas_mixture/supply = vent.airs[1]
		if(vent.is_operational && !vent.welded && vent.nodes[1] && supply && supply.return_pressure() >= ONE_ATMOSPHERE * 0.5)
			return TRUE
	return FALSE

/// Sets an air alarm's mode for AMAS and writes it down. Who is the unit or the core doing it.
/proc/amas_set_alarm_mode(obj/machinery/airalarm/alarm, mode_path, atom/who)
	alarm.select_mode(who, mode_path)
	SSamas.alarm_modes_set[alarm] = mode_path
	if(mode_path == /datum/air_alarm_mode/filtering)
		SSamas.alarm_modes_set -= alarm
	var/datum/air_alarm_mode/mode = GLOB.air_alarm_modes[mode_path]
	alarm.investigate_log("was set to [mode.name] by [isliving(who) ? key_name(who) : "the AMAS core"].", INVESTIGATE_ATMOS)
	return mode.name

/// Every air alarm on the station whose room needs a new mode, as alarm to the mode
/proc/amas_alarms_needing_modes()
	. = list()
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		var/wanted = amas_alarm_mode_wanted(alarm)
		if(wanted)
			.[alarm] = wanted

/// Whether the core sets air alarms itself right now, from its console
/datum/controller/subsystem/amas/proc/core_runs_alarms()
	return core_online() && !player_ai_on_duty()

/// Runs on every AMAS check: the core reports new blasts and sets the air alarms it can reach
/datum/controller/subsystem/amas/proc/watch_blast_air()
	report_blasts()
	if(!core_runs_alarms())
		return
	var/list/needing = amas_alarms_needing_modes()
	for(var/obj/machinery/airalarm/alarm as anything in needing)
		if(alarm.aidisabled)
			continue
		var/mode_name = amas_set_alarm_mode(alarm, needing[alarm], ai_core)
		log_game("AMAS: the AMAS core set the air alarm in [get_area_name(alarm, TRUE)] to [mode_name].")
		if(needing[alarm] == /datum/air_alarm_mode/refill)
			start_refill_watch()

/// The core reports each blast once on the engineering channel, when the Canary shows its alarms or soon after
/datum/controller/subsystem/amas/proc/report_blasts()
	for(var/turf/epicenter as anything in blast_zones)
		if(blast_reports[epicenter])
			continue
		var/area/room = get_area(epicenter)
		var/alarmed = canary_shows(ALARM_ATMOS, room) || canary_shows(ALARM_FIRE, room)
		if(!alarmed && world.time < blast_zone_times[epicenter] + AMAS_BLAST_REPORT_WAIT)
			continue
		blast_reports[epicenter] = TRUE
		if(!core_online() || player_ai_on_duty() || !istype(room, /area/station))
			continue
		var/message = replacetext(pick(GLOB.amas.lines["core_blast_report"]), "%place%", get_area_name(room, TRUE))
		dispatch_radio(ai_core, message, RADIO_CHANNEL_ENGINEERING)

/// Watches rooms the core is refilling every two seconds, so none goes past one atmosphere toward Refill's three
/datum/controller/subsystem/amas/proc/start_refill_watch()
	if(refill_watch_running)
		return
	refill_watch_running = TRUE
	addtimer(CALLBACK(src, PROC_REF(watch_refills)), 2 SECONDS)

/datum/controller/subsystem/amas/proc/watch_refills()
	var/refilling = FALSE
	for(var/obj/machinery/airalarm/alarm as anything in alarm_modes_set)
		if(alarm_modes_set[alarm] != /datum/air_alarm_mode/refill)
			continue
		var/wanted = amas_alarm_mode_wanted(alarm)
		if(wanted && core_runs_alarms() && !alarm.aidisabled)
			var/mode_name = amas_set_alarm_mode(alarm, wanted, ai_core)
			log_game("AMAS: the AMAS core set the air alarm in [get_area_name(alarm, TRUE)] to [mode_name].")
		if(alarm_modes_set[alarm] == /datum/air_alarm_mode/refill)
			refilling = TRUE
	if(!refilling)
		refill_watch_running = FALSE
		return
	addtimer(CALLBACK(src, PROC_REF(watch_refills)), 2 SECONDS)

/**
 * Setting an air alarm by hand, when the core is down or a player AI is on duty, or the core cannot reach the alarm.
 * The tech stays at an alarm it set to Refill and turns it back to Filtering once the room is full.
 */
/datum/amas_task/set_room_alarm
	name = "Setting an air alarm"
	continuous = TRUE
	/// When this tech set the alarm to Refill, to give up and go back to Filtering if the room never fills
	var/refill_since

/datum/amas_task/set_room_alarm/get_candidates()
	var/list/found = list()
	var/core_does_it = SSamas.core_runs_alarms()
	for(var/obj/machinery/airalarm/alarm as anything in amas_alarms_needing_modes())
		if(!core_does_it || alarm.aidisabled)
			found += alarm
	return found

/datum/amas_task/set_room_alarm/needs_job(obj/machinery/airalarm/alarm)
	if(isnull(amas_alarm_mode_wanted(alarm)))
		return FALSE
	return !SSamas.core_runs_alarms() || alarm.aidisabled

/datum/amas_task/set_room_alarm/still_needed()
	if(QDELETED(target))
		return FALSE
	// Stay while our Refill runs, to turn it off in time
	if(SSamas.alarm_modes_set[target] == /datum/air_alarm_mode/refill)
		return TRUE
	return needs_job(target)

/datum/amas_task/set_room_alarm/describe()
	if(SSamas.alarm_modes_set[target] == /datum/air_alarm_mode/refill)
		return "refilling the air in [get_area_name(target, TRUE)]"
	return "setting the air alarm in [get_area_name(target, TRUE)]"

/datum/amas_task/set_room_alarm/do_job(mob/living/worker)
	var/obj/machinery/airalarm/alarm = target
	var/wanted = amas_alarm_mode_wanted(alarm)
	if(isnull(wanted) && SSamas.alarm_modes_set[alarm] == /datum/air_alarm_mode/refill && refill_since && world.time > refill_since + AMAS_ALARM_REFILL_STAY)
		// The vents are not filling it: back to normal rather than leave Refill running with nobody watching
		wanted = /datum/air_alarm_mode/filtering
	if(isnull(wanted))
		// Somebody else changed the alarm: let it go
		if(SSamas.alarm_modes_set[alarm] == /datum/air_alarm_mode/refill && alarm.selected_mode?.type != /datum/air_alarm_mode/refill)
			SSamas.alarm_modes_set -= alarm
		return
	var/mode_name = amas_set_alarm_mode(alarm, wanted, worker)
	refill_since = wanted == /datum/air_alarm_mode/refill ? world.time : null
	worker.visible_message(span_notice("[worker] sets the air alarm to [mode_name]."))
	var/why
	switch(wanted)
		if(/datum/air_alarm_mode/off)
			why = ", the room is still open to space"
		if(/datum/air_alarm_mode/refill)
			why = ", the room is sealed again"
		else
			why = ", the air is back"
	brain.log_activity("Set the air alarm in [get_area_name(alarm, TRUE)] to [mode_name][why].")
