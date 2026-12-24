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
	var/turf/spot = amas_tidy_machine_spot(get_turf(pack), brain, 20, shared_only = TRUE)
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
