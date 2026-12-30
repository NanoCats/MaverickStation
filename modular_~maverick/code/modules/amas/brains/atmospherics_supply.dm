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
	/// The canister this visit is about
	var/obj/machinery/portable_atmospherics/canister/canister
	/// The room this visit is about
	var/area/room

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
	/// Air canisters an atmos unit took to a room: canister to list(room, the tile it came from, whether it is on its way back)
	var/list/obj/machinery/portable_atmospherics/canister/room_canisters = list()

/// The air in a room, read where its air alarm hangs
/proc/amas_room_air(area/room)
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		if(get_area(alarm) == room)
			return alarm.loc?.return_air()
	return null

/// Whether a room is sealed and short of air, with no vent there able to fill it
/proc/amas_room_needs_canister(area/room)
	if(!amas_is_kept_area(room))
		return FALSE
	var/obj/machinery/airalarm/alarm
	for(var/obj/machinery/airalarm/found as anything in GLOB.air_alarms)
		if(get_area(found) == room && is_station_level(found.z))
			alarm = found
			break
	var/turf/open/spot = alarm?.loc
	if(!istype(spot) || !amas_room_sealed(spot))
		return FALSE
	var/datum/gas_mixture/air = spot.return_air()
	if(air && air.return_pressure() >= AMAS_ROOM_THIN_AIR)
		return FALSE
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in room.air_vents)
		var/datum/gas_mixture/supply = vent.airs[1]
		if(vent.is_operational && vent.on && !vent.welded && vent.nodes[1] && supply?.return_pressure() > ONE_ATMOSPHERE)
			return FALSE
	return TRUE

/// Whether a canister holds breathable air: about a fifth oxygen, no plasma
/proc/amas_canister_holds_air(obj/machinery/portable_atmospherics/canister/checked)
	var/datum/gas_mixture/air = checked.return_air()
	if(isnull(air))
		return FALSE
	var/total = air.total_moles()
	if(!total)
		return FALSE
	var/oxygen = (air.moles[/datum/gas/oxygen] || 0) / total
	return oxygen >= 0.16 && oxygen <= 0.3 && !(air.moles[/datum/gas/plasma])

/// Whether a canister is free to take to a room: loose on the station, full of air, and nobody else's
/proc/amas_spare_air_canister(obj/machinery/portable_atmospherics/canister/checked)
	if(QDELETED(checked) || checked.anchored || checked.connected_port || checked.holding || checked.valve_open || checked.pulledby)
		return FALSE
	if(!isturf(checked.loc) || !is_station_level(checked.z) || !istype(get_area(checked), /area/station))
		return FALSE
	if(SSamas.room_canisters[checked] || !amas_canister_holds_air(checked))
		return FALSE
	return checked.return_air().return_pressure() >= AMAS_CANISTER_MIN_PRESSURE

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

/// Whether a canister in a room has done its job: the room is full, open to space again, or the canister is spent
/proc/amas_canister_done(obj/machinery/portable_atmospherics/canister/checked, area/room)
	var/turf/open/spot = get_turf(checked)
	if(!istype(spot) || !amas_room_sealed(spot))
		return TRUE
	var/datum/gas_mixture/air = spot.return_air()
	if(air?.return_pressure() >= ONE_ATMOSPHERE * 0.95)
		return TRUE
	return checked.return_air().return_pressure() <= ONE_ATMOSPHERE * 1.1

/datum/amas_task/refill_room/pick_target()
	step = null
	canister = null
	room = null
	target = null
	var/mob/living/body = brain.body
	// Already pulling one of ours: take it where it is going
	var/obj/machinery/portable_atmospherics/canister/pulled = body.pulling
	if(istype(pulled) && SSamas.room_canisters[pulled])
		var/list/entry = SSamas.room_canisters[pulled]
		canister = pulled
		room = entry[1]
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
	for(var/obj/machinery/portable_atmospherics/canister/out as anything in SSamas.room_canisters)
		var/list/entry = SSamas.room_canisters[out]
		if(QDELETED(out) || claimed[out] || out.pulledby || entry[3] || out.z != body.z || !out.valve_open)
			continue
		if(!amas_canister_done(out, entry[1]) || !brain.is_reachable(out))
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
	for(var/obj/machinery/portable_atmospherics/canister/out as anything in SSamas.room_canisters)
		var/list/entry = SSamas.room_canisters[out]
		if(QDELETED(out))
			SSamas.room_canisters -= out
			continue
		if(claimed[out] || out.pulledby || out.valve_open || out.z != body.z || !brain.is_reachable(out))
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
	for(var/obj/machinery/portable_atmospherics/canister/out as anything in SSamas.room_canisters)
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
	for(var/obj/machinery/portable_atmospherics/canister/spare as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/portable_atmospherics/canister))
		if(spare.z != body.z || !amas_spare_air_canister(spare))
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
			return amas_spare_air_canister(canister) && amas_room_needs_canister(room)
		if(REFILL_STEP_OPEN, REFILL_STEP_RETURN)
			return brain.body.pulling == canister
		if(REFILL_STEP_CLOSE)
			return canister.valve_open && !canister.pulledby
		if(REFILL_STEP_PICKUP)
			return !canister.valve_open && !canister.pulledby && SSamas.room_canisters[canister]
	return FALSE

/datum/amas_task/refill_room/claim_key()
	return step == REFILL_STEP_FETCH ? room : canister

/datum/amas_task/refill_room/action_key()
	return "[step]|[REF(target)]"

/datum/amas_task/refill_room/describe()
	switch(step)
		if(REFILL_STEP_FETCH)
			return "fetching an air canister for [room]"
		if(REFILL_STEP_OPEN)
			return "wheeling an air canister to [room]"
		if(REFILL_STEP_CLOSE)
			return "closing the air canister in [room]"
		if(REFILL_STEP_RETURN, REFILL_STEP_PICKUP)
			return "moving an air canister"
	return "refilling a room's air"

/datum/amas_task/refill_room/brief()
	return "Refilling the air ([room || get_area_name(target, TRUE)])"

/datum/amas_task/refill_room/do_job(mob/living/worker)
	if(!still_needed())
		return
	switch(step)
		if(REFILL_STEP_FETCH)
			SSamas.room_canisters[canister] = list(room, get_turf(canister), FALSE)
			worker.start_pulling(canister)
			brain.log_activity("Took an air canister from [get_area_name(canister, TRUE)] for [room], which has no air.")
		if(REFILL_STEP_OPEN)
			var/turf/spot = target
			worker.stop_pulling()
			canister.forceMove(spot)
			canister.release_pressure = ONE_ATMOSPHERE
			if(!canister.valve_open)
				canister.toggle_valve(worker)
			canister.update_appearance()
			worker.visible_message(span_notice("[worker] opens [canister] in [room]."))
			brain.log_activity("Opened an air canister in [room] to give it air back.")
			log_game("AMAS: [worker.real_name] opened an air canister at [AREACOORD(spot)].")
		if(REFILL_STEP_CLOSE)
			canister.toggle_valve(worker)
			canister.update_appearance()
			var/list/entry = SSamas.room_canisters[canister]
			entry[3] = TRUE
			worker.start_pulling(canister)
			brain.log_activity("Closed the air canister in [room] and took it back.")
		if(REFILL_STEP_PICKUP)
			worker.start_pulling(canister)
		if(REFILL_STEP_RETURN)
			worker.stop_pulling()
			var/turf/home = target
			if(!home.is_blocked_turf(exclude_mobs = TRUE))
				canister.forceMove(home)
			SSamas.room_canisters -= canister
			brain.log_activity("Put the air canister back in [get_area_name(canister, TRUE)].")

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
	return SSamas.gas_miner_spots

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

/datum/amas_task/plant_gas_miner/Destroy()
	beacon = null
	return ..()

/// A free tile where a lost miner of this kind stood, or next to it in the same room
/proc/amas_gas_miner_spot(miner_type)
	var/list/spots = amas_gas_miner_spots()[miner_type]
	for(var/turf/open/spot as anything in spots)
		if(!spot.is_blocked_turf(exclude_mobs = TRUE))
			return spot
		for(var/turf/open/near in orange(1, spot))
			if(near.loc == spot.loc && !near.is_blocked_turf(exclude_mobs = TRUE))
				return near
	return null

/datum/amas_task/plant_gas_miner/pick_target()
	target = null
	beacon = null
	var/miner_type = amas_lost_gas_miner()
	if(isnull(miner_type))
		return FALSE
	var/mob/living/body = brain.body
	beacon = locate(/obj/item/summon_beacon/gas_miner) in body.get_all_contents()
	if(beacon)
		target = amas_gas_miner_spot(miner_type)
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
	var/turf/spot = target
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
	brain.log_activity("Called down a new [initial(fake.name)] in [get_area_name(spot, TRUE)] to replace the one the station lost.")
	log_game("AMAS: [worker.real_name] called a [initial(fake.name)] down at [AREACOORD(spot)].")
	if(beacon.uses <= 0)
		qdel(beacon)
