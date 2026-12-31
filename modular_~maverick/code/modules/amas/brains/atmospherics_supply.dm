/**
 * Keeping the air supplied, the way an atmos tech does it by hand. (Aeri's notes, Dec 30: atmos keeps atmos running,
 * using the station's own oxygen and air tanks before it orders anything.)
 *
 * First the station's own canisters: a sealed room that stays without air, because its vents have nothing to give,
 * gets an air canister wheeled in from storage. The tech opens it to one atmosphere, and once the room is full or the
 * canister is spent, closes it and wheels it back to where it came from.
 */
/datum/amas_task/refill_room
	name = "Refilling a room's air"
	work_time = 2 SECONDS
	/// What this visit does, as one of the steps below
	var/step
	/// The canister or portable air pump this visit is about
	var/obj/machinery/portable_atmospherics/canister
	/// The room this visit is about
	var/area/room
	/// The gas we fetch when no air is left: null for air, or oxygen or nitrogen to mix it in the room
	var/fetch_gas
	/// The room pressure the canister fills to
	var/release_target = ONE_ATMOSPHERE

#define REFILL_STEP_FETCH "fetch"
#define REFILL_STEP_OPEN "open"
#define REFILL_STEP_CLOSE "close"
#define REFILL_STEP_RETURN "return"
#define REFILL_STEP_PICKUP "pickup"

/datum/amas_task/refill_room/Destroy()
	canister = null
	room = null
	return ..()

/datum/controller/subsystem/amas
	/// Air canisters and portable air pumps an atmos unit took to a room: the machine to list(room, the tile it came from, whether it is on its way back, the room pressure it fills to)
	var/list/obj/machinery/portable_atmospherics/room_canisters = list()

/// The air in a room, read where its air alarm hangs
/proc/amas_room_air(area/room)
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		if(get_area(alarm) == room)
			return alarm.loc?.return_air()
	return null

/datum/controller/subsystem/amas
	/// Rooms that had breathable air at a normal pressure when an atmos unit first looked, as area to TRUE or FALSE
	var/list/area/room_air_baseline

/// Whether a room is meant to hold breathable air: it did when an atmos unit first looked, at the start of the shift. A server room or a vacuum chamber is left as it is.
/proc/amas_room_meant_for_air(area/room)
	if(isnull(SSamas.room_air_baseline))
		SSamas.room_air_baseline = list()
		for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
			var/area/checked = get_area(alarm)
			if(!is_station_level(alarm.z) || !isnull(SSamas.room_air_baseline[checked]))
				continue
			var/datum/gas_mixture/air = alarm.loc?.return_air()
			// Rooms a blast already reached count as meant for air
			var/blasted = FALSE
			for(var/turf/epicenter as anything in SSamas.cleanup_zones)
				if(get_area(epicenter) == checked)
					blasted = TRUE
			SSamas.room_air_baseline[checked] = blasted || (air && air.return_pressure() >= ONE_ATMOSPHERE * 0.8 && amas_gas_breathable(air))
	return SSamas.room_air_baseline[room]

/// Whether a room is sealed and short of air, with no vent there able to fill it
/proc/amas_room_needs_canister(area/room)
	if(!amas_is_kept_area(room) || !amas_room_meant_for_air(room))
		return FALSE
	var/obj/machinery/airalarm/alarm
	for(var/obj/machinery/airalarm/found as anything in GLOB.air_alarms)
		if(get_area(found) == room && is_station_level(found.z))
			alarm = found
			break
	var/turf/open/spot = alarm?.loc
	if(!istype(spot) || !amas_room_sealed_steady(spot))
		return FALSE
	var/datum/gas_mixture/air = spot.return_air()
	if(air && air.return_pressure() >= AMAS_ROOM_THIN_AIR)
		return FALSE
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in room.air_vents)
		var/datum/gas_mixture/supply = vent.airs[1]
		if(vent.is_operational && vent.on && !vent.welded && vent.nodes[1] && supply?.return_pressure() > ONE_ATMOSPHERE)
			return FALSE
	return TRUE

/// Whether a canister or portable pump holds clean, breathable air
/proc/amas_canister_holds_air(obj/machinery/portable_atmospherics/checked)
	return amas_gas_breathable(checked.return_air())

/// Whether a canister's valve is open, or a portable pump is running
/proc/amas_air_source_open(obj/machinery/portable_atmospherics/source)
	if(istype(source, /obj/machinery/portable_atmospherics/canister))
		var/obj/machinery/portable_atmospherics/canister/canister = source
		return canister.valve_open
	if(istype(source, /obj/machinery/portable_atmospherics/pump))
		var/obj/machinery/portable_atmospherics/pump/pump = source
		return pump.on
	return FALSE

/// Opens a canister, or runs a portable pump out into the room, up to one atmosphere
/proc/amas_open_air_source(obj/machinery/portable_atmospherics/source, mob/living/worker, fill_to = ONE_ATMOSPHERE)
	if(istype(source, /obj/machinery/portable_atmospherics/canister))
		var/obj/machinery/portable_atmospherics/canister/canister = source
		canister.release_pressure = fill_to
		if(!canister.valve_open)
			canister.toggle_valve(worker)
	else if(istype(source, /obj/machinery/portable_atmospherics/pump))
		var/obj/machinery/portable_atmospherics/pump/pump = source
		pump.direction = PUMP_OUT
		pump.target_pressure = fill_to
		pump.on = TRUE
		SSair.start_processing_machine(pump)
		pump.investigate_log("was turned on to fill the room by [key_name(worker)]", INVESTIGATE_ATMOS)
	source.update_appearance()

/// Closes a canister, or stops a portable pump
/proc/amas_close_air_source(obj/machinery/portable_atmospherics/source, mob/living/worker)
	if(istype(source, /obj/machinery/portable_atmospherics/canister))
		var/obj/machinery/portable_atmospherics/canister/canister = source
		if(canister.valve_open)
			canister.toggle_valve(worker)
	else if(istype(source, /obj/machinery/portable_atmospherics/pump))
		var/obj/machinery/portable_atmospherics/pump/pump = source
		pump.on = FALSE
		pump.investigate_log("was turned off by [key_name(worker)]", INVESTIGATE_ATMOS)
	source.update_appearance()

/// Whether a canister or portable pump is free to take to a room: loose on the station, full of air, and nobody else's
/proc/amas_spare_air_canister(obj/machinery/portable_atmospherics/checked)
	if(QDELETED(checked) || checked.anchored || checked.connected_port || checked.holding || checked.pulledby || amas_air_source_open(checked))
		return FALSE
	if(!isturf(checked.loc) || !is_station_level(checked.z) || !istype(get_area(checked), /area/station))
		return FALSE
	if(SSamas.room_canisters[checked] || SSamas.pumps_filling[checked] || !amas_canister_holds_air(checked))
		return FALSE
	return checked.return_air().return_pressure() >= AMAS_CANISTER_MIN_PRESSURE

/// Whether a canister holds one gas, nearly pure, and is free to take to a room to mix air there
/proc/amas_spare_gas_canister(obj/machinery/portable_atmospherics/canister/checked, gas_type)
	if(!istype(checked) || QDELETED(checked) || checked.anchored || checked.connected_port || checked.holding || checked.pulledby || checked.valve_open)
		return FALSE
	if(!isturf(checked.loc) || !is_station_level(checked.z) || !istype(get_area(checked), /area/station) || SSamas.room_canisters[checked])
		return FALSE
	var/datum/gas_mixture/air = checked.return_air()
	var/total = air?.total_moles()
	if(!total || (air.moles[gas_type] || 0) < total * AMAS_PURE_GAS_FRACTION)
		return FALSE
	return air.return_pressure() >= AMAS_CANISTER_MIN_PRESSURE

/// The station's canisters and portable air pumps
/proc/amas_air_sources()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/portable_atmospherics/canister) + SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/portable_atmospherics/pump)

/// Where a canister goes down in a room: by the air alarm, or the nearest open floor
/proc/amas_canister_spot(area/room)
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		if(get_area(alarm) == room && is_station_level(alarm.z))
			var/turf/open/floor/spot = alarm.loc
			if(istype(spot) && !spot.is_blocked_turf(exclude_mobs = TRUE))
				return spot
			for(var/turf/open/floor/near in orange(2, alarm))
				if(near.loc == room && !near.is_blocked_turf(exclude_mobs = TRUE))
					return near
	return null

/**
 * Whether a canister or pump on its way to a room should still be opened there: it still holds what it was fetched
 * for, clean air or one pure gas, and the room is still sealed and short of what it fills to.
 */
/proc/amas_refill_still_wanted(obj/machinery/portable_atmospherics/source)
	var/list/entry = SSamas.room_canisters[source]
	if(isnull(entry) || entry[3])
		return FALSE
	var/gas_type = length(entry) >= 5 ? entry[5] : null
	var/datum/gas_mixture/held = source.return_air()
	if(gas_type)
		var/total = held?.total_moles()
		if(!total || (held.moles[gas_type] || 0) < total * AMAS_PURE_GAS_FRACTION)
			return FALSE
	else if(!amas_gas_breathable(held))
		return FALSE
	var/area/room = entry[1]
	var/turf/open/spot = amas_canister_spot(room)
	if(!istype(spot) || !amas_room_sealed(spot))
		return FALSE
	var/datum/gas_mixture/air = spot.return_air()
	var/fill_to = length(entry) >= 4 ? entry[4] : ONE_ATMOSPHERE
	return isnull(air) || air.return_pressure() < fill_to * 0.95

/// Whether a canister in a room has done its job: the room is full, open to space again, or the canister is spent
/proc/amas_canister_done(obj/machinery/portable_atmospherics/checked, area/room, fill_to = ONE_ATMOSPHERE)
	var/turf/open/spot = get_turf(checked)
	if(!istype(spot) || !amas_room_sealed(spot))
		return TRUE
	var/datum/gas_mixture/air = spot.return_air()
	if(air?.return_pressure() >= fill_to * 0.95)
		return TRUE
	return checked.return_air().return_pressure() <= ONE_ATMOSPHERE * 1.1

/datum/amas_task/refill_room/pick_target()
	step = null
	canister = null
	room = null
	fetch_gas = null
	release_target = ONE_ATMOSPHERE
	target = null
	var/mob/living/body = brain.body
	// Already pulling one of ours: take it where it is going
	var/obj/machinery/portable_atmospherics/pulled = body.pulling
	if(istype(pulled) && SSamas.room_canisters[pulled])
		var/list/entry = SSamas.room_canisters[pulled]
		canister = pulled
		room = entry[1]
		// The room no longer needs it, or it no longer holds what it should: take it back unopened
		if(!entry[3] && !amas_refill_still_wanted(pulled))
			entry[3] = TRUE
		if(entry[3])
			step = REFILL_STEP_RETURN
			target = entry[2]
		else
			step = REFILL_STEP_OPEN
			target = amas_canister_spot(room)
		if(isnull(target))
			return FALSE
		return TRUE
	var/list/claimed = SSamas.claimed_targets(type, brain)
	// An open canister whose room is full or which is spent: close it and take it back
	var/best = INFINITY
	for(var/obj/machinery/portable_atmospherics/out as anything in SSamas.room_canisters)
		var/list/entry = SSamas.room_canisters[out]
		if(QDELETED(out) || claimed[out] || out.pulledby || entry[3] || out.z != body.z || !amas_air_source_open(out))
			continue
		if(!amas_canister_done(out, entry[1], length(entry) >= 4 ? entry[4] : ONE_ATMOSPHERE) || !brain.is_reachable(out))
			continue
		var/distance = get_dist(body, out)
		if(distance < best)
			best = distance
			canister = out
			room = entry[1]
	if(canister)
		step = REFILL_STEP_CLOSE
		target = canister
		return TRUE
	// One of ours left standing on the way, closed: pick it up and carry on where it was going
	best = INFINITY
	for(var/obj/machinery/portable_atmospherics/out as anything in SSamas.room_canisters)
		var/list/entry = SSamas.room_canisters[out]
		if(QDELETED(out))
			SSamas.room_canisters -= out
			continue
		if(claimed[out] || out.pulledby || amas_air_source_open(out) || out.z != body.z || !brain.is_reachable(out))
			continue
		// Already back home
		if(entry[3] && get_turf(out) == entry[2])
			SSamas.room_canisters -= out
			continue
		var/distance = get_dist(body, out)
		if(distance < best)
			best = distance
			canister = out
			room = entry[1]
	if(canister)
		step = REFILL_STEP_PICKUP
		target = canister
		return TRUE
	// A room that needs air and has no canister on its way: fetch the nearest spare one
	var/list/rooms_served = list()
	for(var/obj/machinery/portable_atmospherics/out as anything in SSamas.room_canisters)
		var/list/entry = SSamas.room_canisters[out]
		if(!entry[3])
			rooms_served[entry[1]] = TRUE
	var/area/wanted
	var/turf/here = get_turf(body)
	best = INFINITY
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		var/area/checked = get_area(alarm)
		if(alarm.z != body.z || rooms_served[checked] || claimed[checked] || brain.in_danger_zone(alarm) || !amas_room_needs_canister(checked))
			continue
		var/distance = get_dist(here, alarm)
		if(distance < best && brain.is_reachable(alarm))
			best = distance
			wanted = checked
	if(isnull(wanted))
		return FALSE
	best = INFINITY
	for(var/obj/machinery/portable_atmospherics/spare as anything in amas_air_sources())
		if(spare.z != body.z || !amas_spare_air_canister(spare))
			continue
		var/distance = get_dist(here, spare)
		if(distance < best && brain.is_reachable(spare))
			best = distance
			canister = spare
	// No air left on the station: mix it in the room from oxygen, then nitrogen
	if(isnull(canister))
		var/datum/gas_mixture/room_air = amas_room_air(wanted)
		var/pressure = room_air?.return_pressure() || 0
		var/total = room_air?.total_moles()
		var/oxygen_kpa = total ? pressure * (room_air.moles[/datum/gas/oxygen] || 0) / total : 0
		if(oxygen_kpa < AMAS_ROOM_OXYGEN_KPA - 2)
			fetch_gas = /datum/gas/oxygen
			release_target = pressure + AMAS_ROOM_OXYGEN_KPA - oxygen_kpa
		else
			fetch_gas = /datum/gas/nitrogen
			release_target = ONE_ATMOSPHERE
		for(var/obj/machinery/portable_atmospherics/canister/spare as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/portable_atmospherics/canister))
			if(spare.z != body.z || !amas_spare_gas_canister(spare, fetch_gas))
				continue
			var/distance = get_dist(here, spare)
			if(distance < best && brain.is_reachable(spare))
				best = distance
				canister = spare
	if(isnull(canister))
		return FALSE
	room = wanted
	step = REFILL_STEP_FETCH
	target = canister
	return TRUE

/datum/amas_task/refill_room/still_needed()
	if(QDELETED(target) || QDELETED(canister) || isnull(step))
		return FALSE
	switch(step)
		if(REFILL_STEP_FETCH)
			return (fetch_gas ? amas_spare_gas_canister(canister, fetch_gas) : amas_spare_air_canister(canister)) && amas_room_needs_canister(room)
		if(REFILL_STEP_OPEN, REFILL_STEP_RETURN)
			return brain.body.pulling == canister
		if(REFILL_STEP_CLOSE)
			return amas_air_source_open(canister) && !canister.pulledby
		if(REFILL_STEP_PICKUP)
			return !amas_air_source_open(canister) && !canister.pulledby && SSamas.room_canisters[canister]
	return FALSE

/datum/amas_task/refill_room/claim_key()
	return step == REFILL_STEP_FETCH ? room : canister

/datum/amas_task/refill_room/action_key()
	return "[step]|[REF(target)]"

/datum/amas_task/refill_room/describe()
	switch(step)
		if(REFILL_STEP_FETCH)
			return "fetching [canister] for [room]"
		if(REFILL_STEP_OPEN)
			return "wheeling [canister] to [room]"
		if(REFILL_STEP_CLOSE)
			return "closing [canister] in [room]"
		if(REFILL_STEP_RETURN, REFILL_STEP_PICKUP)
			return "moving [canister]"
	return "refilling a room's air"

/datum/amas_task/refill_room/brief()
	return "Refilling the air ([room || get_area_name(target, TRUE)])"

/datum/amas_task/refill_room/do_job(mob/living/worker)
	if(!still_needed())
		return
	switch(step)
		if(REFILL_STEP_FETCH)
			SSamas.room_canisters[canister] = list(room, get_turf(canister), FALSE, release_target, fetch_gas)
			worker.start_pulling(canister)
			brain.log_activity("Took [canister] from [get_area_name(canister, TRUE)] for [room], which has no air.")
		if(REFILL_STEP_OPEN)
			var/turf/spot = target
			// Checked again at the last moment: the room may have opened to space or filled while we walked
			if(!amas_refill_still_wanted(canister))
				var/list/stale = SSamas.room_canisters[canister]
				stale[3] = TRUE
				brain.log_activity("Took [canister] back unopened: [room] no longer needs it.")
				return
			worker.stop_pulling()
			canister.forceMove(spot)
			var/list/entry = SSamas.room_canisters[canister]
			amas_open_air_source(canister, worker, length(entry) >= 4 ? entry[4] : ONE_ATMOSPHERE)
			worker.visible_message(span_notice("[worker] opens [canister] in [room]."))
			brain.log_activity("Opened [canister] in [room] to give it air back.")
			log_game("AMAS: [worker.real_name] opened [canister] at [AREACOORD(spot)].")
		if(REFILL_STEP_CLOSE)
			amas_close_air_source(canister, worker)
			var/list/entry = SSamas.room_canisters[canister]
			entry[3] = TRUE
			worker.start_pulling(canister)
			brain.log_activity("Closed [canister] in [room] and took it back.")
		if(REFILL_STEP_PICKUP)
			worker.start_pulling(canister)
		if(REFILL_STEP_RETURN)
			worker.stop_pulling()
			var/turf/home = target
			if(!home.is_blocked_turf(exclude_mobs = TRUE))
				canister.forceMove(home)
			SSamas.room_canisters -= canister
			brain.log_activity("Put [canister] back in [get_area_name(canister, TRUE)].")

#undef REFILL_STEP_FETCH
#undef REFILL_STEP_OPEN
#undef REFILL_STEP_CLOSE
#undef REFILL_STEP_RETURN
#undef REFILL_STEP_PICKUP

/**
 * Gas miners. The oxygen and nitrogen miners in atmos keep the air tank topped up. When a blast or anything else
 * destroys one, engineering's order console buys the gas miner crate, and an atmos tech takes the beacon from it to
 * where the old miner stood and calls a new one down.
 */
/datum/controller/subsystem/amas
	/// Where each kind of station gas miner stood, by miner type, noted the first time anyone asks
	var/list/gas_miner_spots

/// The gases the station keeps miners for
GLOBAL_LIST_INIT(amas_kept_gas_miners, list(
	/obj/machinery/atmospherics/miner/oxygen,
	/obj/machinery/atmospherics/miner/nitrogen,
))

/// Where the station's oxygen and nitrogen miners stood: miner type to a list of turfs
/proc/amas_gas_miner_spots()
	if(!isnull(SSamas.gas_miner_spots))
		return SSamas.gas_miner_spots
	SSamas.gas_miner_spots = list()
	for(var/miner_type in GLOB.amas_kept_gas_miners)
		var/list/spots = list()
		for(var/obj/machinery/atmospherics/miner/miner as anything in SSmachines.get_machines_by_type(miner_type))
			if(is_station_level(miner.z) && istype(get_area(miner), /area/station))
				spots += get_turf(miner)
		if(length(spots))
			SSamas.gas_miner_spots[miner_type] = spots
	// Delta and Meta map no miners at all. The air loop then wants one in the oxygen chamber, which feeds the air
	// mixer: it runs once the chamber's own gas drops below the miner's limit. (Aeri's notes, Dec 30.)
	if(!SSamas.gas_miner_spots[/obj/machinery/atmospherics/miner/oxygen])
		var/list/chamber = amas_oxygen_chamber()
		if(length(chamber))
			SSamas.gas_miner_spots[/obj/machinery/atmospherics/miner/oxygen] = chamber
			SSamas.gas_miner_chamber = TRUE
	return SSamas.gas_miner_spots

/datum/controller/subsystem/amas
	/// Whether the oxygen miner AMAS wants goes into the oxygen chamber, because the station mapped none
	var/gas_miner_chamber = FALSE

/// The oxygen chamber's floor in atmospherics, middle tile first
/proc/amas_oxygen_chamber()
	var/list/chamber = list()
	for(var/turf/open/floor/engine/o2/spot in world)
		if(is_station_level(spot.z) && istype(spot.loc, /area/station/engineering/atmos))
			chamber += spot
	if(!length(chamber))
		return chamber
	// The tile with the most chamber tiles around it is the middle
	var/turf/middle
	var/most = -1
	for(var/turf/spot as anything in chamber)
		var/around = 0
		for(var/turf/near in RANGE_TURFS(1, spot))
			if(near in chamber)
				around++
		if(around > most)
			most = around
			middle = spot
	chamber -= middle
	chamber.Insert(1, middle)
	return chamber

/// A floor tile outside a sealed chamber, reachable and with a clear view of the spot, where a tech stands to call a miner down into it
/proc/amas_chamber_view_spot(turf/spot, datum/amas_brain/brain)
	var/turf/best
	var/best_distance = INFINITY
	for(var/turf/open/floor/near in RANGE_TURFS(7, spot))
		if(istype(near, /turf/open/floor/engine) || near.is_blocked_turf(exclude_mobs = TRUE) || !istype(near.loc, /area/station))
			continue
		if(!can_see(near, spot, 8) || !brain.is_reachable(near))
			continue
		var/distance = get_dist(brain.body, near)
		if(distance < best_distance)
			best_distance = distance
			best = near
	return best

/// The kind of gas miner the station has lost, with where it stood, or null if every kind is still there
/proc/amas_lost_gas_miner()
	var/list/spots = amas_gas_miner_spots()
	for(var/miner_type in spots)
		var/found = FALSE
		for(var/obj/machinery/atmospherics/miner/miner as anything in SSmachines.get_machines_by_type(miner_type))
			if(is_station_level(miner.z) && istype(get_area(miner), /area/station))
				found = TRUE
				break
		if(!found)
			return miner_type
	return null

/datum/amas_acquisition/gas_miner
	pack_type = /datum/supply_pack/engineering/gas_miner
	department = DEPARTMENT_ENGINEERING

/datum/amas_acquisition/gas_miner/wanted()
	if(!..() || isnull(amas_lost_gas_miner()))
		return FALSE
	// One already on the station, in a crate or loose
	for(var/obj/item/summon_beacon/gas_miner/beacon in world)
		var/turf/at = get_turf(beacon)
		if(at && is_station_level(at.z))
			return FALSE
	return TRUE

/datum/amas_globals/New()
	. = ..()
	acquisition_types |= /datum/amas_acquisition/gas_miner

/datum/amas_task/plant_gas_miner
	name = "Calling down a gas miner"
	work_time = 3 SECONDS
	/// The beacon, while the target is the spot or the crate it came in
	var/obj/item/summon_beacon/gas_miner/beacon
	/// Where the miner lands, when that is a sealed chamber and the target is a tile outside it with a view in
	var/turf/pod_spot

/datum/amas_task/plant_gas_miner/Destroy()
	beacon = null
	pod_spot = null
	return ..()

/// A free tile where a lost miner of this kind stood, or next to it in the same room
/proc/amas_gas_miner_spot(miner_type)
	var/list/spots = amas_gas_miner_spots()[miner_type]
	for(var/turf/open/spot as anything in spots)
		if(!spot.is_blocked_turf(exclude_mobs = TRUE))
			return spot
		for(var/turf/open/near in orange(1, spot))
			// In a chamber, only more of the chamber's floor
			if(istype(spot, /turf/open/floor/engine) && near.type != spot.type)
				continue
			if(near.loc == spot.loc && !near.is_blocked_turf(exclude_mobs = TRUE))
				return near
	return null

/datum/amas_task/plant_gas_miner/pick_target()
	target = null
	beacon = null
	pod_spot = null
	var/miner_type = amas_lost_gas_miner()
	if(isnull(miner_type))
		return FALSE
	var/mob/living/body = brain.body
	beacon = locate(/obj/item/summon_beacon/gas_miner) in body.get_all_contents()
	if(beacon)
		target = amas_gas_miner_spot(miner_type)
		if(target && (istype(target, /turf/open/floor/engine) || !brain.is_reachable(target)))
			// A sealed chamber: call it in through the window, onto a chamber tile the tech can see from outside
			target = null
			for(var/turf/open/landing as anything in amas_gas_miner_spots()[miner_type])
				if(landing.is_blocked_turf(exclude_mobs = TRUE))
					continue
				var/turf/stand = amas_chamber_view_spot(landing, brain)
				if(stand)
					pod_spot = landing
					target = stand
					break
		return !isnull(target)
	var/list/claimed = SSamas.claimed_targets(type, brain)
	var/best = INFINITY
	for(var/obj/item/summon_beacon/gas_miner/found in world)
		var/turf/at = get_turf(found)
		if(at?.z != body.z || !istype(at.loc, /area/station))
			continue
		// Loose on the floor, or in a closed crate on the floor
		var/atom/reach = found.loc
		if(istype(reach, /obj/structure/closet/crate))
			var/obj/structure/closet/crate/crate = reach
			if(crate.opened || !isturf(crate.loc))
				continue
		else if(!isturf(reach))
			continue
		if(claimed[reach] || !brain.is_reachable(reach))
			continue
		var/distance = get_dist(body, reach)
		if(distance < best)
			best = distance
			beacon = found
			target = reach
	return !isnull(target)

/datum/amas_task/plant_gas_miner/still_needed()
	return !QDELETED(beacon) && !QDELETED(target) && !isnull(amas_lost_gas_miner())

/datum/amas_task/plant_gas_miner/describe()
	if(isturf(target))
		return "calling down a gas miner in [get_area_name(target, TRUE)]"
	return "fetching the gas miner beacon from [get_area_name(target, TRUE)]"

/datum/amas_task/plant_gas_miner/do_job(mob/living/worker)
	if(!still_needed())
		return
	if(!isturf(target))
		var/obj/structure/closet/crate/crate = target
		if(istype(crate) && !crate.opened && !crate.open(worker))
			return
		brain.take_supply(beacon)
		return
	var/miner_type = amas_lost_gas_miner()
	var/turf/spot = pod_spot || target
	if(isnull(miner_type) || !(locate(beacon) in worker.get_all_contents()))
		return
	beacon.selected_atom = miner_type
	beacon.uses--
	podspawn(list(
		"target" = spot,
		"path" = /obj/structure/closet/supplypod/podspawn,
		"style" = /datum/pod_style/centcom,
		"spawn" = miner_type,
	))
	var/obj/machinery/atmospherics/miner/fake = miner_type
	worker.visible_message(span_notice("[worker] calls a new [initial(fake.name)] down with [beacon]."))
	if(SSamas.gas_miner_chamber && miner_type == /obj/machinery/atmospherics/miner/oxygen)
		brain.log_activity("Called down [initial(fake.name)] into the oxygen chamber in [get_area_name(spot, TRUE)], to keep the air mixer fed.")
	else
		brain.log_activity("Called down a new [initial(fake.name)] in [get_area_name(spot, TRUE)] to replace the one the station lost.")
	log_game("AMAS: [worker.real_name] called a [initial(fake.name)] down at [AREACOORD(spot)].")
	if(beacon.uses <= 0)
		qdel(beacon)

/**
 * Portable air pumps. Once the station's air canisters are used up, an atmos tech fills a portable air pump at a port on
 * a pipe holding air at tank pressure, then it goes to the room like a canister. With no portable pump left on the
 * station, the tech prints one at the colony fabricator, paid for by the silo.
 */
/datum/amas_task/fill_air_pump
	name = "Filling a portable air pump"
	work_time = 2 SECONDS
	/// What this visit does, as one of the steps below
	var/step
	/// The pump this visit is about
	var/obj/machinery/portable_atmospherics/pump/pump
	/// The port it fills at
	var/obj/machinery/atmospherics/components/unary/portables_connector/port

#define PUMP_STEP_FETCH "fetch"
#define PUMP_STEP_CONNECT "connect"
#define PUMP_STEP_DISCONNECT "disconnect"
#define PUMP_STEP_PRINT "print"

/datum/amas_task/fill_air_pump/Destroy()
	pump = null
	port = null
	return ..()

/datum/controller/subsystem/amas
	/// Portable air pumps an atmos unit is filling: pump to the port it fills at
	var/list/obj/machinery/portable_atmospherics/pump/pumps_filling = list()

/// What a portable air pump costs the silo at the colony fabricator
/proc/amas_air_pump_cost()
	return list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7.5,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 3,
	)

/// Whether a room needs air and the station has no spare canister or filled pump to take to it
/proc/amas_air_sources_short()
	var/needed = FALSE
	var/list/served = list()
	for(var/obj/machinery/portable_atmospherics/out as anything in SSamas.room_canisters)
		var/list/entry = SSamas.room_canisters[out]
		if(!entry[3])
			served[entry[1]] = TRUE
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		var/area/room = get_area(alarm)
		if(is_station_level(alarm.z) && !served[room] && amas_room_needs_canister(room))
			needed = TRUE
			break
	if(!needed)
		return FALSE
	for(var/obj/machinery/portable_atmospherics/source as anything in amas_air_sources())
		if(amas_spare_air_canister(source))
			return FALSE
	return TRUE

/// Whether a port sits on a pipe holding air at tank pressure, free for a pump
/proc/amas_air_fill_port(obj/machinery/atmospherics/components/unary/portables_connector/checked)
	if(QDELETED(checked) || checked.connected_device || !is_station_level(checked.z) || !istype(get_area(checked), /area/station))
		return FALSE
	var/datum/pipeline/line = checked.parents[1]
	return amas_gas_is_air(line?.air) && line.air.return_pressure() >= AMAS_PUMP_FILL_PRESSURE

/// Whether a gas mixture is clean, breathable air
/proc/amas_gas_is_air(datum/gas_mixture/air)
	return amas_gas_breathable(air)

/// Whether a portable pump is loose, empty enough to fill, and nobody else's
/proc/amas_pump_to_fill(obj/machinery/portable_atmospherics/pump/checked)
	if(QDELETED(checked) || checked.anchored || checked.connected_port || checked.holding || checked.pulledby || checked.on)
		return FALSE
	if(!isturf(checked.loc) || !is_station_level(checked.z) || !istype(get_area(checked), /area/station))
		return FALSE
	if(SSamas.room_canisters[checked] || SSamas.pumps_filling[checked])
		return FALSE
	return checked.return_air().return_pressure() < AMAS_CANISTER_MIN_PRESSURE

/datum/amas_task/fill_air_pump/pick_target()
	step = null
	pump = null
	port = null
	target = null
	var/mob/living/body = brain.body
	// A pump we are pulling goes to its port
	var/obj/machinery/portable_atmospherics/pump/pulled = body.pulling
	if(istype(pulled) && SSamas.pumps_filling[pulled])
		pump = pulled
		port = SSamas.pumps_filling[pulled]
		if(!amas_air_fill_port(port))
			return FALSE
		step = PUMP_STEP_CONNECT
		target = get_turf(port)
		return TRUE
	var/list/claimed = SSamas.claimed_targets(type, brain)
	// A pump on a port that is full: take it off
	for(var/obj/machinery/portable_atmospherics/pump/filling as anything in SSamas.pumps_filling)
		if(QDELETED(filling))
			SSamas.pumps_filling -= filling
			continue
		if(claimed[filling] || filling.z != body.z || !filling.connected_port)
			continue
		var/datum/pipeline/line = filling.connected_port.parents[1]
		var/pressure = filling.return_air().return_pressure()
		if(pressure >= AMAS_CANISTER_MIN_PRESSURE * 2 || pressure >= (line?.air.return_pressure() || 0) * 0.9)
			pump = filling
			step = PUMP_STEP_DISCONNECT
			target = filling
			return TRUE
	if(!amas_air_sources_short())
		return FALSE
	// Only one pump filling at a time is enough for one room
	for(var/obj/machinery/portable_atmospherics/pump/filling as anything in SSamas.pumps_filling)
		return FALSE
	var/obj/machinery/atmospherics/components/unary/portables_connector/best_port
	var/best = INFINITY
	for(var/obj/machinery/atmospherics/components/unary/portables_connector/checked as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/unary/portables_connector))
		var/turf/port_spot = get_turf(checked)
		if(checked.z != body.z || !amas_air_fill_port(checked) || port_spot.is_blocked_turf(exclude_mobs = TRUE))
			continue
		var/distance = get_dist(body, checked)
		if(distance < best && brain.is_reachable(checked))
			best = distance
			best_port = checked
	if(isnull(best_port))
		return FALSE
	best = INFINITY
	var/any_pump = FALSE
	for(var/obj/machinery/portable_atmospherics/pump/checked as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/portable_atmospherics/pump))
		if(!is_station_level(checked.z))
			continue
		any_pump = TRUE
		if(claimed[checked] || checked.z != body.z || !amas_pump_to_fill(checked))
			continue
		var/distance = get_dist(body, checked)
		if(distance < best && brain.is_reachable(checked))
			best = distance
			pump = checked
	if(pump)
		port = best_port
		step = PUMP_STEP_FETCH
		target = pump
		return TRUE
	// None on the station at all: print one at the colony fabricator
	if(any_pump || !amas_silo_has(amas_air_pump_cost()))
		return FALSE
	best = INFINITY
	for(var/obj/machinery/rnd/production/colony_lathe/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/colony_lathe))
		if(lathe.z != body.z || (lathe.machine_stat & (BROKEN|NOPOWER)) || lathe.panel_open || !istype(get_area(lathe), /area/station))
			continue
		var/distance = get_dist(body, lathe)
		if(distance < best && brain.is_reachable(lathe))
			best = distance
			target = lathe
	if(isnull(target))
		return FALSE
	step = PUMP_STEP_PRINT
	return TRUE

/datum/amas_task/fill_air_pump/still_needed()
	if(QDELETED(target) || isnull(step))
		return FALSE
	switch(step)
		if(PUMP_STEP_FETCH)
			return amas_pump_to_fill(pump) && amas_air_fill_port(port)
		if(PUMP_STEP_CONNECT)
			return brain.body.pulling == pump && amas_air_fill_port(port)
		if(PUMP_STEP_DISCONNECT)
			return !QDELETED(pump) && pump.connected_port
		if(PUMP_STEP_PRINT)
			return amas_silo_has(amas_air_pump_cost())
	return FALSE

/datum/amas_task/fill_air_pump/claim_key()
	return step == PUMP_STEP_PRINT ? target : pump

/datum/amas_task/fill_air_pump/action_key()
	return "[step]|[REF(target)]"

/datum/amas_task/fill_air_pump/describe()
	switch(step)
		if(PUMP_STEP_FETCH, PUMP_STEP_CONNECT)
			return "taking [pump] to fill it with air"
		if(PUMP_STEP_DISCONNECT)
			return "taking the filled [pump] off its port"
		if(PUMP_STEP_PRINT)
			return "printing a portable air pump at [get_area_name(target, TRUE)]"
	return "filling a portable air pump"

/datum/amas_task/fill_air_pump/do_job(mob/living/worker)
	if(!still_needed())
		return
	switch(step)
		if(PUMP_STEP_FETCH)
			SSamas.pumps_filling[pump] = port
			worker.start_pulling(pump)
		if(PUMP_STEP_CONNECT)
			worker.stop_pulling()
			pump.forceMove(get_turf(port))
			if(!pump.connect(port))
				SSamas.pumps_filling -= pump
				return
			pump.update_appearance()
			worker.visible_message(span_notice("[worker] wrenches [pump] onto [port]."))
			brain.log_activity("Put [pump] on a port in [get_area_name(port, TRUE)] to fill it with air.")
		if(PUMP_STEP_DISCONNECT)
			pump.disconnect()
			pump.update_appearance()
			SSamas.pumps_filling -= pump
			worker.visible_message(span_notice("[worker] takes [pump] off its port."))
			brain.log_activity("Filled [pump] with air in [get_area_name(pump, TRUE)].")
		if(PUMP_STEP_PRINT)
			if(!amas_silo_pay(amas_air_pump_cost(), "a portable air pump (Atmospherics)", worker))
				return
			var/obj/machinery/portable_atmospherics/pump/printed = new(get_turf(worker))
			playsound(target, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
			worker.visible_message(span_notice("[worker] prints [printed] at [target]."))
			brain.log_activity("Printed a portable air pump at [get_area_name(target, TRUE)].")
			log_game("AMAS: [worker.real_name] printed a portable air pump at [AREACOORD(target)].")

#undef PUMP_STEP_FETCH
#undef PUMP_STEP_CONNECT
#undef PUMP_STEP_DISCONNECT
#undef PUMP_STEP_PRINT

/**
 * Ordering canisters, last. When a room needs air and the station has no air canister, no filled pump and no oxygen or
 * nitrogen canister to mix it from, an atmos tech files a request at a cargo request console for the gas the room
 * needs. Cargo approves and pays for it the usual way. One request at a time, and not more than once in ten minutes.
 */
/datum/amas_task/request_canister
	name = "Requesting a gas canister"
	work_time = 3 SECONDS

/datum/controller/subsystem/amas
	/// When an atmos unit last asked cargo for a canister
	var/canister_request_at = -INFINITY

/// The cargo pack that sells a canister of a gas
/proc/amas_canister_pack(gas_type)
	var/datum/gas/fake = gas_type
	var/canister_type = GLOB.gas_id_to_canister[initial(fake.id)]
	if(isnull(canister_type))
		return null
	for(var/pack_id in SSshuttle.supply_packs)
		var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_id]
		if(length(pack.contains) == 1 && pack.contains[1] == canister_type)
			return pack
	return null

/// The gas a room needs and the station cannot give it, with the room: list(gas type, room), or null
/proc/amas_canister_request_wanted()
	if(world.time < SSamas.canister_request_at + AMAS_CANISTER_REQUEST_COOLDOWN)
		return null
	// Something already on the station or on its way
	for(var/obj/machinery/portable_atmospherics/source as anything in amas_air_sources())
		if(amas_spare_air_canister(source))
			return null
	for(var/obj/machinery/portable_atmospherics/pump/pump as anything in SSamas.pumps_filling)
		return null
	var/list/served = list()
	for(var/obj/machinery/portable_atmospherics/out as anything in SSamas.room_canisters)
		var/list/entry = SSamas.room_canisters[out]
		if(!entry[3])
			served[entry[1]] = TRUE
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		var/area/room = get_area(alarm)
		if(!is_station_level(alarm.z) || served[room] || !amas_room_needs_canister(room))
			continue
		var/datum/gas_mixture/room_air = alarm.loc?.return_air()
		var/pressure = room_air?.return_pressure() || 0
		var/total = room_air?.total_moles()
		var/oxygen_kpa = total ? pressure * (room_air.moles[/datum/gas/oxygen] || 0) / total : 0
		var/gas_type = oxygen_kpa < AMAS_ROOM_OXYGEN_KPA - 2 ? /datum/gas/oxygen : /datum/gas/nitrogen
		for(var/obj/machinery/portable_atmospherics/canister/spare as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/portable_atmospherics/canister))
			if(amas_spare_gas_canister(spare, gas_type))
				return null
		var/datum/supply_pack/pack = amas_canister_pack(gas_type)
		if(isnull(pack))
			return null
		for(var/datum/supply_order/order as anything in SSshuttle.request_list + SSshuttle.shopping_list)
			if(order.pack == pack)
				return null
		return list(gas_type, room)
	return null

/datum/amas_task/request_canister/get_candidates()
	if(isnull(amas_canister_request_wanted()))
		return list()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/cargo/request)

/datum/amas_task/request_canister/needs_job(obj/machinery/computer/cargo/request/console)
	return istype(console) && console.is_operational && istype(get_area(console), /area/station) && !isnull(amas_canister_request_wanted())

/datum/amas_task/request_canister/describe()
	return "asking cargo for a gas canister at [get_area_name(target, TRUE)]"

/datum/amas_task/request_canister/do_job(mob/living/worker)
	var/list/wanted = amas_canister_request_wanted()
	if(isnull(wanted))
		return
	var/datum/supply_pack/pack = amas_canister_pack(wanted[1])
	var/area/room = wanted[2]
	var/datum/supply_order/order = new(
		pack = pack,
		orderer = worker.real_name,
		orderer_rank = brain.job?.title || "Atmospheric Technician",
		orderer_ckey = null,
		reason = "Air for [room]. The station's air canisters are used up.",
		paying_account = null,
		charge_on_purchase = TRUE,
	)
	SSshuttle.request_list += order
	SSamas.canister_request_at = world.time
	playsound(target, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
	worker.visible_message(span_notice("[worker] files a request at [target]."))
	brain.log_activity("Asked cargo for [pack.name] for [room], with no air canisters left on the station.")
	log_game("AMAS: [worker.real_name] requested [pack.name] for [room].")
