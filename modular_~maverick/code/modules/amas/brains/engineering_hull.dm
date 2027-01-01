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
	/// The station as built: turf to a list of list(window type, dir), for every directional window in a station area.
	/// The bomb soak found these were never put back.
	var/list/turf/blueprint_dir_windows = list()
	/// The station as built: turf to floor type, for every tiled floor in a station area (plating is left out)
	var/list/turf/blueprint_floors = list()
	/// Every tile with a floor of any kind under it, plating too, so a hole a blast opens to the level below gets floored again
	var/list/turf/blueprint_ground = list()
	/// The last hull scan, shared by every unit that asks within the same tick
	var/list/hull_fault_cache = list()
	/// world.time of the shared hull scan
	var/hull_fault_cache_at = -1
	/// Whether the blueprints have been taken yet. AMAS starts before the map loads, so this waits for the round to start.
	var/blueprints_noted = FALSE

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
			if(isfloorturf(spot))
				blueprint_ground[spot] = TRUE
			if(isfloorturf(spot) && !isplatingturf(spot))
				blueprint_floors[spot] = spot.type
			for(var/obj/structure/window/side_window in spot)
				if(!side_window.fulltile)
					LAZYADD(blueprint_dir_windows[spot], list(list(side_window.type, side_window.dir)))
			if(!(locate(/obj/structure/grille) in spot))
				continue
			for(var/obj/structure/window/window in spot)
				if(window.fulltile)
					blueprint_windows[spot] = window.type
					break
		CHECK_TICK
	// Where the engine's emitters were mapped, before anyone moves them
	note_engine_room()

/// Marks where an explosion hit, for the engineers to check over. Called from the explosion alarm.
/datum/controller/subsystem/amas/proc/note_blast_zone(turf/epicenter, devastation_range, heavy_impact_range, light_impact_range)
	var/reach = max(devastation_range, heavy_impact_range, light_impact_range)
	if(reach <= 0)
		return
	note_blueprints()
	hull_fault_cache.Cut()
	if(heavy_impact_range >= AMAS_DAMAGE_BIG_BLAST_HEAVY)
		big_blast_at = world.time
	blast_zones[epicenter] = max(blast_zones[epicenter], min(reach, AMAS_HULL_MAX_REACH))
	// Kept until the damage behind it has had time to land, see engineering_damage.dm
	blast_zone_times[epicenter] = world.time
	// The debris, wreckage and cut cable afterwards, see blast_cleanup.dm
	note_cleanup_zone(epicenter, reach)

/**
 * Every tile that still needs hull work, to what it needs: in the blast zones, and in rooms the Canary shows
 * losing air. With refit, plating that had tiles on the blueprints counts too. A blast zone with nothing left is dropped.
 */
/datum/controller/subsystem/amas/proc/hull_faults(refit = FALSE)
	// Every engineer asks on every think, so the scan is shared for a moment
	var/list/leaking = leaking_rooms()
	var/cache_key = "[refit]|[length(blast_zones)]|[length(leaking)]"
	if(hull_fault_cache_at == world.time && hull_fault_cache[cache_key])
		var/list/cached = hull_fault_cache[cache_key]
		return cached.Copy()
	if(hull_fault_cache_at != world.time)
		hull_fault_cache.Cut()
		hull_fault_cache_at = world.time
	var/list/faults = list()
	for(var/turf/epicenter as anything in blast_zones)
		var/found = FALSE
		for(var/turf/spot as anything in RANGE_TURFS(blast_zones[epicenter], epicenter))
			// A zone stays on the list until its tiles are back too
			var/fault = amas_hull_fault(spot, refit = TRUE)
			if(!fault)
				continue
			found = TRUE
			if(refit || fault != AMAS_HULL_TILE)
				faults[spot] = fault
		if(!found && world.time > blast_zone_times[epicenter] + AMAS_BLAST_ZONE_GRACE && !length(amas_blast_alarms(epicenter, blast_zones[epicenter])))
			blast_zones -= epicenter
			blast_zone_times -= epicenter
	for(var/area/station/room as anything in leaking)
		for(var/turf/spot as anything in room.get_turfs_from_all_zlevels())
			var/fault = amas_hull_fault(spot, refit)
			if(fault)
				faults[spot] = fault
	hull_fault_cache[cache_key] = faults
	return faults.Copy()

/**
 * What a tile needs to be whole again, or null: plating where the floor was blown out to space,
 * the wall that stood there, or the window that stood there over its grille.
 */
/proc/amas_hull_fault(turf/spot, refit = FALSE)
	if(!istype(spot?.loc, /area/station) && !SSamas.hull_edges[spot])
		return null
	if(isspaceturf(spot) || istype(spot, /turf/open/misc/asteroid/airless))
		return AMAS_HULL_FLOOR
	// A hole blown through to the level below, on a map with more than one (Icebox's engine, bomb soak)
	if(isopenspaceturf(spot) && SSamas.blueprint_ground[spot])
		return AMAS_HULL_FLOOR
	if(!isopenturf(spot))
		return null
	if(SSamas.blueprint_walls[spot])
		return AMAS_HULL_WALL
	var/window_type = SSamas.blueprint_windows[spot]
	if(window_type && !(locate(/obj/structure/window) in spot))
		return AMAS_HULL_WINDOW
	if(SSamas.blueprint_dir_windows[spot] && amas_missing_dir_window(spot))
		return AMAS_HULL_DIR_WINDOW
	if(refit && isplatingturf(spot) && SSamas.blueprint_floors[spot])
		return AMAS_HULL_TILE
	return null

/// The first directional window the blueprints have on a tile that is not there now, as list(type, dir), or null
/proc/amas_missing_dir_window(turf/spot)
	for(var/list/entry as anything in SSamas.blueprint_dir_windows[spot])
		var/found = FALSE
		for(var/obj/structure/window/side_window in spot)
			if(!side_window.fulltile && side_window.dir == entry[2])
				found = TRUE
				break
		if(!found)
			return entry
	return null

/// What a hull job costs, as a list of material type to amount
/proc/amas_hull_cost(fault, turf/spot)
	switch(fault)
		if(AMAS_HULL_FLOOR)
			// A lattice from rods, then a floor tile on top. A lattice already there only needs the tile.
			if(spot && (locate(/obj/structure/lattice) in spot))
				return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.25)
			return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.75)
		if(AMAS_HULL_WALL)
			var/wall_type = SSamas.blueprint_walls[spot]
			if(ispath(wall_type, /turf/closed/wall/r_wall) && amas_silo_has(list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/alloy/plasteel = SHEET_MATERIAL_AMOUNT * 2)))
				return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2, /datum/material/alloy/plasteel = SHEET_MATERIAL_AMOUNT * 2)
			// A girder and two sheets of plating
			return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4)
		if(AMAS_HULL_TILE)
			// One floor tile is a quarter of a sheet
			return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.25)
		if(AMAS_HULL_WINDOW)
			// A grille from rods, and two sheets of glass, reinforced with rods for a reinforced window
			// A grille still standing is not paid for again
			var/window_type = SSamas.blueprint_windows[spot]
			var/grille_iron = (spot && (locate(/obj/structure/grille) in spot)) ? 0 : SHEET_MATERIAL_AMOUNT
			if(ispath(window_type, /obj/structure/window/reinforced))
				return list(/datum/material/iron = grille_iron + SHEET_MATERIAL_AMOUNT, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
			return grille_iron ? list(/datum/material/iron = grille_iron, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 2) : list(/datum/material/glass = SHEET_MATERIAL_AMOUNT * 2)
		if(AMAS_HULL_DIR_WINDOW)
			// One pane of glass, reinforced with rods for a reinforced window
			var/list/entry = amas_missing_dir_window(spot)
			if(entry && ispath(entry[1], /obj/structure/window/reinforced))
				return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.5, /datum/material/glass = SHEET_MATERIAL_AMOUNT)
			return list(/datum/material/glass = SHEET_MATERIAL_AMOUNT)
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

/**
 * Takes materials out of the station's ore silo for AMAS work, with a line in the silo log. Returns TRUE if it paid.
 * The log names the unit (from its ID, like anyone at a lathe) and its department, so every sheet AMAS spends can be
 * traced to who spent it. It pays all or nothing: if any material cannot be taken, what was taken goes back.
 */
/proc/amas_silo_pay(list/mats, noun, mob/living/worker)
	if(!amas_silo_has(mats))
		return FALSE
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	var/list/paid = list()
	for(var/mat_type in mats)
		var/datum/material/mat = SSmaterials.get_material(mat_type)
		var/taken = silo.materials.use_amount_mat(mats[mat_type], mat)
		if(taken < OPTIMAL_COST(mats[mat_type]))
			// Put back what this one and the ones before it took, and charge nothing
			if(taken)
				silo.materials.insert_amount_mat(taken, mat)
			for(var/datum/material/refunded as anything in paid)
				silo.materials.insert_amount_mat(-paid[refunded], refunded)
			log_game("AMAS: [worker ? worker.real_name : "AMAS"] could not pay the silo for [noun]: short of [mat.name].")
			return FALSE
		paid[mat] = -taken
	var/datum/amas_brain/brain = worker && SSamas.brain_of(worker)
	var/department = brain?.department
	var/alist/user_data = worker ? ID_DATA(worker) : alist("name" = "AMAS")
	silo.silo_log(silo, "used", 1, (department && department != DEPARTMENT_UNASSIGNED) ? "[noun] ([department])" : noun, paid, user_data)
	brain?.note_silo_spend(noun, paid)
	return TRUE

/datum/amas_brain
	/// What this unit took from the silo this shift, by what it was for: a list of times and sheets
	var/list/silo_spending = list()

/// Keeps a running total of a unit's silo spending, for the control panel and the logs
/datum/amas_brain/proc/note_silo_spend(noun, list/paid)
	var/sheets = 0
	for(var/datum/material/mat as anything in paid)
		sheets += -paid[mat] / SHEET_MATERIAL_AMOUNT
	var/list/entry = silo_spending[noun] || list(0, 0)
	silo_spending[noun] = list(entry[1] + 1, entry[2] + sheets)
	log_activity("Paid the ore silo [round(sheets, 0.01)] sheet\s for [noun].")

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
	var/area/room = alarm.my_area
	if(!room || !amas_spot_holds_air(get_turf(alarm)) || !amas_area_safe_for_firelocks(room))
		return FALSE
	// reset() releases every door on the circuit, including doors bordering a different room.
	var/list/rooms = list(room)
	for(var/obj/machinery/door/firedoor/firelock as anything in room.firedoors)
		for(var/area/neighbor as anything in firelock.affecting_areas)
			if(istype(neighbor, /area/space))
				return FALSE
			rooms |= neighbor
	for(var/area/affected as anything in rooms)
		if(amas_open_breach(affected, alarm.z))
			return FALSE
	return TRUE

/// A blast radius or a Canary report can miss a hole. Inspect the actual room, including
/// floor edges venting to space outside the area. Do not use the cached repair queue here.
/proc/amas_open_breach(area/room, z_level)
	for(var/turf/open/spot in room.get_turfs_by_zlevel(z_level))
		if(isspaceturf(spot) || amas_hull_fault(spot))
			return TRUE
		for(var/turf/neighbor as anything in spot.atmos_adjacent_turfs)
			if(isspaceturf(neighbor))
				return TRUE
	return FALSE

/// Whether the air on a tile is fit to breathe and at a safe pressure
/proc/amas_spot_holds_air(turf/open/spot)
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
	/// The tools the worker has for this job, an AMAS_TOOLS_ define
	var/tier = AMAS_TOOLS_HAND

/datum/amas_task/seal_hull/get_candidates()
	if(!length(SSamas.blast_zones) && !length(SSamas.leaking_rooms()))
		return list()
	var/list/stages = candidate_stages()
	return stages[1]

/**
 * The hull work in the order it should be done: walls and floor first, which makes everything after so much easier,
 * then windows, then fire alarms. Each list holds the work left at that stage.
 */
/datum/amas_task/seal_hull/proc/candidate_stages()
	var/list/faults = SSamas.hull_faults()
	var/list/first = list()
	var/list/later = list()
	for(var/turf/spot as anything in faults)
		if(faults[spot] == AMAS_HULL_WINDOW || faults[spot] == AMAS_HULL_DIR_WINDOW)
			later += spot
		else
			first += spot
	var/list/alarms = list()
	for(var/turf/epicenter as anything in SSamas.blast_zones)
		alarms |= amas_blast_alarms(epicenter, SSamas.blast_zones[epicenter])
	var/list/stages = list()
	for(var/list/stage as anything in list(first, later, alarms))
		if(length(stage))
			stages[++stages.len] = stage
	if(!length(stages))
		stages[++stages.len] = list()
	return stages

/**
 * Goes through the stages in order, but a stage another engineer already has in hand does not hold the rest up.
 * With one hole left and a colleague on it, the next engineer puts the windows back instead of standing by (Aeri).
 */
/datum/amas_task/seal_hull/pick_target()
	if(!length(SSamas.blast_zones) && !length(SSamas.leaking_rooms()))
		return FALSE
	if(amas_hull_crew_full(brain))
		return FALSE
	var/list/claimed = SSamas.claimed_targets(type, brain)
	for(var/list/stage as anything in candidate_stages())
		var/closest_distance = INFINITY
		for(var/atom/candidate as anything in stage)
			if(claimed[candidate] || !is_station_level(candidate.z) || candidate.z != brain.body.z || !brain.is_reachable(candidate) || !needs_job(candidate))
				continue
			var/distance = get_dist(brain.body, candidate)
			if(distance < closest_distance)
				closest_distance = distance
				target = candidate
		if(target)
			fault = istype(target, /obj/machinery/firealarm) ? AMAS_HULL_ALARM : amas_hull_fault(target)
			return TRUE
	return FALSE

/**
 * While the station builds generation back up, the hull and the power share the engineers. About half of everyone on
 * engineering work goes to the hull, counting players patching it, and the units left over go to power (Aeri, Jan 1:
 * "if the system detects that Yamika has shown up as Engineer callsign Hardhat, and is actively patching up floors and
 * walls, it could divert some resources to the power system construction"). With nobody else on the hull, one unit
 * always stays on it.
 */
/proc/amas_hull_crew_full(datum/amas_brain/asking)
	if(!SSamas.power_recovery)
		return FALSE
	var/engineers = 0
	var/units_on_hull = 0
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other.department != asking.department)
			continue
		engineers++
		if(other != asking && istype(other.current_task, /datum/amas_task/seal_hull))
			units_on_hull++
	var/players_on_hull = SSamas.players_on_hull()
	var/hull_crew = max(1, round((engineers + players_on_hull) / 2))
	return units_on_hull + players_on_hull >= hull_crew

/datum/controller/subsystem/amas
	/// How many players were patching the hull at the last look, and when that was, shared between engineers
	var/players_on_hull_count = 0
	var/players_on_hull_at = -INFINITY

/**
 * Players patching the hull right now: up and about on the station, beside a hole or a missing wall, with plating,
 * tiles, rods, sheets or a construction tool in hand.
 */
/datum/controller/subsystem/amas/proc/players_on_hull()
	if(world.time < players_on_hull_at + AMAS_HULL_PLAYER_LOOK)
		return players_on_hull_count
	players_on_hull_at = world.time
	players_on_hull_count = 0
	var/list/faults = hull_faults()
	if(!length(faults))
		return 0
	var/static/list/hull_tools = typecacheof(list(
		/obj/item/stack/sheet/iron,
		/obj/item/stack/sheet/plasteel,
		/obj/item/stack/sheet/glass,
		/obj/item/stack/sheet/rglass,
		/obj/item/stack/rods,
		/obj/item/stack/tile,
		/obj/item/construction,
	))
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(isnull(person.client) || person.stat >= SOFT_CRIT || !is_station_level(person.z) || automatons[person])
			continue
		var/holding = FALSE
		for(var/obj/item/held as anything in person.held_items)
			if(is_type_in_typecache(held, hull_tools))
				holding = TRUE
				break
		if(!holding)
			continue
		for(var/turf/spot as anything in RANGE_TURFS(AMAS_HULL_PLAYER_RANGE, person))
			if(faults[spot])
				players_on_hull_count++
				break
	return players_on_hull_count

/datum/amas_task/seal_hull/needs_job(atom/candidate)
	if(istype(candidate, /obj/machinery/firealarm))
		var/obj/machinery/firealarm/alarm = candidate
		return amas_can_reset_alarm(alarm, brain)
	var/turf/spot = candidate
	var/what = amas_hull_fault(spot)
	if(!what || !amas_hull_spot_clear(spot, what))
		return FALSE
	if(!amas_hull_workable_from(spot, brain))
		return FALSE
	return amas_silo_has(amas_hull_cost(what, spot))

/**
 * Whether a worker can get at a hull tile: one that can fly gets anywhere, everyone else needs solid ground beside it.
 * A crater is plated from its edge inward. In Aeri's Dec 31 delam the engineers tried the middle of the supermatter
 * room over and over, a walk through open space they could not make, and gave up hundreds of times.
 */
/proc/amas_hull_workable_from(turf/spot, datum/amas_brain/worker)
	if(worker && !isnull(amas_suit_jetpack(worker.body)))
		return TRUE
	for(var/turf/open/next in get_adjacent_open_turfs(spot))
		if(isspaceturf(next) || isopenspaceturf(next))
			continue
		return TRUE
	return FALSE

/datum/controller/subsystem/amas
	/// Multiple engineers repairing one room share a single radio announcement.
	var/list/hull_callouts = list()

/datum/amas_task/seal_hull/callout_line()
	if(fault == AMAS_HULL_ALARM || world.time < SSamas.hull_callouts[get_area(target)])
		return null
	return "Patching the hull in [get_area_name(target, TRUE)]."

/datum/amas_task/seal_hull/describe()
	switch(fault)
		if(AMAS_HULL_FLOOR)
			return "plating over a hole in the hull in [get_area_name(target, TRUE)]"
		if(AMAS_HULL_WALL)
			return "rebuilding a wall in [get_area_name(target, TRUE)]"
		if(AMAS_HULL_WINDOW, AMAS_HULL_DIR_WINDOW)
			return "putting a window back in [get_area_name(target, TRUE)]"
		if(AMAS_HULL_ALARM)
			return "resetting the fire alarm in [get_area_name(target, TRUE)]"
	return "repairing the hull in [get_area_name(target, TRUE)]"

/datum/amas_task/seal_hull/brief()
	return "Hull repair ([get_area_name(target, TRUE)])"

/datum/amas_task/seal_hull/start_job(mob/living/worker)
	if(fault != AMAS_HULL_ALARM)
		tier = brain.gear_up_engineer()
		work_time = amas_hull_work_time(fault, tier)
		if(tier != AMAS_TOOLS_HAND)
			brain.hold_tool(/obj/item/construction/rcd)
	// A holofan over the hole keeps the room's air in while the work goes on
	if(fault == AMAS_HULL_FLOOR && brain.has_holofan() && !(locate(/obj/structure/holosign/barrier/atmos) in target))
		new /obj/structure/holosign/barrier/atmos(target)
		worker.visible_message(span_notice("[worker] throws up a holofan over the breach."))
	switch(fault)
		if(AMAS_HULL_FLOOR)
			if(tier == AMAS_TOOLS_HAND)
				worker.visible_message(span_notice("[worker] lays a lattice over the hole and starts fitting plating to it."))
			else
				worker.visible_message(span_notice("[worker] aims [worker.p_their()] RCD at the hole."))
		if(AMAS_HULL_WALL)
			if(tier == AMAS_TOOLS_HAND)
				worker.visible_message(span_notice("[worker] clears the rubble and starts putting up a girder."))
			else
				worker.visible_message(span_notice("[worker] clears the rubble and aims [worker.p_their()] RCD at the gap."))
		if(AMAS_HULL_DIR_WINDOW)
			worker.visible_message(span_notice("[worker] starts fitting a window pane back into its frame."))
		if(AMAS_HULL_WINDOW)
			if(tier == AMAS_TOOLS_HAND)
				worker.visible_message(span_notice("[worker] starts fitting a grille and a window pane into the gap."))
			else
				worker.visible_message(span_notice("[worker] starts building a window into the gap with [worker.p_their()] RCD."))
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
		SSamas.note_fire_alarm_reset(alarm.my_area)
		brain.log_activity("Reset the fire alarm in [get_area_name(alarm, TRUE)]: the room holds air again.")
		return
	var/turf/spot = target
	var/what = amas_hull_fault(spot)
	if(what != fault || !amas_hull_spot_clear(spot, what))
		return
	var/list/cost = amas_hull_cost(what, spot)
	if(!amas_silo_pay(cost, "hull repair", worker))
		return
	SSamas.hull_fault_cache.Cut()
	var/area_name = get_area_name(spot, TRUE)
	switch(what)
		if(AMAS_HULL_FLOOR)
			for(var/obj/structure/lattice/lattice in spot)
				qdel(lattice)
			spot.place_on_top(/turf/open/floor/plating, flags = CHANGETURF_INHERIT_AIR)
			for(var/obj/structure/holosign/barrier/atmos/holofan in spot)
				qdel(holofan)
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
		if(AMAS_HULL_DIR_WINDOW)
			var/list/entry = amas_missing_dir_window(spot)
			var/window_type = entry[1]
			new window_type(spot, entry[2])
			worker.visible_message(span_notice("[worker] seats the window pane in its frame."))
			brain.log_activity("Put a window back in [area_name].")
	playsound(spot, 'sound/items/deconstruct.ogg', 40, TRUE)
	log_game("AMAS: [worker.real_name] repaired the hull ([what]) at [AREACOORD(spot)].")

/// Whether a unit can build here: nobody standing on it, and for a wall or window nothing bolted down in the way
/proc/amas_hull_spot_clear(turf/spot, fault)
	for(var/mob/living/someone in spot)
		return FALSE
	// A floor plate goes under anything, and a pane on the edge of a tile fits beside a desk or a machine
	if(fault == AMAS_HULL_FLOOR || fault == AMAS_HULL_DIR_WINDOW)
		return TRUE
	for(var/obj/thing in spot)
		if(istype(thing, /obj/structure/girder) || istype(thing, /obj/structure/grille) || istype(thing, /obj/structure/lattice) || istype(thing, /obj/effect))
			continue
		// Pipes run under walls on most maps, and the pipe job puts them back before the wall goes up
		if(istype(thing, /obj/machinery/atmospherics/pipe))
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

/**
 * After the hull is sealed, the engineers keep going: tiles go back on the plating where the blueprints had a tiled
 * floor. It comes right after the hull work, ahead of routine jobs, so a bombed room is finished before anything else.
 */
/datum/amas_task/refit_hull
	name = "Refitting after a hull breach"
	work_time = 1 SECONDS

/datum/amas_task/refit_hull/get_candidates()
	if(!length(SSamas.blast_zones) && !length(SSamas.leaking_rooms()))
		return list()
	var/list/faults = SSamas.hull_faults(refit = TRUE)
	// Only tiles in rooms sealed again (needs_job checks): the breach itself is seal_hull's job
	. = list()
	for(var/turf/spot as anything in faults)
		if(faults[spot] == AMAS_HULL_TILE)
			. += spot

/datum/amas_task/refit_hull/needs_job(turf/spot)
	// A sealed room is enough. Waiting for the air left tiles off for good when the room never refilled (bomb soak).
	if(amas_hull_fault(spot, refit = TRUE) != AMAS_HULL_TILE || !amas_room_sealed(spot) || (locate(/obj/effect/hotspot) in spot))
		return FALSE
	for(var/mob/living/someone in spot)
		return FALSE
	return amas_silo_has(amas_hull_cost(AMAS_HULL_TILE, spot))

/datum/amas_task/refit_hull/describe()
	return "putting floor tiles back in [get_area_name(target, TRUE)]"

/datum/amas_task/refit_hull/brief()
	return "Refitting floor ([get_area_name(target, TRUE)])"

/datum/amas_task/refit_hull/start_job(mob/living/worker)
	var/tier = brain.gear_up_engineer()
	work_time = amas_hull_work_time(AMAS_HULL_TILE, tier)
	worker.visible_message(span_notice("[worker] lines up a floor tile over the bare plating."))

/datum/amas_task/refit_hull/do_job(mob/living/worker)
	var/turf/spot = target
	if(!needs_job(spot))
		return
	if(!amas_silo_pay(amas_hull_cost(AMAS_HULL_TILE, spot), "floor tiles", worker))
		return
	SSamas.hull_fault_cache.Cut()
	var/floor_type = SSamas.blueprint_floors[spot]
	spot.place_on_top(floor_type, flags = CHANGETURF_INHERIT_AIR)
	playsound(spot, 'sound/items/weapons/genhit.ogg', 30, TRUE)
	brain.log_activity("Put a floor tile back in [get_area_name(spot, TRUE)].")
