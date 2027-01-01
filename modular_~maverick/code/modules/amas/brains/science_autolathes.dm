/**
 * An autolathe for Robotics and for the main science lab, early in the shift. Aeri, snapshot 189: "Robotics and the
 * main sci area should both build an autolathe early in the shift in a sensible area. Some robotic wounds chew up
 * immense volumes of cable." A science or robotics unit builds one against a wall, clear of doors, paid for by the silo,
 * the way the engineers fit out their own storage.
 */
/datum/amas_task/department_autolathe
	name = "Building a department autolathe"
	work_time = 5 SECONDS
	/// The room it is for
	var/area/room

/// The rooms that want their own autolathe: Robotics, and the main research lab
/proc/amas_autolathe_rooms()
	var/static/list/rooms = list(/area/station/science/robotics/lab, /area/station/science/robotics, /area/station/science/lab, /area/station/science/research)
	return rooms

/// Whether a room already has an autolathe
/proc/amas_room_has_autolathe(area/room)
	for(var/obj/machinery/autolathe/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/autolathe))
		if(get_area(lathe) == room)
			return TRUE
	return FALSE

/// A spot against a wall, with open floor in front of it, that the unit can reach, or null
/datum/amas_task/department_autolathe/proc/site_in(area/room)
	for(var/turf/spot as anything in room.get_turfs_by_zlevel(brain.body.z))
		if(!amas_kit_site(spot, brain))
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/front = get_step(spot, REVERSE_DIR(direction))
			if(isclosedturf(get_step(spot, direction)) && isopenturf(front) && !front.is_blocked_turf(TRUE))
				return spot
	return null

/datum/amas_task/department_autolathe/pick_target()
	if(!amas_station_researched(/datum/design/board/autolathe) || !amas_silo_has(amas_department_autolathe_cost()))
		return FALSE
	if(length(SSamas.claimed_targets(type, brain)))
		return FALSE
	var/list/done = list()
	for(var/room_type in amas_autolathe_rooms())
		for(var/area/place as anything in GLOB.areas)
			if(place.type != room_type || (place in done) || amas_abandoned_area(place.type))
				continue
			done += place
			// Robotics' lab and Robotics proper are one workshop: one lathe between them
			if(amas_room_has_autolathe(place) || (istype(place, /area/station/science/robotics) && amas_robotics_has_autolathe()))
				continue
			var/turf/spot = site_in(place)
			if(spot)
				room = place
				target = spot
				return TRUE
	return FALSE

/// Whether any part of Robotics has an autolathe
/proc/amas_robotics_has_autolathe()
	for(var/obj/machinery/autolathe/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/autolathe))
		if(istype(get_area(lathe), /area/station/science/robotics))
			return TRUE
	return FALSE

/// What a department autolathe costs the silo: the frame, cable, matter bins, servo, glass and board
/proc/amas_department_autolathe_cost()
	var/static/list/cost = list(
		/datum/material/iron = 5 * SHEET_MATERIAL_AMOUNT + 4.5 * SMALL_MATERIAL_AMOUNT,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT + HALF_SHEET_MATERIAL_AMOUNT + 0.5 * SMALL_MATERIAL_AMOUNT,
	)
	return cost

/datum/amas_task/department_autolathe/still_needed()
	return !QDELETED(target) && room && !amas_room_has_autolathe(room) && amas_kit_site(target, brain)

/datum/amas_task/department_autolathe/describe()
	return "building an autolathe in [get_area_name(target, TRUE)]"

/datum/amas_task/department_autolathe/do_job(mob/living/worker)
	if(!still_needed() || !amas_silo_pay(amas_department_autolathe_cost(), "an autolathe for [room.name]", worker))
		return
	var/obj/machinery/autolathe/lathe = new(target)
	// Facing the open floor in front of it
	for(var/direction in GLOB.cardinals)
		if(isclosedturf(get_step(target, direction)))
			lathe.setDir(REVERSE_DIR(direction))
			break
	playsound(target, 'sound/items/tools/ratchet.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] finishes assembling an autolathe."))
	brain.log_activity("Built an autolathe in [get_area_name(target, TRUE)].")
	log_game("AMAS: [worker.real_name] built an autolathe in [AREACOORD(target)].")
