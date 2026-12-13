/// The longest run of missing cable an engineering unit will lay to hook up a solar array
#define AMAS_CABLE_GAP_MAX 40
/// How far from its control console a solar array can be and still count as that console's array
#define AMAS_SOLAR_ARRAY_RANGE 50

/**
 * Finds the shortest run of tiles that would join a powernet to any of a list of other powernets with cable.
 *
 * Works on the default cable layer, the one a plain cable coil lays. Walls and open space without a catwalk
 * are never crossed, and the run never touches a third powernet, so a unit cannot short something unrelated
 * into the array. Returns the tiles to lay cable on, in order from the first net outwards, or null.
 */
/proc/amas_find_cable_gap(datum/powernet/from_net, list/datum/powernet/to_nets, max_length = AMAS_CABLE_GAP_MAX)
	if(isnull(from_net) || !length(to_nets))
		return null
	var/list/came_from = list()
	var/list/depth = list()
	var/list/queue = list()
	for(var/obj/structure/cable/cable as anything in from_net.cables)
		if(!(cable.cable_layer & CABLE_LAYER_2))
			continue
		var/turf/start = get_turf(cable)
		if(isnull(start) || came_from[start])
			continue
		came_from[start] = start
		depth[start] = 0
		queue += start
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || came_from[next])
				continue
			var/datum/powernet/found_net
			for(var/obj/structure/cable/cable in next)
				if(cable.cable_layer & CABLE_LAYER_2)
					found_net = cable.powernet
					break
			if(found_net)
				if(!(found_net in to_nets))
					continue
				// Joined up. Walk back to the first net for the tiles that need cable.
				var/list/gap = list()
				var/turf/step_back = current
				while(came_from[step_back] != step_back)
					gap.Insert(1, step_back)
					step_back = came_from[step_back]
				return gap
			if(depth[current] >= max_length || isclosedturf(next) || !next.can_have_cabling())
				continue
			came_from[next] = current
			depth[next] = depth[current] + 1
			queue += next
	return null

/// The powernets of solar panels and trackers near a console that no console controls yet
/proc/amas_loose_solar_nets(obj/machinery/power/solar_control/console)
	var/list/nets = list()
	for(var/obj/machinery/power/solar/panel as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar))
		if(panel.z != console.z || panel.control || isnull(panel.powernet) || panel.powernet == console.powernet || (panel.machine_stat & BROKEN))
			continue
		if(get_dist(panel, console) > AMAS_SOLAR_ARRAY_RANGE)
			continue
		nets |= panel.powernet
	return nets

/**
 * Hooks a solar array up to its control console when the cable between them was never laid, as on some maps.
 *
 * The unit walks to the gap and lays the cable one tile at a time from its own coil, so the job costs real cable and
 * anyone watching sees it done. Under a floor tile the cable goes beneath the tile, as a person would after prying it.
 * Then it links the panels and tracker to the console and sets it tracking.
 */
/datum/amas_task/wire_solars
	name = "Wiring up a solar array"
	work_time = 1 SECONDS
	continuous = TRUE
	/// The console whose array we are wiring
	var/datum/weakref/console_ref
	/// The tiles that still need cable, in order
	var/list/turf/gap = list()

/datum/amas_task/wire_solars/Destroy()
	gap = null
	return ..()

/datum/amas_task/wire_solars/pick_target()
	if(isnull(get_coil()))
		return FALSE
	var/closest_distance = INFINITY
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(!is_station_level(console.z) || console.z != brain.body.z || (console.machine_stat & BROKEN) || isnull(console.powernet))
			continue
		console.search_for_connected()
		if(length(console.connected_panels))
			continue
		var/list/turf/found_gap = amas_find_cable_gap(console.powernet, amas_loose_solar_nets(console))
		if(!length(found_gap) || !brain.is_reachable(found_gap[1]))
			continue
		var/distance = get_dist(brain.body, found_gap[1])
		if(distance >= closest_distance)
			continue
		closest_distance = distance
		console_ref = WEAKREF(console)
		gap = found_gap
		target = found_gap[1]
	return !isnull(target)

/datum/amas_task/wire_solars/still_needed()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	if(QDELETED(console) || (console.machine_stat & BROKEN) || !length(gap))
		return FALSE
	return !isnull(get_coil())

/datum/amas_task/wire_solars/describe()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	return "wiring up the solar array at [console ? get_area_name(console, TRUE) : "nowhere"]"

/// The cable coil the body carries, or null
/datum/amas_task/wire_solars/proc/get_coil()
	for(var/obj/item/stack/cable_coil/coil in brain.body.get_all_contents())
		if(coil.get_amount() >= 1)
			return coil
	return null

/datum/amas_task/wire_solars/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts laying cable."))

/datum/amas_task/wire_solars/do_job(mob/living/worker)
	var/obj/item/stack/cable_coil/coil = get_coil()
	var/turf/spot = target
	if(isnull(coil) || !isturf(spot))
		gap.Cut()
		return
	var/already_wired = FALSE
	for(var/obj/structure/cable/cable in spot)
		if(cable.cable_layer & CABLE_LAYER_2)
			already_wired = TRUE
			break
	if(!already_wired)
		var/obj/structure/cable/new_cable = new /obj/structure/cable(spot)
		var/datum/powernet/new_net = new()
		new_net.add_cable(new_cable)
		for(var/direction in GLOB.cardinals)
			new_cable.mergeConnectedNetworks(direction)
		new_cable.mergeConnectedNetworksOnTurf()
		coil.use(1)
		playsound(spot, 'sound/items/deconstruct.ogg', 25, TRUE)
	gap -= spot
	if(length(gap))
		target = gap[1]
		return
	finish_wiring(worker)

/// Links the array to its console once the cable is down, and sets the console tracking
/datum/amas_task/wire_solars/proc/finish_wiring(mob/living/worker)
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	if(QDELETED(console))
		return
	console.search_for_connected()
	if(!length(console.connected_panels))
		brain.log_activity("Laid cable to the solar array at [get_area_name(console, TRUE)], but no panels connected.")
		return
	if(console.connected_tracker)
		console.track = SOLAR_TRACK_AUTO
		console.connected_tracker.sun_update(SSsun, SSsun.azimuth)
	else
		console.track = SOLAR_TRACK_TIMED
	console.update_appearance()
	brain.log_activity("Wired [length(console.connected_panels)] solar panels to the console at [get_area_name(console, TRUE)].")
	log_game("AMAS: [worker.real_name] wired the solar array to [console] at [AREACOORD(console)].")

#undef AMAS_CABLE_GAP_MAX
#undef AMAS_SOLAR_ARRAY_RANGE
