/// Cargo sells a satchel of ten S-4 charges, and the charge beeps its usage over the radio
/datum/unit_test/amas_s4_satchel

/datum/unit_test/amas_s4_satchel/Run()
	var/obj/item/storage/backpack/satchel/eng/breaching_charges/satchel = allocate(/obj/item/storage/backpack/satchel/eng/breaching_charges, run_loc_floor_bottom_left)
	var/charges = 0
	for(var/obj/item/breaching_charge/charge in satchel)
		charges++
	TEST_ASSERT_EQUAL(charges, 10, "The S-4 satchel does not hold ten charges.")
	var/obj/item/breaching_charge/spare = allocate(/obj/item/breaching_charge, run_loc_floor_bottom_left)
	TEST_ASSERT(satchel.atom_storage.can_insert(spare, messages = FALSE) || charges == 10, "The S-4 satchel has no room for its own charges.")
	TEST_ASSERT_EQUAL(spare.name, "S-4 charge", "The S-4 lost its name.")
	TEST_ASSERT_EQUAL(spare.verb_say, "beeps", "The S-4 does not beep its reports.")
	var/datum/supply_pack/security/armory/breaching_charges/pack = new
	TEST_ASSERT(pack.cost >= CARGO_CRATE_VALUE * 30, "The S-4 satchel is not fairly pricey.")
	qdel(pack)

/**
 * Two give-ups in a room ask why. A room with a way in keeps only the things given up on skipped. A room whose only
 * way in is bolted is skipped until the bolts go up. An evacuation wipes every routine skip.
 */
/datum/unit_test/amas_room_give_ups
	var/list/old_areas = list()
	var/list/old_turfs = list()

/datum/unit_test/amas_room_give_ups/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/room_tile = locate(start.x + 3, start.y + 2, start.z)
	var/turf/door_tile = locate(start.x + 3, start.y + 1, start.z)
	TEST_ASSERT(run_loc_floor_top_right.x >= room_tile.x + 1 && run_loc_floor_top_right.y >= room_tile.y + 1, "The test room is too small for this test.")
	var/area/station/commons/vacant_room/room = new
	old_areas[room_tile] = room_tile.loc
	set_turfs_to_area(list(room_tile), room)

	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(start, janitor_job)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, start, null, janitor_job)
	brain.paused = TRUE
	// Two things that do not stack into one
	var/obj/item/wrench/first = allocate(/obj/item/wrench, room_tile)
	var/obj/item/screwdriver/second = allocate(/obj/item/screwdriver, room_tile)

	// Open on every side: the things were the trouble, not the room
	brain.note_area_give_up(first, 30 SECONDS)
	brain.note_area_give_up(second, 30 SECONDS)
	TEST_ASSERT(brain.is_reachable(room_tile), "Two give-ups left a room that has a way in.")
	brain.area_give_ups.Cut()

	// Walled in, with one bolted airlock as the way in
	for(var/direction in list(NORTH, EAST, WEST))
		var/turf/side = get_step(room_tile, direction)
		old_turfs[side] = side.type
		side.ChangeTurf(/turf/closed/wall)
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, door_tile)
	door.bolt()
	brain.note_area_give_up(first, 30 SECONDS)
	brain.note_area_give_up(second, 30 SECONDS)
	TEST_ASSERT(!brain.is_reachable(room_tile), "A room with its only way in bolted was not left.")
	brain.shut_room_recheck_at[room] = 0
	TEST_ASSERT(!brain.is_reachable(room_tile), "A room came back while its way in was still bolted.")
	door.unbolt()
	brain.shut_room_recheck_at[room] = 0
	TEST_ASSERT(brain.is_reachable(room_tile), "A room stayed left after its door was unbolted.")

	// An evacuation forgets routine skips
	door.bolt()
	brain.note_area_give_up(first, 30 SECONDS)
	brain.note_area_give_up(second, 30 SECONDS)
	brain.skip_until[REF(first)] = world.time + 10 MINUTES
	brain.forget_routine_skips()
	TEST_ASSERT(brain.is_reachable(room_tile), "An evacuation kept a routine room skip.")
	TEST_ASSERT(brain.is_reachable(first), "An evacuation kept a routine target skip.")

/datum/unit_test/amas_room_give_ups/Destroy()
	for(var/turf/spot as anything in old_turfs)
		spot.ChangeTurf(old_turfs[spot])
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	old_turfs = null
	old_areas = null
	return ..()

/// A miner aboard the docked mining shuttle finds floor off it by a real route, and a miner on the dock finds a way aboard
/datum/unit_test/amas_miner_shuttle_route

/datum/unit_test/amas_miner_shuttle_route/Run()
	var/obj/docking_port/mobile/shuttle = amas_mining_shuttle()
	if(isnull(shuttle) || isnull(shuttle.get_docked()))
		TEST_NOTICE(src, "This map has no docked mining shuttle, so the shuttle routes cannot be checked here.")
		return
	var/obj/docking_port/stationary/dock = shuttle.get_docked()
	var/turf/aboard
	for(var/area/shuttle_area as anything in shuttle.shuttle_areas)
		for(var/turf/open/floor in shuttle_area.get_turfs_from_all_zlevels())
			if(!floor.is_blocked_turf(exclude_mobs = FALSE) && isnull(locate(/obj/machinery/door) in floor))
				aboard = floor
				break
		if(aboard)
			break
	TEST_ASSERT_NOTNULL(aboard, "The mining shuttle has no floor to stand on.")
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(aboard, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, aboard, null, miner_job)
	brain.paused = TRUE
	var/datum/amas_task/mining_trip/task = new(brain)
	task.leg = 3 // TRIP_INBOUND is local to mining.dm.
	brain.current_task = task
	brain.next_repair_check = 0
	brain.check_repairs()
	brain.current_task = null
	TEST_ASSERT_EQUAL(brain.next_repair_check, 0, "The miner started a repair search before disembarking.")
	var/turf/exit = task.find_exit(shuttle, dock)
	TEST_ASSERT_NOTNULL(exit, "A miner aboard the docked shuttle found no way off.")
	TEST_ASSERT(!(get_area(exit) in shuttle.shuttle_areas), "The way off the shuttle is still aboard.")
	TEST_ASSERT(get_dist(exit, dock) <= AMAS_MINER_ROUTE_STEPS, "The way off the shuttle is nowhere near its dock.")

	automaton.forceMove(exit)
	var/turf/seat = task.find_seat(shuttle)
	TEST_ASSERT_NOTNULL(seat, "A miner on the dock found no way aboard the shuttle.")
	TEST_ASSERT(get_area(seat) in shuttle.shuttle_areas, "The way aboard is not on the shuttle.")
	qdel(task)

/**
 * AMAS pays the ore silo all or nothing, names the unit and its department in the silo log, pays for no part that is
 * already there, and does not print a lost RCD over and over.
 */
/datum/unit_test/amas_silo_accounting

/datum/unit_test/amas_silo_accounting/Run()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(silo))
		TEST_NOTICE(src, "This map has no ore silo, so there is nothing to test.")
		return
	var/turf/start = run_loc_floor_bottom_left
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(start, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, start, null, engineer_job)
	brain.paused = TRUE
	var/datum/material/iron = SSmaterials.get_material(/datum/material/iron)
	var/datum/material/bluespace = SSmaterials.get_material(/datum/material/bluespace)
	var/iron_before = silo.materials.get_material_amount(iron)
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 10, iron)
	var/had_bluespace = silo.materials.get_material_amount(bluespace)
	if(had_bluespace)
		silo.materials.use_amount_mat(had_bluespace, bluespace)

	// Short of one material: nothing is taken
	TEST_ASSERT(!amas_silo_pay(list(/datum/material/iron = SHEET_MATERIAL_AMOUNT, /datum/material/bluespace = SHEET_MATERIAL_AMOUNT), "test part", engineer), "A payment the silo could not cover went through.")
	TEST_ASSERT_EQUAL(silo.materials.get_material_amount(iron), iron_before + SHEET_MATERIAL_AMOUNT * 10, "A failed payment still took iron.")

	// Paid: logged with the department and kept on the unit's tally
	TEST_ASSERT(amas_silo_pay(list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2), "test part", engineer), "A payment the silo could cover failed.")
	TEST_ASSERT_EQUAL(silo.materials.get_material_amount(iron), iron_before + SHEET_MATERIAL_AMOUNT * 8, "The payment took the wrong amount.")
	var/list/datum/ore_silo_log/logs = GLOB.silo_access_logs[REF(silo)]
	TEST_ASSERT(length(logs) && findtext(logs[1].noun, "test part") && findtext(logs[1].noun, DEPARTMENT_ENGINEERING), "The silo log does not say which department paid.")
	TEST_ASSERT(brain.silo_spending["test part"], "The unit's silo tally missed the payment.")

	// A grille still standing is not paid for again
	var/turf/window_spot = locate(start.x + 1, start.y, start.z)
	SSamas.blueprint_windows[window_spot] = /obj/structure/window/fulltile
	var/list/bare = amas_hull_cost(AMAS_HULL_WINDOW, window_spot)
	allocate(/obj/structure/grille, window_spot)
	var/list/with_grille = amas_hull_cost(AMAS_HULL_WINDOW, window_spot)
	TEST_ASSERT(bare[/datum/material/iron] && !with_grille[/datum/material/iron], "A window over a standing grille still paid for the grille.")
	SSamas.blueprint_windows -= window_spot

	// An RCD printed a moment ago and lost is not printed again at once
	brain.rcd_reprint_at = world.time + AMAS_GEAR_REPRINT_WAIT
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 50, iron)
	var/iron_now = silo.materials.get_material_amount(iron)
	brain.gear_up_engineer()
	TEST_ASSERT_NULL(locate(/obj/item/construction/rcd) in engineer.get_all_contents(), "A lost RCD was printed again straight away.")
	TEST_ASSERT_EQUAL(silo.materials.get_material_amount(iron), iron_now, "Waiting to reprint still charged the silo.")

	silo.materials.use_amount_mat(silo.materials.get_material_amount(iron) - iron_before, iron)
	if(had_bluespace)
		silo.materials.insert_amount_mat(had_bluespace, bluespace)

/**
 * The S-4 in a person's hands, like C-4: without security access it says so whatever it is pointed at, it refuses
 * people and things it cannot breach out loud, and with access it is held to a plain wall, planted with its timer and
 * reports the arming on the security channel through its own radio.
 */
/datum/unit_test/amas_s4_handling
	var/turf/changed_spot
	var/changed_from
	var/list/radio_reports = list()

/datum/unit_test/amas_s4_handling/proc/heard_radio(datum/source, atom/movable/talker, message, channel)
	SIGNAL_HANDLER
	radio_reports += list(list(message, channel))

/datum/unit_test/amas_s4_handling/Run()
	var/turf/stand = run_loc_floor_bottom_left
	changed_spot = locate(stand.x + 1, stand.y, stand.z)
	changed_from = changed_spot.type
	var/turf/wall = changed_spot.ChangeTurf(/turf/closed/wall)

	var/mob/living/carbon/human/consistent/stranger = allocate(/mob/living/carbon/human/consistent, stand)
	var/obj/item/breaching_charge/charge = allocate(/obj/item/breaching_charge)
	stranger.put_in_active_hand(charge)
	var/result = charge.interact_with_atom(wall, stranger)
	TEST_ASSERT_EQUAL(result, ITEM_INTERACT_BLOCKING, "Without security access, the S-4 did not answer at all.")
	TEST_ASSERT(!charge.armed, "The S-4 armed for someone without security access.")
	stranger.dropItemToGround(charge)
	qdel(stranger)

	// The officer wears an ID that does not open it and holds one that does: the report names the one that armed it
	var/mob/living/carbon/human/consistent/officer = allocate(/mob/living/carbon/human/consistent, stand)
	officer.equip_to_slot_or_del(new /obj/item/clothing/under/color/grey(officer), ITEM_SLOT_ICLOTHING)
	var/obj/item/card/id/advanced/worn_card = new(officer)
	worn_card.registered_name = "Worn Card"
	worn_card.access = list(ACCESS_MAINT_TUNNELS)
	officer.equip_to_slot_or_del(worn_card, ITEM_SLOT_ID)
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced)
	card.access = list(ACCESS_SECURITY)
	card.registered_name = "Test Officer"
	officer.put_in_active_hand(charge)
	officer.put_in_inactive_hand(card)
	TEST_ASSERT(charge.allowed(officer), "The test officer's ID does not arm the S-4.")
	TEST_ASSERT_EQUAL(charge.authorizing_card(officer), card, "The S-4 credited an ID that does not open it.")

	// Like C-4, it goes on people and on floors
	var/mob/living/carbon/human/consistent/bystander = allocate(/mob/living/carbon/human/consistent, locate(stand.x, stand.y + 1, stand.z))
	TEST_ASSERT_NULL(charge.why_not(bystander, officer), "The S-4 refused a person, which C-4 takes.")
	TEST_ASSERT_NULL(charge.why_not(stand, officer), "The S-4 refused a floor, which C-4 takes.")

	// Pulled away halfway through planting: nothing armed, and the charge is still in hand
	// Test dummies do timed actions instantly, so this one is given an ordinary person's speed
	officer.cached_multiplicative_actions_slowdown = 1
	var/turf/away = locate(stand.x, stand.y + 1, stand.z)
	bystander.forceMove(locate(stand.x + 1, stand.y + 1, stand.z))
	INVOKE_ASYNC(charge, TYPE_PROC_REF(/obj/item, interact_with_atom), wall, officer)
	officer.Move(away, NORTH)
	TEST_ASSERT_EQUAL(get_turf(officer), away, "The test could not walk the officer away from the wall.")
	sleep(4 SECONDS)
	TEST_ASSERT(!charge.armed, "The S-4 armed though planting was interrupted.")
	TEST_ASSERT_EQUAL(charge.loc, officer, "The S-4 left the officer's hand when planting was interrupted.")
	officer.forceMove(stand)

	charge.fuse = 30 SECONDS
	charge.radio = new(charge)
	RegisterSignal(charge.radio, COMSIG_RADIO_NEW_MESSAGE, PROC_REF(heard_radio))
	TEST_ASSERT_EQUAL(charge.interact_with_atom(wall, officer), ITEM_INTERACT_SUCCESS, "The S-4 did not plant on a plain wall for an officer.")
	TEST_ASSERT(charge.armed, "The planted S-4 is not armed.")
	TEST_ASSERT_EQUAL(charge.target, wall, "The S-4 did not stick to the wall, as C-4 would.")
	TEST_ASSERT_NULL(charge.loc, "The planted S-4 stayed in hand or on the floor instead of on the wall.")
	var/list/seen = wall.examine(officer)
	TEST_ASSERT(findtext(jointext(seen, " "), "stuck to it"), "Examining the wall does not show the charge on it.")
	TEST_ASSERT_EQUAL(length(radio_reports), 1, "The S-4 did not report its arming on the radio once.")
	var/list/report = radio_reports[1]
	TEST_ASSERT_EQUAL(report[2], RADIO_CHANNEL_SECURITY, "The S-4 reported on [report[2]], not the security channel.")
	TEST_ASSERT(findtext(report[1], "Test Officer") && findtext(report[1], "30 seconds"), "The S-4's report does not say who armed it and its timer: [report[1]]")
	TEST_ASSERT(!findtext(report[1], "Worn Card"), "The S-4 credited the worn ID that could not arm it: [report[1]]")
	charge.detonate()
	TEST_ASSERT(!isclosedturf(changed_spot), "The S-4 did not breach the plain wall.")

	// Like C-4, it takes a reinforced wall too
	var/turf/hard_wall = changed_spot.ChangeTurf(/turf/closed/wall/r_wall)
	var/obj/item/breaching_charge/second = allocate(/obj/item/breaching_charge)
	officer.put_in_active_hand(second)
	TEST_ASSERT(second.plant(hard_wall, officer), "The S-4 would not go on a reinforced wall.")
	second.detonate()
	TEST_ASSERT(!isclosedturf(changed_spot), "The S-4 did not breach the reinforced wall, as C-4 would.")

	// Stuck to someone who walks off, it goes off where they are, and where they last were if they are gone
	var/obj/item/breaching_charge/third = allocate(/obj/item/breaching_charge)
	officer.put_in_active_hand(third)
	TEST_ASSERT(third.plant(bystander, officer), "The S-4 would not go on a person.")
	var/turf/walked_to = locate(stand.x + 2, stand.y + 2, stand.z)
	bystander.forceMove(walked_to)
	qdel(bystander)
	TEST_ASSERT_NULL(third.target, "The S-4 still counts as stuck to someone who is gone.")
	TEST_ASSERT_EQUAL(third.breach_spot, walked_to, "The S-4 would go off where it was planted, not where its target last was.")
	qdel(third)

/datum/unit_test/amas_s4_handling/Destroy()
	changed_spot?.ChangeTurf(changed_from)
	changed_spot = null
	return ..()
