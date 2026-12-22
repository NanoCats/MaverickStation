/**
 * The cargo technician automaton.
 *
 * Arrived orders that belong to a department get loaded onto a free custom MULEbot, which is then
 * sent off with its Auto Deliver button. The MULE does the driving, the automaton only loads.
 * Private orders come in lockboxes, and it carries those to the cargo lobby for the buyer.
 * Other crates come off the supply shuttle onto the bay floor. At the cargo console it approves the crew's requests
 * that whoever pays can cover, calls the shuttle in when orders are waiting, and sends it back out empty to fetch more.
 */
/datum/amas_brain/cargo
	name = "Cargo automaton"
	department = DEPARTMENT_CARGO
	task_types = list(
		/datum/amas_task/recover_delivery,
		/datum/amas_task/switch_on_mule,
		/datum/amas_task/load_mule,
		/datum/amas_task/private_order_to_lobby,
		/datum/amas_task/unload_supply_shuttle,
		/datum/amas_task/run_supply_console,
		/datum/amas_task/deploy_mail_sorter,
		/datum/amas_task/sort_mail,
		/datum/amas_task/export_empty_crate,
		/datum/amas_task/patrol,
	)

/// A multitool from the CargoDrobe, for setting the mail sorter down out of its flat pack
/datum/amas_brain/cargo/setup_body()
	. = ..()
	var/mob/living/carbon/human/automaton = body
	if(istype(automaton) && !amas_multitool(automaton))
		var/obj/item/multitool/tool = new(automaton)
		var/obj/item/bag = automaton.back
		bag?.atom_storage?.attempt_insert(tool, automaton, override = TRUE, force = STORAGE_SOFT_LOCKED, messages = FALSE)

/**
 * The cargo cyborg: the same work as the automaton, pulling crates onto MULEs and off the shuttle, and running the
 * console. It has no hands for a lockbox, so it leaves the private orders to the crew.
 */
/datum/amas_brain/cargo/unit
	name = "Cargo unit"
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/recover_delivery,
		/datum/amas_task/switch_on_mule,
		/datum/amas_task/load_mule,
		/datum/amas_task/unload_supply_shuttle,
		/datum/amas_task/run_supply_console,
		/datum/amas_task/sort_mail,
		/datum/amas_task/export_empty_crate,
		/datum/amas_task/patrol,
	)

/// The cyborg has no multitool, so the mail sorter's flat pack is the automaton's job
/datum/amas_brain/cargo/unit/setup_body()
	return

/// A cargo cyborg ready made, the way the other station models have one, so AMAS can build it
/mob/living/silicon/robot/model/cargo
	set_model = /obj/item/robot_model/cargo
	icon_state = "cargo"

/// Every private order lockbox, for the cargo automaton to find.
/datum/amas_globals/var/list/private_orders = list()

/// MULEbots a cargo automaton is bringing a crate to, so two automatons don't pick the same one. MULE to brain.
/datum/amas_globals/var/list/reserved_mules = list()

/obj/item/storage/lockbox/order/Initialize(mapload, datum/bank_account/_buyer_account)
	. = ..()
	GLOB.amas.private_orders += src

/obj/item/storage/lockbox/order/Destroy()
	GLOB.amas.private_orders -= src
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
	var/datum/amas_brain/holder = GLOB.amas.reserved_mules[mule]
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
	GLOB.amas.reserved_mules[mule] = brain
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
	if(mule && GLOB.amas.reserved_mules[mule] == brain)
		GLOB.amas.reserved_mules -= mule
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
	return GLOB.amas.private_orders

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


/// Whether something on the docked supply shuttle would be sold or carried off if it left: a crate, an order, anyone alive
/proc/amas_supply_shuttle_cargo()
	. = list()
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	if(isnull(shuttle))
		return
	for(var/turf/spot as anything in shuttle.return_turfs())
		for(var/atom/movable/thing as anything in spot)
			if(isliving(thing))
				var/mob/living/aboard = thing
				if(aboard.stat != DEAD)
					. += thing
			// Our own empty crates are what is meant to go. One something got put in since is not, and holds the shuttle.
			else if(GLOB.amas.export_crates[thing] && amas_crate_empty(thing))
				continue
			else if(istype(thing, /obj/structure/closet) || isitem(thing))
				. += thing

/// Whether the supply shuttle is docked at the station
/proc/amas_supply_shuttle_home(obj/machinery/computer/cargo/console)
	return SSshuttle.supply?.getDockedId() == console.docking_home

/**
 * What a cargo tech at this console should do with the supply shuttle: "call" it in with orders waiting, "send" it out empty
 * to fetch them, or null to leave it be. Nothing moves while it is flying, held at CentCom, or has something aboard to sell.
 */
/proc/amas_supply_shuttle_action(obj/machinery/computer/cargo/console)
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	if(isnull(shuttle) || SSshuttle.supply_blocked || shuttle.mode != SHUTTLE_IDLE || !shuttle.canMove())
		return null
	if(!length(SSshuttle.shopping_list))
		return null
	if(!amas_supply_shuttle_home(console))
		return "call"
	return length(amas_supply_shuttle_cargo()) ? null : "send"

/**
 * Whether a cargo tech approves a crew request: whoever pays for it, the buyer or the cargo budget, has the money,
 * and it is nothing the console should not be selling. Anything else waits for the quartermaster or the crew.
 */
/proc/amas_request_approvable(datum/supply_order/request)
	if(isnull(request?.pack) || (request.pack.order_flags & (ORDER_CONTRABAND | ORDER_EMAG_ONLY)))
		return FALSE
	var/datum/bank_account/payer = request.paying_account || SSeconomy.get_dep_account(ACCOUNT_CAR)
	return payer?.has_money(request.get_final_cost())

/// The crew requests waiting at the console that a cargo tech would approve
/proc/amas_requests_to_approve()
	. = list()
	for(var/datum/supply_order/request as anything in SSshuttle.request_list)
		if(amas_request_approvable(request))
			. += request

/**
 * Runs the supply console: approves the crew's requests, then calls the shuttle in with the orders or sends it out to fetch them,
 * the way a cargo tech does at the start of a shift and every time something is ordered.
 */
/datum/amas_task/run_supply_console
	name = "Running the supply console"
	work_time = 3 SECONDS

/datum/amas_task/run_supply_console/get_candidates()
	if(!length(SSshuttle.request_list) && !length(SSshuttle.shopping_list))
		return list()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/cargo)

/datum/amas_task/run_supply_console/needs_job(obj/machinery/computer/cargo/console)
	if(!istype(console) || !console.can_send || !console.is_operational || !is_station_level(console.z) || console.z != brain.body.z)
		return FALSE
	if(console.can_approve_requests && length(amas_requests_to_approve()))
		return TRUE
	return !isnull(amas_supply_shuttle_action(console))

/datum/amas_task/run_supply_console/describe()
	return "working the supply console"

/datum/amas_task/run_supply_console/do_job(mob/living/worker)
	var/obj/machinery/computer/cargo/console = target
	if(console.can_approve_requests)
		for(var/datum/supply_order/request as anything in amas_requests_to_approve())
			SSshuttle.request_list -= request
			SSshuttle.shopping_list += request
			brain.log_activity("Approved [request.orderer]'s request for [request.pack.name].")
	var/action = amas_supply_shuttle_action(console)
	if(action == "call")
		SSshuttle.moveShuttle(console.cargo_shuttle, console.docking_home, TRUE)
		console.say("The supply shuttle has been called and will arrive in [SSshuttle.supply.timeLeft(600)] minute\s.")
		brain.log_activity("Called the supply shuttle in for [length(SSshuttle.shopping_list)] order\s.")
		worker.investigate_log("called the supply shuttle (AMAS).", INVESTIGATE_CARGO)
	else if(action == "send")
		SSshuttle.moveShuttle(console.cargo_shuttle, console.docking_away, TRUE)
		console.say("The supply shuttle is departing.")
		brain.log_activity("Sent the empty supply shuttle out to fetch [length(SSshuttle.shopping_list)] order\s.")
		worker.investigate_log("sent the supply shuttle away (AMAS).", INVESTIGATE_CARGO)
	console.post_signal(console.cargo_shuttle)
	target = null

#define UNLOAD_FETCH 1
#define UNLOAD_DRAG 2

/**
 * Drags crates off the docked supply shuttle onto the bay floor, so it can go out for the next orders without selling them.
 * Departmental crates a MULE can take go on the MULE instead; this is for the rest.
 */
/datum/amas_task/unload_supply_shuttle
	name = "Unloading the supply shuttle"
	continuous = TRUE
	/// The crate we are dragging off
	var/obj/structure/closet/crate/crate
	var/stage = UNLOAD_FETCH

/datum/amas_task/unload_supply_shuttle/Destroy()
	crate = null
	return ..()

/datum/amas_task/unload_supply_shuttle/get_candidates()
	. = list()
	if(isnull(SSshuttle.supply) || !is_station_level(SSshuttle.supply.z))
		return
	for(var/obj/structure/closet/crate/candidate in amas_supply_shuttle_cargo())
		. += candidate

/datum/amas_task/unload_supply_shuttle/needs_job(obj/structure/closet/crate/candidate)
	if(!istype(candidate) || candidate.anchored || !isturf(candidate.loc) || !istype(get_area(candidate), /area/shuttle/supply))
		return FALSE
	if(SSshuttle.supply.mode != SHUTTLE_IDLE)
		return FALSE
	// A MULE is free to take it straight to its department
	if(amas_crate_needs_delivery(candidate) && amas_find_free_mule(candidate, brain))
		return FALSE
	return isnull(candidate.pulledby) || candidate.pulledby == brain.body

/datum/amas_task/unload_supply_shuttle/pick_target()
	. = ..()
	if(.)
		crate = target
		stage = UNLOAD_FETCH

/datum/amas_task/unload_supply_shuttle/still_needed()
	if(QDELETED(crate) || QDELETED(target))
		return FALSE
	if(stage == UNLOAD_DRAG)
		return crate.pulledby == brain.body && SSshuttle.supply.mode == SHUTTLE_IDLE
	return target == crate && needs_job(crate)

/datum/amas_task/unload_supply_shuttle/describe()
	return "unloading [crate || "a crate"] from the supply shuttle"

/datum/amas_task/unload_supply_shuttle/do_job(mob/living/worker)
	if(stage == UNLOAD_FETCH)
		worker.start_pulling(crate)
		var/turf/spot = amas_bay_drop_spot(crate, brain)
		if(worker.pulling != crate || isnull(spot))
			brain.skip_until[REF(crate)] = world.time + AMAS_CANCEL_SKIP_TIME
			worker.stop_pulling()
			target = null
			return
		stage = UNLOAD_DRAG
		target = spot
		return
	worker.stop_pulling()
	// It trails a step behind whoever drags it: set it down on the spot
	if(crate.z == target.z && get_dist(crate, target) <= 2 && (crate.loc == target || amas_clear_bay_spot(target)))
		if(crate.loc != target)
			crate.forceMove(target)
	if(crate.loc == target)
		brain.log_activity("Unloaded [crate] from the supply shuttle.")
	else
		brain.log_activity("Could not set [crate] down at [AREACOORD(target)].")
	crate = null
	target = null

/datum/amas_task/unload_supply_shuttle/on_end(mob/living/worker)
	if(!QDELETED(crate) && worker?.pulling == crate)
		worker.stop_pulling()
	crate = null
	stage = UNLOAD_FETCH

/// Map decals become turf overlays at initialization. Delivery squares are crate bays.
/// Loading arrows and bot markings are working lanes and should stay clear.
/proc/amas_bay_marking(turf/spot)
	for(var/mutable_appearance/mark as anything in spot.overlays)
		switch(mark.icon_state)
			if("delivery", "delivery_white", "delivery_red")
				return 1
			if("bot", "bot_left", "bot_right", "bot_white", "bot_left_white", "bot_right_white", "bot_red", "bot_left_red", "bot_right_red", "loadingarea", "loadingarea_white", "loadingarea_red")
				return -1
	return 0

/proc/amas_clear_bay_spot(turf/spot)
	return isopenturf(spot) && !spot.is_blocked_turf(exclude_mobs = TRUE) && !(locate(/obj/machinery) in spot) && !(locate(/obj/structure) in spot)

/// Prefer marked squares in the bay. Keep the old short haul for unmarked layouts.
/proc/amas_bay_drop_spot(atom/near, datum/amas_brain/worker)
	var/turf/best
	var/turf/fallback
	var/best_dist = INFINITY
	var/fallback_dist = INFINITY
	for(var/area/place as anything in GLOB.areas)
		if(!istype(place, /area/station/cargo) || istype(place, /area/station/cargo/lobby))
			continue
		for(var/turf/open/spot as anything in place.get_turfs_by_zlevel(near.z))
			var/dist = get_dist(near, spot)
			if(dist >= best_dist || dist > 20)
				continue
			var/marking = amas_bay_marking(spot)
			if(marking < 0 || (!marking && (dist > 12 || dist >= fallback_dist)))
				continue
			if(!amas_clear_bay_spot(spot) || (worker && (!worker.is_reachable(spot) || !amas_turf_is_safe(spot, worker.body))))
				continue
			if(marking > 0)
				best = spot
				best_dist = dist
			else
				fallback = spot
				fallback_dist = dist
	return best || fallback

#undef UNLOAD_FETCH
#undef UNLOAD_DRAG
