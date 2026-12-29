/**
 * Engineering's rapid construction fabricator (RCF), the way Aeri's recording does it: engineering buys the
 * colonization kit, cargo brings it over, an engineer opens it and sets the RCF up somewhere tidy and out of the way,
 * and an equipped engineer or cyborg visits the vault to link the RCF, or any other lathe left off the network, to
 * the ore silo.
 */

#define RCF_STAGE_FETCH "fetch"
#define RCF_STAGE_PLACE "place"

/datum/controller/subsystem/amas
	/// Flat-packed RCFs in the round, so nobody has to search every item for one
	var/list/obj/item/flatpacked_machine/flatpacked_rcfs = list()

/obj/item/flatpacked_machine/Initialize(mapload)
	. = ..()
	if(type == /obj/item/flatpacked_machine)
		SSamas.flatpacked_rcfs += src

/obj/item/flatpacked_machine/Destroy()
	SSamas.flatpacked_rcfs -= src
	return ..()

/// Whether a tile is in engineering, where a delivered kit gets opened
/proc/amas_in_engineering(atom/thing)
	return istype(get_area(thing), /area/station/engineering)

/**
 * A tidy spot for a machine near a tile: floor in engineering against a wall, clear of doors, with open floor in
 * front of it so people can walk up and use it. The closest one the unit can reach, or null.
 */
/proc/amas_tidy_machine_spot(turf/near, datum/amas_brain/brain, range = 6, shared_only = FALSE)
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/open/floor/spot in range(range, near))
		if(!amas_in_engineering(spot))
			continue
		var/area/room = get_area(spot)
		var/shared = (room.type in list(/area/station/engineering/main, /area/station/engineering/lobby, /area/station/engineering/storage_shared))
		if(shared_only && !shared)
			continue
		if(spot.is_blocked_turf(TRUE))
			continue
		if(locate(/obj/machinery/door) in range(1, spot))
			continue
		var/against_wall = FALSE
		var/front_open = FALSE
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(spot, direction)
			if(isclosedturf(next))
				against_wall = TRUE
				var/turf/front = get_step(spot, REVERSE_DIR(direction))
				front_open = isopenturf(front) && !front.is_blocked_turf(TRUE)
				break
		if(!against_wall || !front_open || locate(/obj/machinery) in spot)
			continue
		// Nothing else already standing there that a machine would bury, like a table or a pipe on the floor
		if(locate(/obj/structure) in spot)
			continue
		var/dist = get_dist(spot, near)
		if(!shared)
			dist += range + 1
		if(dist < best_dist && (isnull(brain) || brain.is_reachable(spot)))
			best = spot
			best_dist = dist
	return best

/// Opens the colonization kit delivered to engineering and sets its RCF up
/datum/amas_task/deploy_rcf
	continuous = TRUE
	steps_count_as_progress = TRUE
	name = "Setting up the RCF"
	work_time = 2 SECONDS
	var/stage = RCF_STAGE_FETCH
	/// The flat-packed RCF we carry
	var/obj/item/flatpacked_machine/pack

/datum/amas_task/deploy_rcf/Destroy()
	pack = null
	return ..()

/datum/amas_task/deploy_rcf/get_candidates()
	. = list()
	for(var/obj/item/flatpacked_machine/candidate as anything in SSamas.flatpacked_rcfs)
		if(istype(candidate.loc, /obj/structure/closet/crate))
			. |= candidate.loc
		else
			. += candidate

/datum/amas_task/deploy_rcf/needs_job(atom/movable/candidate)
	if(!isturf(candidate.loc) || !amas_in_engineering(candidate))
		return FALSE
	if(istype(candidate, /obj/structure/closet/crate))
		var/obj/structure/closet/crate/crate = candidate
		return !crate.opened && !crate.anchored && !crate.pulledby && (locate(/obj/item/flatpacked_machine) in crate)
	var/obj/item/flatpacked_machine/candidate_pack = candidate
	return candidate_pack.type == /obj/item/flatpacked_machine && !candidate_pack.pulledby

/datum/amas_task/deploy_rcf/pick_target()
	. = ..()
	if(.)
		stage = RCF_STAGE_FETCH

/datum/amas_task/deploy_rcf/still_needed()
	if(stage == RCF_STAGE_PLACE)
		var/turf/spot = target
		return !QDELETED(pack) && pack.loc == brain.body && isturf(spot) && !spot.is_blocked_turf(TRUE)
	return ..()

/datum/amas_task/deploy_rcf/claim_key()
	return pack || target

/datum/amas_task/deploy_rcf/action_key()
	return "[stage]|[REF(target)]"

/datum/amas_task/deploy_rcf/describe()
	return stage == RCF_STAGE_PLACE ? "setting up the RCF in [get_area_name(target, TRUE)]" : "unpacking the colonization kit in [get_area_name(target, TRUE)]"

/datum/amas_task/deploy_rcf/start_job(mob/living/worker)
	if(stage == RCF_STAGE_PLACE)
		playsound(worker, 'sound/items/tools/ratchet.ogg', 50, TRUE)
		worker.visible_message(span_notice("[worker] starts unfolding [pack]."))

/datum/amas_task/deploy_rcf/do_job(mob/living/worker)
	if(stage == RCF_STAGE_PLACE)
		place(worker)
		return
	if(istype(target, /obj/structure/closet/crate))
		var/obj/structure/closet/crate/crate = target
		var/obj/item/flatpacked_machine/rcf
		for(var/obj/item/flatpacked_machine/folded in crate)
			if(folded.type == /obj/item/flatpacked_machine)
				rcf = folded
				break
		if(!rcf || !crate.open(worker))
			brain.log_activity("Could not open [crate].")
			brain.skip_until[REF(crate)] = world.time + AMAS_CANCEL_SKIP_TIME
			target = null
			return
		// The starter kit contains other flat packs too. Only unfold the RCF from this crate.
		target = rcf.loc == get_turf(crate) ? rcf : null
		return
	pack = target
	var/turf/spot
	if(SSmapping.current_map?.map_name == "Delta Station")
		for(var/turf/candidate in list(locate(94, 142, worker.z), locate(92, 145, worker.z)))
			if(amas_in_engineering(candidate) && amas_kit_site(candidate, brain))
				spot = candidate
				break
	spot ||= amas_tidy_machine_spot(get_turf(pack), brain, 20, shared_only = TRUE)
	if(isnull(spot))
		brain.log_activity("No clear wall space for the RCF in main Engineering, the lobby or shared storage.")
		brain.skip_until[REF(pack)] = world.time + AMAS_CANCEL_SKIP_TIME
		pack = null
		target = null
		return
	// A cyborg carries the folded machine internally. It cannot equip a human hand slot.
	if(!brain.take_supply(pack))
		brain.skip_until[REF(pack)] = world.time + AMAS_CANCEL_SKIP_TIME
		pack = null
		target = null
		return
	target = spot
	stage = RCF_STAGE_PLACE
	work_time = 4 SECONDS

/// Unfolds the RCF on the spot, facing out from the wall
/datum/amas_task/deploy_rcf/proc/place(mob/living/worker)
	var/turf/spot = target
	if(!amas_kit_site(spot, brain))
		target = null
		return
	var/obj/item/kirbyplants/plant = locate() in spot
	if(plant && !plant.anchored && !plant.pulledby)
		for(var/turf/open/floor/nearby in orange(1, spot))
			if(get_area(nearby) == get_area(spot) && amas_kit_site(nearby, brain) && !(locate(/obj/item) in nearby))
				plant.forceMove(nearby)
				break
	var/datum/component/deployable/deployer = pack.GetComponent(/datum/component/deployable)
	if(isnull(deployer))
		brain.log_activity("RCF package cannot unfold.")
		target = null
		return
	var/facing = SOUTH
	for(var/direction in GLOB.cardinals)
		if(isclosedturf(get_step(spot, direction)))
			facing = REVERSE_DIR(direction)
			break
	if(iscyborg(worker))
		pack.forceMove(get_turf(worker))
	else
		worker.dropItemToGround(pack)
	deployer.deploy(pack, null, spot, facing)
	var/obj/machinery/rnd/production/colony_lathe/lathe = locate() in spot
	if(lathe)
		worker.visible_message(span_notice("[worker] sets [lathe] up against the wall."))
		brain.log_activity("Set up the RCF in [get_area_name(spot, TRUE)].")
		log_game("AMAS: [worker.real_name] set up an RCF at [AREACOORD(spot)].")
	pack = null
	target = null

/datum/amas_task/deploy_rcf/on_end(mob/living/worker)
	// Whatever happened, the RCF is not left stuck in a unit's hands
	if(worker && pack && pack.loc == worker)
		if(iscyborg(worker))
			pack.forceMove(get_turf(worker))
		else
			worker.dropItemToGround(pack)

/// Lets itself into the vault and links a lathe that is off the network to the ore silo, the way Aeri's recording does with a multitool
/datum/amas_task/link_silo
	continuous = TRUE
	steps_count_as_progress = TRUE
	name = "Linking a lathe to the ore silo"
	work_time = 2 SECONDS
	/// The lathe we are linking
	var/obj/machinery/rnd/production/lathe
	/// Set once the multitool holds the silo
	var/buffered = FALSE

/datum/amas_task/link_silo/Destroy()
	lathe = null
	return ..()

/datum/amas_task/link_silo/get_candidates()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return list()
	. = list()
	for(var/obj/machinery/rnd/production/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production))
		if(candidate.z == silo.z)
			. += candidate

/datum/amas_task/link_silo/needs_job(obj/machinery/rnd/production/candidate)
	if(!istype(candidate) || isnull(candidate.materials) || candidate.materials.silo || candidate.panel_open || (candidate.machine_stat & BROKEN))
		return FALSE
	return !isnull(amas_multitool(brain.body))

/datum/amas_task/link_silo/pick_target()
	. = ..()
	if(.)
		lathe = target
		target = GLOB.ore_silo_default
		buffered = FALSE

/datum/amas_task/link_silo/still_needed()
	return !QDELETED(lathe) && !QDELETED(target) && needs_job(lathe)

/datum/amas_task/link_silo/claim_key()
	return lathe

/datum/amas_task/link_silo/action_key()
	return "[buffered]|[REF(target)]"

/datum/amas_task/link_silo/describe()
	return buffered ? "linking [lathe] to the ore silo" : "fetching the ore silo's link for [lathe]"

/datum/amas_task/link_silo/do_job(mob/living/worker)
	var/obj/item/multitool/tool = amas_multitool(worker)
	if(isnull(tool))
		return
	if(!buffered)
		tool.set_buffer(target)
		buffered = TRUE
		worker.visible_message(span_notice("[worker] holds a multitool to [target] and saves its link."))
		target = lathe
		return
	if(!GLOB.ore_silo_default || tool.buffer != GLOB.ore_silo_default)
		brain.log_activity("Silo link changed. Fetching a fresh link.")
		target = null
		return
	if(lathe.materials.OnMultitool(lathe, worker, tool) == ITEM_INTERACT_SUCCESS && lathe.materials.silo == GLOB.ore_silo_default)
		brain.log_activity("Linked [lathe] in [get_area_name(lathe, TRUE)] to the ore silo.")
		log_game("AMAS: [worker.real_name] linked [lathe] at [AREACOORD(lathe)] to the ore silo.")
	else
		brain.log_activity("Could not verify the silo link for [lathe].")
		brain.skip_until[REF(lathe)] = world.time + 30 SECONDS
	target = null

/// A multitool the body carries, a cyborg's included
/proc/amas_multitool(mob/living/body)
	return locate(/obj/item/multitool) in body?.get_all_contents()

#undef RCF_STAGE_FETCH
#undef RCF_STAGE_PLACE

/// Never build over a rack, a person, a door or another machine. Underfloor pipes are fine.
/proc/amas_kit_site(turf/spot, datum/amas_brain/brain, obj/structure/rack/rack)
	if(!istype(spot, /turf/open/floor) || spot.is_blocked_turf(TRUE, ignore_atoms = rack ? list(rack) : null) || !brain.is_reachable(spot) || brain.in_danger_zone(spot))
		return FALSE
	if((locate(/mob/living) in spot) || amas_bay_marking(spot))
		return FALSE
	for(var/direction in GLOB.cardinals)
		if(locate(/obj/machinery/door) in get_step(spot, direction))
			return FALSE
	for(var/obj/fixture in spot)
		if(fixture == rack || istype(fixture, /obj/structure/extinguisher_cabinet) || istype(fixture, /obj/structure/disposalpipe) || istype(fixture, /obj/machinery/atmospherics/pipe) || istype(fixture, /obj/structure/cable))
			continue
		if(istype(fixture, /obj/machinery) || istype(fixture, /obj/structure))
			return FALSE
	return TRUE

/datum/amas_brain/proc/organics_printer_site()
	if(SSmapping.current_map?.map_name == "Delta Station")
		var/turf/preferred = locate(131, 177, body.z)
		if(istype(get_area(preferred), /area/station/hallway) && amas_kit_site(preferred, src))
			return preferred
	for(var/area/station/service/hydroponics/lab in GLOB.areas)
		if(amas_abandoned_area(lab.type) || istype(lab, /area/station/service/hydroponics/garden))
			continue
		for(var/turf/spot as anything in lab.get_turfs_by_zlevel(body.z))
			if(!amas_kit_site(spot, src))
				continue
			for(var/direction in GLOB.cardinals)
				if(isclosedturf(get_step(spot, direction)) && isopenturf(get_step(spot, REVERSE_DIR(direction))))
					return spot

/// Once a workshop has a linked fabricator, add one autolathe. Use the same
/// research and silo accounting as the engineer's emitter builds.
/datum/amas_brain/engineering
	var/next_workshop_check = 0

/datum/amas_task/storage_autolathe
	name = "Fitting out Engineering storage"
	continuous = TRUE
	steps_count_as_progress = TRUE
	work_time = 3 SECONDS
	var/turf/site
	var/obj/structure/closet/toolcloset/locker
	var/obj/structure/rack/lighting_rack
	var/obj/item/carried
	/// Frame, cable, three matter bins, servo, glass sheet and board.
	var/static/list/cost = list(
		/datum/material/iron = 5 * SHEET_MATERIAL_AMOUNT + 4.5 * SMALL_MATERIAL_AMOUNT,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT + HALF_SHEET_MATERIAL_AMOUNT + 0.5 * SMALL_MATERIAL_AMOUNT,
	)

/datum/amas_task/storage_autolathe/proc/needed()
	for(var/obj/machinery/autolathe/existing as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/autolathe))
		if(existing.z == brain.body.z && amas_in_engineering(existing))
			return FALSE
	if(!amas_station_researched(/datum/design/board/autolathe) || !amas_silo_has(cost))
		return FALSE
	for(var/obj/machinery/rnd/production/colony_lathe/rcf as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/colony_lathe))
		if(rcf.z == brain.body.z && amas_in_engineering(rcf) && rcf.is_operational && rcf.materials?.silo == GLOB.ore_silo_default)
			return TRUE
	// Engineering's own techfab prints the same parts. Snapshot 81: with no RCF, engineering never got an autolathe.
	for(var/obj/machinery/rnd/production/techfab/department/engineering/techfab as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/techfab/department/engineering))
		if(techfab.z == brain.body.z && amas_in_engineering(techfab) && techfab.is_operational)
			return TRUE
	return FALSE

/// Only a plain lighting rack, never a mixed rack or anything being pulled.
/datum/amas_task/storage_autolathe/proc/valid_site(turf/spot)
	var/obj/structure/rack/rack = locate() in spot
	if(!istype(get_area(spot), /area/station/engineering/storage_shared) || !amas_kit_site(spot, brain, rack))
		return FALSE
	if(rack && (rack.type != /obj/structure/rack || rack.pulledby || (rack.obj_flags & NO_DEBRIS_AFTER_DECONSTRUCTION)))
		return FALSE
	var/wall = FALSE
	for(var/direction in GLOB.cardinals)
		if(isclosedturf(get_step(spot, direction)) && isopenturf(get_step(spot, REVERSE_DIR(direction))) && !get_step(spot, REVERSE_DIR(direction)).is_blocked_turf(TRUE))
			wall = TRUE
	if(!wall)
		return FALSE
	var/count = 0
	for(var/obj/item/gear in spot)
		if(!rack || gear.pulledby || gear.anchored || !(istype(gear, /obj/item/lightreplacer) || istype(gear, /obj/item/storage/box/lights)))
			return FALSE
		count++
	if(target && rack != lighting_rack)
		return FALSE
	if(!rack)
		return !carried
	if(!count && !target)
		return FALSE
	if(QDELETED(locker) || locker.opened || locker.locked || locker.pulledby || get_area(locker) != get_area(spot))
		return FALSE
	return length(locker.contents) + count + !!carried + 1 <= locker.storage_capacity

/datum/amas_task/storage_autolathe/pick_target()
	var/datum/amas_brain/engineering/engineer = brain
	if(!istype(engineer) || world.time < engineer.next_workshop_check)
		return FALSE
	engineer.next_workshop_check = world.time + 1 MINUTES
	if(!needed() || length(SSamas.claimed_targets(type, brain)))
		return FALSE
	for(var/area/station/engineering/storage_shared/room in GLOB.areas)
		var/list/floors = room.get_turfs_by_zlevel(brain.body.z)
		locker = null
		for(var/turf/spot as anything in floors)
			var/obj/structure/closet/toolcloset/tools = locate() in spot
			if(tools && !tools.locked && !tools.opened && brain.is_reachable(tools))
				locker = tools
				break
		for(var/turf/spot as anything in floors)
			if(!valid_site(spot))
				continue
			site = spot
			lighting_rack = locate() in spot
			if(!lighting_rack)
				break
		if(site)
			target = site
			return TRUE
	return FALSE

/datum/amas_task/storage_autolathe/claim_key()
	return site

/datum/amas_task/storage_autolathe/still_needed()
	return !QDELETED(target) && valid_site(site) && (!carried || carried.loc == brain.body) && needed()

/datum/amas_task/storage_autolathe/do_job(mob/living/worker)
	if(!still_needed() || !worker.Adjacent(target))
		target = null
		return
	if(carried)
		if(!locker.insertion_allowed(carried))
			target = null
			return
		if(iscyborg(worker))
			locker.insert(carried)
		else
			worker.transferItemToLoc(carried, locker)
		if(carried.loc != locker)
			target = null
			return
		carried = null
		target = site
		return
	var/obj/item/gear = locate() in site
	if(gear)
		if(!brain.take_supply(gear))
			target = null
			return
		carried = gear
		target = locker
		return
	if(!amas_silo_pay(cost, "an Engineering workshop autolathe", worker))
		target = null
		return
	var/obj/structure/rack/rack = locate() in site
	if(rack)
		rack.deconstruct(TRUE)
		var/obj/item/rack_parts/parts = locate() in site
		if(parts)
			locker.insert(parts)
	new /obj/machinery/autolathe(site)
	worker.visible_message(span_notice("[worker] finishes assembling an autolathe."))
	brain.log_activity("Built an autolathe in [get_area_name(site, TRUE)].")
	target = null

/datum/amas_task/storage_autolathe/on_end(mob/living/worker)
	if(!QDELETED(carried) && carried.loc == worker)
		if(iscyborg(worker))
			carried.forceMove(get_turf(worker))
		else
			worker.dropItemToGround(carried)
	carried = null
	locker = null
	lighting_rack = null
	site = null
