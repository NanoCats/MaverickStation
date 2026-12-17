/**
 * Evacuation: when the emergency shuttle docks at the station, AMAS units get on it like crew.
 *
 * Everyone finds a free seat. A cyborg, which cannot sit, finds a spot on the floor out of the way.
 * Medics take up a post in the shuttle infirmary, if it has one, and treat the injured who come aboard.
 * Security holds the shuttle brig, if it has one, stops fights, and takes anyone it arrests there:
 * cuffed and buckled to a brig seat rather than booked into a station cell.
 *
 * Units on another level, like a miner down on lavaland, carry on where they are.
 */

/// How long a medic at its post waits between looks for patients on the shuttle
#define AMAS_EVAC_PATIENT_CHECK (3 SECONDS)

/// How long a unit that found no seat or spot aboard waits before looking again
#define AMAS_EVAC_SEARCH_WAIT (5 SECONDS)

/// The emergency shuttle while it sits docked at the station taking people aboard, or on its way out with them, or null
/proc/amas_evac_shuttle()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(isnull(shuttle))
		return null
	switch(shuttle.mode)
		if(SHUTTLE_ESCAPE)
			return shuttle
		if(SHUTTLE_DOCKED, SHUTTLE_IGNITING)
			var/obj/docking_port/stationary/dock = shuttle.get_docked()
			if(dock?.shuttle_id == "emergency_home")
				return shuttle
	return null

/// Whether something is aboard the shuttle
/proc/amas_on_shuttle(atom/thing, obj/docking_port/mobile/shuttle)
	var/area/where = get_area(thing)
	return !isnull(where) && (where in shuttle?.shuttle_areas)

/// Every floor turf aboard the shuttle
/proc/amas_shuttle_floor(obj/docking_port/mobile/shuttle)
	var/list/floor = list()
	for(var/turf/open/spot in shuttle.return_turfs())
		if(!isspaceturf(spot) && (spot.loc in shuttle.shuttle_areas))
			floor += spot
	return floor

/// Whether a shuttle has a brig: a part of it set aside for prisoners
/proc/amas_shuttle_brig_floor(obj/docking_port/mobile/shuttle)
	var/list/brig = list()
	for(var/turf/open/spot as anything in amas_shuttle_floor(shuttle))
		if(istype(spot.loc, /area/shuttle/escape/brig))
			brig += spot
	return brig

/// Things that mark a shuttle's infirmary
GLOBAL_LIST_INIT(amas_infirmary_fittings, typecacheof(list(
	/obj/machinery/stasis,
	/obj/machinery/sleeper,
	/obj/structure/table/optable,
	/obj/structure/bed/medical,
)))

/// The beds and tables of the shuttle's infirmary, or an empty list if it has none
/proc/amas_shuttle_infirmary(obj/docking_port/mobile/shuttle)
	var/list/fittings = list()
	for(var/turf/open/spot as anything in amas_shuttle_floor(shuttle))
		for(var/obj/thing in spot)
			if(is_type_in_typecache(thing, GLOB.amas_infirmary_fittings))
				fittings += thing
	return fittings

/// A free seat for a person: a chair nobody sits in or stands on
/proc/amas_free_seat(obj/structure/chair/seat)
	return seat.can_buckle && !seat.has_buckled_mobs() && isturf(seat.loc) && !(locate(/mob/living) in seat.loc)

/// A spot to stand: open floor with nothing solid or sat on in it, and nobody standing there
/proc/amas_free_standing_spot(turf/open/spot)
	if(spot.is_blocked_turf(exclude_mobs = FALSE))
		return FALSE
	for(var/obj/thing in spot)
		if(thing.can_buckle || is_type_in_typecache(thing, GLOB.amas_infirmary_fittings))
			return FALSE
	return TRUE

/// Security goes to the shuttle brig and medics to its infirmary. Everyone else just needs a seat.
/datum/amas_brain/proc/evac_role()
	return AMAS_EVAC_SEAT

/datum/amas_brain/medical/evac_role()
	return AMAS_EVAC_INFIRMARY

/datum/amas_brain/paramedic/evac_role()
	return AMAS_EVAC_INFIRMARY

/datum/amas_brain/security/evac_role()
	return AMAS_EVAC_BRIG

/// MaxTac and its waves are not station crew. They finish their job and go home the way they came.
/datum/amas_brain/security/enforcer/evac_role()
	return null

/datum/amas_brain
	/// world.time we next look for a seat or spot aboard after finding none
	var/next_evac_search = 0

/**
 * The shuttle we are getting on or riding: it is docked at the station and we are crew on the station level,
 * or it has left with us aboard. Null otherwise, and for a unit on its way out already.
 */
/datum/amas_brain/proc/evac_shuttle()
	if(leaving || emag_master_ref || isnull(evac_role()))
		return null
	var/obj/docking_port/mobile/emergency/shuttle = amas_evac_shuttle()
	if(isnull(shuttle) || body.z != shuttle.z)
		return null
	return shuttle

/// The injured aboard the shuttle
/proc/amas_shuttle_patients(obj/docking_port/mobile/shuttle)
	var/list/patients = list()
	for(var/mob/living/carbon/human/patient as anything in GLOB.human_list)
		if(patient.z == shuttle.z && amas_on_shuttle(patient, shuttle) && amas_needs_treatment(patient))
			patients += patient
	return patients

/**
 * Called every tick after the danger scans. While the shuttle is docked, anything we were doing that can wait
 * makes way for getting aboard. A fight, an arrest or a patient on the shuttle carries on.
 */
/datum/amas_brain/proc/check_evac()
	var/obj/docking_port/mobile/emergency/shuttle = evac_shuttle()
	if(isnull(shuttle))
		return
	if(current_task?.evac_ok(shuttle) || world.time < next_evac_search)
		return
	var/datum/amas_task/board_evac/boarding = new(src)
	if(!boarding.pick_target())
		qdel(boarding)
		next_evac_search = world.time + AMAS_EVAC_SEARCH_WAIT
		return
	if(current_task)
		log_activity("Dropped [current_task.describe()] to board the shuttle.")
	end_task()
	current_task = boarding
	reported_idle = FALSE
	took_task(boarding)
	set_doing("[capitalize(boarding.describe())] ([get_reason()])")

/// Whether this task goes on while the shuttle waits at the dock instead of making way for boarding
/datum/amas_task/proc/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return FALSE

/datum/amas_task/board_evac/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return TRUE

// Danger comes first, shuttle or not
/datum/amas_task/defend/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return TRUE

/datum/amas_task/flee/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return TRUE

/datum/amas_task/dispose_changeling/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return TRUE

/datum/amas_task/cull_wildlife/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return amas_on_shuttle(target, shuttle)

/// A medic treats the injured on the shuttle. Anyone hurt on the station is left for whoever stays behind.
/datum/amas_task/treat_patient/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return amas_on_shuttle(target, shuttle)

/// A cyborg with a flat cell still heads for a charger first. Running dry halfway is worse than a late boarding.
/datum/amas_task/recharge/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return brain.get_charge_percent() < AMAS_RECHARGE_URGENT

/**
 * Getting aboard the emergency shuttle and staying put until it leaves: in a seat, at the brig or in the infirmary.
 */
/datum/amas_task/board_evac
	name = "Boarding the shuttle"
	continuous = TRUE
	/// What we are making for: a seat, or a spot on the floor for a post or a cyborg
	var/role
	/// world.time a medic at its post next looks for patients
	var/next_patient_check = 0

/datum/amas_task/board_evac/New(datum/amas_brain/new_brain)
	. = ..()
	role = brain.evac_role()

/datum/amas_task/board_evac/pick_target()
	var/obj/docking_port/mobile/emergency/shuttle = brain.evac_shuttle()
	if(isnull(shuttle))
		return FALSE
	var/list/claimed = SSamas.claimed_targets(type, brain)
	var/list/candidates = get_spots(shuttle)
	var/closest_distance = INFINITY
	for(var/atom/candidate as anything in candidates)
		if(claimed[candidate] || !brain.is_reachable(candidate))
			continue
		var/distance = get_dist(brain.body, candidate)
		if(distance < closest_distance)
			closest_distance = distance
			target = candidate
	return !isnull(target)

/**
 * Where we could go, best kind first. A medic stands by the infirmary's beds and a security officer in the brig.
 * Without either, or with every spot there taken, they find a seat like anyone else.
 */
/datum/amas_task/board_evac/proc/get_spots(obj/docking_port/mobile/emergency/shuttle)
	var/list/floor = amas_shuttle_floor(shuttle)
	if(role == AMAS_EVAC_INFIRMARY)
		var/list/by_beds = list()
		for(var/obj/fitting as anything in amas_shuttle_infirmary(shuttle))
			for(var/turf/open/spot in get_adjacent_open_turfs(fitting))
				if((spot in floor) && amas_free_standing_spot(spot))
					by_beds |= spot
		if(length(by_beds))
			return by_beds
	if(role == AMAS_EVAC_BRIG)
		var/list/in_brig = list()
		for(var/turf/open/spot as anything in amas_shuttle_brig_floor(shuttle))
			if(amas_free_standing_spot(spot))
				in_brig += spot
		if(length(in_brig))
			return in_brig
	// A person sits down. A cyborg has nowhere to sit, so it finds a corner of the floor.
	var/list/spots = list()
	if(ishuman(brain.body))
		for(var/turf/open/spot as anything in floor)
			// The brig's seats are for prisoners
			if(istype(spot.loc, /area/shuttle/escape/brig))
				continue
			for(var/obj/structure/chair/seat in spot)
				if(amas_free_seat(seat))
					spots += seat
		if(length(spots))
			return spots
	for(var/turf/open/spot as anything in floor)
		if(!istype(spot.loc, /area/shuttle/escape/brig) && amas_free_standing_spot(spot))
			spots += spot
	return spots

/datum/amas_task/board_evac/still_needed()
	if(isnull(brain.evac_shuttle()))
		return FALSE
	// Someone else took our seat or spot on the way: look for another
	if(get_turf(brain.body) != get_turf(target) && !spot_still_free())
		target = null
		return pick_target()
	return TRUE

/datum/amas_task/board_evac/proc/spot_still_free()
	if(istype(target, /obj/structure/chair))
		return amas_free_seat(target)
	return amas_free_standing_spot(target)

/// A seat is worked from the tile it stands on, so walk onto it rather than up to it
/datum/amas_task/board_evac/act_from_range(mob/living/worker)
	var/turf/spot = get_turf(target)
	if(get_turf(worker) == spot)
		return FALSE
	if(get_dist(worker, spot) <= 1 && worker.Adjacent(spot))
		brain.stop_moving()
		worker.Move(spot, get_dir(worker, spot))
		return TRUE
	brain.head_to(spot)
	return TRUE

/datum/amas_task/board_evac/do_job(mob/living/worker)
	var/obj/structure/chair/seat = target
	if(istype(seat) && worker.buckled != seat)
		seat.buckle_mob(worker)
	if(role == AMAS_EVAC_INFIRMARY && world.time >= next_patient_check)
		next_patient_check = world.time + AMAS_EVAC_PATIENT_CHECK
		look_for_patients()

/// A medic at its post goes to anyone aboard who needs patching up
/datum/amas_task/board_evac/proc/look_for_patients()
	var/obj/docking_port/mobile/emergency/shuttle = brain.evac_shuttle()
	var/datum/amas_task/treat_patient/treat = new(brain)
	var/list/claimed = SSamas.claimed_targets(treat.type, brain)
	var/closest_distance = INFINITY
	for(var/mob/living/carbon/human/patient as anything in amas_shuttle_patients(shuttle))
		if(claimed[patient] || !brain.can_locate(patient) || !brain.is_reachable(patient))
			continue
		var/distance = get_dist(brain.body, patient)
		if(distance < closest_distance)
			closest_distance = distance
			treat.target = patient
	if(isnull(treat.target))
		qdel(treat)
		return
	brain.log_activity("Going to [treat.target] on the shuttle.")
	brain.give_task(treat)

/datum/amas_task/board_evac/describe()
	var/where = target ? get_area_name(target, TRUE) : "the emergency shuttle"
	var/settled = get_turf(brain.body) == get_turf(target)
	switch(role)
		if(AMAS_EVAC_INFIRMARY)
			if(!istype(target, /obj/structure/chair))
				return settled ? "standing by in the [where] infirmary" : "heading for the [where] infirmary"
		if(AMAS_EVAC_BRIG)
			if(istype(get_area(target), /area/shuttle/escape/brig))
				return settled ? "holding the [where]" : "heading for the [where]"
	if(istype(target, /obj/structure/chair))
		return settled ? "seated on [where]" : "finding a seat on [where]"
	return settled ? "standing by on [where]" : "boarding [where]"

#undef AMAS_EVAC_PATIENT_CHECK
#undef AMAS_EVAC_SEARCH_WAIT
