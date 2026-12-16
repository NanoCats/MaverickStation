/// This link belongs to the relay, so removing or depowering it restores local sheet output.
/obj/machinery/bluespace_material_relay
	name = "bluespace material relay"
	desc = "Links machines in this room to the station ore silo, wherever the room is. Boulder machines send their output through it, and anything else can be linked with a multitool as on the station."
	icon = 'modular_~maverick/icons/obj/machines/material_relay.dmi'
	icon_state = "gps_beacon"
	anchored = TRUE
	density = TRUE
	var/datum/remote_materials/link
	/// Last displayed uplink state. The silo can connect or disappear independently of power.
	var/showing_link = FALSE

/obj/machinery/bluespace_material_relay/Initialize(mapload)
	. = ..()
	link = new(src, mapload, allow_standalone = FALSE, force_connect = TRUE, mat_container_flags = MATCONTAINER_NO_INSERT)

/obj/machinery/bluespace_material_relay/Destroy()
	QDEL_NULL(link)
	return ..()

/obj/machinery/bluespace_material_relay/proc/online()
	return anchored && is_operational && !panel_open && !QDELETED(link?.silo) && !QDELETED(link.mat_container)

/obj/machinery/bluespace_material_relay/process()
	if(showing_link != online())
		update_appearance(UPDATE_OVERLAYS)

/obj/machinery/bluespace_material_relay/update_overlays()
	. = ..()
	showing_link = online()
	if(showing_link)
		. += "working"

/obj/machinery/bluespace_material_relay/set_anchored(anchorvalue)
	. = ..()
	update_appearance(UPDATE_OVERLAYS)

/obj/machinery/bluespace_material_relay/wrench_act(mob/living/user, obj/item/tool)
	if(default_unfasten_wrench(user, tool) == SUCCESSFUL_UNFASTEN)
		return ITEM_INTERACT_SUCCESS
	return ITEM_INTERACT_BLOCKING

/// The relay, processors and console share one room on one deck, regardless of spacing.
/proc/boulder_line_equipment(atom/origin, machine_type)
	var/list/equipment = list()
	var/area/room = get_area(origin)
	for(var/obj/machinery/machine as anything in SSmachines.get_machines_by_type_and_subtypes(machine_type))
		if(machine.z == origin.z && machine.anchored && isturf(machine.loc) && get_area(machine) == room)
			equipment += machine
	return equipment

/proc/boulder_line_relay(atom/origin)
	for(var/obj/machinery/bluespace_material_relay/relay as anything in boulder_line_equipment(origin, /obj/machinery/bluespace_material_relay))
		if(relay.online())
			return relay
	return null

/obj/machinery/bluespace_material_relay/examine(mob/user)
	. = ..()
	. += span_notice("It is [anchored ? "secured to the floor" : "unsecured"]. Use a [EXAMINE_HINT("wrench")] to [anchored ? "unfasten" : "secure"] it.")
	if(!online())
		. += span_warning("The silo uplink is offline.")
		return
	var/count = length(boulder_line_equipment(src, /obj/machinery/bouldertech/refinery))
	. += span_notice("Connected to the station ore silo. Anchored processors in this room: [EXAMINE_HINT("[count]")].")
	. += span_notice("Other machines in this room can be linked to the silo with a [EXAMINE_HINT("multitool")], as on the station.")

/obj/machinery/bouldertech/proc/deposit_boulder_material(quantity, datum/material/mineral)
	var/datum/remote_materials/destination = silo_materials
	if(!destination.silo)
		var/obj/machinery/bluespace_material_relay/relay = boulder_line_relay(src)
		if(!relay)
			return FALSE
		destination = relay.link
	return destination.mat_container?.insert_amount_mat(quantity, mineral)

/obj/machinery/bouldertech/proc/note_finished_boulder()
	for(var/obj/machinery/mineral/boulder_console/console as anything in boulder_line_equipment(src, /obj/machinery/mineral/boulder_console))
		console.completed++
		break

/obj/machinery/mineral/boulder_console
	name = "boulder production console"
	desc = "Tracks ore vent activity and collects mining points from the refinery and smelter in this room."
	icon = 'icons/obj/machines/mining_machines.dmi'
	icon_state = "console"
	density = TRUE
	var/completed = 0

/// Only retire the mapped equipment on maps with a replacement line. Leave player construction alone.
/obj/machinery/mineral/boulder_console/Initialize(mapload)
	. = ..()
	if(mapload && is_mining_level(z) && istype(get_area(src), /area/mine/production))
		RegisterSignal(SSticker, COMSIG_TICKER_ROUND_STARTING, PROC_REF(retire_station_line))

/obj/machinery/mineral/boulder_console/proc/retire_station_line(datum/source)
	SIGNAL_HANDLER
	UnregisterSignal(source, COMSIG_TICKER_ROUND_STARTING)
	if(!length(boulder_line_equipment(src, /obj/machinery/brm)))
		return
	if(length(processors()) < 2)
		return
	// Use the mapped matrix to identify its circuit. Disposal and other cargo belts stay.
	var/list/retired = list()
	for(var/obj/machinery/brm/matrix as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/brm))
		if(!is_station_level(matrix.z))
			continue
		var/obj/machinery/conveyor/belt = locate() in matrix.loc
		if(!belt?.id)
			continue
		retired |= matrix
		for(var/obj/machinery/part as anything in GLOB.conveyors_by_id[belt.id])
			if(part.z == matrix.z && get_area(part) == get_area(matrix))
				retired |= part
		for(var/obj/machinery/bouldertech/refinery/processor as anything in boulder_line_equipment(matrix, /obj/machinery/bouldertech/refinery))
			var/obj/machinery/conveyor/underneath = locate() in processor.loc
			if(underneath?.id == belt.id || !underneath)
				retired |= processor
	for(var/obj/machinery/part as anything in retired)
		qdel(part)

/obj/machinery/mineral/boulder_console/proc/processors()
	return boulder_line_equipment(src, /obj/machinery/bouldertech/refinery)

/obj/machinery/mineral/boulder_console/proc/line_points()
	var/total = 0
	for(var/obj/machinery/bouldertech/refinery/machine as anything in processors())
		total += machine.points_held
	return total

/// Recheck after the prompt. No sleeps between checking and debiting either machine.
/obj/machinery/mineral/boulder_console/proc/withdraw_points(amount)
	if(amount <= 0 || amount != round(amount) || amount > line_points())
		return FALSE
	var/remaining = amount
	for(var/obj/machinery/bouldertech/refinery/machine as anything in processors())
		var/share = min(remaining, machine.points_held)
		machine.points_held -= share
		remaining -= share
		if(!remaining)
			return TRUE
	return FALSE

/obj/machinery/mineral/boulder_console/proc/report()
	var/tapped = 0
	for(var/obj/structure/ore_vent/vent as anything in SSore_generation.processed_vents)
		if(vent.z == z && vent.tapped)
			tapped++
	var/list/lines = list()
	lines += span_suppradio("The machines hold [EXAMINE_HINT("[line_points()] mining points")]. Swipe an ID to choose how many to claim.")
	lines += span_notice("Tapped ore vents on this level: [EXAMINE_HINT("[tapped]")]")
	lines += span_notice("Boulders fully refined: [EXAMINE_HINT("[completed]")]")
	var/list/connected = processors()
	if(!length(connected))
		lines += span_warning("No processors are anchored in this room.")
	for(var/obj/machinery/bouldertech/refinery/machine as anything in connected)
		var/output_mode = (machine.silo_materials.silo || boulder_line_relay(machine)) ? "station silo" : "local sheets"
		lines += span_notice("[capitalize(machine.name)]: [EXAMINE_HINT("[machine.points_held] points")], output: [EXAMINE_HINT(output_mode)].")
	return jointext(lines, "<br>")

/obj/machinery/mineral/boulder_console/examine(mob/user)
	. = ..()
	if(is_operational && user.Adjacent(src))
		. += report()

/obj/machinery/mineral/boulder_console/interact(mob/user)
	if(is_operational)
		to_chat(user, report())

/obj/machinery/mineral/boulder_console/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/card/id))
		return ..()
	var/obj/item/card/id/card = tool
	if(!is_operational || !user.Adjacent(src))
		return ITEM_INTERACT_BLOCKING
	if(!card.registered_account)
		balloon_alert(user, "no registered account!")
		return ITEM_INTERACT_BLOCKING
	var/available = line_points()
	if(!available)
		balloon_alert(user, "no points to claim!")
		return ITEM_INTERACT_BLOCKING
	var/datum/bank_account/account = card.registered_account
	var/amount = tgui_input_number(user, "ID balance: [account.mining_points]. Available: [available]. How many mining points do you want to claim?", "Transfer Points", max_value = available, min_value = 0, round_value = 1)
	if(!amount || QDELETED(src) || QDELETED(user) || QDELETED(card) || QDELETED(account))
		return ITEM_INTERACT_BLOCKING
	if(!is_operational || !user.Adjacent(src) || !user.is_holding(card) || card.registered_account != account || user.incapacitated)
		return ITEM_INTERACT_BLOCKING
	if(amount > available || !withdraw_points(amount))
		balloon_alert(user, "balance changed, swipe again!")
		return ITEM_INTERACT_BLOCKING
	account.mining_points += amount
	to_chat(user, span_notice("You claim [amount] mining points on [card]."))
	return ITEM_INTERACT_SUCCESS
