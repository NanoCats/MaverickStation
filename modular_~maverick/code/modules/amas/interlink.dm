/**
 * Units come and go on the arrivals shuttle that runs to the Interlink, like crew who join late or go home.
 *
 * Aeri, Dec 31: "We want to use the interlink transport shuttle to add and subtract units." A new automaton is put
 * aboard the shuttle where nobody can see, rides it to the station and walks off to work. A recalled unit, automaton
 * or cyborg, walks aboard and leaves when the shuttle does. A map with no Interlink shuttle keeps the old way: arrive
 * at arrivals, leave from a seat there.
 */

/// The Interlink arrivals shuttle, or null on a map without one
/proc/amas_interlink_shuttle()
	for(var/obj/docking_port/mobile/arrivals_skyrat/shuttle in SSshuttle.mobile_docking_ports)
		return shuttle
	return null

/// Whether the Interlink shuttle sits at the station, doors open
/proc/amas_interlink_at_station(obj/docking_port/mobile/arrivals_skyrat/shuttle)
	return shuttle && shuttle.mode == SHUTTLE_IDLE && shuttle.getDockedId() == AMAS_STATION_ARRIVALS_DOCK

/// Whether this is aboard the Interlink shuttle
/proc/amas_on_interlink_shuttle(atom/thing, obj/docking_port/mobile/arrivals_skyrat/shuttle)
	shuttle ||= amas_interlink_shuttle()
	return shuttle && (get_area(thing) in shuttle.shuttle_areas)

/// Open, clear floor aboard the Interlink shuttle
/proc/amas_interlink_floor(obj/docking_port/mobile/arrivals_skyrat/shuttle, unseen = FALSE)
	var/list/floor = list()
	for(var/area/shuttle_area as anything in shuttle.shuttle_areas)
		for(var/turf/open/floor/spot in shuttle_area.get_turfs_from_all_zlevels())
			if(spot.is_blocked_turf(exclude_mobs = FALSE) || (locate(/obj/structure/chair) in spot))
				continue
			if(unseen && amas_is_observed(spot))
				continue
			floor += spot
	return floor

/// Whether a living player is aboard the Interlink shuttle
/proc/amas_interlink_has_players(obj/docking_port/mobile/arrivals_skyrat/shuttle)
	for(var/mob/living/player as anything in GLOB.alive_player_list)
		if(get_area(player) in shuttle.shuttle_areas)
			return TRUE
	return FALSE

/datum/controller/subsystem/amas
	/// world.time the Interlink shuttle was last called, so units do not call it over and over
	var/interlink_called_at = 0

/**
 * Where a new automaton comes aboard: a spot on the Interlink shuttle nobody can see. Away from the station, the
 * shuttle is sent for it. Null when there is no shuttle or every spot aboard is in view.
 */
/datum/controller/subsystem/amas/proc/interlink_arrival_turf()
	var/obj/docking_port/mobile/arrivals_skyrat/shuttle = amas_interlink_shuttle()
	if(isnull(shuttle))
		return null
	var/list/floor = amas_interlink_floor(shuttle, unseen = TRUE)
	if(!length(floor))
		return null
	if(!amas_interlink_at_station(shuttle))
		call_interlink_shuttle(AMAS_STATION_ARRIVALS_DOCK)
	return pick(floor)

/// Somewhere in arrivals on the station, for a unit that came in on the shuttle to call home
/datum/controller/subsystem/amas/proc/arrivals_home_turf()
	var/turf/spot = pick_arrival_turf()
	if(spot)
		return spot
	var/area/arrivals = GLOB.areas_by_type[/area/station/hallway/secondary/entry]
	for(var/turf/open/floor/floor in arrivals?.get_turfs_from_all_zlevels())
		if(is_station_level(floor.z) && !floor.is_blocked_turf())
			return floor
	return null

/// Sends the Interlink shuttle to a dock, the way crew press its console. Once every few seconds at most.
/datum/controller/subsystem/amas/proc/call_interlink_shuttle(dock_id)
	var/obj/docking_port/mobile/arrivals_skyrat/shuttle = amas_interlink_shuttle()
	if(isnull(shuttle) || shuttle.mode != SHUTTLE_IDLE || shuttle.getDockedId() == dock_id)
		return FALSE
	if(world.time < interlink_called_at + AMAS_INTERLINK_CALL_GAP)
		return FALSE
	// Never carry off a player who came in on it and has not stepped off yet
	if(dock_id != AMAS_STATION_ARRIVALS_DOCK && amas_interlink_has_players(shuttle))
		return FALSE
	interlink_called_at = world.time
	if(SSshuttle.moveShuttle(shuttle.shuttle_id, dock_id, TRUE) != DOCKING_SUCCESS)
		return FALSE
	log_game("AMAS: called the arrivals shuttle to [dock_id == AMAS_STATION_ARRIVALS_DOCK ? "the station" : "the Interlink"].")
	return TRUE

/**
 * Aboard the Interlink shuttle away from the station. A unit on its way in waits for the station. One on its way out
 * has left. Returns TRUE while there is nothing else to do.
 */
/datum/amas_brain/proc/ride_interlink()
	var/obj/docking_port/mobile/arrivals_skyrat/shuttle = amas_interlink_shuttle()
	if(!amas_on_interlink_shuttle(body, shuttle) || amas_interlink_at_station(shuttle))
		return FALSE
	if(leaving)
		depart("on the arrivals shuttle")
		return TRUE
	stop_moving()
	set_doing("Riding the arrivals shuttle in")
	SSamas.call_interlink_shuttle(AMAS_STATION_ARRIVALS_DOCK)
	return TRUE

/// Off the station for good: off the manifest, like crew who go to cryo
/datum/amas_brain/proc/depart(how)
	log_game("AMAS: [body.real_name] left the station [how] from [AREACOORD(body)].")
	if(ishuman(body))
		GLOB.manifest.remove(body.real_name)
	amas_remove_body(body)

/**
 * Leaving on the Interlink shuttle. Returns TRUE while that is the plan, FALSE to leave the old way: no shuttle,
 * no way aboard, or the shuttle has not come for a long while.
 */
/datum/amas_brain/proc/leave_by_interlink()
	var/obj/docking_port/mobile/arrivals_skyrat/shuttle = amas_interlink_shuttle()
	if(isnull(shuttle) || !is_station_level(body.z))
		return FALSE
	if(amas_interlink_at_station(shuttle))
		interlink_wait_started = 0
		if(amas_on_interlink_shuttle(body, shuttle))
			stop_moving()
			set_doing("Aboard the arrivals shuttle, waiting for it to leave ([get_reason()])")
			if(!interlink_boarded_at)
				interlink_boarded_at = world.time
			// A shuttle that does not go back by itself is sent off once the others had time to board
			if(!shuttle.wait_time && world.time - interlink_boarded_at >= AMAS_INTERLINK_BOARD_TIME)
				SSamas.call_interlink_shuttle(AMAS_INTERLINK_DOCK)
			return TRUE
		var/turf/aboard = interlink_spot
		if(isnull(aboard) || !amas_on_interlink_shuttle(aboard, shuttle) || aboard.is_blocked_turf(exclude_mobs = FALSE))
			var/list/floor = amas_interlink_floor(shuttle)
			aboard = length(floor) ? get_closest_atom(/turf, floor, body) : null
			interlink_spot = aboard
		if(isnull(aboard) || give_ups[REF(aboard)] >= AMAS_LEAVE_GIVE_UPS)
			return FALSE
		unbuckle_to_leave()
		set_doing("Boarding the arrivals shuttle to leave ([get_reason()])")
		if(get_dist(body, aboard) <= 1)
			stop_moving()
			body.Move(aboard, get_dir(body, aboard))
		else
			head_to(aboard)
		return TRUE
	// Away or in flight: wait at arrivals and send for it. A shuttle that never comes is given up on.
	if(!interlink_wait_started)
		interlink_wait_started = world.time
	if(world.time - interlink_wait_started > AMAS_INTERLINK_WAIT_LIMIT)
		return FALSE
	if(get_dist(body, home) > AMAS_DEPARTURE_SEAT_RANGE)
		return FALSE
	SSamas.call_interlink_shuttle(AMAS_STATION_ARRIVALS_DOCK)
	if(ishuman(body) && !body.buckled)
		var/obj/structure/chair/seat = find_departure_seat()
		if(seat && get_turf(body) != get_turf(seat))
			set_doing("Taking a seat in [get_area_name(seat, TRUE)] to wait for the arrivals shuttle")
			if(get_dist(body, seat) <= 1)
				stop_moving()
				body.Move(get_turf(seat), get_dir(body, seat))
			else
				head_to(seat)
			return TRUE
		if(seat)
			stop_moving()
			seat.buckle_mob(body)
	stop_moving()
	set_doing("Waiting for the arrivals shuttle to leave ([get_reason()])")
	return TRUE

/// Out of the seat we waited in, to walk aboard
/datum/amas_brain/proc/unbuckle_to_leave()
	if(istype(body.buckled, /obj/structure/chair))
		body.buckled.unbuckle_mob(body)

/datum/amas_brain
	/// The free floor aboard the Interlink shuttle we are walking to, to leave
	var/turf/interlink_spot
	/// world.time we stepped aboard the Interlink shuttle to leave
	var/interlink_boarded_at = 0
	/// world.time we started waiting at arrivals for the Interlink shuttle
	var/interlink_wait_started = 0
