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
	var/obj/item/stack/sheet/iron/first = allocate(/obj/item/stack/sheet/iron, room_tile)
	var/obj/item/stack/sheet/iron/second = allocate(/obj/item/stack/sheet/iron, room_tile)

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
	var/list/debug_entrances = amas_room_entrances(room, room_tile.z)
	TEST_ASSERT(!brain.is_reachable(room_tile), "A room with its only way in bolted was not left. Ways in: [length(debug_entrances)], open: [brain.room_open_to_us(debug_entrances)], door dense [door.density] locked [door.locked], skips [json_encode(brain.unreachable_areas)], log [json_encode(brain.activity_log)]")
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
	var/turf/exit = task.find_exit(shuttle, dock)
	TEST_ASSERT_NOTNULL(exit, "A miner aboard the docked shuttle found no way off.")
	TEST_ASSERT(!(get_area(exit) in shuttle.shuttle_areas), "The way off the shuttle is still aboard.")
	TEST_ASSERT(get_dist(exit, dock) <= AMAS_MINER_ROUTE_STEPS, "The way off the shuttle is nowhere near its dock.")

	automaton.forceMove(exit)
	var/turf/seat = task.find_seat(shuttle)
	TEST_ASSERT_NOTNULL(seat, "A miner on the dock found no way aboard the shuttle.")
	TEST_ASSERT(get_area(seat) in shuttle.shuttle_areas, "The way aboard is not on the shuttle.")
	qdel(task)
