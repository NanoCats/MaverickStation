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
		/datum/amas_task/check_manifest,
		/datum/amas_task/load_mule,
		/datum/amas_task/private_order_to_lobby,
		/datum/amas_task/unload_supply_shuttle,
		/datum/amas_task/clear_supply_floor,
		/datum/amas_task/clear_departure,
		/datum/amas_task/leave_supply_shuttle,
		/datum/amas_task/run_supply_console,
		/datum/amas_task/deploy_mail_sorter,
		/datum/amas_task/sort_mail,
		/datum/amas_task/build_express_console,
		/datum/amas_task/export_empty_crate,
		/datum/amas_task/export_empty_crate/maintenance,
		/datum/amas_task/clear_supply_floor/salvage,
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
		/datum/amas_task/check_manifest,
		/datum/amas_task/load_mule,
		/datum/amas_task/unload_supply_shuttle,
		/datum/amas_task/clear_supply_floor,
		/datum/amas_task/clear_departure,
		/datum/amas_task/leave_supply_shuttle,
		/datum/amas_task/run_supply_console,
		/datum/amas_task/sort_mail,
		/datum/amas_task/fit_supply_lane,
		/datum/amas_task/run_cargo_belts,
		/datum/amas_task/export_empty_crate,
		/datum/amas_task/export_empty_crate/maintenance,
		/datum/amas_task/clear_supply_floor/salvage,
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
	if(amas_freight_moving(candidate) || !amas_crate_needs_delivery(candidate))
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
			else if(amas_outgoing_crate(thing))
				continue
			else if(isitem(thing) && amas_outgoing_freight(thing))
				continue
			else if(istype(thing, /obj/structure/closet) || isitem(thing))
				. += thing

/// Whether the supply shuttle is docked at the station
/proc/amas_supply_shuttle_home(obj/machinery/computer/cargo/console)
	return SSshuttle.supply?.getDockedId() == console.docking_home

/datum/controller/subsystem/amas
	/// Bring the shuttle back after an AMAS export even when the next order is still unaffordable.
	var/return_after_sale = FALSE
	var/exports_ready_at = 0

/proc/amas_has_exports(obj/docking_port/mobile/supply/shuttle)
	for(var/turf/spot as anything in shuttle.return_turfs())
		for(var/obj/structure/closet/crate/box in spot)
			if(amas_outgoing_crate(box))
				return TRUE
		for(var/obj/item/item in spot)
			if(amas_outgoing_freight(item))
				return TRUE
	return FALSE

/// A request against an empty Cargo account needs the shuttle here to raise funds.
/proc/amas_waiting_for_export_income()
	for(var/datum/supply_order/request as anything in SSshuttle.request_list)
		if(request.pack && !request.paying_account && !(request.pack.order_flags & (ORDER_CONTRABAND | ORDER_EMAG_ONLY)) && !amas_request_approvable(request))
			return TRUE
	return FALSE

/proc/amas_supply_shuttle_action(obj/machinery/computer/cargo/console)
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	if(isnull(shuttle) || SSshuttle.supply_blocked || shuttle.mode != SHUTTLE_IDLE || !shuttle.canMove())
		return null
	if(!amas_supply_shuttle_home(console))
		return (length(SSshuttle.shopping_list) || SSamas.return_after_sale || amas_waiting_for_export_income()) ? "call" : null
	if(!length(SSshuttle.shopping_list))
		if(!amas_has_exports(shuttle))
			SSamas.exports_ready_at = 0
			return null
		// Give the bay crew time to batch exports. Paid orders always go immediately.
		if(!SSamas.exports_ready_at)
			SSamas.exports_ready_at = world.time + 45 SECONDS
		if(world.time < SSamas.exports_ready_at)
			return null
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
	if(!length(SSshuttle.request_list) && !length(SSshuttle.shopping_list) && !SSamas.return_after_sale && !(amas_supply_shuttle_ready() && amas_has_exports(SSshuttle.supply)))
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
		console.print_supply_requisition()
		SSshuttle.moveShuttle(console.cargo_shuttle, console.docking_home, TRUE)
		SSamas.return_after_sale = FALSE
		console.say("The supply shuttle has been called and will arrive in [SSshuttle.supply.timeLeft(600)] minute\s.")
		brain?.log_activity("Called the supply shuttle in for [length(SSshuttle.shopping_list)] order\s.")
		worker.investigate_log("called the supply shuttle (AMAS).", INVESTIGATE_CARGO)
	else if(action == "send")
		// Every cargo blast door shut before it goes. One that is not holds it for now.
		if(!amas_shut_supply_blast_doors(worker, brain) || !SSshuttle.supply.canMove())
			target = null
			return
		SSamas.return_after_sale = amas_has_exports(SSshuttle.supply)
		SSamas.exports_ready_at = 0
		SSshuttle.moveShuttle(console.cargo_shuttle, console.docking_away, TRUE)
		console.say("The supply shuttle is departing.")
		brain?.log_activity("Sent the supply shuttle out to fetch [length(SSshuttle.shopping_list)] order\s.")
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
	if(SSshuttle.supply.mode != SHUTTLE_IDLE || amas_freight_moving(candidate) || amas_outgoing_crate(candidate))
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

/// Ignore equipment in use, private orders and items fastened to the shuttle.
/proc/amas_loose_freight(obj/item/item)
	return istype(item) && isturf(item.loc) && !item.anchored && !item.pulledby && !item.invisibility && !istype(item, /obj/item/storage/lockbox/order) && !HAS_TRAIT(item, TRAIT_NODROP)

/// CentCom deliberately hides manifest payouts from scanners. Stamped paperwork stays aboard.
/proc/amas_outgoing_freight(obj/item/item)
	if(!amas_loose_freight(item))
		return FALSE
	var/obj/item/paper/fluff/jobs/cargo/manifest/form = item
	if(istype(form))
		return form.is_approved() || form.is_denied()
	return amas_sale_value(item) > 0

/// Use the station's exporter in appraisal mode. Never count the sale of a container as consent to sell its contents.
/proc/amas_sale_value(obj/item/item)
	if(HAS_TRAIT(item, TRAIT_BANNED_FROM_CARGO_SHUTTLE) || is_type_in_typecache(item, GLOB.blacklisted_cargo_types) || length(item.contents))
		return 0
	var/datum/export_report/report = export_single_item(item, delete_unsold = FALSE, dry_run = TRUE)
	var/value = 0
	if(report.all_contents_scannable)
		for(var/key in report.total_value)
			value += report.total_value[key]
	qdel(report)
	return value

/// Do not send a scavenger out while an order needs approval, transit or a handoff.
/datum/controller/subsystem/amas
	var/next_bay_check = 0
	var/bay_waiting = FALSE

/proc/amas_cargo_quiet()
	if(length(SSshuttle.shopping_list) || length(amas_requests_to_approve()) || length(GLOB.amas.deliveries) || (SSshuttle.supply && SSshuttle.supply.mode != SHUTTLE_IDLE))
		return FALSE
	// Count arrived orders as well, even below the staffing watchdog's threshold.
	if(world.time >= SSamas.next_bay_check)
		SSamas.next_bay_check = world.time + 5 SECONDS
		SSamas.bay_waiting = amas_bay_has_orders()
	return !SSamas.bay_waiting

/proc/amas_bay_has_orders()
	for(var/obj/item/storage/lockbox/order/box as anything in GLOB.amas.private_orders)
		if(isturf(box.loc) && amas_in_cargo_bay(box))
			return TRUE
	for(var/z_level in SSmapping.levels_by_trait(ZTRAIT_STATION))
		for(var/obj/structure/closet/crate/crate as anything in amas_cargo_bay_crates(z_level))
			if(amas_crate_needs_delivery(crate))
				return TRUE
	return FALSE

/datum/amas_brain/cargo
	var/next_salvage_scan = 0
	var/maint_room_index = 1
	var/maint_tile_index = 1
	var/list/maint_finds = list()

/// Check a bounded slice of maintenance per visit. Keep only this scan's candidates, shared by both idle tasks.
/datum/amas_brain/cargo/proc/scan_maintenance()
	if(world.time < next_salvage_scan)
		return maint_finds
	next_salvage_scan = world.time + 10 SECONDS
	maint_finds = list()
	var/budget = 120
	var/rooms_left = length(GLOB.areas)
	while(rooms_left-- > 0 && budget > 0)
		if(maint_room_index > length(GLOB.areas))
			maint_room_index = 1
			maint_tile_index = 1
		var/area/place = GLOB.areas[maint_room_index]
		if(istype(place, /area/station/maintenance))
			var/list/tiles = place.get_turfs_by_zlevel(body.z)
			while(maint_tile_index <= length(tiles) && budget > 0)
				var/turf/spot = tiles[maint_tile_index++]
				budget--
				if(!isopenturf(spot) || (locate(/obj/structure/table) in spot) || (locate(/obj/structure/rack) in spot))
					continue
				for(var/obj/structure/closet/crate/box in spot)
					if(!box.anchored && !box.locked && amas_crate_empty(box))
						maint_finds += WEAKREF(box)
				for(var/obj/item/item in spot)
					if(amas_loose_freight(item) && amas_sale_value(item) > 0)
						maint_finds += WEAKREF(item)
			if(maint_tile_index <= length(tiles))
				break
		maint_tile_index = 1
		maint_room_index++
	return maint_finds

/datum/amas_task/export_empty_crate/maintenance
	name = "Recovering an empty maintenance crate"

/datum/amas_task/export_empty_crate/maintenance/get_candidates()
	. = list()
	var/datum/amas_brain/cargo/tech = brain
	if(!istype(tech) || !amas_cargo_quiet() || !amas_supply_shuttle_ready())
		return
	for(var/datum/weakref/key as anything in tech.scan_maintenance())
		var/obj/structure/closet/crate/box = key.resolve()
		if(istype(box) && !box.locked && istype(get_area(box), /area/station/maintenance) && isnull(GLOB.amas.shipped_crates[key]))
			. += box

/datum/amas_task/export_empty_crate/maintenance/still_needed()
	return amas_cargo_quiet() && ..()

/datum/amas_task/clear_supply_floor
	name = "Removing unsellable freight"
	continuous = TRUE
	steps_count_as_progress = TRUE
	work_time = 1 SECONDS
	var/obj/item/freight

/datum/amas_task/clear_supply_floor/get_candidates()
	if(!amas_supply_shuttle_ready())
		return list()
	return amas_supply_shuttle_cargo()

/datum/amas_task/clear_supply_floor/needs_job(atom/candidate)
	return isitem(candidate) && amas_loose_freight(candidate) && !amas_freight_moving(candidate) && istype(get_area(candidate), /area/shuttle/supply) && amas_supply_shuttle_ready() && !amas_outgoing_freight(candidate)

/datum/amas_task/clear_supply_floor/salvage
	name = "Collecting valuables in maintenance"

/datum/amas_task/clear_supply_floor/salvage/get_candidates()
	. = list()
	var/datum/amas_brain/cargo/tech = brain
	if(!istype(tech) || !amas_supply_shuttle_ready() || !amas_cargo_quiet())
		return
	for(var/datum/weakref/key as anything in tech.scan_maintenance())
		var/obj/item/item = key.resolve()
		if(istype(item))
			. += item

/datum/amas_task/clear_supply_floor/salvage/needs_job(obj/item/candidate)
	return amas_cargo_quiet() && amas_loose_freight(candidate) && istype(get_area(candidate), /area/station/maintenance) && amas_sale_value(candidate) > 0

/// Carry appraised salvage straight to an export tile. Drop it safely if the shuttle moves.
/datum/amas_task/clear_supply_floor/salvage/find_table()
	if(amas_supply_shuttle_ready() && SSshuttle.supply.z == brain.body.z)
		var/turf/deck = amas_supply_shuttle_spot(brain.body)
		if(deck)
			return deck
	return ..()

/datum/amas_task/clear_supply_floor/salvage/still_needed()
	if(!freight || !istype(get_area(target), /area/shuttle/supply))
		return ..()
	return !QDELETED(freight) && freight.loc == brain.body && amas_supply_shuttle_ready() && istype(get_area(target), /area/shuttle/supply) && amas_sale_value(freight) > 0

/datum/amas_task/clear_supply_floor/salvage/describe()
	return freight ? "loading [freight] for export" : "collecting [target] in maintenance"

/// Leave the lobby for private orders and keep the mail and conveyor lines clear.
/datum/amas_task/clear_supply_floor/proc/find_table()
	var/turf/best
	var/best_score = INFINITY
	for(var/area/station/cargo/place in GLOB.areas)
		if(!(place.type in list(/area/station/cargo, /area/station/cargo/storage, /area/station/cargo/warehouse, /area/station/cargo/office, /area/station/cargo/lower)))
			continue
		for(var/turf/spot as anything in place.get_turfs_by_zlevel(brain.body.z))
			if(!(locate(/obj/structure/table) in spot) || (locate(/obj/machinery) in spot) || !brain.is_reachable(spot) || brain.in_danger_zone(spot))
				continue
			var/count = 0
			for(var/obj/item/other in spot)
				count++
			var/score = count * 1000 + get_dist(spot, brain.body)
			if(count < 6 && score < best_score)
				best = spot
				best_score = score
	return best

/datum/amas_task/clear_supply_floor/still_needed()
	if(QDELETED(target))
		return FALSE
	if(freight)
		return !QDELETED(freight) && freight.loc == brain.body && (locate(/obj/structure/table) in target)
	return needs_job(target)

/datum/amas_task/clear_supply_floor/do_job(mob/living/worker)
	if(!still_needed() || !worker.Adjacent(target))
		return
	if(!freight)
		var/turf/table = find_table()
		if(!table || !brain.take_supply(target))
			brain.skip_until[REF(target)] = world.time + 1 MINUTES
			target = null
			return
		freight = target
		target = table
		return
	if(iscyborg(worker))
		freight.forceMove(target)
	else
		worker.transferItemToLoc(freight, target)
	if(freight.loc == target)
		brain.log_activity("Placed [freight] in [get_area_name(target, TRUE)].")
		freight = null
	target = null

/datum/amas_task/clear_supply_floor/describe()
	return freight ? "bringing [freight] to a Cargo table" : ..()

/datum/amas_task/clear_supply_floor/on_end(mob/living/worker)
	if(!QDELETED(freight) && worker && freight.loc == worker)
		if(iscyborg(worker))
			freight.forceMove(get_turf(worker))
		else
			worker.dropItemToGround(freight)
	freight = null

/// Crew loading empty crates by belt should not have to fight the unloading crew.
/proc/amas_outgoing_crate(obj/structure/closet/crate/box)
	if(!istype(box) || !isturf(box.loc) || !amas_crate_empty(box))
		return FALSE
	if(GLOB.amas.export_crates[box])
		return TRUE
	// An empty crate on a belt or already aboard the shuttle is going out, whoever put it there. Unloading it would only
	// have someone carry it back on.
	if(amas_crate_needs_delivery(box))
		return FALSE
	return (locate(/obj/machinery/conveyor) in box.loc) || istype(get_area(box), /area/shuttle/supply)

/**
 * Leave freight on a running line to the operator, while the line can move it. Follows the line ahead of the freight:
 * a closed door, a wall, or anything else solid in the way that is not more freight on the belt means the queue is
 * stuck, and the crew deals with it by hand. A queue longer than any cargo line is stuck too.
 */
/proc/amas_freight_moving(atom/freight)
	if(!isturf(freight?.loc))
		return FALSE
	var/turf/spot = freight.loc
	for(var/i in 1 to AMAS_FREIGHT_QUEUE_LIMIT)
		var/obj/machinery/conveyor/belt = locate() in spot
		if(!belt?.operating || !belt.movedir)
			return FALSE
		var/turf/ahead = get_step(spot, belt.movedir)
		if(isnull(ahead) || isclosedturf(ahead))
			return FALSE
		var/more_freight = FALSE
		for(var/atom/movable/thing as anything in ahead)
			if(!thing.density || thing == freight)
				continue
			if(istype(thing, /obj/structure/closet) && !thing.anchored)
				more_freight = TRUE
				continue
			// A closed door, a machine, a person or anything else solid stops the line
			return FALSE
		if(!more_freight)
			return TRUE
		spot = ahead
	return FALSE

/// Route around the hold from the infeed to the outfeed. Keep the central aisle and the
/// route to the delivery pads clear. Both ports must face the same quay. No guesses across missing floor.
/proc/amas_freight_lane(list/deck, turf/inlet, turf/outlet, inward)
	if(!inlet || !outlet || !(inward in GLOB.cardinals))
		return
	var/across = get_dir(inlet, outlet)
	if(!(across in GLOB.cardinals) || across == inward || across == REVERSE_DIR(inward) || get_dist(inlet, outlet) < 3)
		return
	var/turf/start = get_step(inlet, inward)
	var/turf/end = get_step(outlet, inward)
	if(!(start in deck) || !(end in deck))
		return
	var/turf/low = get_step(start, REVERSE_DIR(across))
	var/turf/high = get_step(end, across)
	if(get_step(high, across) in deck)
		high = get_step(high, across)
	var/turf/far_low = low
	var/turf/far_high = high
	while((get_step(far_low, inward) in deck) && (get_step(far_high, inward) in deck) && get_dist(low, far_low) < 6)
		far_low = get_step(far_low, inward)
		far_high = get_step(far_high, inward)
	if(get_dist(low, far_low) < 2)
		return
	var/list/path = list(start)
	var/turf/here = start
	for(var/turf/corner as anything in list(low, far_low, far_high, high, end))
		while(here != corner)
			here = get_step(here, get_dir(here, corner))
			if(!(here in deck) || (here in path) || length(path) >= 24)
				return
			path += here
	return path

/// Marked pads just outside the long loading run feed into it, without turning the whole hold into belts.
/proc/amas_freight_feeders(list/deck, list/path, turf/inlet, turf/outlet)
	var/list/feeders = list()
	var/across = get_dir(inlet, outlet)
	for(var/turf/tile as anything in path)
		if(!(get_step(tile, REVERSE_DIR(across)) in path) && !(get_step(tile, across) in path))
			var/turf/pad = get_step(tile, REVERSE_DIR(across))
			if((pad in deck) && amas_bay_marking(pad) > 0)
				feeders[pad] = across
	return feeders

/// The inherited corner sprite faces a quarter turn counterclockwise from its two ports. Check actual travel in both directions.
/proc/amas_align_freight_belt(obj/machinery/conveyor/belt, back, ahead)
	belt.inverted = FALSE
	belt.flipped = FALSE
	belt.setDir(back == REVERSE_DIR(ahead) ? ahead : turn(back | ahead, 90))
	belt.update_move_direction()
	if(belt.forwards != ahead)
		belt.flipped = TRUE
		belt.update_move_direction()
	return belt.forwards == ahead && belt.backwards == back

/// The shuttle prefixes its blast door and button IDs on initialization. Restore only a
/// matched factory pair at this berth. Do not cycle doors or touch custom controllers.
/proc/amas_match_freight_button(obj/machinery/button/button, obj/machinery/door/poddoor/door, channel, prefix)
	var/obj/item/assembly/control/blast_door/control = button?.device
	if(!istype(control) || button.panel_open || !door || door.id != "[prefix]_[channel]" || button.id != door.id || control.id != door.id)
		return FALSE
	for(var/obj/machinery/button/other in range(6, button))
		var/obj/item/assembly/control/blast_door/peer = other.device
		if(other.panel_open || other.id != channel || !istype(peer) || peer.id != channel || !amas_in_cargo_bay(other) || istype(get_area(other), /area/shuttle))
			continue
		door.id = channel
		button.id = channel
		button.setup_device()
		return TRUE
	return FALSE

/datum/amas_task/fit_supply_lane
	name = "Fitting the cargo shuttle conveyors"
	work_time = 1 SECONDS
	// The whole line in one go, belt after belt, instead of one belt and off the shuttle. Snapshot 81: the cargo borg
	// laid a single belt, walked out, and came back for the next one later.
	continuous = TRUE
	steps_count_as_progress = TRUE
	var/back
	var/ahead
	var/channel
	var/obj/machinery/door/poddoor/port_door
	var/list/cost

/datum/amas_task/fit_supply_lane/Destroy()
	port_door = null
	return ..()

/datum/controller/subsystem/amas
	var/next_lane_check = 0

/datum/amas_task/fit_supply_lane/get_candidates()
	. = list()
	if(world.time < SSamas.next_lane_check || !amas_supply_shuttle_ready() || !amas_cargo_quiet())
		return
	SSamas.next_lane_check = world.time + 20 SECONDS
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	var/list/deck = list()
	var/obj/machinery/conveyor/inlet
	var/obj/machinery/conveyor/outlet
	var/list/buttons = list()
	channel = "amas_lane_[REF(shuttle)]"
	for(var/turf/open/floor/tile in shuttle.return_turfs())
		if(locate(/obj/structure/closet) in tile)
			return
		for(var/mob/living/occupant in tile)
			if(occupant != brain.body)
				return
		for(var/obj/machinery/button/door/button in tile)
			buttons += button
		var/obj/machinery/conveyor/belt = locate() in tile
		// Freight on a running belt is the operator's: wait for it. A running belt alone is fine, since the borgs keep
		// the bay's belts running (Aeri), and the shuttle's own loading belts share their switch.
		if(belt?.operating && ((locate(/obj/structure/closet) in tile) || (locate(/obj/item) in tile)))
			return
		if(belt?.id == "cargoload")
			inlet = belt
		else if(belt?.id == "cargounload")
			outlet = belt
		else if(!tile.is_blocked_turf(TRUE) && !(locate(/obj/machinery/door) in tile))
			deck += tile
	if(!inlet || !outlet || inlet.forwards != REVERSE_DIR(outlet.forwards))
		return
	var/list/path = amas_freight_lane(deck, inlet.loc, outlet.loc, inlet.forwards)
	if(!length(path))
		return
	var/turf/panel
	var/turf/missing
	var/remaining = 0
	var/installed = FALSE
	for(var/obj/machinery/button/door/button as anything in buttons)
		if(button.id == "cargoload" || button.id == "[shuttle.shuttle_id]_cargoload")
			panel = get_turf(button)
	if(!panel || (panel in path))
		return
	for(var/obj/machinery/conveyor_switch/lever in panel)
		if(lever.id != channel || lever.position)
			return
		installed = TRUE
	var/list/feeders = amas_freight_feeders(deck, path, inlet.loc, outlet.loc)
	var/list/segments = path.Copy()
	for(var/turf/pad as anything in feeders)
		segments += pad
	for(var/i in 1 to length(segments))
		var/turf/tile = segments[i]
		var/obj/machinery/conveyor/belt = locate() in tile
		if(belt && belt.id != channel)
			return
		if(!belt)
			remaining++
		var/to_dir = feeders[tile]
		var/from_dir
		if(to_dir)
			from_dir = REVERSE_DIR(to_dir)
		else
			from_dir = get_dir(tile, i == 1 ? get_turf(inlet) : path[i - 1])
			to_dir = get_dir(tile, i == length(path) ? get_turf(outlet) : path[i + 1])
		if(!missing && (!belt || belt.forwards != to_dir || belt.backwards != from_dir))
			missing = tile
			back = from_dir
			ahead = to_dir
			cost = belt ? null : list(/datum/material/iron = 1.5 * SHEET_MATERIAL_AMOUNT)
	var/list/budget = list(/datum/material/iron = remaining * 1.5 * SHEET_MATERIAL_AMOUNT)
	if(!installed)
		budget[/datum/material/iron] += 4.5 * SMALL_MATERIAL_AMOUNT
		budget[/datum/material/glass] = 2 * SMALL_MATERIAL_AMOUNT
	if((remaining || !installed) && !amas_silo_has(budget))
		return
	// The lane's own switch stays off until the lane is finished, so a half-built line never runs
	SSamas.supply_lane_ready = installed && !missing
	if(missing)
		. += missing
	else if(!installed)
		cost = budget
		. += panel
	else
		for(var/obj/machinery/button/door/button as anything in buttons)
			for(var/obj/machinery/conveyor/port as anything in list(inlet, outlet))
				if(button.id != "[shuttle.shuttle_id]_[port.id]" || brain.skip_until[REF(button)] > world.time)
					continue
				port_door = locate() in port.loc
				if(port_door && port_door.id == button.id)
					channel = port.id
					. += button
					break
			if(length(.))
				break
	if(length(.))
		SSamas.next_lane_check = world.time + 1 SECONDS

/datum/amas_task/fit_supply_lane/needs_job(atom/candidate)
	if(!amas_supply_shuttle_ready() || !amas_cargo_quiet() || !istype(get_area(candidate), /area/shuttle/supply))
		return FALSE
	if(port_door)
		return !QDELETED(port_door) && port_door.z == candidate.z
	var/turf/spot = candidate
	if(!isturf(spot) || spot.is_blocked_turf(TRUE) || (locate(/obj/structure/closet) in spot))
		return FALSE
	var/obj/machinery/conveyor/belt = locate() in candidate
	if(!ahead)
		return !belt && !(locate(/obj/machinery/conveyor_switch) in candidate)
	return cost ? !belt : belt && !belt.operating && belt.id == channel

/datum/amas_task/fit_supply_lane/do_job(mob/living/worker)
	if(!still_needed())
		return
	if(port_door)
		if(!amas_match_freight_button(target, port_door, channel, SSshuttle.supply.shuttle_id))
			brain.skip_until[REF(target)] = world.time + 2 MINUTES
			target = null
			return
		worker.visible_message(span_notice("[worker] synchronizes the cargo door controls."))
		next_piece()
		return
	if(cost && !amas_silo_pay(cost, ahead ? "a shuttle conveyor" : "a shuttle conveyor switch", worker))
		target = null
		return
	if(!ahead)
		new /obj/machinery/conveyor_switch(target, channel)
		worker.visible_message(span_notice("[worker] installs a conveyor switch beside the door controls."))
		next_piece()
		return
	var/obj/machinery/conveyor/belt = locate() in target
	if(!belt)
		belt = new(target, ahead, channel)
	if(!amas_align_freight_belt(belt, back, ahead))
		brain.log_activity("Could not align the freight belt at [AREACOORD(target)].")
		target = null
		return
	worker.visible_message(span_notice("[worker] fits [belt] into the freight line."))
	next_piece()

/// Moves straight on to the next missing piece of the line, or ends the job when the line is done
/datum/amas_task/fit_supply_lane/proc/next_piece()
	port_door = null
	back = null
	ahead = null
	cost = null
	SSamas.next_lane_check = 0
	var/list/pieces = get_candidates()
	target = length(pieces) ? pieces[1] : null

/// Inspect the attached paperwork before a MULE can take the shipment away.
/datum/amas_task/check_manifest
	name = "Checking the shipping manifest"
	work_time = 2 SECONDS

/datum/amas_task/check_manifest/get_candidates()
	. = list()
	if(!amas_supply_shuttle_ready())
		return
	for(var/turf/spot as anything in SSshuttle.supply.return_turfs())
		for(var/obj/structure/closet/crate/box in spot)
			if(box.manifest)
				. += box

/datum/amas_task/check_manifest/needs_job(obj/structure/closet/crate/box)
	if(!istype(box) || box.pulledby || !isturf(box.loc) || !istype(get_area(box), /area/shuttle/supply) || !amas_supply_shuttle_ready())
		return FALSE
	var/obj/item/paper/fluff/jobs/cargo/manifest/form = box.manifest?.resolve()
	return form && form.loc == box && !length(form.stamp_cache)

/datum/amas_task/check_manifest/do_job(mob/living/worker)
	var/obj/structure/closet/crate/box = target
	if(!needs_job(box) || !worker.Adjacent(box))
		return
	var/obj/item/paper/fluff/jobs/cargo/manifest/form = box.manifest.resolve()
	if(!box.tear_manifest(null))
		return
	var/reject = !!form.errors
	if(prob(5))
		reject = !reject
	form.add_stamp(reject ? "deny" : "ok", 80, 120, 0, reject ? "stamp-deny" : "stamp-ok")
	brain.log_activity("[reject ? "Denied" : "Approved"] the manifest for [box].")

/// Prefer moving the outer container. Never extract a passenger from a locked crate or drag a player.
/datum/amas_task/clear_departure
	name = "Clearing the cargo shuttle for departure"
	continuous = TRUE
	var/atom/movable/obstacle

/datum/amas_task/clear_departure/get_candidates()
	. = list()
	if(!amas_supply_shuttle_ready() || SSshuttle.supply_blocked)
		return
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	if(!length(SSshuttle.shopping_list) && !amas_has_exports(shuttle))
		return
	var/atom/movable/blocker = shuttle.first_blacklisted_cargo(shuttle.shuttle_areas, brain.body)
	while(blocker && !isturf(blocker.loc))
		blocker = blocker.loc
	if(blocker)
		. += blocker

/datum/amas_task/clear_departure/needs_job(atom/movable/thing)
	if(!istype(thing) || thing.anchored || thing.pulledby || !isturf(thing.loc) || !istype(get_area(thing), /area/shuttle/supply))
		return FALSE
	if(isliving(thing))
		var/mob/living/passenger = thing
		return !passenger.client && !passenger.mind && !passenger.buckled && !SSamas.brain_of(passenger) && !ishuman(passenger) && !iscyborg(passenger) && (!passenger.combat_mode || passenger.has_faction(FACTION_NEUTRAL))
	return isitem(thing) || istype(thing, /obj/structure/closet)

/datum/amas_task/clear_departure/still_needed()
	if(!amas_supply_shuttle_ready() || QDELETED(target))
		return FALSE
	if(!obstacle)
		return needs_job(target) && (target in get_candidates())
	return !QDELETED(obstacle) && brain.body.pulling == obstacle && istype(get_area(obstacle), /area/shuttle/supply)

/datum/amas_task/clear_departure/do_job(mob/living/worker)
	if(!still_needed())
		return
	if(obstacle)
		worker.stop_pulling()
		target = null
		return
	var/turf/bay = amas_bay_drop_spot_anywhere(worker.z, brain)
	if(bay && worker.Adjacent(target))
		worker.start_pulling(target)
		if(worker.pulling == target)
			obstacle = target
			target = bay
			brain.log_activity("Moving [obstacle] off the supply shuttle.")
			return
	brain.skip_until[REF(target)] = world.time + 30 SECONDS
	target = null

/datum/amas_task/clear_departure/on_end(mob/living/worker)
	if(obstacle && worker?.pulling == obstacle)
		worker.stop_pulling()
	obstacle = null

/// The last loader is itself blacklisted. Walk off before running the console.
/datum/amas_task/leave_supply_shuttle
	name = "Stepping off the supply shuttle"

/datum/amas_task/leave_supply_shuttle/pick_target()
	if(!amas_supply_shuttle_ready() || !istype(get_area(brain.body), /area/shuttle/supply) || brain.body.pulling)
		return FALSE
	target = amas_bay_drop_spot_anywhere(brain.body.z, brain)
	return !isnull(target)

/datum/amas_task/leave_supply_shuttle/still_needed()
	return target && amas_supply_shuttle_ready() && istype(get_area(brain.body), /area/shuttle/supply)

/datum/amas_task/leave_supply_shuttle/do_job(mob/living/worker)
	worker.Move(target, get_dir(worker, target))
