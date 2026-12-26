/**
 * Tracing a fire alarm to its fault, the way the alarm's own Fault Location line points a player to it.
 *
 * A fire alarm goes off because a firelock saw bad air on one side. That side is the fault: the room whose air needs
 * fixing, or the hole whose hull needs sealing. Atmos techs answer the air alarm there before any other, and the room
 * with the trip waits until it is clear. Round 70, note 28: atmos reset random alarms while the incinerator kept
 * tripping its shutter ("Fault Location: Incinerator emergency shutter").
 *
 * When the bad side is somewhere nobody keeps breathable, like the incinerator or a maintenance void, there is
 * nothing to fix. The alarm is left alone for a long while and the trace is noted once, instead of a reset loop.
 */

/datum/controller/subsystem/amas
	/// Rooms a tripped firelock sees bad air in, to the room whose fire alarm it set off
	var/list/fire_fault_rooms = list()
	/// world.time the fault rooms are worked out again
	var/fire_fault_rooms_at = 0
	/// Rooms whose trips we already traced to somewhere nobody keeps, so the note goes out once
	var/list/fire_faults_noted = list()

/**
 * The rooms whose bad air is tripping a room's firelocks: the far side of the firelock, or the room itself.
 * A room that is on fire counts as its own fault.
 */
/proc/amas_fire_fault_sides(area/room)
	. = list()
	for(var/obj/effect/hotspot/hotspot as anything in SSair.hotspots)
		if(get_area(hotspot) == room)
			. |= room
			break
	for(var/obj/machinery/door/firedoor/firelock as anything in room.active_firelocks)
		for(var/turf/open/near in RANGE_TURFS(1, firelock))
			if(!(near.flags_1 & INITIALIZED_1))
				continue
			if(isspaceturf(near) || firelock.check_atmos(near))
				. |= get_area(near)

/// Works out which rooms are the faults behind the station's fire alarms. Shared for a few seconds.
/datum/controller/subsystem/amas/proc/get_fire_fault_rooms()
	if(world.time < fire_fault_rooms_at)
		return fire_fault_rooms
	fire_fault_rooms_at = world.time + AMAS_FIRE_FAULT_REFRESH
	fire_fault_rooms = list()
	for(var/area_type in GLOB.the_station_areas)
		var/area/room = GLOB.areas_by_type[area_type]
		if(isnull(room) || !room.fire)
			continue
		for(var/area/side as anything in amas_fire_fault_sides(room))
			fire_fault_rooms[side] = room
	return fire_fault_rooms

/**
 * Whether every fault behind a room's fire alarm is somewhere nobody keeps breathable, so no fix will ever clear it.
 * Notes it once, and leaves the alarm alone for the longest rest.
 */
/datum/controller/subsystem/amas/proc/fire_fault_unfixable(area/room, datum/amas_brain/asking)
	var/list/sides = amas_fire_fault_sides(room)
	if(!length(sides))
		return FALSE
	for(var/area/side as anything in sides)
		if(amas_is_kept_area(side) && !istype(side, /area/space))
			return FALSE
	fire_alarm_retry_at[room] = max(fire_alarm_retry_at[room], world.time + AMAS_FIRE_ALARM_BACKOFF_MAX)
	if(!fire_faults_noted[room])
		fire_faults_noted[room] = TRUE
		var/where = room.fault_location ? "[room.fault_location], which faces [english_list(sides)]" : english_list(sides)
		asking?.log_activity("Traced the fire alarm in [room] to [where]. Nothing to fix there, so leaving that alarm be.")
		log_game("AMAS: traced the fire alarm in [room] to [where], which nobody keeps breathable.")
	return TRUE

/// The fire alarm whose fault an air alarm sits in, or null
/proc/amas_fire_alarm_traced_to(obj/machinery/airalarm/alarm)
	return SSamas.get_fire_fault_rooms()[get_area(alarm)]

// The air alarm at the fault comes first. Every other alarm waits behind it, so a quiet station picks as before.
/datum/amas_task/fix_air_alarm/candidate_cost(obj/machinery/airalarm/candidate)
	. = ..()
	if(!length(SSamas.get_fire_fault_rooms()))
		return
	if(isnull(amas_fire_alarm_traced_to(candidate)))
		. += world.maxx + world.maxy
