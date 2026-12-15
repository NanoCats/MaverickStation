/// This link belongs to the relay, so removing or depowering it restores local sheet output.
/obj/machinery/bluespace_material_relay
	name = "bluespace material relay"
	desc = "Routes nearby boulder machines to the station ore silo. Without a link, sheets come out locally."
	icon = 'icons/obj/canisters.dmi'
	icon_state = "holder_foam_extinguisher"
	// Exchange warm and cool channels while retaining the housing's neutral shades.
	color = list(0,0,1, 0,1,0, 1,0,0)
	anchored = TRUE
	density = TRUE
	var/datum/remote_materials/link

/obj/machinery/bluespace_material_relay/Initialize(mapload)
	. = ..()
	link = new(src, mapload, allow_standalone = FALSE, force_connect = TRUE, mat_container_flags = MATCONTAINER_NO_INSERT)

/obj/machinery/bluespace_material_relay/Destroy()
	QDEL_NULL(link)
	return ..()

/obj/machinery/bluespace_material_relay/proc/online()
	return anchored && is_operational && !panel_open && !QDELETED(link?.silo) && !QDELETED(link.mat_container)

/obj/machinery/bluespace_material_relay/examine(mob/user)
	. = ..()
	. += online() ? span_notice("Silo uplink online.") : span_warning("Offline. Refined sheets will drop locally.")

/obj/machinery/bouldertech/proc/deposit_boulder_material(quantity, datum/material/mineral)
	var/datum/remote_materials/destination = silo_materials
	if(istype(get_area(src), /area/mine/production))
		for(var/obj/machinery/bluespace_material_relay/relay in range(3, src))
			if(get_area(relay) == get_area(src) && relay.online())
				destination = relay.link
				break
	return destination.silo && destination.mat_container.insert_amount_mat(quantity, mineral)

/obj/machinery/bouldertech/proc/note_finished_boulder()
	if(!istype(get_area(src), /area/mine/production))
		return
	for(var/obj/machinery/mineral/boulder_console/console in range(2, src))
		if(get_area(console) == get_area(src))
			console.completed++
			break

/obj/machinery/mineral/boulder_console
	name = "boulder production console"
	desc = "Check production here. Swipe an ID to collect the points held by the nearby refinery and smelter."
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
	if(!(locate(/obj/machinery/brm) in range(2, src)))
		return
	if(length(processors()) < 2)
		return
	var/list/machines = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/brm)
	machines += SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/bouldertech/refinery)
	for(var/obj/machinery/machine as anything in machines)
		if(is_station_level(machine.z) && ((locate(/obj/machinery/conveyor) in machine.loc) || istype(get_area(machine), /area/station/cargo/miningfoundry)))
			qdel(machine)

/obj/machinery/mineral/boulder_console/proc/processors()
	var/list/nearby = list()
	for(var/obj/machinery/bouldertech/refinery/machine in range(2, src))
		if(machine.anchored && get_area(machine) == get_area(src))
			nearby += machine
	return nearby

/// Read the live balances. A direct machine swipe and a console swipe share the same points.
/obj/machinery/mineral/boulder_console/proc/line_points(collect = FALSE)
	var/total = 0
	for(var/obj/machinery/bouldertech/refinery/machine as anything in processors())
		total += machine.points_held
		if(collect)
			machine.points_held = 0
	return total

/obj/machinery/mineral/boulder_console/proc/report()
	var/tapped = 0
	for(var/obj/structure/ore_vent/vent as anything in SSore_generation.processed_vents)
		if(vent.z == z && vent.tapped)
			tapped++
	var/status = "offline (local sheets)"
	for(var/obj/machinery/bluespace_material_relay/relay in range(2, src))
		if(relay.online() && get_area(relay) == get_area(src))
			status = "online"
			break
	return "Tapped vents on this level: [tapped] | Boulders refined: [completed] | Processors: [length(processors())] | Silo: [status] | Unclaimed mining points: [line_points()]"

/obj/machinery/mineral/boulder_console/examine(mob/user)
	. = ..()
	if(is_operational && user.Adjacent(src))
		. += span_notice(report())

/obj/machinery/mineral/boulder_console/interact(mob/user)
	if(is_operational)
		to_chat(user, span_notice(report()))

/obj/machinery/mineral/boulder_console/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/card/id))
		return ..()
	var/obj/item/card/id/card = tool
	if(!is_operational || !user.Adjacent(src))
		return ITEM_INTERACT_BLOCKING
	if(!card.registered_account)
		balloon_alert(user, "no registered account!")
		return ITEM_INTERACT_BLOCKING
	var/amount = line_points(collect = TRUE)
	if(!amount)
		balloon_alert(user, "no points to claim!")
		return ITEM_INTERACT_BLOCKING
	card.registered_account.mining_points += amount
	to_chat(user, span_notice("You claim [amount] mining points on [card]."))
	return ITEM_INTERACT_SUCCESS
