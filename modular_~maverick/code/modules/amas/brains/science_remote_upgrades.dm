/**
 * Upgrading the machines down on lavaland.
 *
 * The outpost's boulder machines and ore redemption machine sit off the station, where the science units never went.
 * A bluespace RPED works through cameras, so a scientist carrying one sits at a camera console that can see the
 * outpost and swaps the parts in from there, as a player would. Without one, a scientist prints one once research
 * has it. Leadership asked for these machines to come first: boulder refining feeds the silo everyone builds from.
 */

/// Whether a machine is one of the lavaland mining machines worth keeping upgraded
/proc/amas_remote_upgrade_machine(obj/machinery/machine)
	if(!is_mining_level(machine.z) || !istype(get_area(machine), /area/mine))
		return FALSE
	return istype(machine, /obj/machinery/bouldertech) || istype(machine, /obj/machinery/mineral/ore_redemption)

/// A working camera that sees this machine, or null
/proc/amas_camera_seeing(obj/machinery/machine)
	var/turf/spot = get_turf(machine)
	for(var/obj/machinery/camera/camera as anything in SScameras.cameras)
		if(camera.z != spot.z || !camera.can_use() || get_dist(camera, spot) > camera.view_range)
			continue
		var/alist/seen = camera.can_see()
		if(spot in seen)
			return camera
	return null

/// The nearest working camera console on the station that can show this camera, or null
/proc/amas_console_for_camera(obj/machinery/camera/camera, atom/near)
	var/obj/machinery/computer/security/best
	for(var/obj/machinery/computer/security/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/security))
		if(!is_station_level(console.z) || (console.machine_stat & (BROKEN|NOPOWER)) || !istype(get_area(console), /area/station))
			continue
		if(!length(console.network & camera.network))
			continue
		if(isnull(best) || (near && console.z == near.z && get_dist(console, near) < get_dist(best, near)))
			best = console
	return best

/// Where a body stands to upgrade this machine: at the machine, or at a camera console for one on lavaland. Null if it cannot.
/datum/amas_brain/proc/upgrade_spot(obj/machinery/machine)
	if(!amas_remote_upgrade_machine(machine))
		return machine
	if(!istype(part_replacer(), /obj/item/storage/part_replacer/bluespace))
		return null
	var/obj/machinery/camera/camera = amas_camera_seeing(machine)
	return camera ? amas_console_for_camera(camera, body) : null

/// Whether any lavaland mining machine is waiting on better parts
/proc/amas_remote_upgrades_waiting()
	for(var/obj/machinery/machine as anything in SSamas.survey_upgradable_machines())
		if(amas_remote_upgrade_machine(machine))
			return TRUE
	return FALSE

/**
 * Prints a bluespace RPED at a protolathe, the silo paying, so the lavaland machines can be upgraded through the cameras.
 * Only once research has it, and only while a lavaland machine waits on better parts.
 */
/datum/amas_task/get_brped
	name = "Printing a bluespace RPED"
	work_time = 4 SECONDS

/datum/amas_task/get_brped/get_candidates()
	if(iscyborg(brain.body) || istype(brain.part_replacer(), /obj/item/storage/part_replacer/bluespace) || !amas_remote_upgrades_waiting())
		return list()
	var/datum/design/design = SSresearch.techweb_designs[/datum/design/bs_rped]
	if(isnull(design) || !amas_silo_has(design.materials))
		return list()
	. = list()
	for(var/obj/machinery/rnd/production/protolathe/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/protolathe))
		if(!is_station_level(lathe.z) || (lathe.machine_stat & (BROKEN|NOPOWER)) || lathe.panel_open)
			continue
		if(brain.is_reachable(lathe) && brain.science_field_access(lathe) && amas_can_print_batch(lathe, list(design)))
			. += lathe

/datum/amas_task/get_brped/needs_job(obj/machinery/rnd/production/lathe)
	return !istype(brain.part_replacer(), /obj/item/storage/part_replacer/bluespace) && amas_can_print_batch(lathe, list(SSresearch.techweb_designs[/datum/design/bs_rped]))

/datum/amas_task/get_brped/do_job(mob/living/worker)
	var/datum/design/design = SSresearch.techweb_designs[/datum/design/bs_rped]
	if(!needs_job(target) || isnull(design) || !amas_silo_pay(design.materials, "bluespace RPED for lavaland upgrades (Science)", worker))
		brain.skip_until[REF(target)] = world.time + AMAS_CANCEL_SKIP_TIME
		return
	var/obj/item/storage/part_replacer/bluespace/replacer = new(get_turf(target))
	if(!worker.put_in_hands(replacer))
		worker.equip_to_storage(replacer, ITEM_SLOT_BACK, indirect_action = TRUE)
	worker.visible_message(span_notice("[worker] prints [replacer] at [target]."))
	brain.log_activity("Printed [replacer] at [get_area_name(target, TRUE)] to upgrade the lavaland machines.")
	log_game("AMAS: [worker.real_name] printed a bluespace RPED at [AREACOORD(target)].")

/datum/amas_task/get_brped/describe()
	return "printing a bluespace RPED at [get_area_name(target, TRUE)]"
