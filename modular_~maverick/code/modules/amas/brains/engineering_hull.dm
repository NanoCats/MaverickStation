/**
 * Hull repair after an explosion, the way Aeri showed it in her hull breach recording:
 * walls and floor first, since that makes everything after so much easier, then the windows,
 * then the fire alarms once the rooms hold air again.
 *
 * AMAS taps the blueprints: at roundstart it notes where the station's walls and full tile windows stand,
 * so a unit puts back what was there. Everything it builds is paid for out of the station's ore silo.
 */

/datum/controller/subsystem/amas
	/// The station as built: turf to wall type, for every wall in a station area on a station level
	var/list/turf/blueprint_walls = list()
	/// The station as built: turf to window type, for every full tile window over a grille in a station area
	var/list/turf/blueprint_windows = list()
	/// Places an explosion hit that units still have to check over: epicenter turf to how far it reached
	var/list/turf/blast_zones = list()
	/// Whether the blueprints have been taken yet. AMAS starts before the map loads, so this waits for the round to start.
	var/blueprints_noted = FALSE

/datum/controller/subsystem/amas/Initialize()
	. = ..()
	if(. == SS_INIT_NO_NEED)
		return
	RegisterSignal(SSdcs, COMSIG_TICKER_ROUND_STARTING, PROC_REF(on_round_starting_blueprints))

/datum/controller/subsystem/amas/proc/on_round_starting_blueprints(datum/source)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(note_blueprints))

/// Notes where the station's walls and full tile windows stand, so units can put them back after an explosion.
/// Runs once, at round start, or on first need if the round started without it.
/datum/controller/subsystem/amas/proc/note_blueprints()
	if(blueprints_noted)
		return
	blueprints_noted = TRUE
	for(var/z_level in SSmapping.levels_by_trait(ZTRAIT_STATION))
		for(var/turf/spot as anything in Z_TURFS(z_level))
			if(!istype(spot.loc, /area/station))
				continue
			if(iswallturf(spot))
				blueprint_walls[spot] = spot.type
				continue
			if(!(locate(/obj/structure/grille) in spot))
				continue
			for(var/obj/structure/window/window in spot)
				if(window.fulltile)
					blueprint_windows[spot] = window.type
					break
		CHECK_TICK

/// Marks where an explosion hit, for the engineers to check over. Called from the explosion alarm.
/datum/controller/subsystem/amas/proc/note_blast_zone(turf/epicenter, devastation_range, heavy_impact_range, light_impact_range)
	var/reach = max(devastation_range, heavy_impact_range, light_impact_range)
	if(reach <= 0)
		return
	note_blueprints()
	blast_zones[epicenter] = max(blast_zones[epicenter], min(reach, AMAS_HULL_MAX_REACH))

/// Every tile in a blast zone that still needs hull work, to what it needs. A zone with nothing left is dropped.
/datum/controller/subsystem/amas/proc/hull_faults()
	var/list/faults = list()
	for(var/turf/epicenter as anything in blast_zones)
		var/found = FALSE
		for(var/turf/spot as anything in RANGE_TURFS(blast_zones[epicenter], epicenter))
			var/fault = amas_hull_fault(spot)
			if(fault)
				faults[spot] = fault
				found = TRUE
		if(!found && !length(amas_blast_alarms(epicenter, blast_zones[epicenter])))
			blast_zones -= epicenter
	return faults

/**
 * What a tile needs to be whole again, or null: plating where the floor was blown out to space,
 * the wall that stood there, or the window that stood there over its grille.
 */
/proc/amas_hull_fault(turf/spot)
	if(!istype(spot?.loc, /area/station))
		return null
	if(isspaceturf(spot) || istype(spot, /turf/open/misc/asteroid/airless))
		return AMAS_HULL_FLOOR
	if(!isopenturf(spot))
		return null
	if(SSamas.blueprint_walls[spot])
		return AMAS_HULL_WALL
	var/window_type = SSamas.blueprint_windows[spot]
	if(window_type && !(locate(/obj/structure/window) in spot))
		return AMAS_HULL_WINDOW
	return null

/// What a hull job costs, as a list of material type to amount
/proc/amas_hull_cost(fault, turf/spot)
	switch(fault)
		if(AMAS_HULL_FLOOR)
			// A lattice from rods, then a floor tile on top
			return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.75)
		if(AMAS_HULL_WALL)
			var/wall_type = SSamas.blueprint_walls[spot]
			if(ispath(wall_type, /turf/closed/wall/r_wall) && amas_silo_has(list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/alloy/plasteel = SHEET_MATERIAL_AMOUNT * 2)))
				return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/alloy/plasteel = SHEET_MATERIAL_AMOUNT * 2)
			// A girder and two sheets of plating
			return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4)
		if(AMAS_HULL_WINDOW)
			// A grille from rods, and two sheets of glass, reinforced with rods for a reinforced window
			var/window_type = SSamas.blueprint_windows[spot]
			if(ispath(window_type, /obj/structure/window/reinforced))
				return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
			return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
	return list()

/// Whether the station's ore silo holds these materials
/proc/amas_silo_has(list/mats)
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo) || !length(mats))
		return FALSE
	for(var/mat_type in mats)
		if(!silo.materials.has_enough_of_material(SSmaterials.get_material(mat_type), mats[mat_type]))
			return FALSE
	return TRUE

/// Takes materials out of the station's ore silo for AMAS work, with a line in the silo log. Returns TRUE if it could pay.
/proc/amas_silo_pay(list/mats, noun)
	if(!amas_silo_has(mats))
		return FALSE
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	var/list/paid = list()
	for(var/mat_type in mats)
		var/datum/material/mat = SSmaterials.get_material(mat_type)
		silo.materials.use_amount_mat(mats[mat_type], mat)
		paid[mat] = -mats[mat_type]
	silo.silo_log(silo, "used", 1, noun, paid)
	return TRUE

/// The fire alarms going off in the rooms a blast hit, that a unit can reset because the room holds air again
/proc/amas_blast_alarms(turf/epicenter, reach)
	. = list()
	var/list/area/rooms = list()
	for(var/turf/spot as anything in RANGE_TURFS(reach, epicenter))
		if(istype(spot.loc, /area/station))
			rooms[spot.loc] = TRUE
	for(var/area/station/room as anything in rooms)
		if(!room.fire)
			continue
		for(var/obj/machinery/firealarm/alarm as anything in room.firealarms)
			if(alarm.is_operational && alarm.can_reset)
				. += alarm
				break

/// Whether a room is safe enough to clear its fire alarm: no hull work left in it, and the air by the alarm is fit to breathe
/proc/amas_room_holds_air(obj/machinery/firealarm/alarm)
	var/turf/open/spot = get_turf(alarm)
	if(!istype(spot))
		return FALSE
	var/datum/gas_mixture/air = spot.return_air()
	if(isnull(air) || air.return_pressure() < AMAS_HULL_SAFE_PRESSURE || air.temperature < T0C || air.temperature > T0C + 40)
		return FALSE
	var/total = air.total_moles()
	if(!total || (air.moles[/datum/gas/oxygen] || 0) / total < 0.16)
		return FALSE
	return TRUE

/**
 * Puts the hull back after an explosion: plating over holes to space first, then the walls, then the windows,
 * then the fire alarms in rooms that hold air again. Paid for out of the ore silo.
 */
/datum/amas_task/seal_hull
	name = "Repairing the hull"
	work_time = 3 SECONDS
	/// What the target needs: an AMAS_HULL_ define, or AMAS_HULL_ALARM for a fire alarm
	var/fault

/datum/amas_task/seal_hull/get_candidates()
	if(!length(SSamas.blast_zones))
		return list()
	var/list/faults = SSamas.hull_faults()
	// Walls and floor first. That makes everything after so much easier.
	var/list/first = list()
	var/list/later = list()
	for(var/turf/spot as anything in faults)
		if(faults[spot] == AMAS_HULL_WINDOW)
			later += spot
		else
			first += spot
	if(length(first))
		return first
	if(length(later))
		return later
	var/list/alarms = list()
	for(var/turf/epicenter as anything in SSamas.blast_zones)
		alarms |= amas_blast_alarms(epicenter, SSamas.blast_zones[epicenter])
	return alarms

/datum/amas_task/seal_hull/needs_job(atom/candidate)
	if(istype(candidate, /obj/machinery/firealarm))
		var/obj/machinery/firealarm/alarm = candidate
		var/area/room = get_area(alarm)
		return room?.fire && alarm.is_operational && alarm.can_reset && amas_room_holds_air(alarm)
	var/turf/spot = candidate
	var/what = amas_hull_fault(spot)
	if(!what || !amas_hull_spot_clear(spot, what))
		return FALSE
	return amas_silo_has(amas_hull_cost(what, spot))

/datum/amas_task/seal_hull/pick_target()
	. = ..()
	if(.)
		fault = istype(target, /obj/machinery/firealarm) ? AMAS_HULL_ALARM : amas_hull_fault(target)

/datum/amas_task/seal_hull/callout_line()
	return "Patching the hull in [get_area_name(target, TRUE)]."

/datum/amas_task/seal_hull/describe()
	switch(fault)
		if(AMAS_HULL_FLOOR)
			return "plating over a hole in the hull in [get_area_name(target, TRUE)]"
		if(AMAS_HULL_WALL)
			return "rebuilding a wall in [get_area_name(target, TRUE)]"
		if(AMAS_HULL_WINDOW)
			return "putting a window back in [get_area_name(target, TRUE)]"
		if(AMAS_HULL_ALARM)
			return "resetting the fire alarm in [get_area_name(target, TRUE)]"
	return "repairing the hull in [get_area_name(target, TRUE)]"

/datum/amas_task/seal_hull/brief()
	return "Hull repair ([get_area_name(target, TRUE)])"

/datum/amas_task/seal_hull/start_job(mob/living/worker)
	switch(fault)
		if(AMAS_HULL_FLOOR)
			worker.visible_message(span_notice("[worker] lays a lattice over the hole and starts fitting plating to it."))
		if(AMAS_HULL_WALL)
			worker.visible_message(span_notice("[worker] clears the rubble and starts putting up a girder."))
		if(AMAS_HULL_WINDOW)
			worker.visible_message(span_notice("[worker] starts fitting a grille and a window pane into the gap."))
		if(AMAS_HULL_ALARM)
			worker.visible_message(span_notice("[worker] checks the air in [get_area_name(target, TRUE)], then reaches for [target]."))
	if(fault != AMAS_HULL_ALARM)
		playsound(target, 'sound/items/tools/ratchet.ogg', 40, TRUE)

/datum/amas_task/seal_hull/do_job(mob/living/worker)
	if(fault == AMAS_HULL_ALARM)
		var/obj/machinery/firealarm/alarm = target
		if(!needs_job(alarm))
			return
		alarm.reset(worker)
		brain.log_activity("Reset the fire alarm in [get_area_name(alarm, TRUE)]: the room holds air again.")
		return
	var/turf/spot = target
	var/what = amas_hull_fault(spot)
	if(what != fault || !amas_hull_spot_clear(spot, what))
		return
	var/list/cost = amas_hull_cost(what, spot)
	if(!amas_silo_pay(cost, "hull repair"))
		return
	var/area_name = get_area_name(spot, TRUE)
	switch(what)
		if(AMAS_HULL_FLOOR)
			for(var/obj/structure/lattice/lattice in spot)
				qdel(lattice)
			spot.place_on_top(/turf/open/floor/plating, flags = CHANGETURF_INHERIT_AIR)
			worker.visible_message(span_notice("[worker] seals the hole with plating."))
			brain.log_activity("Plated over a hole in the hull in [area_name].")
		if(AMAS_HULL_WALL)
			var/wall_type = SSamas.blueprint_walls[spot]
			// No plasteel in the silo means a plain wall. It will do in a pinch.
			if(ispath(wall_type, /turf/closed/wall/r_wall) && !cost[/datum/material/alloy/plasteel])
				wall_type = /turf/closed/wall
			amas_clear_for_wall(spot)
			spot.place_on_top(wall_type)
			worker.visible_message(span_notice("[worker] finishes the wall."))
			brain.log_activity("Rebuilt a wall in [area_name].")
		if(AMAS_HULL_WINDOW)
			if(!(locate(/obj/structure/grille) in spot))
				new /obj/structure/grille(spot)
			var/window_type = SSamas.blueprint_windows[spot]
			new window_type(spot)
			worker.visible_message(span_notice("[worker] seats the window in its frame."))
			brain.log_activity("Put a window back in [area_name].")
	playsound(spot, 'sound/items/deconstruct.ogg', 40, TRUE)
	log_game("AMAS: [worker.real_name] repaired the hull ([what]) at [AREACOORD(spot)].")

/// Whether a unit can build here: nobody standing on it, and for a wall or window nothing bolted down in the way
/proc/amas_hull_spot_clear(turf/spot, fault)
	for(var/mob/living/someone in spot)
		return FALSE
	if(fault == AMAS_HULL_FLOOR)
		return TRUE
	for(var/obj/thing in spot)
		if(istype(thing, /obj/structure/girder) || istype(thing, /obj/structure/grille) || istype(thing, /obj/structure/lattice) || istype(thing, /obj/effect))
			continue
		if(thing.anchored && thing.density)
			return FALSE
		if(fault == AMAS_HULL_WALL && istype(thing, /obj/machinery))
			return FALSE
	return TRUE

/// Gets a tile ready for a wall: the old girder and grille go, and loose things are pushed to the next open tile
/proc/amas_clear_for_wall(turf/spot)
	var/turf/open/aside
	for(var/turf/open/next in get_adjacent_open_turfs(spot))
		if(!next.is_blocked_turf())
			aside = next
			break
	for(var/obj/thing in spot)
		if(istype(thing, /obj/structure/girder) || istype(thing, /obj/structure/grille) || istype(thing, /obj/structure/lattice))
			qdel(thing)
		else if(istype(thing, /obj/item) && aside)
			thing.forceMove(aside)
