/**
 * Portable air scrubbers, the way an atmos tech uses them. (Aeri's notes, Dec 30.)
 *
 * A sealed room whose air holds gas that does not belong, like smoke from a blast or a plasma leak, gets a portable
 * scrubber wheeled in from wherever one stands and switched on. Once the air is clean again the tech switches it off
 * and takes it back. A scrubber that has filled up goes to a waste port first, a port on a line that a running pump
 * sends to the filters, and stays there until the waste has drained out of it. With no scrubber left on the station
 * the tech prints one at the colony fabricator, paid for by the silo.
 */
/datum/amas_task/deploy_scrubber
	name = "Running a portable scrubber"
	work_time = 2 SECONDS
	/// What this visit does, as one of the steps below
	var/step
	/// The scrubber this visit is about
	var/obj/machinery/portable_atmospherics/scrubber/scrubber
	/// The room it is for, when it goes to one
	var/area/room

#define SCRUB_STEP_FETCH "fetch"
#define SCRUB_STEP_PLACE "place"
#define SCRUB_STEP_STOP "stop"
#define SCRUB_STEP_HOME "home"
#define SCRUB_STEP_CONNECT "connect"
#define SCRUB_STEP_DRAINED "drained"
#define SCRUB_STEP_PICKUP "pickup"
#define SCRUB_STEP_PRINT "print"

/datum/amas_task/deploy_scrubber/Destroy()
	scrubber = null
	room = null
	return ..()

/datum/controller/subsystem/amas
	/// Portable scrubbers an atmos unit is using: scrubber to list(room or null, the tile it came from, what it is doing)
	var/list/obj/machinery/portable_atmospherics/scrubber/scrubbers_out = list()

/// What a portable scrubber costs the silo at the colony fabricator, as its design there says
/proc/amas_scrubber_cost()
	return list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 7.5,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 3,
	)

/// How much of a room's air is gas a portable scrubber takes out, as a fraction of all of it
/proc/amas_scrubbable_fraction(datum/gas_mixture/air)
	var/total = air?.total_moles()
	if(!total)
		return 0
	var/foul = 0
	for(var/gas_type in air.moles & GLOB.amas_scrubbed_gases)
		foul += air.moles[gas_type]
	return foul / total

/// The gases a portable scrubber takes out by default
GLOBAL_LIST_INIT(amas_scrubbed_gases, typecacheof(list(
	/datum/gas/plasma,
	/datum/gas/carbon_dioxide,
	/datum/gas/nitrous_oxide,
	/datum/gas/bz,
	/datum/gas/nitrium,
	/datum/gas/tritium,
	/datum/gas/water_vapor,
	/datum/gas/freon,
	/datum/gas/hydrogen,
	/datum/gas/healium,
	/datum/gas/proto_nitrate,
	/datum/gas/zauker,
	/datum/gas/halon,
)))

/// Whether a room is sealed, meant for air and holds enough foul gas to want a scrubber
/proc/amas_room_needs_scrubber(area/room)
	if(!amas_is_kept_area(room) || !amas_room_meant_for_air(room))
		return FALSE
	var/turf/open/spot = amas_canister_spot(room)
	if(!istype(spot) || !amas_room_sealed(spot))
		return FALSE
	var/datum/gas_mixture/air = spot.return_air()
	if(!air || air.return_pressure() < ONE_ATMOSPHERE * 0.3)
		return FALSE
	return amas_scrubbable_fraction(air) > AMAS_ROOM_FOUL_FRACTION

/// Whether a scrubber has filled up and should be emptied at a waste port
/proc/amas_scrubber_full(obj/machinery/portable_atmospherics/scrubber/checked)
	return checked.return_air().return_pressure() >= AMAS_SCRUBBER_FULL_PRESSURE

/// Whether a scrubber is loose, off, not full and nobody else's
/proc/amas_spare_scrubber(obj/machinery/portable_atmospherics/scrubber/checked)
	if(QDELETED(checked) || checked.anchored || checked.connected_port || checked.holding || checked.pulledby || checked.on)
		return FALSE
	if(!isturf(checked.loc) || !is_station_level(checked.z) || !istype(get_area(checked), /area/station))
		return FALSE
	if(SSamas.scrubbers_out[checked] || amas_scrubber_full(checked))
		return FALSE
	return TRUE

/// Whether a port takes waste: free, on the station, on a line a running pump sends on to the filters
/proc/amas_waste_port(obj/machinery/atmospherics/components/unary/portables_connector/checked)
	if(QDELETED(checked) || checked.connected_device || !is_station_level(checked.z) || !istype(get_area(checked), /area/station))
		return FALSE
	var/datum/pipeline/line = checked.parents[1]
	if(isnull(line))
		return FALSE
	for(var/obj/machinery/atmospherics/components/binary/pump in line.other_atmos_machines)
		if(!pump.on || !pump.is_operational || pump.parents[1] != line)
			continue
		var/datum/pipeline/onward = pump.parents[2]
		for(var/obj/machinery/atmospherics/components/trinary/filter/sorter in onward?.other_atmos_machines)
			return TRUE
	return FALSE

/// The nearest waste port a body can reach
/datum/amas_task/deploy_scrubber/proc/nearest_waste_port()
	var/mob/living/body = brain.body
	var/best = INFINITY
	for(var/obj/machinery/atmospherics/components/unary/portables_connector/checked as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/unary/portables_connector))
		var/turf/port_spot = get_turf(checked)
		if(checked.z != body.z || !amas_waste_port(checked) || port_spot.is_blocked_turf(exclude_mobs = TRUE))
			continue
		var/distance = get_dist(body, checked)
		if(distance < best && brain.is_reachable(checked))
			best = distance
			. = checked

/datum/amas_task/deploy_scrubber/pick_target()
	step = null
	scrubber = null
	room = null
	target = null
	var/mob/living/body = brain.body
	// Already pulling one of ours: take it where it is going
	var/obj/machinery/portable_atmospherics/scrubber/pulled = body.pulling
	if(istype(pulled) && SSamas.scrubbers_out[pulled])
		var/list/entry = SSamas.scrubbers_out[pulled]
		scrubber = pulled
		room = entry[1]
		if(amas_scrubber_full(pulled))
			entry[3] = SCRUB_STEP_CONNECT
		switch(entry[3])
			if(SCRUB_STEP_CONNECT)
				var/obj/machinery/atmospherics/components/unary/portables_connector/port = nearest_waste_port()
				step = SCRUB_STEP_CONNECT
				target = port ? get_turf(port) : null
			if(SCRUB_STEP_PLACE)
				if(!amas_room_needs_scrubber(room))
					entry[3] = SCRUB_STEP_HOME
					step = SCRUB_STEP_HOME
					target = entry[2]
				else
					step = SCRUB_STEP_PLACE
					target = amas_canister_spot(room)
			else
				step = SCRUB_STEP_HOME
				target = entry[2]
		return !isnull(target)
	var/list/claimed = SSamas.claimed_targets(type, brain)
	var/turf/here = get_turf(body)
	for(var/obj/machinery/portable_atmospherics/scrubber/out as anything in SSamas.scrubbers_out)
		var/list/entry = SSamas.scrubbers_out[out]
		if(QDELETED(out))
			SSamas.scrubbers_out -= out
			continue
		if(claimed[out] || out.pulledby || out.z != body.z || !brain.is_reachable(out))
			continue
		// Running in a room that is clean again, or that it filled up in: switch it off
		if(out.on && (!amas_room_needs_scrubber(entry[1]) || amas_scrubber_full(out)))
			scrubber = out
			step = SCRUB_STEP_STOP
			target = out
			return TRUE
		// On a waste port and drained: take it off
		if(out.connected_port && out.return_air().return_pressure() < AMAS_SCRUBBER_DRAINED_PRESSURE)
			scrubber = out
			step = SCRUB_STEP_DRAINED
			target = out
			return TRUE
		// Left standing on the way, off: pick it up again
		if(!out.on && !out.connected_port)
			if(get_turf(out) == entry[2] && !amas_scrubber_full(out))
				SSamas.scrubbers_out -= out
				continue
			scrubber = out
			step = SCRUB_STEP_PICKUP
			target = out
			return TRUE
	// A full scrubber standing anywhere on the station: take it to be emptied
	for(var/obj/machinery/portable_atmospherics/scrubber/checked as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/portable_atmospherics/scrubber))
		if(checked.z != body.z || SSamas.scrubbers_out[checked] || claimed[checked] || checked.on || checked.anchored || checked.connected_port || checked.pulledby)
			continue
		if(!isturf(checked.loc) || !istype(get_area(checked), /area/station) || !amas_scrubber_full(checked) || !brain.is_reachable(checked))
			continue
		if(isnull(nearest_waste_port()))
			break
		scrubber = checked
		step = SCRUB_STEP_FETCH
		target = checked
		return TRUE
	// A room that needs scrubbing and has none on its way
	var/list/rooms_served = list()
	for(var/obj/machinery/portable_atmospherics/scrubber/out as anything in SSamas.scrubbers_out)
		var/list/entry = SSamas.scrubbers_out[out]
		if(entry[1])
			rooms_served[entry[1]] = TRUE
	var/area/wanted
	var/best = INFINITY
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		var/area/checked = get_area(alarm)
		if(alarm.z != body.z || rooms_served[checked] || claimed[checked] || brain.in_danger_zone(alarm) || !amas_room_needs_scrubber(checked))
			continue
		var/distance = get_dist(here, alarm)
		if(distance < best && brain.is_reachable(alarm))
			best = distance
			wanted = checked
	if(isnull(wanted))
		return FALSE
	best = INFINITY
	var/any_scrubber = FALSE
	for(var/obj/machinery/portable_atmospherics/scrubber/checked as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/portable_atmospherics/scrubber))
		if(!is_station_level(checked.z))
			continue
		any_scrubber = TRUE
		if(checked.z != body.z || claimed[checked] || !amas_spare_scrubber(checked))
			continue
		var/distance = get_dist(here, checked)
		if(distance < best && brain.is_reachable(checked))
			best = distance
			scrubber = checked
	if(scrubber)
		room = wanted
		step = SCRUB_STEP_FETCH
		target = scrubber
		return TRUE
	// None on the station at all: print one at the colony fabricator
	if(any_scrubber || !amas_silo_has(amas_scrubber_cost()))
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
	step = SCRUB_STEP_PRINT
	return TRUE

/datum/amas_task/deploy_scrubber/still_needed()
	if(QDELETED(target) || isnull(step))
		return FALSE
	if(step == SCRUB_STEP_PRINT)
		return amas_silo_has(amas_scrubber_cost())
	if(QDELETED(scrubber))
		return FALSE
	switch(step)
		if(SCRUB_STEP_FETCH)
			if(amas_scrubber_full(scrubber))
				return !scrubber.pulledby && !scrubber.on
			return amas_spare_scrubber(scrubber) && amas_room_needs_scrubber(room)
		if(SCRUB_STEP_PLACE, SCRUB_STEP_HOME, SCRUB_STEP_CONNECT)
			return brain.body.pulling == scrubber
		if(SCRUB_STEP_STOP)
			return scrubber.on && !scrubber.pulledby
		if(SCRUB_STEP_DRAINED)
			return !isnull(scrubber.connected_port)
		if(SCRUB_STEP_PICKUP)
			return !scrubber.pulledby && !scrubber.on && !scrubber.connected_port
	return FALSE

/datum/amas_task/deploy_scrubber/claim_key()
	return step == SCRUB_STEP_PRINT ? target : scrubber

/datum/amas_task/deploy_scrubber/action_key()
	return "[step]|[REF(target)]"

/datum/amas_task/deploy_scrubber/describe()
	switch(step)
		if(SCRUB_STEP_FETCH, SCRUB_STEP_PLACE)
			if(room)
				return "taking a portable scrubber to [room.name]"
			return "taking a full portable scrubber to be emptied"
		if(SCRUB_STEP_CONNECT)
			return "emptying a portable scrubber at a waste port"
		if(SCRUB_STEP_STOP)
			return "switching off a portable scrubber in [get_area_name(scrubber, TRUE)]"
		if(SCRUB_STEP_HOME, SCRUB_STEP_PICKUP, SCRUB_STEP_DRAINED)
			return "putting a portable scrubber away"
		if(SCRUB_STEP_PRINT)
			return "printing a portable scrubber at [get_area_name(target, TRUE)]"
	return "running a portable scrubber"

/datum/amas_task/deploy_scrubber/do_job(mob/living/worker)
	if(!still_needed())
		return
	var/list/entry = SSamas.scrubbers_out[scrubber]
	switch(step)
		if(SCRUB_STEP_FETCH)
			var/full = amas_scrubber_full(scrubber)
			SSamas.scrubbers_out[scrubber] = list(full ? null : room, get_turf(scrubber), full ? SCRUB_STEP_CONNECT : SCRUB_STEP_PLACE)
			worker.start_pulling(scrubber)
		if(SCRUB_STEP_PLACE)
			worker.stop_pulling()
			var/turf/spot = target
			if(!spot.is_blocked_turf(exclude_mobs = TRUE))
				scrubber.forceMove(spot)
			scrubber.on = TRUE
			scrubber.update_appearance()
			entry[3] = "running"
			worker.visible_message(span_notice("[worker] switches on [scrubber]."))
			brain.log_activity("Set a portable scrubber running in [get_area_name(scrubber, TRUE)] to clear the air.")
		if(SCRUB_STEP_STOP)
			scrubber.on = FALSE
			scrubber.update_appearance()
			entry[3] = amas_scrubber_full(scrubber) ? SCRUB_STEP_CONNECT : SCRUB_STEP_HOME
			worker.visible_message(span_notice("[worker] switches off [scrubber]."))
			brain.log_activity("Switched off the portable scrubber in [get_area_name(scrubber, TRUE)][entry[3] == SCRUB_STEP_CONNECT ? ", it is full" : ", the air is clean"].")
			worker.start_pulling(scrubber)
		if(SCRUB_STEP_CONNECT)
			var/obj/machinery/atmospherics/components/unary/portables_connector/port = locate() in get_turf(target)
			if(!amas_waste_port(port))
				return
			worker.stop_pulling()
			scrubber.forceMove(get_turf(port))
			if(!scrubber.connect(port))
				return
			entry[3] = SCRUB_STEP_DRAINED
			scrubber.update_appearance()
			worker.visible_message(span_notice("[worker] wrenches [scrubber] onto [port]."))
			brain.log_activity("Put a full portable scrubber on a waste port in [get_area_name(port, TRUE)] to empty it.")
		if(SCRUB_STEP_DRAINED)
			scrubber.disconnect()
			scrubber.update_appearance()
			entry[3] = SCRUB_STEP_HOME
			worker.visible_message(span_notice("[worker] takes [scrubber] off its port."))
			brain.log_activity("Emptied a portable scrubber in [get_area_name(scrubber, TRUE)].")
			worker.start_pulling(scrubber)
		if(SCRUB_STEP_HOME)
			worker.stop_pulling()
			var/turf/home = target
			if(!home.is_blocked_turf(exclude_mobs = TRUE))
				scrubber.forceMove(home)
			SSamas.scrubbers_out -= scrubber
			brain.log_activity("Put the portable scrubber back in [get_area_name(scrubber, TRUE)].")
		if(SCRUB_STEP_PICKUP)
			if(entry[3] == "running")
				entry[3] = SCRUB_STEP_HOME
			worker.start_pulling(scrubber)
		if(SCRUB_STEP_PRINT)
			if(!amas_silo_pay(amas_scrubber_cost(), "a portable scrubber (Atmospherics)", worker))
				return
			var/obj/machinery/portable_atmospherics/scrubber/printed = new(get_turf(worker))
			playsound(target, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
			worker.visible_message(span_notice("[worker] prints [printed] at [target]."))
			brain.log_activity("Printed a portable scrubber at [get_area_name(target, TRUE)].")
			log_game("AMAS: [worker.real_name] printed a portable scrubber at [AREACOORD(target)].")

#undef SCRUB_STEP_FETCH
#undef SCRUB_STEP_PLACE
#undef SCRUB_STEP_STOP
#undef SCRUB_STEP_HOME
#undef SCRUB_STEP_CONNECT
#undef SCRUB_STEP_DRAINED
#undef SCRUB_STEP_PICKUP
#undef SCRUB_STEP_PRINT
