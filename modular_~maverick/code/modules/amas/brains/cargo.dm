/**
 * The cargo technician automaton.
 *
 * Arrived orders that belong to a department get loaded onto a free custom MULEbot, which is then
 * sent off with its Auto Deliver button. The MULE does the driving, the automaton only loads.
 * Private orders come in lockboxes, and it carries those to the cargo lobby for the buyer.
 */
/datum/amas_brain/cargo
	name = "Cargo automaton"
	department = DEPARTMENT_CARGO
	task_types = list(
		/datum/amas_task/load_mule,
		/datum/amas_task/private_order_to_lobby,
		/datum/amas_task/patrol,
	)

/// Every private order lockbox, for the cargo automaton to find.
GLOBAL_LIST_EMPTY(amas_private_orders)

/// MULEbots a cargo automaton is bringing a crate to, so two automatons don't pick the same one. MULE to brain.
GLOBAL_LIST_EMPTY(amas_reserved_mules)

/obj/item/storage/lockbox/order/Initialize(mapload, datum/bank_account/_buyer_account)
	. = ..()
	GLOB.amas_private_orders += src

/obj/item/storage/lockbox/order/Destroy()
	GLOB.amas_private_orders -= src
	return ..()

/// TRUE if this spot is where arrived orders wait: the cargo department (not the lobby) or the docked supply shuttle.
/proc/amas_in_cargo_bay(atom/thing)
	var/area/here = get_area(thing)
	if(istype(here, /area/station/cargo/lobby))
		return FALSE
	if(istype(here, /area/station/cargo))
		return TRUE
	return istype(here, /area/shuttle/supply) && is_station_level(thing.z)

/// Every closed crate sitting in the cargo bay or on the docked supply shuttle on this z-level
/proc/amas_cargo_bay_crates(z_level)
	. = list()
	for(var/area/place as anything in GLOB.areas)
		if(!istype(place, /area/station/cargo) && !istype(place, /area/shuttle/supply))
			continue
		if(istype(place, /area/station/cargo/lobby))
			continue
		for(var/turf/spot as anything in place.get_turfs_by_zlevel(z_level))
			for(var/obj/structure/closet/crate/crate in spot)
				if(!crate.opened)
					. += crate

/// TRUE if this crate is an arrived order the MULEs can take to its department
/proc/amas_crate_needs_delivery(obj/structure/closet/crate/crate)
	if(!istype(crate) || crate.opened || crate.anchored || !isturf(crate.loc) || !amas_in_cargo_bay(crate))
		return FALSE
	var/goal = mule_custom_get_delivery_goal(crate)
	if(isnull(goal))
		return FALSE
	return !istype(get_area(crate), goal)

/// TRUE if this MULE can be loaded and sent off right now
/proc/amas_mule_is_free(mob/living/basic/bot/mulebot/custom/mule, datum/amas_brain/asking)
	if(QDELETED(mule) || mule.stat == DEAD || mule.load || mule.client || mule.mind || mule.paicard)
		return FALSE
	if(mule.mode != BOT_IDLE || !(mule.bot_mode_flags & BOT_MODE_ON) || (mule.bot_access_flags & BOT_COVER_EMAGGED) || !mule.has_power())
		return FALSE
	var/datum/amas_brain/holder = GLOB.amas_reserved_mules[mule]
	return isnull(holder) || holder == asking || QDELETED(holder)

/// The closest free custom MULEbot to a spot, on its z-level
/proc/amas_find_free_mule(atom/near, datum/amas_brain/asking)
	var/mob/living/basic/bot/mulebot/custom/best
	var/best_dist = INFINITY
	for(var/mob/living/basic/bot/mulebot/custom/mule in GLOB.bots_list)
		if(mule.z != near.z || !amas_mule_is_free(mule, asking))
			continue
		var/dist = get_dist(near, mule)
		if(dist < best_dist)
			best = mule
			best_dist = dist
	return best

#define CARGO_FETCH_CRATE 1
#define CARGO_HAUL_CRATE 2

/**
 * Loads an arrived departmental order onto a free MULEbot and sends it off.
 *
 * Done in stages like body recovery: walk to the crate, drag it to the MULE, then load it and
 * press Auto Deliver. Crates with nowhere to go stay in the bay for the crew.
 */
/datum/amas_task/load_mule
	name = "Loading a MULEbot"
	continuous = TRUE
	/// The crate we are moving
	var/obj/structure/closet/crate/crate
	/// The MULE it goes on
	var/mob/living/basic/bot/mulebot/custom/mule
	var/stage = CARGO_FETCH_CRATE

/datum/amas_task/load_mule/Destroy()
	release_mule()
	crate = null
	return ..()

/datum/amas_task/load_mule/get_candidates()
	if(isnull(amas_find_free_mule(brain.body, brain)))
		return list()
	return amas_cargo_bay_crates(brain.body.z)

/datum/amas_task/load_mule/needs_job(obj/structure/closet/crate/candidate)
	if(!amas_crate_needs_delivery(candidate))
		return FALSE
	// Someone else is already dragging this one
	return isnull(candidate.pulledby) || candidate.pulledby == brain.body

/datum/amas_task/load_mule/pick_target()
	. = ..()
	if(.)
		crate = target
		stage = CARGO_FETCH_CRATE

/datum/amas_task/load_mule/still_needed()
	if(QDELETED(crate) || QDELETED(target))
		return FALSE
	if(stage == CARGO_HAUL_CRATE)
		return amas_mule_is_free(mule, brain) && crate.pulledby == brain.body && amas_crate_needs_delivery(crate)
	return target == crate && needs_job(crate)

/datum/amas_task/load_mule/describe()
	if(stage == CARGO_HAUL_CRATE && crate && mule)
		return "bringing [crate] to [mule]"
	return "fetching [crate || "a crate"] for a MULEbot"

/datum/amas_task/load_mule/do_job(mob/living/worker)
	if(stage == CARGO_FETCH_CRATE)
		pick_up(worker)
	else
		load_and_send(worker)

/// We are next to the crate: find a MULE and start dragging the crate to it
/datum/amas_task/load_mule/proc/pick_up(mob/living/worker)
	mule = amas_find_free_mule(crate, brain)
	if(isnull(mule))
		target = null
		return
	worker.start_pulling(crate)
	if(worker.pulling != crate)
		brain.log_activity("Could not get a grip on [crate].")
		brain.skip_until[REF(crate)] = world.time + AMAS_CANCEL_SKIP_TIME
		mule = null
		target = null
		return
	GLOB.amas_reserved_mules[mule] = brain
	stage = CARGO_HAUL_CRATE
	target = mule
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/// We are next to the MULE: load the crate and send it off
/datum/amas_task/load_mule/proc/load_and_send(mob/living/worker)
	worker.stop_pulling()
	mule.load(crate)
	if(mule.load != crate)
		brain.log_activity("[mule] would not take [crate].")
		brain.skip_until[REF(crate)] = world.time + AMAS_CANCEL_SKIP_TIME
		finish()
		return
	worker.visible_message(span_notice("[worker] loads [crate] onto [mule] and presses its Auto Deliver button."))
	mule.bot_control("auto_deliver", worker)
	if(!mule.auto_deliver)
		brain.log_activity("[mule] would not start delivering [crate], so I took it back off.")
		mule.unload(0)
		brain.skip_until[REF(crate)] = world.time + AMAS_CANCEL_SKIP_TIME
	else
		brain.log_activity("Sent [crate] to [mule.get_destination_name()] on [mule].")
	finish()

/datum/amas_task/load_mule/proc/finish()
	release_mule()
	crate = null
	target = null

/datum/amas_task/load_mule/proc/release_mule()
	if(mule && GLOB.amas_reserved_mules[mule] == brain)
		GLOB.amas_reserved_mules -= mule
	mule = null

/datum/amas_task/load_mule/on_end(mob/living/worker)
	if(!QDELETED(crate) && worker?.pulling == crate)
		worker.stop_pulling()
	release_mule()
	crate = null
	stage = CARGO_FETCH_CRATE

#undef CARGO_FETCH_CRATE
#undef CARGO_HAUL_CRATE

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
	return istype(candidate) && isturf(candidate.loc) && amas_in_cargo_bay(candidate) && !istype(get_area(candidate), /area/station/cargo/lobby)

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
