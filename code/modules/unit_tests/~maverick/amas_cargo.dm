/// The cargo automaton drags a departmental crate to a free MULEbot, loads it and sends it off
/datum/unit_test/amas_cargo

/datum/unit_test/amas_cargo/Run()
	var/area/storage = GLOB.areas_by_type[/area/station/cargo/storage]
	if(isnull(storage))
		TEST_NOTICE(src, "This map has no cargo storage, so there is nothing to test.")
		return
	// Three free floor tiles in a row: automaton, crate, MULE
	var/turf/automaton_spot
	var/turf/crate_spot
	var/turf/mule_spot
	for(var/turf/open/floor/spot in storage.get_turfs_by_zlevel(storage.z))
		var/turf/open/floor/next = get_step(spot, EAST)
		var/turf/open/floor/last = get_step(next, EAST)
		if(!istype(next) || !istype(last) || get_area(next) != storage || get_area(last) != storage)
			continue
		if(spot.is_blocked_turf(exclude_mobs = TRUE) || next.is_blocked_turf(exclude_mobs = TRUE) || last.is_blocked_turf(exclude_mobs = TRUE))
			continue
		if((locate(/obj/structure) in spot) || (locate(/obj/structure) in next) || (locate(/obj/structure) in last))
			continue
		automaton_spot = spot
		crate_spot = next
		mule_spot = last
		break
	TEST_ASSERT_NOTNULL(automaton_spot, "No free row of three tiles in cargo storage.")

	var/goal = /area/station/medical/medbay
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/medical/medipen_variety]
	var/datum/supply_order/order = new(pack, "Tester", "Medical Doctor", null, "test", null, goal, manifest_can_fail = FALSE)
	var/obj/structure/closet/crate/crate = order.generate(crate_spot)
	allocated += crate
	qdel(order)
	TEST_ASSERT(amas_crate_needs_delivery(crate), "A departmental crate in cargo storage does not count as needing delivery.")

	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, mule_spot)
	TEST_ASSERT_EQUAL(amas_find_free_mule(crate, null), mule, "The free MULE was not found.")
	mule.bot_access_flags |= BOT_COVER_EMAGGED
	TEST_ASSERT(!amas_mule_is_free(mule, null), "An emagged MULE counted as free.")
	mule.bot_access_flags &= ~BOT_COVER_EMAGGED

	var/datum/job/cargo_tech = SSjob.get_job_type(/datum/job/cargo_technician)
	var/mob/living/carbon/human/automaton = create_amas_automaton(automaton_spot, cargo_tech)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/cargo(automaton, automaton_spot, null, cargo_tech)
	var/datum/amas_task/load_mule/task = new(brain)
	task.crate = crate
	task.target = crate

	task.do_job(automaton)
	TEST_ASSERT_EQUAL(automaton.pulling, crate, "The automaton did not start dragging the crate.")
	TEST_ASSERT_EQUAL(task.target, mule, "The automaton is not heading for the MULE.")
	TEST_ASSERT_EQUAL(GLOB.amas.reserved_mules[mule], brain, "The MULE was not reserved.")
	TEST_ASSERT(!amas_mule_is_free(mule, null), "A reserved MULE counted as free for another automaton.")

	task.do_job(automaton)
	TEST_ASSERT_EQUAL(mule.load, crate, "The crate was not loaded onto the MULE.")
	TEST_ASSERT(mule.auto_deliver, "The MULE was not sent off with Auto Deliver.")
	TEST_ASSERT_EQUAL(mule.mode, BOT_DELIVER, "The MULE is not delivering.")
	TEST_ASSERT_NULL(GLOB.amas.reserved_mules[mule], "The MULE reservation was not released.")
	TEST_ASSERT_NULL(automaton.pulling, "The automaton is still dragging something.")

	mule.bot_reset()
	mule.unload(0)
	qdel(task)
	qdel(brain)

	var/obj/item/storage/lockbox/order/order_case = allocate(/obj/item/storage/lockbox/order, crate_spot)
	TEST_ASSERT(order_case in GLOB.amas.private_orders, "A private order lockbox is not tracked.")

/// The cargo automaton approves the crew's requests it can pay for, and works out when to call or send the supply shuttle
/datum/unit_test/amas_cargo_console

/datum/unit_test/amas_cargo_console/Run()
	var/obj/machinery/computer/cargo/console
	for(var/obj/machinery/computer/cargo/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/cargo))
		if(candidate.can_send && candidate.can_approve_requests && is_station_level(candidate.z))
			console = candidate
			break
	if(isnull(console) || isnull(SSshuttle.supply))
		return
	var/list/old_requests = SSshuttle.request_list.Copy()
	var/list/old_shopping = SSshuttle.shopping_list.Copy()
	var/old_blocked = SSshuttle.supply_blocked
	var/datum/bank_account/budget = SSeconomy.get_dep_account(ACCOUNT_CAR)
	var/old_budget = budget.account_balance
	SSshuttle.request_list.Cut()
	SSshuttle.shopping_list.Cut()
	budget.account_balance = 100000

	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/medical/medipen_variety]
	var/datum/supply_order/request = new(pack, "Request Tester", "Assistant", null, "test")
	var/datum/bank_account/broke = new("Broke Tester", player_account = FALSE)
	broke.account_balance = 0
	var/datum/supply_order/unpaid = new(pack, "Broke Tester", "Assistant", null, "test", broke)
	SSshuttle.request_list += request
	SSshuttle.request_list += unpaid
	budget.account_balance = 0
	TEST_ASSERT(amas_waiting_for_export_income(), "An unfunded public order would leave the shuttle at CentCom.")
	TEST_ASSERT(!length(amas_requests_to_approve()), "Cargo tried to spend an empty account.")
	budget.account_balance = 100000
	TEST_ASSERT(!amas_waiting_for_export_income(), "A private buyer short of funds triggered a Cargo export run.")
	TEST_ASSERT(amas_request_approvable(request), "A request the cargo budget covers was not approvable.")
	TEST_ASSERT(!amas_request_approvable(unpaid), "A private request its buyer cannot pay for was approvable.")

	var/datum/job/cargo_tech = SSjob.get_job_type(/datum/job/cargo_technician)
	var/mob/living/carbon/human/automaton = create_amas_automaton(get_step(console, SOUTH) || run_loc_floor_bottom_left, cargo_tech)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/cargo(automaton, get_turf(automaton), null, cargo_tech)
	brain.paused = TRUE
	var/datum/amas_task/run_supply_console/task = new(brain)
	TEST_ASSERT(console in task.get_candidates(), "The supply console was not a candidate with requests waiting.")
	TEST_ASSERT(task.needs_job(console), "The cargo automaton saw nothing to do at the console with a request waiting.")

	// Held at CentCom, so the shuttle goes nowhere during the test
	SSshuttle.supply_blocked = TRUE
	TEST_ASSERT_NULL(amas_supply_shuttle_action(console), "The cargo automaton would move a blocked supply shuttle.")
	task.target = console
	task.do_job(automaton)
	TEST_ASSERT(request in SSshuttle.shopping_list, "The request was not approved.")
	TEST_ASSERT(unpaid in SSshuttle.request_list, "A request nobody can pay for was approved.")
	TEST_ASSERT(!(unpaid in SSshuttle.shopping_list), "A request nobody can pay for went on the order.")

	SSshuttle.supply_blocked = FALSE
	if(SSshuttle.supply.mode == SHUTTLE_IDLE && SSshuttle.supply.canMove())
		var/expected = amas_supply_shuttle_home(console) ? (length(amas_supply_shuttle_cargo()) ? null : "send") : "call"
		TEST_ASSERT_EQUAL(amas_supply_shuttle_action(console), expected, "The cargo automaton would do the wrong thing with the supply shuttle.")
		SSshuttle.shopping_list.Cut()
		TEST_ASSERT_NULL(amas_supply_shuttle_action(console), "The cargo automaton would move the supply shuttle with nothing ordered.")

	qdel(task)
	SSshuttle.request_list = old_requests
	SSshuttle.shopping_list = old_shopping
	SSshuttle.supply_blocked = old_blocked
	budget.account_balance = old_budget

/**
 * A delivery is only done when the crate sits in its room. A MULE that stops with the crate still aboard leaves it
 * stranded, a cargo automaton takes it off and brings it back, and the crate arriving in its room closes the ledger.
 */
/datum/unit_test/amas_cargo_delivery_lifecycle

/datum/unit_test/amas_cargo_delivery_lifecycle/Run()
	var/area/storage = GLOB.areas_by_type[/area/station/cargo/storage]
	var/area/medbay = GLOB.areas_by_type[/area/station/medical/medbay]
	if(isnull(storage) || isnull(medbay))
		TEST_NOTICE(src, "This map has no cargo storage or medbay, so there is nothing to test.")
		return
	var/turf/automaton_spot
	var/turf/crate_spot
	var/turf/mule_spot
	for(var/turf/open/floor/spot in storage.get_turfs_by_zlevel(storage.z))
		var/turf/open/floor/next = get_step(spot, EAST)
		var/turf/open/floor/last = get_step(next, EAST)
		if(!istype(next) || !istype(last) || get_area(next) != storage || get_area(last) != storage)
			continue
		if(spot.is_blocked_turf(exclude_mobs = TRUE) || next.is_blocked_turf(exclude_mobs = TRUE) || last.is_blocked_turf(exclude_mobs = TRUE))
			continue
		if((locate(/obj/structure) in spot) || (locate(/obj/structure) in next) || (locate(/obj/structure) in last))
			continue
		automaton_spot = spot
		crate_spot = next
		mule_spot = last
		break
	TEST_ASSERT_NOTNULL(automaton_spot, "No free row of three tiles in cargo storage.")
	GLOB.amas.deliveries.Cut()

	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/medical/medipen_variety]
	var/datum/supply_order/order = new(pack, "Tester", "Medical Doctor", null, "test", null, /area/station/medical/medbay, manifest_can_fail = FALSE)
	var/obj/structure/closet/crate/crate = order.generate(crate_spot)
	allocated += crate
	qdel(order)
	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, mule_spot)
	mule.load(crate)
	mule.bot_control("auto_deliver", null)
	TEST_ASSERT(mule.auto_deliver, "The test MULE did not start delivering.")
	amas_delivery_sent(crate, mule)
	var/datum/amas_delivery/entry = amas_delivery_of(crate)
	TEST_ASSERT_NOTNULL(entry, "Sending a crate on a MULE did not open a delivery.")
	amas_check_deliveries(force = TRUE)
	TEST_ASSERT_EQUAL(entry.state, AMAS_DELIVERY_SENT, "A crate on a MULE still on its way counted as astray.")

	// The MULE stops with the crate still aboard: handing it over did not deliver it
	mule.bot_reset()
	TEST_ASSERT_EQUAL(mule.load, crate, "The MULE dropped the crate when it stopped.")
	amas_check_deliveries(force = TRUE)
	TEST_ASSERT_EQUAL(entry.state, AMAS_DELIVERY_STRANDED, "A crate left on a stopped MULE was not noticed.")

	var/datum/job/cargo_tech = SSjob.get_job_type(/datum/job/cargo_technician)
	var/mob/living/carbon/human/automaton = create_amas_automaton(automaton_spot, cargo_tech)
	allocated += automaton
	var/datum/amas_brain/cargo/brain = new(automaton, automaton_spot, null, cargo_tech)
	brain.paused = TRUE
	var/datum/amas_task/recover_delivery/task = new(brain)
	TEST_ASSERT(task.needs_job(crate), "A stranded crate on a stopped MULE does not need recovering.")
	TEST_ASSERT(crate in task.get_candidates(), "A stranded crate is not on the recovery list.")
	task.crate = crate
	task.target = mule
	task.do_job(automaton)
	TEST_ASSERT_NULL(mule.load, "The automaton did not take the crate off the MULE.")
	TEST_ASSERT_EQUAL(automaton.pulling, crate, "The automaton is not dragging the stranded crate.")
	var/turf/destination = task.target
	TEST_ASSERT(isturf(destination), "The automaton has nowhere to take the stranded crate.")
	// The automaton drags the crate there, so the crate arrives with it. On a big map the bay's drop spot can be far
	// from where the MULE stopped, and moving only the automaton left the crate behind.
	automaton.forceMove(get_step(destination, WEST) || destination)
	crate.forceMove(get_turf(automaton))
	task.do_job(automaton)
	TEST_ASSERT_EQUAL(entry.state, AMAS_DELIVERY_SENT, "A recovered crate was not put back in line for a MULE.")
	TEST_ASSERT(load_mule_wants(brain, crate), "The MULE loader will not send the recovered crate again.")

	// Arrival closes it
	var/turf/medbay_floor
	for(var/turf/open/floor/spot in medbay.get_turfs_by_zlevel(medbay.z))
		if(!spot.is_blocked_turf(exclude_mobs = TRUE))
			medbay_floor = spot
			break
	crate.forceMove(medbay_floor)
	amas_check_deliveries(force = TRUE)
	TEST_ASSERT_NULL(amas_delivery_of(crate), "A crate in its room did not close its delivery.")
	qdel(task)

	// Emptied, it goes back for export once it has sat a while
	crate.open(automaton, force = TRUE)
	TEST_ASSERT(!amas_crate_empty(crate), "An open crate with its medipens beside it counts as empty.")
	// Medbay takes its things, and only the crate and its manifest are left
	for(var/obj/item/taken in get_turf(crate))
		if(!istype(taken, /obj/item/paper/fluff/jobs/cargo/manifest))
			qdel(taken)
	TEST_ASSERT(amas_crate_empty(crate), "An open crate with nothing left beside it did not count as empty.")
	var/datum/amas_task/export_empty_crate/export = new(brain)
	TEST_ASSERT(export.needs_job(crate), "An empty shipped crate is not up for export.")
	qdel(export)

/// Whether the MULE loader would pick a crate up
/proc/load_mule_wants(datum/amas_brain/brain, obj/structure/closet/crate/crate)
	var/datum/amas_task/load_mule/loader = new(brain)
	. = loader.needs_job(crate)
	qdel(loader)

/// A cargo tech switches on a MULEbot that starts the shift switched off, so crates can ship
/datum/unit_test/amas_cargo_switches_on_mule

/datum/unit_test/amas_cargo_switches_on_mule/Run()
	var/mob/living/basic/bot/mulebot/custom/mule
	for(var/mob/living/basic/bot/mulebot/custom/candidate in GLOB.bots_list)
		if(amas_in_cargo_bay(candidate))
			mule = candidate
			break
	if(isnull(mule))
		TEST_NOTICE(src, "This map has no MULEbot in its cargo bay.")
		return
	var/was_on = mule.bot_mode_flags & BOT_MODE_ON
	mule.turn_off()
	var/datum/job/cargo_job = SSjob.get_job_type(/datum/job/cargo_technician)
	var/mob/living/carbon/human/tech = create_amas_automaton(run_loc_floor_bottom_left, cargo_job)
	allocated += tech
	var/datum/amas_brain/brain = new /datum/amas_brain/cargo(tech, run_loc_floor_bottom_left, null, cargo_job)
	brain.paused = TRUE
	var/datum/amas_task/switch_on_mule/switch_on = new(brain)
	TEST_ASSERT(switch_on.needs_job(mule), "A cargo tech would leave a MULEbot in the bay switched off.")
	switch_on.target = mule
	switch_on.do_job(tech)
	TEST_ASSERT(mule.bot_mode_flags & BOT_MODE_ON, "The cargo tech did not switch the MULEbot on.")
	TEST_ASSERT(!switch_on.needs_job(mule), "A cargo tech would switch on a MULEbot that is already on.")
	if(!was_on)
		mule.turn_off()
	qdel(switch_on)
	qdel(brain)

/// The cargo cyborg comes as a cargo model and does the cargo work it has the hands for
/datum/unit_test/amas_cargo_unit

/datum/unit_test/amas_cargo_unit/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/cargo, run_loc_floor_bottom_left)
	sleep(1)
	TEST_ASSERT(istype(unit.model, /obj/item/robot_model/cargo), "The cargo cyborg came as [unit.model?.type], not a cargo model.")
	var/datum/amas_brain/cargo/unit/brain = new(unit, run_loc_floor_bottom_left, null)
	brain.paused = TRUE
	TEST_ASSERT(!(/datum/amas_task/private_order_to_lobby in brain.task_types), "The cargo cyborg tries to carry lockboxes it has no hands for.")
	TEST_ASSERT(/datum/amas_task/load_mule in brain.task_types, "The cargo cyborg does not load MULEs.")
	var/datum/amas_watchdog/logistics/logistics = SSamas.watchdogs[/datum/amas_watchdog/logistics]
	TEST_ASSERT_EQUAL(logistics.dispatch_unit_model, /mob/living/silicon/robot/model/cargo, "Logistics never sends a cargo cyborg.")
	qdel(brain)

/// An open crate with someone's gear on its tile is not empty: closing it would sweep the gear up and sell it
/datum/unit_test/amas_cargo_open_crate_gear

/datum/unit_test/amas_cargo_open_crate_gear/Run()
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, run_loc_floor_bottom_left)
	crate.open()
	TEST_ASSERT(amas_crate_empty(crate), "An open crate on a clear tile does not count as empty.")
	var/obj/item/crowbar/gear = allocate(/obj/item/crowbar, run_loc_floor_bottom_left)
	TEST_ASSERT(!amas_crate_empty(crate), "An open crate with gear on its tile counts as empty.")

	// The gear turns up after the crate was picked: closing it sweeps the gear in, so the tech opens it again and leaves it
	var/mob/living/carbon/human/tech = create_amas_automaton(run_loc_floor_bottom_left, SSjob.get_job_type(/datum/job/cargo_technician))
	allocated += tech
	var/datum/amas_brain/cargo/brain = new(tech, run_loc_floor_bottom_left, null)
	brain.paused = TRUE
	var/datum/amas_task/export_empty_crate/task = new(brain)
	task.crate = crate
	task.target = crate
	task.do_job(tech)
	TEST_ASSERT(crate.opened, "The tech closed the crate on the gear and kept it closed.")
	TEST_ASSERT_EQUAL(gear.loc, run_loc_floor_bottom_left, "The gear ended up in the crate.")
	TEST_ASSERT(tech.pulling != crate, "The tech took the crate away with the gear.")
	TEST_ASSERT_NULL(task.target, "The tech carried on with the export.")

	// Something put in on the way stops it short of the shuttle
	qdel(gear)
	crate.close()
	new /obj/item/wrench(crate)
	TEST_ASSERT(!amas_crate_empty(crate), "A closed crate with a wrench inside counts as empty.")
	qdel(task)
	qdel(brain)

/// An order bought with an account cannot be sold until its buyer opens it, and can afterwards
/datum/unit_test/amas_unopened_orders

/datum/unit_test/amas_unopened_orders/Run()
	var/datum/bank_account/account = new("Test Buyer", SSjob.get_job_type(/datum/job/assistant), 1, FALSE)
	var/obj/item/storage/lockbox/order/box = allocate(/obj/item/storage/lockbox/order, run_loc_floor_bottom_left, account)
	TEST_ASSERT(HAS_TRAIT(box, TRAIT_BANNED_FROM_CARGO_SHUTTLE), "An unopened order lockbox can go on the cargo shuttle.")
	if(!box.atom_storage.locked)
		box.atom_storage.set_locked(STORAGE_FULLY_LOCKED)
	box.toggle_locked(null)
	TEST_ASSERT(!HAS_TRAIT(box, TRAIT_BANNED_FROM_CARGO_SHUTTLE), "An unlocked order lockbox still cannot be sold.")

	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, run_loc_floor_bottom_left)
	crate.AddComponent(/datum/component/locked_to_account, account)
	TEST_ASSERT(HAS_TRAIT(crate, TRAIT_BANNED_FROM_CARGO_SHUTTLE), "An unopened crate order can go on the cargo shuttle.")
	TEST_ASSERT(!amas_crate_empty(crate), "AMAS would export an unopened crate order.")
	// Everyone stands beside the crate, not on it, so closing it does not sweep them in
	var/turf/beside = get_step(run_loc_floor_bottom_left, EAST)
	var/mob/living/carbon/human/consistent/stranger = allocate(/mob/living/carbon/human/consistent, beside)
	crate.open(stranger, force = TRUE)
	TEST_ASSERT(HAS_TRAIT(crate, TRAIT_BANNED_FROM_CARGO_SHUTTLE), "Someone other than the buyer opening the crate made it sellable.")
	crate.close()
	TEST_ASSERT(!crate.opened, "The crate would not close again for the test.")
	var/mob/living/carbon/human/consistent/buyer = allocate(/mob/living/carbon/human/consistent, beside)
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced)
	card.registered_account = account
	buyer.put_in_hands(card)
	crate.open(buyer)
	TEST_ASSERT(crate.opened, "The buyer could not open their own crate.")
	TEST_ASSERT(!HAS_TRAIT(crate, TRAIT_BANNED_FROM_CARGO_SHUTTLE), "The crate still cannot be sold after its buyer opened it. Lock still on: [!!crate.GetComponent(/datum/component/locked_to_account)]. Sources: [json_encode(GET_TRAIT_SOURCES(crate, TRAIT_BANNED_FROM_CARGO_SHUTTLE))]")

/// Cargo opens a mail crate and loads its letters into the mail sorter
/datum/unit_test/amas_cargo_sorts_mail

/datum/unit_test/amas_cargo_sorts_mail/Run()
	var/turf/sorter_spot = locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/machinery/mailsorter/sorter = allocate(/obj/machinery/mailsorter, sorter_spot)
	var/obj/structure/closet/crate/mail/crate = allocate(/obj/structure/closet/crate/mail, run_loc_floor_bottom_left)
	for(var/i in 1 to 3)
		new /obj/item/mail(crate)
	// The unit stands beside the crate, the way it walks up to one
	var/turf/beside = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/cargo, beside)
	sleep(1)
	var/datum/amas_brain/cargo/unit/brain = new(unit, beside, null)
	brain.paused = TRUE
	var/datum/amas_task/sort_mail/task = new(brain)
	TEST_ASSERT_EQUAL(amas_mail_sorter(unit.z), sorter, "The unit does not see the mail sorter.")
	TEST_ASSERT(task.needs_job(crate), "A mail crate full of letters does not need sorting.")
	task.target = crate
	task.do_job(unit)
	TEST_ASSERT(crate.opened, "The unit did not open the mail crate.")
	TEST_ASSERT_EQUAL(task.target, sorter, "The unit does not take the letters to the sorter.")
	task.do_job(unit)
	TEST_ASSERT_EQUAL(length(sorter.mail_list), 3, "Not every letter went into the sorter.")
	TEST_ASSERT(!task.needs_job(crate), "An emptied mail crate still needs sorting.")
	qdel(task)
	qdel(brain)

/// A free departmental order follows its real crate. A player order never creates a receiving ticket.
/datum/unit_test/amas_receiving
	var/list/old_areas = list()
	var/list/old_types = list()
	var/datum/weakref/receipt_key

/datum/unit_test/amas_receiving/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/landing = get_step(start, EAST)
	var/turf/shelf = get_step(start, NORTH)
	var/turf/pickup = locate(start.x + 3, start.y, start.z)
	var/area/room = GLOB.areas_by_type[/area/station/service/janitor] || new /area/station/service/janitor
	var/area/hall = GLOB.areas_by_type[/area/station/hallway/primary/central] || new /area/station/hallway/primary/central
	for(var/turf/spot as anything in list(start, landing, shelf, pickup))
		old_areas[spot] = spot.loc
		set_turf_to_area(spot, spot == pickup ? hall : room)
	old_types[pickup] = pickup.type
	pickup = pickup.ChangeTurf(/turf/open/floor/iron)
	allocate(/obj/structure/rack, shelf)
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/service/lightbulbs]
	TEST_ASSERT_EQUAL(amas_supply_need(pack.contains, list()), 1, "Empty stock did not count as a shortage.")
	TEST_ASSERT_EQUAL(amas_supply_need(pack.contains, pack.contains), 0, "A stocked department wants the same pack again.")
	var/datum/supply_order/order = new(pack, "Test", "Janitor", null, "Departmental Order", null, room.type, manifest_can_fail = FALSE)
	var/obj/structure/closet/crate/private_box = order.generate(locate(start.x + 4, start.y + 3, start.z))
	allocated += private_box
	TEST_ASSERT_NULL(SSamas.receiving[WEAKREF(private_box)], "A crew purchase was claimed by AMAS.")
	qdel(private_box)
	order.amas_department = DEPARTMENT_SERVICE
	var/obj/structure/closet/crate/box = order.generate(landing)
	allocated += box
	qdel(order)
	receipt_key = WEAKREF(box)
	var/datum/amas_receipt/ticket = SSamas.receiving[receipt_key]
	TEST_ASSERT_NOTNULL(ticket, "The shipment was not tracked.")
	TEST_ASSERT_EQUAL(length(ticket.items), 3, "The manifest was mistaken for stock or a box was lost.")
	TEST_ASSERT(SSamas.awaiting_delivery(DEPARTMENT_SERVICE), "A second order could be placed before receipt.")
	var/datum/job/job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/worker = create_amas_automaton(start, job)
	allocated += worker
	var/datum/amas_brain/janitor/brain = new(worker, start, null, job)
	brain.paused = TRUE
	var/datum/amas_task/receive_supply/task = new(brain)
	TEST_ASSERT(task.pick_target() && task.target == box, "The department ignored its shipment.")
	task.do_job(worker)
	TEST_ASSERT(box.opened, "The crate did not open.")
	qdel(task)
	for(var/index in worker.get_empty_held_indexes())
		worker.put_in_hand(allocate(/obj/item/pen, start), index)
	TEST_ASSERT(!length(worker.get_empty_held_indexes()), "The test requires a worker with full hands.")
	var/obj/item/toy/crayon/red/unrelated = allocate(/obj/item/toy/crayon/red, landing)
	for(var/i in 1 to 3)
		task = new(brain)
		TEST_ASSERT(task.pick_target() && task.target != unrelated, "The receiver missed a package or claimed a bystander's property.")
		task.do_job(worker)
		TEST_ASSERT_NOTNULL(task.carried, "Worker could not carry box [i] ([brain.supply_hold]).")
		TEST_ASSERT_EQUAL(task.target, shelf, "The receiver did not select the storeroom rack.")
		task.do_job(worker)
		qdel(task)
	TEST_ASSERT_EQUAL(length(ticket.items), 0, "The receiver abandoned part of the shipment.")
	TEST_ASSERT_EQUAL(unrelated.loc, landing, "The receiver took a bystander's property.")
	TEST_ASSERT(!amas_crate_empty(box), "The open crate would scoop up a nearby item.")
	qdel(unrelated)
	task = new(brain)
	TEST_ASSERT(task.pick_target(), "An empty crate was left behind.")
	task.do_job(worker)
	TEST_ASSERT(!box.opened, "The worker did not close the empty crate.")
	TEST_ASSERT(amas_return_square(pickup, worker), "The pickup tile lacks clearance.")
	TEST_ASSERT(task.returning, "Not pulling the empty ([brain.supply_hold], empty [amas_crate_empty(box)], pulling [worker.pulling]).")
	worker.forceMove(get_step(pickup, WEST))
	if(worker.pulling != box)
		worker.start_pulling(box)
	task.do_job(worker)
	TEST_ASSERT_EQUAL(box.loc, pickup, "The empty was not staged in the hallway.")
	TEST_ASSERT(!SSamas.awaiting_delivery(DEPARTMENT_SERVICE), "A finished delivery blocked future orders.")
	TEST_ASSERT(!isnull(GLOB.amas.shipped_crates[receipt_key]), "Cargo lost the returned crate.")
	qdel(task)
	qdel(brain)

/datum/unit_test/amas_receiving/Destroy()
	if(receipt_key)
		SSamas.receiving -= receipt_key
		GLOB.amas.shipped_crates -= receipt_key
	for(var/turf/spot as anything in old_types)
		spot.ChangeTurf(old_types[spot])
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	return ..()

/// Exercise the real program and UI signal without consuming the shared departmental cooldown.
/datum/unit_test/amas_order_notice
	var/list/previous_wishlist
	var/previous_idle_time
	var/turf/shelf
	var/area/old_area
	var/datum/amas_brain/janitor/brain
	var/datum/amas_task/department_order/task
	var/datum/supply_order/crew_order

/datum/unit_test/amas_order_notice/Run()
	previous_idle_time = SSamas.order_idle_time
	previous_wishlist = GLOB.amas.order_wishlists[DEPARTMENT_SERVICE]
	GLOB.amas.order_wishlists[DEPARTMENT_SERVICE] = list(/datum/supply_pack/service/lightbulbs)
	var/turf/start = run_loc_floor_bottom_left
	shelf = get_step(start, NORTH)
	old_area = shelf.loc
	var/area/room = GLOB.areas_by_type[/area/station/service/janitor] || new /area/station/service/janitor
	set_turf_to_area(shelf, room)
	allocate(/obj/structure/rack, shelf)
	var/obj/machinery/modular_computer/console = allocate(/obj/machinery/modular_computer/preset/cargochat/service, get_step(start, EAST))
	console.set_machine_stat(NONE)
	var/datum/computer_file/program/department_order/program = amas_order_program(console)
	TEST_ASSERT_NOTNULL(program, "Missing Service order program.")
	var/datum/job/job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/worker = create_amas_automaton(start, job)
	allocated += worker
	brain = new(worker, start, null, job)
	brain.paused = TRUE
	var/receive_index = brain.task_types.Find(/datum/amas_task/receive_supply)
	TEST_ASSERT(receive_index && ispath(brain.task_types[receive_index + 1], /datum/amas_task/patrol), "Receiving should come immediately before patrol.")
	TEST_ASSERT(program.amas_authorized(worker), "Janitor cannot use the Service console.")
	var/mob/living/carbon/human/visitor = allocate(/mob/living/carbon/human/consistent, start)
	SEND_SIGNAL(console.cpu, COMSIG_UI_DATA, visitor, list())
	TEST_ASSERT(program.amas_can_order(), "A visitor without access held the console.")
	TEST_ASSERT_NULL(program.amas_choice(worker), "Routine supplies skipped the crew grace period.")
	SSamas.order_idle_time = 0
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/service/lightbulbs]
	task = new(brain)
	task.target = console
	task.start_job(worker)
	TEST_ASSERT_EQUAL(task.proposed, pack, "No preview of the missing supplies.")
	TEST_ASSERT_EQUAL(task.deadline, world.time + 30 SECONDS, "Wrong notice period.")
	task.do_job(worker)
	TEST_ASSERT(program.amas_can_order(), "The purchase went through before the deadline.")
	SEND_SIGNAL(console.cpu, COMSIG_UI_DATA, worker, list())
	TEST_ASSERT(task.can_keep_working(), "Browsing interrupted the proposal.")
	TEST_ASSERT_EQUAL(program.amas_choice(worker), pack, "Browsing changed the purchase.")
	crew_order = new(pack, "Test", "Janitor", null, "Crew order", null, room.type, manifest_can_fail = FALSE)
	SSshuttle.shopping_list += crew_order
	TEST_ASSERT_NULL(program.amas_order(worker, pack), "A crew order was duplicated.")
	SSshuttle.shopping_list -= crew_order
	for(var/i in 1 to 3)
		allocate(/obj/item/storage/box/lights/mixed, shelf)
	TEST_ASSERT_NULL(program.amas_order(worker, pack), "Already restocked lights were ordered.")
	// A different purchase through the same program must also stop the countdown.
	program.submit_order(worker, /datum/supply_pack/service/janitor)
	var/interrupted = !task.can_keep_working()
	program.amas_test_clear_order()
	TEST_ASSERT(interrupted, "A different crew purchase did not interrupt the proposal.")
	QDEL_NULL(task)
	TEST_ASSERT_NULL(SSamas.order_proposals[DEPARTMENT_SERVICE], "Abandoned proposal still blocks the department.")

/datum/computer_file/program/department_order/proc/amas_test_clear_order()
	if(!department_order)
		return
	SSshuttle.shopping_list -= department_order
	UnregisterSignal(SSshuttle, COMSIG_SUPPLY_SHUTTLE_BUY)
	QDEL_NULL(department_order)
	department_cooldowns[linked_department] = 0

/datum/unit_test/amas_order_notice/Destroy()
	if(crew_order)
		SSshuttle.shopping_list -= crew_order
		QDEL_NULL(crew_order)
	QDEL_NULL(task)
	QDEL_NULL(brain)
	if(old_area)
		set_turf_to_area(shelf, old_area)
	GLOB.amas.order_wishlists[DEPARTMENT_SERVICE] = previous_wishlist
	SSamas.order_idle_time = previous_idle_time
	return ..()

/datum/unit_test/amas_cargo_salvage
	var/list/old_areas = list()
	var/datum/amas_brain/cargo/unit/tech
	var/datum/supply_order/incoming

/datum/unit_test/amas_cargo_salvage/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/source = get_step(start, EAST)
	var/turf/drop = get_step(start, NORTH)
	old_areas[source] = source.loc
	old_areas[drop] = drop.loc
	var/area/maint = GLOB.areas_by_type[/area/station/maintenance] || new /area/station/maintenance
	var/area/bay = GLOB.areas_by_type[/area/station/cargo/storage] || new /area/station/cargo/storage
	set_turf_to_area(source, maint)
	set_turf_to_area(drop, bay)
	allocate(/obj/structure/table, drop)
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/cargo, start)
	tech = new(unit, start, null)
	tech.paused = TRUE
	var/obj/item/wrench/tool = allocate(/obj/item/wrench, source)
	var/datum/amas_task/clear_supply_floor/salvage/task = new(tech)
	allocated += task
	TEST_ASSERT(amas_sale_value(tool) > 0 && tool.loc == source, "Appraisal consumed or missed a valuable item.")
	TEST_ASSERT(WEAKREF(tool) in tech.scan_maintenance(), "The maintenance scan missed a loose item.")
	task.target = tool
	TEST_ASSERT(task.still_needed(), "Idle Cargo ignored maintenance salvage.")
	incoming = new(SSshuttle.supply_packs[/datum/supply_pack/service/lightbulbs], "Test", "Janitor", null, "Test")
	SSshuttle.shopping_list += incoming
	TEST_ASSERT(!task.still_needed(), "A new order did not interrupt a salvage run.")
	SSshuttle.shopping_list -= incoming
	task.do_job(unit)
	TEST_ASSERT_EQUAL(tool.loc, unit, "The borg missed the pickup.")
	SSshuttle.shopping_list += incoming
	task.do_job(unit)
	TEST_ASSERT_EQUAL(tool.loc, drop, "The borg abandoned a carried item instead of shelving it on return.")
	TEST_ASSERT(!task.needs_job(tool), "A stored item was targeted again.")

/datum/unit_test/amas_cargo_salvage/Destroy()
	if(incoming)
		SSshuttle.shopping_list -= incoming
		QDEL_NULL(incoming)
	QDEL_NULL(tech)
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	return ..()

/// A small rectangular hold with opposite freight ports on one wall, as in the recording.
/datum/unit_test/amas_freight_lane/Run()
	var/turf/base = run_loc_floor_bottom_left
	var/turf/inlet = get_step(base, NORTH)
	var/turf/outlet = locate(base.x, base.y + 5, base.z)
	var/list/deck = list()
	for(var/x in 1 to 5)
		for(var/y in 0 to 7)
			deck += locate(base.x + x, base.y + y, base.z)
	var/list/path = amas_freight_lane(deck, inlet, outlet, EAST)
	TEST_ASSERT_EQUAL(length(path), 19, "Expected a perimeter run with a clear central aisle.")
	var/turf/middle = locate(base.x + 3, base.y + 3, base.z)
	TEST_ASSERT(!(middle in path), "Belt crosses the middle of the hold.")
	var/obj/machinery/conveyor/belt = allocate(/obj/machinery/conveyor, base)
	for(var/i in 1 to length(path))
		var/turf/tile = path[i]
		var/back = get_dir(tile, i == 1 ? inlet : path[i - 1])
		var/ahead = get_dir(tile, i == length(path) ? outlet : path[i + 1])
		belt.inverted = TRUE
		TEST_ASSERT(amas_align_freight_belt(belt, back, ahead), "Could not route segment [i] both ways.")
		TEST_ASSERT_EQUAL(get_step(tile, belt.forwards), (i == length(path) ? outlet : path[i + 1]), "Wrong exit at [i].")
		TEST_ASSERT_EQUAL(get_step(tile, belt.backwards), (i == 1 ? inlet : path[i - 1]), "Wrong reverse exit at [i].")
	var/turf/pad = get_step(base, EAST)
	var/mutable_appearance/mark = mutable_appearance('icons/turf/decals.dmi', "delivery")
	pad.add_overlay(mark)
	var/list/feeders = amas_freight_feeders(list(pad), list(get_step(pad, NORTH)), inlet, outlet)
	pad.cut_overlay(mark)
	TEST_ASSERT_EQUAL(feeders[pad], NORTH, "Delivery pad did not feed into the line.")
	deck -= path[3]
	TEST_ASSERT_NULL(amas_freight_lane(deck, inlet, outlet, EAST), "Planned across a hole in the deck.")

/datum/unit_test/amas_freight_controls
	var/area/old_area

/datum/unit_test/amas_freight_controls/Run()
	var/turf/quay = run_loc_floor_bottom_left
	var/turf/deck = get_step(quay, EAST)
	old_area = quay.loc
	var/area/bay = GLOB.areas_by_type[/area/station/cargo/storage] || new /area/station/cargo/storage
	set_turf_to_area(quay, bay)
	var/obj/machinery/button/door/shore = allocate(/obj/machinery/button/door, quay)
	var/obj/machinery/button/door/aboard = allocate(/obj/machinery/button/door, deck)
	var/obj/machinery/door/poddoor/gate = allocate(/obj/machinery/door/poddoor, get_step(deck, NORTH))
	shore.id = "cargoload"
	aboard.id = "test_cargoload"
	for(var/obj/machinery/button/door/button as anything in list(shore, aboard))
		button.setup_device(TRUE)
		button.set_panel_open(FALSE)
	var/was_closed = gate.density
	gate.id = "crew_modified"
	TEST_ASSERT(!amas_match_freight_button(aboard, gate, "cargoload", "test"), "Overwrote a custom door.")
	gate.id = aboard.id
	TEST_ASSERT(amas_match_freight_button(aboard, gate, "cargoload", "test"), "Failed to match dock controls.")
	var/obj/item/assembly/control/blast_door/controller = aboard.device
	TEST_ASSERT_EQUAL(controller.id, shore.id, "The actual controller is still on a different channel.")
	TEST_ASSERT_EQUAL(gate.id, shore.id, "The door did not follow the button.")
	TEST_ASSERT_EQUAL(gate.density, was_closed, "Pairing unexpectedly moved the gate.")
	TEST_ASSERT(!amas_match_freight_button(aboard, gate, "cargoload", "test"), "Already synchronized door was reconfigured.")

/datum/unit_test/amas_freight_controls/Destroy()
	if(old_area)
		set_turf_to_area(run_loc_floor_bottom_left, old_area)
	return ..()

/// A second shipment fills the designated blood freezer, not a table.
/datum/unit_test/amas_medical_storage
	var/list/old_areas = list()

/datum/unit_test/amas_medical_storage/Run()
	var/turf/site = run_loc_floor_bottom_left
	var/turf/beside = get_step(site, EAST)
	var/area/cold_room = GLOB.areas_by_type[/area/station/medical/coldroom] || new /area/station/medical/coldroom
	for(var/turf/spot as anything in list(site, beside))
		old_areas[spot] = get_area(spot)
		set_turf_to_area(spot, cold_room)
	var/obj/structure/closet/crate/freezer/blood/bank = allocate(/obj/structure/closet/crate/freezer/blood, beside)
	var/obj/structure/closet/crate/freezer/box = allocate(/obj/structure/closet/crate/freezer, site)
	var/datum/amas_brain/medic = amas_test_responder(site, /datum/job/doctor, /datum/amas_brain/generic)
	allocated += medic.body
	var/obj/item/reagent_containers/blood/bag = new(box)
	var/datum/amas_task/receive_supply/delivery = new(medic)
	delivery.crate = box
	delivery.receipt = new(box, DEPARTMENT_MEDICAL, cold_room.type)
	TEST_ASSERT_EQUAL(delivery.destination(bag), bank, "The mapped blood freezer was ignored.")
	bag.forceMove(site)
	TEST_ASSERT(medic.take_supply(bag), "The medic could not carry a blood pack.")
	delivery.carried = bag
	delivery.target = bank
	delivery.deliver_special(medic.body)
	TEST_ASSERT_EQUAL(bag.loc, bank, "The blood pack was not refrigerated.")
	TEST_ASSERT(bank.anchored, "The stocked freezer can slide away.")
	TEST_ASSERT(!length(delivery.receipt.items), "The blood pack is still awaiting receipt.")
	qdel(delivery)
	qdel(medic)

/datum/unit_test/amas_medical_storage/Destroy()
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	return ..()

/datum/unit_test/amas_cargo_departure

/datum/unit_test/amas_cargo_departure/Run()
	var/mob/living/basic/stoat/animal = allocate(/mob/living/basic/stoat, run_loc_floor_bottom_left)
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	if(shuttle)
		var/list/rooms = list(get_area(animal))
		var/atom/blocker = shuttle.first_blacklisted_cargo(rooms)
		TEST_ASSERT_NOTNULL(blocker, "The shuttle blacklist missed a living passenger.")
		TEST_ASSERT(!shuttle.check_blacklist(rooms), "The departure check disagreed with the blocker finder.")

/datum/unit_test/amas_manifest_exports

/datum/unit_test/amas_manifest_exports/Run()
	var/obj/item/paper/fluff/jobs/cargo/manifest/form = allocate(/obj/item/paper/fluff/jobs/cargo/manifest, run_loc_floor_bottom_left, 582, 1200, FALSE)
	TEST_ASSERT(!amas_outgoing_freight(form), "Unsigned paperwork counted as a completed export.")
	form.add_stamp("ok", 80, 120, 0, "stamp-ok")
	TEST_ASSERT(amas_outgoing_freight(form), "Cargo would unload the approved manifest.")
	var/obj/item/paper/fluff/jobs/cargo/manifest/rejected = allocate(/obj/item/paper/fluff/jobs/cargo/manifest, run_loc_floor_bottom_left, 583, 1200, FALSE)
	rejected.add_stamp("deny", 80, 120, 0, "stamp-deny")
	TEST_ASSERT(amas_outgoing_freight(rejected), "Cargo would unload the denied manifest.")
