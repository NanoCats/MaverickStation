/// How often AMAS traces dark APCs back to the break in their cable
#define AMAS_POWER_TRACE_INTERVAL (1 MINUTES)
/// How long an APC goes without mains before an engineer reading the power monitor goes looking for the break
#define AMAS_DARK_APC_NOTICE (2 MINUTES)

/datum/controller/subsystem/amas
	/// Tiles where cable was chewed through or cut off from the grid, with the cable layer that is missing there
	var/list/turf/cable_breaks = list()
	/// world.time of the next trace from dark APCs back to the grid
	var/next_power_trace = 0
	/// When each APC without mains was first seen that way, by REF, as the power monitor would show it
	var/list/apc_dark_since = list()

/// Tiles that had cable during the round and lost it, with the layers lost there. Only these get spliced, so a repair
/// puts cable back where it ran, under the floor, and never runs a new line across a room.
/datum/controller/subsystem/amas
	var/list/turf/lost_cables = list()

/obj/structure/cable/Destroy()
	var/turf/spot = get_turf(src)
	if(spot && SSticker.HasRoundStarted() && is_station_level(spot.z))
		SSamas.lost_cables[spot] |= cable_layer
	return ..()

/// Tiles where a mouse chewed through cable, with the layers it chewed. Nobody knows until an engineer sees the break.
/datum/controller/subsystem/amas/var/list/turf/chewed_cables = list()

/mob/living/basic/mouse/try_bite_cable(obj/structure/cable/cable)
	var/turf/spot = get_turf(cable)
	var/layer = cable.cable_layer
	. = ..()
	if(spot && QDELETED(cable) && SSticker.HasRoundStarted() && is_station_level(spot.z))
		SSamas.chewed_cables[spot] |= layer

/**
 * An engineer who walks past a chewed cable sees the break, the way a player spots the cut end and the scrap lying by it.
 * A break with no dark APC behind it, like a cable out of the engine, is only ever found this way.
 */
/datum/controller/subsystem/amas/proc/notice_chewed_cables(mob/living/engineer)
	if(!length(chewed_cables))
		return
	var/list/seen
	for(var/turf/spot as anything in chewed_cables)
		if(spot.z != engineer.z || get_dist(spot, engineer) > AMAS_CHEWED_CABLE_SIGHT)
			continue
		seen ||= view(AMAS_CHEWED_CABLE_SIGHT, engineer)
		if(!(spot in seen))
			continue
		note_cable_break(spot, chewed_cables[spot])
		chewed_cables -= spot

/// Marks a tile as missing cable on a layer. Cable layers are flags, so several layers on one tile add up.
/datum/controller/subsystem/amas/proc/note_cable_break(turf/spot, layer = CABLE_LAYER_2)
	cable_breaks[spot] |= layer

/**
 * Finds APCs that get no power from the grid because a run of cable between them and a powered net is gone,
 * and marks those tiles for the engineers. Only runs while an engineer is on duty, and not too often.
 * Engineers only go after a dark APC once it shows up as a power alarm on the Canary, the way a player finds it:
 * nobody knows the moment a rat bites through a cable.
 */
/datum/controller/subsystem/amas/proc/trace_power_breaks()
	if(world.time < next_power_trace)
		return
	next_power_trace = world.time + AMAS_POWER_TRACE_INTERVAL
	if(!length(engineers_on_duty()))
		return
	var/list/datum/powernet/powered = list()
	for(var/datum/powernet/net as anything in SSmachines.powernets)
		if(net.avail > 0)
			powered += net
	if(!length(powered))
		return
	var/list/datum/powernet/traced = list()
	var/list/still_dark = list()
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(!is_station_level(apc.z) || (apc.machine_stat & BROKEN) || apc.main_status != APC_NO_POWER)
			continue
		var/key = REF(apc)
		still_dark[key] = apc_dark_since[key] || world.time
		// The power monitor lists an APC that gets no mains long before its cell runs low enough to raise an alarm,
		// and an engineer reads it there (Aeri, Jan 1: borgs left broken maintenance cable for too long)
		if(!canary_shows(ALARM_POWER, apc.area) && world.time - still_dark[key] < AMAS_DARK_APC_NOTICE)
			continue
		var/datum/powernet/dark_net = apc.terminal?.powernet
		if(isnull(dark_net) || traced[dark_net])
			continue
		traced[dark_net] = TRUE
		var/list/turf/gap = amas_find_cable_gap(dark_net, powered, only_lost = TRUE)
		for(var/turf/spot as anything in gap)
			note_cable_break(spot, CABLE_LAYER_2)
	apc_dark_since = still_dark

/// Living AMAS engineering bodies on station that are not leaving
/datum/controller/subsystem/amas/proc/engineers_on_duty()
	var/list/found = list()
	for(var/datum/amas_brain/brain as anything in all_brains())
		if(istype(brain, /datum/amas_brain/engineering) && brain.body.stat != DEAD && !brain.leaving)
			found += brain
	return found

/// The cable type that sits on a layer
/proc/amas_cable_type_for(layer)
	if(layer & CABLE_LAYER_2)
		return /obj/structure/cable
	if(layer & CABLE_LAYER_1)
		return /obj/structure/cable/layer1
	if(layer & CABLE_LAYER_3)
		return /obj/structure/cable/layer3
	return /obj/structure/cable

/// The cable layers missing on a tile out of the ones asked for
/proc/amas_missing_cable_layers(turf/spot, layers)
	. = layers
	for(var/obj/structure/cable/cable in spot)
		. &= ~cable.cable_layer

/**
 * Lays one piece of cable on a tile and joins it to the cable around it, the way a coil does.
 * Uses one length from the coil. Returns the new cable.
 */
/proc/amas_lay_cable(turf/spot, layer, obj/item/stack/cable_coil/coil)
	var/cable_type = amas_cable_type_for(layer)
	var/obj/structure/cable/new_cable = new cable_type(spot)
	var/datum/powernet/new_net = new()
	new_net.add_cable(new_cable)
	for(var/direction in GLOB.cardinals)
		new_cable.mergeConnectedNetworks(direction)
	new_cable.mergeConnectedNetworksOnTurf()
	// Under the floor tiles, like cable a crew member lays after prying a tile up and putting it back. Only bare plating shows it.
	SEND_SIGNAL(new_cable, COMSIG_OBJ_HIDE, spot.underfloor_accessibility)
	coil?.use(1)
	return new_cable

/// The cable coil a body carries with some cable left on it, or null
/proc/amas_carried_coil(mob/living/body)
	for(var/obj/item/stack/cable_coil/coil in body.get_all_contents())
		if(coil.get_amount() >= 1)
			return coil
	return null

/**
 * Splices cable back in where rats chewed through it, or where a run between a dark APC and the grid is gone.
 * Costs real cable from the body's coil, one length a layer.
 */
/datum/amas_task/fix_cable
	name = "Splicing cable"
	work_time = 2 SECONDS
	tool_type = /obj/item/stack/cable_coil

/datum/amas_task/fix_cable/pick_target()
	if(isnull(amas_carried_coil(brain.body)))
		return FALSE
	return ..()

/datum/amas_task/fix_cable/get_candidates()
	SSamas.notice_chewed_cables(brain.body)
	return SSamas.cable_breaks

/datum/amas_task/fix_cable/needs_job(turf/spot)
	var/layers = SSamas.cable_breaks[spot]
	if(!layers)
		return FALSE
	if(!amas_missing_cable_layers(spot, layers))
		SSamas.cable_breaks -= spot
		return FALSE
	return TRUE

/datum/amas_task/fix_cable/still_needed()
	return ..() && !isnull(amas_carried_coil(brain.body))

/datum/amas_task/fix_cable/describe()
	return "splicing cable in [get_area_name(target, TRUE)]"

/datum/amas_task/fix_cable/brief()
	return "Splicing cable ([get_area_name(target, TRUE)])"

/datum/amas_task/fix_cable/start_job(mob/living/worker)
	var/turf/spot = target
	if(spot.underfloor_accessibility < UNDERFLOOR_INTERACTABLE)
		worker.visible_message(span_notice("[worker] pries up the floor tile and starts splicing a length of cable into the break."))
		return
	worker.visible_message(span_notice("[worker] starts splicing a length of cable into the break."))

/datum/amas_task/fix_cable/do_job(mob/living/worker)
	var/turf/spot = target
	var/missing = amas_missing_cable_layers(spot, SSamas.cable_breaks[spot])
	SSamas.cable_breaks -= spot
	for(var/layer in list(CABLE_LAYER_1, CABLE_LAYER_2, CABLE_LAYER_3))
		if(!(missing & layer))
			continue
		var/obj/item/stack/cable_coil/coil = amas_carried_coil(worker)
		if(isnull(coil))
			SSamas.note_cable_break(spot, layer)
			continue
		amas_lay_cable(spot, layer, coil)
		SSamas.lost_cables[spot] &= ~layer
		if(!SSamas.lost_cables[spot])
			SSamas.lost_cables -= spot
	playsound(spot, 'sound/items/deconstruct.ogg', 25, TRUE)
	if(spot.underfloor_accessibility < UNDERFLOOR_INTERACTABLE)
		worker.visible_message(span_notice("[worker] splices new cable into the break and sets the floor tile back."))
	else
		worker.visible_message(span_notice("[worker] splices new cable into the break."))
	amas_bin_dead_pests(worker, spot)
	amas_pick_up_cable_scraps(worker, spot)
	brain.log_activity("Spliced cable in [get_area_name(spot, TRUE)].")
	log_game("AMAS: [worker.real_name] spliced cable at [AREACOORD(spot)].")

/// Whatever chewed the cable usually lies dead next to it. Pests get binned: it's polite to clean up the dead mouse.
/proc/amas_bin_dead_pests(mob/living/worker, turf/spot)
	var/binned = 0
	for(var/turf/nearby as anything in RANGE_TURFS(1, spot))
		for(var/obj/item/food/deadmouse/remains in nearby)
			qdel(remains)
			binned++
		for(var/mob/living/basic/mouse/mouse in nearby)
			if(mouse.stat == DEAD)
				qdel(mouse)
				binned++
	if(binned)
		worker.visible_message(span_notice("[worker] scoops up the dead [binned == 1 ? "mouse" : "mice"] by the break to bin later."))
	return binned

/**
 * A chewed cable leaves its cut length lying by the break. Short scraps by the splice get picked up: a cyborg recycles
 * them, an automaton winds them onto its coil. A coil of any real length is somebody's and stays where it is.
 */
/proc/amas_pick_up_cable_scraps(mob/living/worker, turf/spot)
	var/picked = 0
	var/obj/item/stack/cable_coil/own_coil = iscyborg(worker) ? null : amas_carried_coil(worker)
	for(var/turf/nearby as anything in RANGE_TURFS(1, spot))
		for(var/obj/item/stack/cable_coil/scrap in nearby)
			if(scrap.get_amount() > AMAS_CABLE_SCRAP_LENGTH)
				continue
			picked += scrap.get_amount()
			if(own_coil && own_coil.type == scrap.type && own_coil.get_amount() + scrap.get_amount() <= own_coil.max_amount)
				own_coil.add(scrap.get_amount())
			qdel(scrap)
	if(picked)
		worker.visible_message(span_notice("[worker] picks up the chewed off scrap[picked == 1 ? "" : "s"] of cable."))
	return picked

/**
 * Answers a power alarm at an APC: flips the breaker back on and puts switched off channels back on auto.
 * A dark APC with its cable cut is left to the splicing job, which the trace finds.
 */
/datum/amas_task/fix_apc
	name = "Answering a power alarm"
	work_time = 2 SECONDS

/datum/amas_task/fix_apc/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc)

/datum/amas_task/fix_apc/needs_job(obj/machinery/power/apc/apc)
	return !isnull(amas_apc_fault(apc))

/datum/amas_task/fix_apc/describe()
	return "answering a power alarm in [get_area_name(target, TRUE)]"

/datum/amas_task/fix_apc/brief()
	return "Power alarm ([get_area_name(target, TRUE)])"

/datum/amas_task/fix_apc/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] opens up the interface on [target] and runs a diagnostic."))

/datum/amas_task/fix_apc/do_job(mob/living/worker)
	var/obj/machinery/power/apc/apc = target
	var/fault = amas_apc_fault(apc)
	if(isnull(fault))
		return
	if(!apc.operating)
		apc.toggle_breaker()
	if(apc.lighting == APC_CHANNEL_OFF)
		apc.lighting = APC_CHANNEL_AUTO_ON
	if(apc.equipment == APC_CHANNEL_OFF)
		apc.equipment = APC_CHANNEL_AUTO_ON
	if(apc.environ == APC_CHANNEL_OFF)
		apc.environ = APC_CHANNEL_AUTO_ON
	apc.update()
	apc.update_appearance()
	playsound(apc, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
	worker.visible_message(span_notice("[worker] resets [apc]."))
	brain.log_activity("Fixed [fault] at the APC in [get_area_name(apc, TRUE)].")
	log_game("AMAS: [worker.real_name] fixed [fault] at [apc] in [AREACOORD(apc)].")

/// What is wrong with an APC that an engineer can fix on the spot, or null
/proc/amas_apc_fault(obj/machinery/power/apc/apc)
	if((apc.machine_stat & (BROKEN | MAINT)) || apc.shorted || apc.failure_timer || apc.opened != APC_COVER_CLOSED)
		return null
	if(!apc.operating)
		return "a tripped breaker"
	if(apc.lighting == APC_CHANNEL_OFF || apc.equipment == APC_CHANNEL_OFF || apc.environ == APC_CHANNEL_OFF)
		return "a channel switched off"
	return null

#undef AMAS_POWER_TRACE_INTERVAL
#undef AMAS_DARK_APC_NOTICE
