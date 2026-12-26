/// The engineering cyborg: brings station power up, keeps the lights on, and walks engineering and the halls between jobs
/datum/amas_brain/engineering
	name = "Engineering unit"
	department = DEPARTMENT_ENGINEERING
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/seal_hull,
		/datum/amas_task/fix_apc,
		/datum/amas_task/wire_solars,
		/datum/amas_task/solar_tracking,
		/datum/amas_task/smes_setup,
		/datum/amas_task/choose_engine,
		/datum/amas_task/start_engine,
		/datum/amas_task/deploy_rcf,
		/datum/amas_task/link_silo,
		/datum/amas_task/exterminate,
		/datum/amas_task/fix_cable,
		/datum/amas_task/clear_obstruction,
		/datum/amas_task/replace_light,
		/datum/amas_task/refit_hull,
		/datum/amas_task/fix_floor,
		/datum/amas_task/storage_autolathe,
		/datum/amas_task/deploy_shield_sat,
		/datum/amas_task/patrol,
	)

/// The engineering automaton: the same work on foot, with a light replacer, some glass, a coil of cable, rods for catwalks and a pipe dispenser in its bag
/datum/amas_brain/engineering/automaton
	name = "Engineering automaton"
	task_types = list(
		/datum/amas_task/seal_hull,
		/datum/amas_task/fix_apc,
		/datum/amas_task/wire_solars,
		/datum/amas_task/solar_tracking,
		/datum/amas_task/smes_setup,
		/datum/amas_task/choose_engine,
		/datum/amas_task/start_engine,
		/datum/amas_task/deploy_rcf,
		/datum/amas_task/link_silo,
		/datum/amas_task/exterminate,
		/datum/amas_task/fix_cable,
		/datum/amas_task/clear_obstruction,
		/datum/amas_task/replace_light,
		/datum/amas_task/refit_hull,
		/datum/amas_task/fix_floor,
		/datum/amas_task/storage_autolathe,
		/datum/amas_task/request_shield_sats,
		/datum/amas_task/deploy_shield_sat,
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
