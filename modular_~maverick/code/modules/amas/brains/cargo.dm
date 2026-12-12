/**
 * The cargo technician automaton.
 *
 * It does not haul crates itself. It reads the manifests of arrived orders and switches on their
 * Auto Deliver tags, so the station's custom MULEbots carry them to the department that ordered
 * them. Private orders come in lockboxes, and it carries those to the cargo lobby for the buyer.
 */
/datum/amas_brain/cargo
	name = "Cargo automaton"
	department = DEPARTMENT_CARGO
	task_types = list(
		/datum/amas_task/enable_auto_deliver,
		/datum/amas_task/private_order_to_lobby,
		/datum/amas_task/patrol,
	)

/// Every private order lockbox, for the cargo automaton to find.
GLOBAL_LIST_EMPTY(amas_private_orders)

/obj/item/storage/lockbox/order/Initialize(mapload, datum/bank_account/_buyer_account)
	. = ..()
	GLOB.amas_private_orders += src

/obj/item/storage/lockbox/order/Destroy()
	GLOB.amas_private_orders -= src
	return ..()

/// Returns TRUE if at least one custom MULEbot on this z-level can take Auto Deliver jobs.
/proc/amas_mule_available(z_level)
	for(var/mob/living/basic/bot/mulebot/custom/mule as anything in GLOB.custom_mulebots)
		if(mule.z == z_level && mule.can_run_jobs())
			return TRUE
	return FALSE

/**
 * Switches on the Auto Deliver tag of an arrived cargo order.
 *
 * The tag already names the department of the person who ordered it. Crates with no tag have
 * no department to go to, so they stay in the bay for the crew.
 */
/datum/amas_task/enable_auto_deliver
	name = "Sending a crate by MULEbot"
	work_time = 2 SECONDS

/datum/amas_task/enable_auto_deliver/get_candidates()
	if(!amas_mule_available(brain.body.z))
		return list()
	return GLOB.mule_auto_delivery_crates

/datum/amas_task/enable_auto_deliver/needs_job(obj/structure/closet/crate/crate)
	if(!istype(crate) || crate.opened || !isturf(crate.loc) || !mule_in_pickup_area(crate))
		return FALSE
	var/datum/component/mule_auto_delivery/tag = crate.GetComponent(/datum/component/mule_auto_delivery)
	return tag && !tag.enabled && (!tag.needs_manifest || tag.has_manifest()) && !isnull(tag.get_goal_area())

/datum/amas_task/enable_auto_deliver/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] reads the manifest on [target]."))

/datum/amas_task/enable_auto_deliver/do_job(mob/living/worker)
	var/datum/component/mule_auto_delivery/tag = target.GetComponent(/datum/component/mule_auto_delivery)
	if(isnull(tag))
		return
	tag.enabled = TRUE
	playsound(target, 'sound/machines/click.ogg', 30, TRUE)
	worker.visible_message(span_notice("[worker] switches on the Auto Deliver tag on [target], bound for [tag.department_name]."))
	brain.log_activity("sent [target] to [tag.department_name] by MULEbot")

/**
 * Carries a private order lockbox from the bay to the cargo lobby, where the buyer can collect it.
 */
/datum/amas_task/private_order_to_lobby
	name = "Taking a private order to the lobby"
	continuous = TRUE
	/// The lockbox we are moving
	var/obj/item/storage/lockbox/order/order_case

/datum/amas_task/private_order_to_lobby/Destroy()
	order_case = null
	return ..()

/datum/amas_task/private_order_to_lobby/get_candidates()
	if(isnull(GLOB.areas_by_type[/area/station/cargo/lobby]))
		return list()
	return GLOB.amas_private_orders

/datum/amas_task/private_order_to_lobby/needs_job(obj/item/storage/lockbox/order/candidate)
	return istype(candidate) && isturf(candidate.loc) && mule_in_pickup_area(candidate) && !istype(get_area(candidate), /area/station/cargo/lobby)

/datum/amas_task/private_order_to_lobby/pick_target()
	. = ..()
	if(.)
		order_case = target

/datum/amas_task/private_order_to_lobby/still_needed()
	if(QDELETED(order_case))
		return FALSE
	if(order_case.loc == brain.body)
		return !QDELETED(target)
	return target == order_case && needs_job(order_case)

/datum/amas_task/private_order_to_lobby/do_job(mob/living/worker)
	if(order_case.loc != worker)
		// Pick it up, then head for the lobby.
		if(!worker.put_in_hands(order_case))
			order_case = null
			return
		worker.visible_message(span_notice("[worker] picks up [order_case]."))
		target = find_lobby_spot()
		if(isnull(target))
			worker.dropItemToGround(order_case)
			order_case = null
		return
	worker.transferItemToLoc(order_case, target)
	worker.visible_message(span_notice("[worker] sets [order_case] down for its buyer."))
	brain.log_activity("took [order_case] to the cargo lobby")
	order_case = null

/datum/amas_task/private_order_to_lobby/on_end(mob/living/worker)
	if(!QDELETED(order_case) && order_case.loc == worker)
		worker.dropItemToGround(order_case)
	order_case = null

/datum/amas_task/private_order_to_lobby/describe()
	if(order_case && order_case.loc == brain.body)
		return "taking [order_case] to the cargo lobby"
	return ..()

/// A spot in the cargo lobby for a lockbox: a table with no other order on it first, then free floor.
/datum/amas_task/private_order_to_lobby/proc/find_lobby_spot()
	var/area/lobby = GLOB.areas_by_type[/area/station/cargo/lobby]
	if(isnull(lobby))
		return null
	var/turf/best_table
	var/turf/best_floor
	var/table_dist = INFINITY
	var/floor_dist = INFINITY
	for(var/turf/spot as anything in lobby.get_turfs_by_zlevel(brain.body.z))
		if(!isopenturf(spot) || (locate(/obj/item/storage/lockbox/order) in spot) || (locate(/obj/machinery/door) in spot))
			continue
		var/dist = get_dist(brain.body, spot)
		if(locate(/obj/structure/table) in spot)
			if(dist < table_dist)
				best_table = spot
				table_dist = dist
		else if(!spot.is_blocked_turf(exclude_mobs = TRUE) && dist < floor_dist)
			best_floor = spot
			floor_dist = dist
	return best_table || best_floor
