/**
 * Holofans across open doorways into a room with bad air. Aeri, snapshot 189: "AMAS atmos techs should understand how
 * to use holofans to isolate a room with bad air." A doorway left open, by a door with no power, a broken one or one
 * pried open, lets a vacuum, smoke or fire spread into the next room. An atmos tech with a holofan projector puts a
 * holofan in that doorway so people still walk through and the air stays put. Once the room's air is fit to breathe
 * again, it takes the holofan back down.
 */
/datum/amas_task/isolate_bad_air
	name = "Holding bad air in with a holofan"
	work_time = 1 SECONDS

/datum/controller/subsystem/amas
	/// Holofans atmos put up across doorways, as turf to the holofan
	var/list/turf/atmos_doorway_fans = list()

/// Whether a tile's air is unfit to stand in: near vacuum, crushing, scalding, freezing, or full of gas that does not belong
/proc/amas_bad_air(turf/open/spot)
	if(!istype(spot))
		return FALSE
	var/datum/gas_mixture/air = spot.return_air()
	if(isnull(air))
		return TRUE
	var/pressure = air.return_pressure()
	if(pressure < HAZARD_LOW_PRESSURE || pressure > HAZARD_HIGH_PRESSURE)
		return TRUE
	if(air.temperature > BODYTEMP_HEAT_WARNING_2 || air.temperature < BODYTEMP_COLD_WARNING_2)
		return TRUE
	return amas_scrubbable_fraction(air) > AMAS_BAD_AIR_FOUL

/// An open doorway between bad air and good: the door tile, when one side of it is bad and the other fine
/proc/amas_leaky_doorway(obj/machinery/door/airlock/door)
	if(QDELETED(door) || door.density || !is_station_level(door.z) || !istype(get_area(door), /area/station))
		return FALSE
	var/turf/door_tile = get_turf(door)
	if(locate(/obj/structure/holosign/barrier/atmos) in door_tile)
		return FALSE
	// A firelock down in the doorway already holds the air
	for(var/obj/machinery/door/firedoor/firelock in door_tile)
		if(firelock.density)
			return FALSE
	var/bad = FALSE
	var/good = FALSE
	for(var/direction in GLOB.cardinals)
		var/turf/open/side = get_step(door_tile, direction)
		if(!istype(side) || isspaceturf(side))
			continue
		if(amas_bad_air(side))
			bad = TRUE
		else
			good = TRUE
	return bad && good

/datum/amas_task/isolate_bad_air/get_candidates()
	var/list/candidates = list()
	// Fans to take down come first, once the air behind them is fit again
	for(var/turf/spot as anything in SSamas.atmos_doorway_fans)
		candidates += spot
	for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/airlock))
		if(door.z == brain.body.z && !door.density)
			candidates += door
	return candidates

/datum/amas_task/isolate_bad_air/needs_job(atom/candidate)
	if(isturf(candidate))
		var/obj/structure/holosign/barrier/atmos/fan = SSamas.atmos_doorway_fans[candidate]
		if(QDELETED(fan))
			SSamas.atmos_doorway_fans -= candidate
			return FALSE
		for(var/direction in GLOB.cardinals)
			if(amas_bad_air(get_step(candidate, direction)))
				return FALSE
		return TRUE
	return brain.has_holofan() && amas_leaky_doorway(candidate) && length(SSamas.atmos_doorway_fans) < AMAS_DOORWAY_FANS_MAX

/datum/amas_task/isolate_bad_air/describe()
	if(isturf(target))
		return "taking down a holofan in [get_area_name(target, TRUE)]"
	return "putting a holofan in the doorway at [get_area_name(target, TRUE)]"

/datum/amas_task/isolate_bad_air/do_job(mob/living/worker)
	if(!needs_job(target))
		return
	if(isturf(target))
		var/obj/structure/holosign/barrier/atmos/fan = SSamas.atmos_doorway_fans[target]
		SSamas.atmos_doorway_fans -= target
		qdel(fan)
		brain.log_activity("Took down the holofan in [get_area_name(target, TRUE)]: the air behind it is fine again.")
		return
	var/turf/door_tile = get_turf(target)
	var/obj/structure/holosign/barrier/atmos/fan = new(door_tile)
	SSamas.atmos_doorway_fans[door_tile] = fan
	worker.visible_message(span_notice("[worker] throws up a holofan in the doorway."))
	brain.log_activity("Put a holofan in the doorway at [get_area_name(door_tile, TRUE)] to hold the bad air in.")

/// An atmos automaton starts with a holofan projector in its bag, as a player tech would bring one
/datum/amas_brain/atmospherics/New(mob/living/new_body, atom/new_home, datum/amas_watchdog/new_assignment, datum/job/new_job)
	. = ..()
	if(!ishuman(body) || (locate(/obj/item/holosign_creator/atmos) in body.get_all_contents()))
		return
	var/obj/item/holosign_creator/atmos/projector = new(get_turf(body))
	var/mob/living/carbon/human/tech = body
	if(!tech.back?.atom_storage?.attempt_insert(projector, tech, messages = FALSE) && !tech.equip_to_appropriate_slot(projector, indirect_action = TRUE))
		qdel(projector)
