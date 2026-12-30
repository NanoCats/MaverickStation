// Tasks and helpers any AMAS body can use, whatever its job.

/// Whether an AMAS body should look after this area: station rooms, but not maintenance, the solars or the AI's rooms.
/proc/amas_is_kept_area(area/checked)
	if(!istype(checked, /area/station))
		return FALSE
	if(istype(checked, /area/station/maintenance) || istype(checked, /area/station/solars) || istype(checked, /area/station/ai))
		return FALSE
	// The supermatter chamber and its waste line are nobody's to tidy. Snapshot 81: a janitor cyborg went in to mop.
	if(istype(checked, /area/station/engineering/supermatter) && !istype(checked, /area/station/engineering/supermatter/room))
		return FALSE
	return TRUE

/// The department a job works for, by name
/proc/amas_job_department(datum/job/job)
	var/datum/job_department/main_department = job?.departments_list?[1]
	if(isnull(main_department))
		return DEPARTMENT_UNASSIGNED
	return initial(main_department.department_name)

/// The root area types a department works in, for patrols
/proc/amas_department_area_roots(department)
	switch(department)
		if(DEPARTMENT_ENGINEERING)
			return list(/area/station/engineering)
		if(DEPARTMENT_MEDICAL)
			return list(/area/station/medical)
		if(DEPARTMENT_SCIENCE)
			return list(/area/station/science)
		if(DEPARTMENT_CARGO)
			return list(/area/station/cargo)
		if(DEPARTMENT_SECURITY)
			return list(/area/station/security)
		if(DEPARTMENT_SERVICE)
			return list(/area/station/service)
		if(DEPARTMENT_COMMAND, DEPARTMENT_CAPTAIN)
			return list(/area/station/command)
	return list()

/**
 * Wanders to a random spot in the halls, the common rooms, or the body's own department.
 *
 * Put it last in a brain's task list: when there is nothing else to do, the body walks around like crew between jobs,
 * which also brings it close to work it can only spot nearby, like a fresh mess.
 */
/datum/amas_task/patrol
	name = "Walking a patrol"

/datum/amas_task/patrol/pick_target()
	var/list/patrol_area_types = brain.get_patrol_area_types()
	if(!length(patrol_area_types))
		return FALSE
	// A patrol never asks the core to open doors, so it only walks rooms our own ID gets us into. Snapshot 74: a
	// medical guard patrolled Psychology, Paramedic Dispatch and the medbay desk and had the core open each one for it.
	for(var/i in 1 to AMAS_PATROL_PICK_TRIES)
		var/turf/spot = get_safe_random_station_turf(patrol_area_types)
		if(isnull(spot) || spot.z != brain.body.z || !brain.is_reachable(spot) || !brain.may_enter_area(get_area(spot)))
			continue
		target = spot
		return TRUE
	return FALSE

/datum/amas_brain
	/// Rooms our own ID lets us into, as area to list(allowed, when to look again)
	var/list/area_entry_cache = list()

/// Whether our own ID opens a way into a room: it has no airlock of its own, or one of its airlocks opens for us
/datum/amas_brain/proc/may_enter_area(area/place)
	if(isnull(place))
		return FALSE
	var/list/cached = area_entry_cache[place]
	if(cached && world.time < cached[2])
		return cached[1]
	var/allowed = TRUE
	var/found_door = FALSE
	for(var/turf/spot as anything in place.get_turfs_by_zlevel(body.z))
		for(var/obj/machinery/door/airlock/airlock in spot)
			found_door = TRUE
			if(airlock.allowed(body))
				allowed = TRUE
				break
			allowed = FALSE
		if(found_door && allowed)
			break
	area_entry_cache[place] = list(allowed, world.time + AMAS_AREA_ENTRY_RECHECK)
	return allowed

/datum/amas_task/patrol/still_needed()
	return !QDELETED(target) && !brain.body.Adjacent(target)

/datum/amas_task/patrol/describe()
	return "walking a patrol through [get_area_name(target, TRUE)]"

/datum/amas_task/patrol/brief()
	return "Patrolling ([get_area_name(target, TRUE)])"

/**
 * The station area types this body walks through when it has nothing to do: its work site if it has one, otherwise
 * its own department. A unit whose job takes it around the station, like security or a janitor, walks the halls and
 * common rooms too. Everyone else stays at their workplace between jobs, the way a botanist stays in hydroponics.
 * Abandoned rooms are nobody's workplace.
 */
/datum/amas_brain/proc/get_patrol_area_types()
	if(length(work_site_roots))
		var/list/site_areas = amas_station_areas_under(work_site_roots)
		if(length(site_areas))
			return site_areas
	var/list/roots = amas_department_area_roots(department)
	if(roams || !length(roots))
		roots = roots + list(/area/station/hallway, /area/station/commons)
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(amas_abandoned_area(area_type))
			continue
		for(var/root in roots)
			if(ispath(area_type, root))
				patrol_area_types += area_type
				break
	return patrol_area_types

/// Whether a station area is an abandoned room, like the abandoned kitchen: nobody's workplace, often boarded up
/proc/amas_abandoned_area(area_type)
	var/area/room = GLOB.areas_by_type[area_type]
	return !isnull(room) && findtext(room.name, "abandoned")

/datum/amas_brain
	/// Set for jobs that take the unit around the station. Others stay at their workplace between jobs.
	var/roams = FALSE

/datum/amas_brain/security
	roams = TRUE

/datum/amas_brain/patrol_unit
	roams = TRUE

/datum/amas_brain/janitor
	roams = TRUE

/datum/amas_brain/paramedic
	roams = TRUE

/datum/amas_brain/clown
	roams = TRUE

/**
 * Walks to an admin's chosen spot and waits there.
 *
 * Given from the control panel. The body stays put once it arrives, until the order is cancelled or another one comes in.
 */
/datum/amas_task/move_to
	name = "Walking to an ordered spot"
	continuous = TRUE
	/// Set once we got there, so we announce it once
	var/arrived = FALSE

/datum/amas_task/move_to/still_needed()
	return !QDELETED(target)

/datum/amas_task/move_to/do_job(mob/living/worker)
	if(arrived)
		return
	arrived = TRUE
	brain.set_doing("Holding position at [get_area_name(target, TRUE)] (admin order)")

/datum/amas_task/move_to/describe()
	return "[arrived ? "holding position" : "walking"] at [get_area_name(target, TRUE)]"

/datum/amas_task/move_to/brief()
	return "[arrived ? "Holding position" : "Moving"] ([get_area_name(target, TRUE)])"

/**
 * Sends a cyborg to sit in a recharging station until its cell is nearly full.
 *
 * Cyborg brains put this first. It only starts when the cell runs low, and the brain drops other work for it when the cell is nearly flat.
 */
/datum/amas_task/recharge
	name = "Recharging"
	continuous = TRUE
	/// The task only starts when the cell is below this percentage
	var/start_below = AMAS_RECHARGE_START

/datum/amas_task/recharge/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/recharge_station)

/datum/amas_task/recharge/pick_target()
	// Only a body with a cell to charge: an automaton miner has none, and would sit in a charger all shift
	var/charge = brain.get_charge_percent()
	if(isnull(charge) || charge >= start_below)
		return FALSE
	return ..()

/datum/amas_task/recharge/needs_job(obj/machinery/recharge_station/charger)
	if(!charger.is_operational || charger.panel_open)
		return FALSE
	if(charger.occupant && charger.occupant != brain.body)
		return FALSE
	return TRUE

/datum/amas_task/recharge/still_needed()
	var/charge = brain.get_charge_percent()
	return ..() && !isnull(charge) && charge < AMAS_RECHARGE_STOP

/datum/amas_task/recharge/do_job(mob/living/silicon/robot/worker)
	var/obj/machinery/recharge_station/charger = target
	if(worker.loc == charger)
		return
	if(!charger.state_open)
		charger.open_machine()
	worker.forceMove(get_turf(charger))
	charger.close_machine(worker)
	brain.set_doing("Recharging at [get_area_name(charger, TRUE)], cell at [brain.get_charge_percent()]%")

/datum/amas_task/recharge/on_end(mob/living/silicon/robot/worker)
	var/obj/machinery/recharge_station/charger = target
	if(!QDELETED(charger) && worker && worker.loc == charger)
		charger.open_machine()

/datum/amas_task/recharge/describe()
	return "recharging at [get_area_name(target, TRUE)]"

/datum/amas_task/recharge/brief()
	return "Recharging ([get_area_name(target, TRUE)])"

/**
 * Every body keeps an eye out for obvious threats, and a cyborg drops what it is doing to recharge once its cell is
 * nearly flat. Both are body skills, for any side. The crew's own urgent habits are in check_crew_urgent().
 */
/datum/amas_brain/check_urgent()
	SSamas.scan_for_threats()
	if(is_crew())
		check_crew_urgent()
	if(!iscyborg(body) || istype(current_task, /datum/amas_task/recharge) || current_task?.ordered)
		return
	if(!(/datum/amas_task/recharge in task_types))
		return
	if(get_charge_percent() >= AMAS_RECHARGE_URGENT)
		return
	var/datum/amas_task/recharge/recharge = new(src)
	if(!recharge.pick_target())
		qdel(recharge)
		return
	log_activity("Cell at [get_charge_percent()]%, dropping work to recharge.")
	give_task(recharge)

/// Whether this body knows where someone is. Most brains know about everyone; some only find people they can track or see.
/datum/amas_brain/proc/can_locate(mob/living/person)
	return TRUE

/// Keeps only the people this body knows the whereabouts of
/datum/amas_brain/proc/filter_locatable(list/people)
	var/list/found = list()
	for(var/mob/living/person as anything in people)
		if(can_locate(person))
			found += person
	return found

/// Every station area type that is one of the given types or under one of them
/proc/amas_station_areas_under(list/roots)
	var/list/found = list()
	for(var/area_type in GLOB.the_station_areas)
		for(var/root in roots)
			if(ispath(area_type, root))
				found += area_type
				break
	return found
