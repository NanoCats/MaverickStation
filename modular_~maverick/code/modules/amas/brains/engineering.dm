/// The engineering cyborg: brings station power up, keeps the lights on, and walks engineering and the halls between jobs
/datum/amas_brain/engineering
	name = "Engineering unit"
	department = DEPARTMENT_ENGINEERING
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/bomb_squad_response,
		/datum/amas_task/seal_hull,
		/datum/amas_task/fix_apc,
		// Power before anything else but holes to space: keeping the power going is the engineers' first job from the
		// start of the shift (Aeri, Dec 31). A bomb soak on Delta left the SMES unset all round while engineers cleaned
		// up, and atmospherics went dark after 13 minutes.
		/datum/amas_task/wire_solars,
		/datum/amas_task/solar_tracking,
		/datum/amas_task/smes_setup,
		// A new shard for a lost crystal, once its chamber is whole again
		/datum/amas_task/order_shard,
		/datum/amas_task/set_shard,
		/datum/amas_task/choose_engine,
		/datum/amas_task/start_engine,
		// Only while the station draws more power than it makes, as after the supermatter blows. Three units at most,
		// so the rest still put the blast damage right.
		/datum/amas_task/run_pacman,
		/datum/amas_task/wire_solars/grid_tie/smes_bypass,
		/datum/amas_task/wire_solars/grid_tie,
		/datum/amas_task/array_trip/upgrade_solars,
		/datum/amas_task/array_trip/build_wind_turbines,
		/datum/amas_task/array_trip/expand_solars,
		// After a bomb, the rest of the bombed place before any routine work (bomb soak, Aeri's standard)
		/datum/amas_task/deposit_salvage,
		/datum/amas_task/refit_hull,
		/datum/amas_task/fix_floor/blast,
		/datum/amas_task/fix_cable,
		/datum/amas_task/clear_wreckage,
		// The pipe and machines the bomb took, put back as they stood: for a bombed supermatter, the whole chamber
		/datum/amas_task/fix_blast_pipes,
		/datum/amas_task/rebuild_machine,
		/datum/amas_task/stock_silo,
		/datum/amas_task/deploy_shield_sat,
		/datum/amas_task/deploy_rcf,
		/datum/amas_task/link_silo,
		/datum/amas_task/exterminate,
		/datum/amas_task/clear_obstruction,
		/datum/amas_task/replace_light,
		/datum/amas_task/fix_floor,
		/datum/amas_task/storage_autolathe,
		/datum/amas_task/deploy_flatpack,
		/datum/amas_task/patrol,
	)

/// The engineering automaton: the same work on foot, with a light replacer, some glass, a coil of cable, rods for catwalks and a pipe dispenser in its bag
/datum/amas_brain/engineering/automaton
	name = "Engineering automaton"
	task_types = list(
		/datum/amas_task/bomb_squad_response,
		/datum/amas_task/seal_hull,
		/datum/amas_task/fix_apc,
		// Power before anything else but holes to space: keeping the power going is the engineers' first job from the
		// start of the shift (Aeri, Dec 31). A bomb soak on Delta left the SMES unset all round while engineers cleaned
		// up, and atmospherics went dark after 13 minutes.
		/datum/amas_task/wire_solars,
		/datum/amas_task/solar_tracking,
		/datum/amas_task/smes_setup,
		// A new shard for a lost crystal, once its chamber is whole again
		/datum/amas_task/order_shard,
		/datum/amas_task/set_shard,
		/datum/amas_task/choose_engine,
		/datum/amas_task/start_engine,
		// Only while the station draws more power than it makes, as after the supermatter blows. Three units at most,
		// so the rest still put the blast damage right.
		/datum/amas_task/run_pacman,
		/datum/amas_task/wire_solars/grid_tie/smes_bypass,
		/datum/amas_task/wire_solars/grid_tie,
		/datum/amas_task/array_trip/upgrade_solars,
		/datum/amas_task/array_trip/build_wind_turbines,
		/datum/amas_task/array_trip/expand_solars,
		// After a bomb, the rest of the bombed place before any routine work (bomb soak, Aeri's standard)
		/datum/amas_task/deposit_salvage,
		/datum/amas_task/refit_hull,
		/datum/amas_task/fix_floor/blast,
		/datum/amas_task/fix_cable,
		/datum/amas_task/clear_wreckage,
		// The pipe and machines the bomb took, put back as they stood: for a bombed supermatter, the whole chamber
		/datum/amas_task/fix_blast_pipes,
		/datum/amas_task/rebuild_machine,
		/datum/amas_task/stock_silo,
		/datum/amas_task/deploy_shield_sat,
		/datum/amas_task/deploy_rcf,
		/datum/amas_task/link_silo,
		/datum/amas_task/exterminate,
		/datum/amas_task/clear_obstruction,
		/datum/amas_task/replace_light,
		/datum/amas_task/fix_floor,
		/datum/amas_task/storage_autolathe,
		/datum/amas_task/deploy_flatpack,
		/datum/amas_task/patrol,
	)

/datum/amas_brain/engineering/automaton/setup_body()
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton))
		return
	if(!amas_multitool(automaton))
		var/obj/item/multitool/tool = new(automaton)
		if(!automaton.equip_to_storage(tool, ITEM_SLOT_BACK, indirect_action = TRUE) && !automaton.put_in_hands(tool))
			tool.forceMove(automaton.drop_location())
	if(locate(/obj/item/lightreplacer) in automaton.get_all_contents())
		return
	var/obj/item/lightreplacer/replacer = new(automaton)
	var/obj/item/stack/sheet/glass/glass = new(automaton, 10)
	var/obj/item/stack/cable_coil/coil = new(automaton, MAXCOIL)
	var/obj/item/stack/rods/rods = new(automaton, 20)
	var/obj/item/pipe_dispenser/rpd = new(automaton)
	for(var/obj/item/item as anything in list(replacer, glass, coil, rods, rpd))
		if(!automaton.equip_to_storage(item, ITEM_SLOT_BACK, indirect_action = TRUE) && !automaton.put_in_hands(item))
			item.forceMove(automaton.drop_location())

/// Scans a solar control console for new hardware and turns on sun tracking once it has panels to steer. A console with no array wired to it is the wiring task's job.
/datum/amas_task/solar_tracking
	name = "Turning on solar tracking"

/datum/amas_task/solar_tracking/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control)

/datum/amas_task/solar_tracking/needs_job(obj/machinery/power/solar_control/console)
	if(console.machine_stat & (BROKEN|NOPOWER))
		return FALSE
	if(console.track != SOLAR_TRACK_OFF)
		return has_unlinked_parts(console)
	console.search_for_connected()
	return length(console.connected_panels) > 0

/// Whether a tracking console has panels or a tracker on its wiring that it has not picked up yet, as after new cable goes in
/datum/amas_task/solar_tracking/proc/has_unlinked_parts(obj/machinery/power/solar_control/console)
	if(isnull(console.powernet))
		return FALSE
	for(var/obj/machinery/power/part in console.powernet.nodes)
		var/obj/machinery/power/solar/panel = part
		if(istype(panel) && isnull(panel.control) && !(panel.machine_stat & BROKEN))
			return TRUE
		var/obj/machinery/power/tracker/tracker = part
		if(istype(tracker) && isnull(console.connected_tracker) && isnull(tracker.control))
			return TRUE
	return FALSE

/datum/amas_task/solar_tracking/do_job(mob/living/worker)
	var/obj/machinery/power/solar_control/console = target
	console.search_for_connected()
	if(console.connected_tracker)
		console.track = SOLAR_TRACK_AUTO
		console.connected_tracker.sun_update(SSsun, SSsun.azimuth)
	else
		console.track = SOLAR_TRACK_TIMED
	console.update_appearance()
	worker.visible_message(span_notice("[worker] scans [console] for new hardware and sets it to track the sun."))
	playsound(console, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
	brain.log_activity("Set [length(console.connected_panels)] solar panels at [get_area_name(console, TRUE)] to [console.connected_tracker ? "follow the sun tracker" : "turn on a timer"].")
	log_game("AMAS: [worker.real_name] turned on solar tracking at [AREACOORD(console)].")

/**
 * Sets a grid SMES the way an engineer would: charging on auto at full rate, and putting out enough for what the
 * station draws with some to spare, not everything at once. A solar array's SMES puts out all it can. Standalone backup SMES, like the gravity generator's, are left alone.
 */
/datum/amas_task/smes_setup
	name = "Setting up an SMES"

/datum/amas_task/smes_setup/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/smes)

/datum/amas_task/smes_setup/needs_job(obj/machinery/power/smes/smes)
	if(isnull(smes.terminal) || (smes.machine_stat & BROKEN) || smes.panel_open || !amas_smes_feeds_grid(smes))
		return FALSE
	if(!smes.input_attempt || !smes.output_attempt || smes.input_level < smes.input_level_max || smes.output_level <= 0)
		return TRUE
	return amas_solar_smes(smes) && smes.output_level < smes.output_level_max

/datum/amas_task/smes_setup/do_job(mob/living/worker)
	var/obj/machinery/power/smes/smes = target
	smes.input_attempt = TRUE
	smes.input_level = smes.input_level_max
	smes.output_attempt = TRUE
	smes.output_level = amas_smes_output_for(smes)
	smes.update_appearance(UPDATE_OVERLAYS)
	worker.visible_message(span_notice("[worker] sets [smes] to charge on auto and output [display_power(smes.output_level)]."))
	playsound(smes, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
	log_game("AMAS: [worker.real_name] set [smes] to charge on auto and output [display_power(smes.output_level)] at [AREACOORD(smes)].")

/// What an SMES should put out: everything for a solar array's SMES, which only passes the sun's power on to the grid,
/// otherwise what its grid drew last, plus a quarter for headroom, never below its factory setting
/proc/amas_smes_output_for(obj/machinery/power/smes/smes)
	if(amas_solar_smes(smes))
		return smes.output_level_max
	var/demand = smes.powernet ? smes.powernet.load * 1.25 : 0
	return clamp(round(demand, 1 KILO WATTS), initial(smes.output_level), smes.output_level_max)

/// Whether an SMES sits in a solar array's maintenance room
/proc/amas_solar_smes(obj/machinery/power/smes/smes)
	return istype(get_area(smes), /area/station/maintenance/solars)

/// Areas whose SMES run one machine off the grid. They come charged and set up, and turning them up does nothing for the station.
/datum/amas_globals/var/list/standalone_smes_areas

/**
 * Whether this SMES feeds the station grid, as opposed to a standalone backup for one machine.
 * One with no cable on its input terminal is a spare: nothing could ever charge it, so it is no shortfall and no job.
 */
/proc/amas_smes_feeds_grid(obj/machinery/power/smes/smes)
	var/area/smes_area = get_area(smes)
	if(is_type_in_typecache(smes_area, GLOB.amas.standalone_smes_areas))
		return FALSE
	if(isnull(smes.terminal?.powernet))
		return FALSE
	return amas_net_powers_rooms(smes.powernet)

/**
 * Whether a powernet reaches any room's APC, the way an engineer checks where an SMES's output cable goes.
 * A spare SMES in maintenance that is wired to nothing powers nothing, so setting it up is wasted work.
 */
/proc/amas_net_powers_rooms(datum/powernet/net)
	if(isnull(net))
		return FALSE
	for(var/obj/machinery/power/terminal/terminal in net.nodes)
		if(istype(terminal.master, /obj/machinery/power/apc))
			return TRUE
	return FALSE

/**
 * Puts a new tube in a light that broke, burned out or lost its tube during the round.
 *
 * Uses the body's own light replacer, and feeds it glass when it runs dry, the way a person would.
 * Lights that were dark when the round started are left alone, since maps leave some rooms dark on purpose.
 */
/datum/amas_task/replace_light
	name = "Replacing a light"
	work_time = 1.5 SECONDS
	tool_type = /obj/item/lightreplacer

/datum/amas_task/replace_light/pick_target()
	if(isnull(get_replacer()))
		return FALSE
	return ..()

/datum/amas_task/replace_light/get_candidates()
	return GLOB.amas.dark_lights

/datum/amas_task/replace_light/needs_job(obj/machinery/light/light)
	if(light.status == LIGHT_OK)
		return FALSE
	return amas_is_kept_area(get_area(light))

/datum/amas_task/replace_light/describe()
	return "replacing a light in [get_area_name(target, TRUE)]"

/// The light replacer the body carries, or null
/datum/amas_task/replace_light/proc/get_replacer()
	return locate(/obj/item/lightreplacer) in brain.body.get_all_contents()

/datum/amas_task/replace_light/do_job(mob/living/worker)
	var/obj/item/lightreplacer/replacer = get_replacer()
	if(isnull(replacer))
		return
	if(replacer.uses <= 0)
		var/obj/item/stack/sheet/glass/glass = locate() in worker.get_all_contents()
		if(glass)
			replacer.item_interaction(worker, glass)
	if(replacer.uses <= 0)
		brain.log_activity("Light replacer is empty and there is no glass to refill it.")
		return
	if(replacer.replace_light(target, worker))
		GLOB.amas.dark_lights -= target
		worker.visible_message(span_notice("[worker] fits a new tube into [target]."))

/datum/amas_globals/New()
	. = ..()
	standalone_smes_areas = typecacheof(list(/area/station/engineering/gravity_generator, /area/station/engineering/atmos, /area/station/tcommsat, /area/station/ai, /area/station/maintenance/disposal/incinerator))

/// One responder approaches from outside and looks for the event device in the announced room.
/datum/amas_task/bomb_squad_response
	name = "Responding to a bomb squad warning"
	continuous = TRUE
	work_time = 2 SECONDS
	steps_count_as_progress = TRUE
	var/area/room
	var/turf/staging
	var/obj/machinery/syndicatebomb/ezbomb/device
	var/search_until = 0

/datum/amas_task/bomb_squad_response/claim_key()
	return room

/datum/amas_task/bomb_squad_response/pick_target()
	room = SSamas.bomb_room
	if(!room || world.time >= SSamas.bomb_warning_until || brain.body.pulling || !istype(get_area(brain.body), /area/station))
		return FALSE
	var/list/claimed = SSamas.claimed_targets(type, brain)
	if(claimed[room])
		return FALSE
	var/mob/living/silicon/robot/unit = brain.body
	if(!HAS_TRAIT(brain.body, TRAIT_KNOW_ENGI_WIRES) && !HAS_TRAIT(brain.body, TRAIT_KNOW_ROBO_WIRES) && !HAS_TRAIT(brain.body, TRAIT_DIAGNOSTIC_HUD))
		return FALSE
	var/list/gear = istype(unit) ? unit.model?.modules : brain.body.get_all_contents()
	if(!(locate(/obj/item/screwdriver) in gear) || !((locate(/obj/item/wirecutters) in gear) || (locate(/obj/item/crowbar/cyborg/power) in gear)))
		return FALSE
	var/best = INFINITY
	for(var/list/pair as anything in amas_room_entrances(room, brain.body.z))
		var/turf/outside = pair[1]
		if(!istype(get_area(outside), /area/station) || !isopenturf(outside) || isspaceturf(outside) || outside.is_blocked_turf() || !brain.is_reachable(outside) || !amas_turf_is_safe(outside, brain.body) || brain.in_danger_zone(outside))
			continue
		var/distance = get_dist(brain.body, outside)
		if(distance < best)
			best = distance
			staging = outside
	target = staging
	return target && still_needed()

/datum/amas_task/bomb_squad_response/describe()
	return device ? "defusing the Syndicate EZ-Bomb in [room.name]" : "checking the bomb squad warning at [room.name]"

/datum/amas_task/bomb_squad_response/action_key()
	return "[REF(target)]|[device?.open_panel]"

/datum/amas_task/bomb_squad_response/proc/guard_in_sight()
	for(var/mob/living/basic/trooper/syndicate/guard in view(7, brain.body))
		if(guard.stat == STABLE)
			return TRUE
	return FALSE

/datum/amas_task/bomb_squad_response/still_needed()
	if(!room || room != SSamas.bomb_room || world.time >= SSamas.bomb_warning_until)
		return FALSE
	if(device && (QDELETED(device) || !device.active || get_area(device) != room || !isturf(device.loc)))
		return FALSE
	if(!staging || staging.z != brain.body.z)
		return FALSE
	if(get_dist(brain.body, staging) > 1 && !device && !search_until)
		return TRUE
	if(guard_in_sight())
		search_until = 0
		target = staging
		return TRUE
	if(!device)
		for(var/obj/machinery/syndicatebomb/ezbomb/visible in view(7, brain.body))
			if(visible.active && isturf(visible.loc) && get_area(visible) == room)
				device = visible
				break
	if(device)
		if(!device.wires?.can_reveal_wires(brain.body) || !brain.is_reachable(device))
			brain.skip_until[REF(staging)] = world.time + 30 SECONDS
			return FALSE
		target = device
		return TRUE
	if(!search_until)
		search_until = world.time + 30 SECONDS
		target = amas_spot_in_area(room, brain.body.z) || staging
	if(world.time >= search_until)
		brain.skip_until[REF(staging)] = world.time + 30 SECONDS
		return FALSE
	return TRUE

/datum/amas_task/bomb_squad_response/act_from_range(mob/living/worker)
	return target != device && worker.Adjacent(target)

/datum/amas_task/bomb_squad_response/can_keep_working()
	return !QDELETED(device) && device.active && brain.body.Adjacent(device) && !guard_in_sight()

/datum/amas_task/bomb_squad_response/do_job(mob/living/worker)
	if(!can_keep_working() || target != device || !isturf(device.loc) || get_area(device) != room || !device.wires?.can_reveal_wires(worker))
		return
	if(!device.open_panel)
		if(!brain.hold_tool(/obj/item/screwdriver))
			return
		var/obj/item/screwdriver/driver = locate() in worker.held_items
		if(driver)
			device.screwdriver_act(worker, driver)
		return
	if(device.wires.is_cut(WIRE_ACTIVATE))
		return
	var/obj/item/crowbar/cyborg/power/jaws
	if(!brain.hold_tool(/obj/item/wirecutters))
		if(!brain.hold_tool(/obj/item/crowbar/cyborg/power))
			return
		jaws = locate() in worker.held_items
		if(!jaws)
			return
		if(jaws.tool_behaviour == TOOL_CROWBAR)
			jaws.attack_self(worker)
		else
			jaws = null
	device.wires.cut(WIRE_ACTIVATE, worker)
	if(jaws)
		jaws.attack_self(worker)
	if(!device.active)
		if(SSamas.bomb_room == room)
			SSamas.bomb_room = null
		brain.log_activity("Defused the Syndicate EZ-Bomb in [room.name].")
		SSamas.security_radio(worker, "Bomb defused in [room.name].")
