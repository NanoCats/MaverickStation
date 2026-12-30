/**
 * Evacuation: when the emergency shuttle docks at the station, AMAS units get on it like crew.
 *
 * Everyone finds a free seat. A cyborg, which cannot sit, finds a spot on the floor out of the way.
 * Medics take up a post in the shuttle infirmary, if it has one, and treat the injured who come aboard.
 * Security holds the shuttle brig, if it has one, stops fights, and takes anyone it arrests there:
 * cuffed and buckled to a brig seat rather than booked into a station cell.
 *
 * The flight deck, the room around the shuttle's flight console behind doors that want command access, is for command
 * only, like the flight deck of an airliner. Nobody else sits there, and once the brig is held a second officer keeps
 * watch on its door and treats anyone else inside as trespassing.
 *
 * Units on another level, like a miner down on lavaland, carry on where they are.
 */

/// How long a medic at its post waits between looks for patients on the shuttle
#define AMAS_EVAC_PATIENT_CHECK (3 SECONDS)

/// How long a unit that found no seat or spot aboard waits before looking again
#define AMAS_EVAC_SEARCH_WAIT (5 SECONDS)

/// How long an officer at its post waits between looks for someone on the flight deck who should not be there
#define AMAS_EVAC_DECK_CHECK (3 SECONDS)

/// The emergency shuttle while it sits docked at the station taking people aboard, or on its way out with them, or null
/proc/amas_evac_shuttle()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(isnull(shuttle))
		return null
	switch(shuttle.mode)
		if(SHUTTLE_ESCAPE)
			return shuttle
		if(SHUTTLE_DOCKED, SHUTTLE_IGNITING)
			// Landed at the station, wherever on it. Some shuttles land somewhere of their own choosing and hand the
			// station's dock back once they are down, so the dock is no guide to where the shuttle is.
			if(is_station_level(shuttle.z) && !is_reserved_level(shuttle.z))
				return shuttle
	return null

/**
 * Whether the crew has been told to evacuate: the emergency shuttle is on its way, docked or about to leave.
 * Units off the station come back for it, and nobody starts a trip that would take them away from it.
 */
/proc/amas_evac_called()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	return shuttle && (shuttle.mode in list(SHUTTLE_CALL, SHUTTLE_DOCKED, SHUTTLE_IGNITING))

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
/datum/amas_globals/var/list/infirmary_fittings

/// The beds and tables of the shuttle's infirmary, or an empty list if it has none
/proc/amas_shuttle_infirmary(obj/docking_port/mobile/shuttle)
	var/list/fittings = list()
	for(var/turf/open/spot as anything in amas_shuttle_floor(shuttle))
		for(var/obj/thing in spot)
			if(is_type_in_typecache(thing, GLOB.amas.infirmary_fittings))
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
		if(thing.can_buckle || is_type_in_typecache(thing, GLOB.amas.infirmary_fittings))
			return FALSE
	return TRUE

/// The shuttle's flight deck: the floor around its flight console, behind doors that want command access
/datum/amas_flight_deck
	/// Its floor, as an assoc list of turfs
	var/list/turfs = list()
	/// The doors into it that want command access, as weakrefs
	var/list/command_doors = list()

/datum/controller/subsystem/amas
	/// The emergency shuttle's flight deck where it stands now, or null if it has none
	var/datum/amas_flight_deck/flight_deck
	/// Which shuttle, and where, the flight deck was worked out for
	var/flight_deck_key

/// The shuttle's flight deck, worked out again each time the shuttle moves. Null for a shuttle with none.
/proc/amas_flight_deck(obj/docking_port/mobile/shuttle)
	if(isnull(shuttle))
		return null
	var/key = "[REF(shuttle)] [shuttle.x],[shuttle.y],[shuttle.z]"
	if(SSamas.flight_deck_key != key)
		SSamas.flight_deck_key = key
		SSamas.flight_deck = amas_find_flight_deck(shuttle)
	return SSamas.flight_deck

/**
 * Walks out from the flight console the way someone with no access would, stopping at every locked door.
 * What it reaches is the flight deck, if that is a small part of the shuttle and a door on its edge wants command access.
 * On an open plan shuttle the walk runs into the cabin, and on some joke shuttles the cockpit door opens for anyone:
 * neither has a flight deck to keep.
 */
/proc/amas_find_flight_deck(obj/docking_port/mobile/shuttle)
	var/obj/machinery/computer/emergency_shuttle/console
	var/floor_count = 0
	for(var/turf/spot as anything in shuttle.return_turfs())
		if(!(spot.loc in shuttle.shuttle_areas))
			continue
		if(isopenturf(spot) && !isspaceturf(spot))
			floor_count++
		if(isnull(console))
			console = locate() in spot
	if(isnull(console))
		return null
	// The walk starts from wherever someone would stand to fly it: the floor around the console
	var/list/reached = list()
	var/list/queue = list()
	for(var/turf/open/spot in range(1, console))
		if(!isspaceturf(spot) && (spot.loc in shuttle.shuttle_areas) && amas_can_stand_on(spot))
			reached[spot] = TRUE
			queue += spot
	if(!length(queue))
		return null
	var/list/doors = list()
	var/index = 1
	while(index <= length(queue))
		var/turf/spot = queue[index]
		index++
		for(var/dir in GLOB.cardinals)
			var/turf/next = get_step(spot, dir)
			if(isnull(next) || reached[next] || !(next.loc in shuttle.shuttle_areas))
				continue
			var/edge = amas_edge(spot, next, dir)
			if(isnull(edge))
				continue
			if(islist(edge))
				doors |= edge
				continue
			reached[next] = TRUE
			queue += next
	if(length(queue) * 2 >= floor_count)
		return null
	var/datum/amas_flight_deck/deck = new
	for(var/obj/machinery/door/door as anything in doors)
		if((ACCESS_COMMAND in door.req_access) || (ACCESS_COMMAND in door.req_one_access))
			deck.command_doors += WEAKREF(door)
	if(!length(deck.command_doors))
		return null
	deck.turfs = reached
	return deck

/// The flight deck someone is standing on, or null
/proc/amas_flight_deck_under(atom/thing)
	var/datum/amas_flight_deck/deck = amas_flight_deck(amas_evac_shuttle())
	if(deck?.turfs[get_turf(thing)])
		return deck
	return null

/// Whether someone with this access belongs on the flight deck: command, or anyone a cockpit door opens for
/datum/amas_flight_deck/proc/allows(list/access)
	if(ACCESS_COMMAND in access)
		return TRUE
	for(var/datum/weakref/door_ref as anything in command_doors)
		var/obj/machinery/door/door = door_ref.resolve()
		if(!QDELETED(door) && door.check_access_list(access))
			return TRUE
	return FALSE

/**
 * Where an officer keeps watch on the flight deck: a few steps from a cockpit door with a view of it, off to the side
 * so the doorway stays clear for command crew going in and out.
 */
/proc/amas_flight_deck_guard_spots(datum/amas_flight_deck/deck, obj/docking_port/mobile/shuttle)
	var/list/spots = list()
	for(var/datum/weakref/door_ref as anything in deck.command_doors)
		var/obj/machinery/door/door = door_ref.resolve()
		if(QDELETED(door))
			continue
		var/turf/doorway = get_turf(door)
		for(var/turf/open/spot in range(2, doorway))
			if(spot == doorway || deck.turfs[spot] || isspaceturf(spot) || !(spot.loc in shuttle.shuttle_areas))
				continue
			if(istype(spot.loc, /area/shuttle/escape/brig))
				continue
			// Not right in front of the door
			if(get_dist(spot, doorway) == 1 && (get_dir(doorway, spot) in GLOB.cardinals))
				continue
			if(amas_free_standing_spot(spot) && can_see(spot, doorway, 2))
				spots |= spot
	return spots

/// Whether another unit is already keeping watch on the flight deck
/proc/amas_flight_deck_guarded(datum/amas_brain/asking)
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/datum/amas_task/board_evac/boarding = brain.current_task
		if(brain != asking && istype(boarding) && boarding.guarding)
			return TRUE
	return FALSE

/// Whether another officer already holds the shuttle brig, or is on the way there
/proc/amas_shuttle_brig_held(datum/amas_brain/asking)
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/datum/amas_task/board_evac/boarding = brain.current_task
		if(brain != asking && istype(boarding) && boarding.role == AMAS_EVAC_BRIG && istype(get_area(boarding.target), /area/shuttle/escape/brig))
			return TRUE
	return FALSE

/// Whether this unit belongs on the flight deck
/datum/amas_brain/proc/is_command()
	return department == DEPARTMENT_COMMAND || department == DEPARTMENT_CAPTAIN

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

/datum/amas_brain
	/// Why this unit could not get aboard the docked shuttle, for its status, or null
	var/evac_problem

/**
 * Called every tick after the danger scans. While the shuttle is docked, anything we were doing that can wait
 * makes way for getting aboard. A fight, an arrest or a patient on the shuttle carries on.
 */
/datum/amas_brain
	/// The shuttle whose arrival wiped our routine skips, so it happens once per evacuation
	var/evac_skips_cleared_for

/datum/amas_brain/proc/check_evac()
	var/obj/docking_port/mobile/emergency/shuttle = evac_shuttle()
	if(isnull(shuttle))
		evac_problem = null
		check_evac_gather()
		return
	if(evac_skips_cleared_for != REF(shuttle))
		evac_skips_cleared_for = REF(shuttle)
		forget_routine_skips()
	if(current_task?.evac_ok(shuttle) || world.time < next_evac_search)
		return
	var/datum/amas_task/board_evac/boarding = new(src)
	if(!boarding.pick_target())
		qdel(boarding)
		next_evac_search = world.time + AMAS_EVAC_SEARCH_WAIT
		var/problem = length(amas_shuttle_floor(shuttle)) ? "No free spot aboard [shuttle.name] that this unit can reach" : "[capitalize(shuttle.name)] has no floor to stand on"
		if(problem != evac_problem)
			evac_problem = problem
			log_activity("Cannot board the shuttle: [problem].")
			log_game("AMAS: [body.real_name] cannot board [shuttle.name] at [AREACOORD(shuttle)]: [problem].")
		return
	evac_problem = null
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

/// Someone on the flight deck who should not be there is shuttle business
/datum/amas_task/trespass_check/evac_ok(obj/docking_port/mobile/emergency/shuttle)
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
	/// Whether our spot is the watch on the flight deck door
	var/guarding = FALSE
	/// world.time an officer at its post next looks for someone on the flight deck who should not be there
	var/next_deck_check = 0

/datum/amas_task/board_evac/New(datum/amas_brain/new_brain)
	. = ..()
	role = brain.evac_role()

/datum/amas_task/board_evac/pick_target()
	var/obj/docking_port/mobile/emergency/shuttle = brain.evac_shuttle()
	if(isnull(shuttle))
		return FALSE
	var/list/claimed = SSamas.claimed_targets(type, brain)
	// Take the best kind of spot that still has one free for us. A kind whose spots are all claimed or out of reach falls through to the next.
	for(var/list/tier as anything in get_spot_tiers(shuttle))
		var/closest_distance = INFINITY
		for(var/atom/candidate as anything in tier[2])
			if(claimed[candidate] || !brain.is_reachable(candidate))
				continue
			var/distance = get_dist(brain.body, candidate)
			if(distance < closest_distance)
				closest_distance = distance
				target = candidate
		if(!isnull(target))
			guarding = tier[1]
			return TRUE
	guarding = FALSE
	return FALSE

/**
 * Where we could go, best kind first, as a list of list(guarding, spots).
 * A medic stands by the infirmary's beds and a security officer in the brig, or keeps watch on the flight deck.
 * After those, a person sits down, and failing a free seat stands anywhere aboard. A cyborg has nowhere to sit.
 */
/datum/amas_task/board_evac/proc/get_spot_tiers(obj/docking_port/mobile/emergency/shuttle)
	var/list/tiers = list()
	// Only the parts of the shuttle we can walk into with our own access, so we never pick a seat in a locked cabin
	var/list/floor = brain.shuttle_floor_in_reach(shuttle, amas_shuttle_floor(shuttle))
	// The flight deck is for command
	var/datum/amas_flight_deck/deck = amas_flight_deck(shuttle)
	if(deck && !brain.is_command())
		for(var/turf/spot as anything in deck.turfs)
			floor -= spot
	if(role == AMAS_EVAC_INFIRMARY)
		var/list/by_beds = list()
		for(var/obj/fitting as anything in amas_shuttle_infirmary(shuttle))
			for(var/turf/open/spot in get_adjacent_open_turfs(fitting))
				if((spot in floor) && amas_free_standing_spot(spot))
					by_beds |= spot
		if(length(by_beds))
			tiers += list(list(FALSE, by_beds))
	if(role == AMAS_EVAC_BRIG)
		var/list/brig = amas_shuttle_brig_floor(shuttle)
		// Once the brig is held, or straight away on a shuttle with no brig, one officer keeps watch on the flight deck
		if(deck && !amas_flight_deck_guarded(brain) && (!length(brig) || amas_shuttle_brig_held(brain)))
			var/list/watch = amas_flight_deck_guard_spots(deck, shuttle)
			if(length(watch))
				tiers += list(list(TRUE, watch))
		var/list/in_brig = list()
		for(var/turf/open/spot as anything in brig)
			if(amas_free_standing_spot(spot))
				in_brig += spot
		if(length(in_brig))
			tiers += list(list(FALSE, in_brig))
	if(ishuman(brain.body))
		var/list/seats = list()
		for(var/turf/open/spot as anything in floor)
			// The brig's seats are for prisoners
			if(istype(spot.loc, /area/shuttle/escape/brig))
				continue
			for(var/obj/structure/chair/seat in spot)
				if(amas_free_seat(seat))
					seats += seat
		if(length(seats))
			tiers += list(list(FALSE, seats))
	// Standing room: out of the doorways and narrow passages first, so nobody blocks the way aboard (round 70: borgs
	// parked in the shuttle's doorways). Anywhere else after that.
	var/list/clear_standing = list()
	var/list/standing = list()
	for(var/turf/open/spot as anything in floor)
		if(istype(spot.loc, /area/shuttle/escape/brig) || !amas_free_standing_spot(spot))
			continue
		if(amas_out_of_the_way(spot))
			clear_standing += spot
		else
			standing += spot
	if(length(clear_standing))
		tiers += list(list(FALSE, clear_standing))
	if(length(standing))
		tiers += list(list(FALSE, standing))
	return tiers

/// Whether standing on a tile keeps clear of the way through: not next to a door, and with room to walk round on two sides at least
/proc/amas_out_of_the_way(turf/open/spot)
	for(var/turf/near as anything in RANGE_TURFS(1, spot))
		if(locate(/obj/machinery/door) in near)
			return FALSE
	var/open_sides = 0
	for(var/dir in GLOB.cardinals)
		var/turf/next = get_step(spot, dir)
		if(isopenturf(next) && !next.is_blocked_turf(exclude_mobs = TRUE))
			open_sides++
	return open_sides >= 3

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
	if(istype(brain, /datum/amas_brain/security) && world.time >= next_deck_check)
		next_deck_check = world.time + AMAS_EVAC_DECK_CHECK
		look_for_deck_trespass()

/// An officer aboard deals with anyone it sees on the flight deck who does not belong there
/datum/amas_task/board_evac/proc/look_for_deck_trespass()
	var/datum/amas_task/trespass_check/check = new(brain)
	check.deck_only = TRUE
	if(!check.pick_target())
		qdel(check)
		return
	brain.log_activity("Saw [check.target] on the flight deck.")
	brain.give_task(check)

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
			if(guarding)
				return settled ? "keeping watch on the flight deck" : "heading to watch the flight deck"
			if(istype(get_area(target), /area/shuttle/escape/brig))
				return settled ? "holding the [where]" : "heading for the [where]"
	if(istype(target, /obj/structure/chair))
		return settled ? "seated on [where]" : "finding a seat on [where]"
	return settled ? "standing by on [where]" : "boarding [where]"

#undef AMAS_EVAC_PATIENT_CHECK

/// Whether the shuttle lands soon enough that the crew should be making their way to departures
/proc/amas_evac_gathering()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	return shuttle?.mode == SHUTTLE_CALL && shuttle.timeLeft(1) <= AMAS_EVAC_GATHER_TIME

/// Floor in the departure lounge to wait on for the shuttle, or null on a map without one
/proc/amas_departure_floor()
	. = list()
	for(var/area/station/hallway/secondary/exit/departure_lounge/lounge in GLOB.areas)
		for(var/z_level in SSmapping.levels_by_trait(ZTRAIT_STATION))
			for(var/turf/open/floor/spot in lounge.get_turfs_by_zlevel(z_level))
				if(!spot.is_blocked_turf(TRUE))
					. += spot

/**
 * A minute or so before the shuttle lands, anything that can wait gives way to walking to the departure lounge, the
 * way the crew drift there once the shuttle is close. Boarding then takes seconds rather than a walk across the station.
 */
/datum/amas_brain/proc/check_evac_gather()
	if(leaving || emag_master_ref || isnull(evac_role()) || !is_station_level(body.z) || !amas_evac_gathering())
		return
	if(istype(current_task, /datum/amas_task/gather_for_evac) || current_task?.evac_ok(SSshuttle.emergency) || world.time < next_evac_search)
		return
	if(istype(get_area(body), /area/station/hallway/secondary/exit/departure_lounge))
		return
	var/datum/amas_task/gather_for_evac/gathering = new(src)
	if(!gathering.pick_target())
		qdel(gathering)
		next_evac_search = world.time + AMAS_EVAC_SEARCH_WAIT
		return
	if(current_task)
		log_activity("Dropped [current_task.describe()] to head for departures.")
	end_task()
	current_task = gathering
	reported_idle = FALSE
	took_task(gathering)
	set_doing("[capitalize(gathering.describe())] ([get_reason()])")

/// Walking to the departure lounge to wait for the shuttle
/datum/amas_task/gather_for_evac
	name = "Heading for departures"

/datum/amas_task/gather_for_evac/get_candidates()
	return amas_departure_floor()

/datum/amas_task/gather_for_evac/needs_job(turf/candidate)
	return isturf(candidate) && !candidate.is_blocked_turf(TRUE)

/datum/amas_task/gather_for_evac/pick_target()
	shared_target = FALSE
	. = ..()

/datum/amas_task/gather_for_evac/still_needed()
	return amas_evac_gathering() && !QDELETED(target) && !istype(get_area(brain.body), /area/station/hallway/secondary/exit/departure_lounge)

/datum/amas_task/gather_for_evac/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	return TRUE

/datum/amas_task/gather_for_evac/describe()
	return "heading for departures to wait for the shuttle"

#undef AMAS_EVAC_SEARCH_WAIT
#undef AMAS_EVAC_DECK_CHECK

/datum/amas_globals/New()
	. = ..()
	infirmary_fittings = typecacheof(list(
	/obj/machinery/stasis,
	/obj/machinery/sleeper,
	/obj/structure/table/optable,
	/obj/structure/bed/medical,
))

/**
 * The shuttle floor we could walk to with our own access: in through whatever door or opening a person with our access
 * could use from outside, then on through the shuttle the same way. With no way in found, the whole floor, so a shuttle
 * we cannot work out still gets tried.
 */
/datum/amas_brain/proc/shuttle_floor_in_reach(obj/docking_port/mobile/shuttle, list/floor)
	var/list/aboard = list()
	for(var/turf/spot as anything in floor)
		aboard[spot] = TRUE
	var/datum/can_pass_info/pass_info = new(body, get_path_access())
	var/list/reached = list()
	var/list/queue = list()
	var/turf/here = get_turf(body)
	if(aboard[here])
		reached[here] = TRUE
		queue += here
	for(var/turf/spot as anything in floor)
		for(var/direction in GLOB.cardinals)
			var/turf/outside = get_step(spot, direction)
			if(isnull(outside) || aboard[outside] || outside.density || isspaceturf(outside))
				continue
			if(!outside.LinkBlockedWithAccess(spot, pass_info))
				reached[spot] = TRUE
				queue += spot
				break
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || !aboard[next] || reached[next] || current.LinkBlockedWithAccess(next, pass_info))
				continue
			reached[next] = TRUE
			queue += next
	if(!length(reached))
		return floor
	. = list()
	for(var/turf/spot as anything in floor)
		if(reached[spot])
			. += spot

/**
 * At CentCom: once the shuttle has docked there, units step off and stand about the dock like the rest of the crew,
 * instead of staying in their seats (round 70). Only places they can walk to without CentCom access.
 */
/datum/amas_brain/proc/check_centcom_arrival()
	AMAS_CREW_ONLY
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(isnull(shuttle) || shuttle.mode != SHUTTLE_ENDGAME || body.z != shuttle.z || is_station_level(body.z))
		return FALSE
	if(istype(current_task, /datum/amas_task/visit_centcom) || amas_is_combat_task(current_task))
		return FALSE
	var/datum/amas_task/visit_centcom/visit = new(src)
	if(!visit.pick_target())
		qdel(visit)
		return FALSE
	end_task()
	current_task = visit
	took_task(visit)
	set_doing(capitalize(visit.describe()))
	return TRUE

/datum/amas_task/visit_centcom
	name = "Looking around CentCom"
	continuous = TRUE
	/// When we pick somewhere else to stand
	var/next_spot_at = 0

/datum/amas_task/visit_centcom/pick_target()
	var/list/spots = list()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	for(var/turf/open/spot in view(AMAS_CENTCOM_WANDER_RANGE, brain.body))
		if(!istype(spot.loc, /area/centcom) || (shuttle && (spot.loc in shuttle.shuttle_areas)))
			continue
		if(!amas_free_standing_spot(spot) || !brain.is_reachable(spot))
			continue
		spots += spot
	if(!length(spots))
		return FALSE
	target = pick(spots)
	next_spot_at = world.time + rand(20 SECONDS, 45 SECONDS)
	return TRUE

/datum/amas_task/visit_centcom/still_needed()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(isnull(shuttle) || shuttle.mode != SHUTTLE_ENDGAME || QDELETED(target))
		return FALSE
	if(world.time >= next_spot_at && get_turf(brain.body) == get_turf(target))
		pick_target()
	return TRUE

/datum/amas_task/visit_centcom/do_job(mob/living/worker)
	if(get_turf(worker) != get_turf(target))
		worker.Move(get_turf(target), get_dir(worker, target))

/datum/amas_task/visit_centcom/describe()
	return "looking around [get_area_name(target, TRUE)]"
