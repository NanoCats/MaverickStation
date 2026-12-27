/// The core requests shield satellites for the Station Shield goal and engineers push them out through an airlock
/datum/unit_test/amas_shield_sats
	/// Turfs this test changed, with the type to put back
	var/list/changed = list()
	var/datum/station_goal/station_shield/made_goal
	var/old_pack_flags

/datum/unit_test/amas_shield_sats/Destroy()
	for(var/turf/spot as anything in changed)
		spot.ChangeTurf(changed[spot])
	changed.Cut()
	if(made_goal)
		QDEL_NULL(made_goal)
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/engineering/shield_sat]
	if(pack && !isnull(old_pack_flags))
		pack.order_flags = old_pack_flags
	return ..()

/datum/unit_test/amas_shield_sats/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/datum/unit_test/amas_shield_sats/proc/swap(dx, dy, new_type)
	var/turf/spot = tile(dx, dy)
	if(isnull(changed[spot]))
		changed[spot] = spot.type
	return spot.ChangeTurf(new_type)

/datum/unit_test/amas_shield_sats/Run()
	// The goal is set and its crate unlocked
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/engineering/shield_sat]
	TEST_ASSERT_NOTNULL(pack, "There is no shield satellite crate.")
	old_pack_flags = pack.order_flags
	pack.order_flags |= ORDER_SPECIAL_ENABLED
	var/datum/station_goal/station_shield/goal = SSstation.get_station_goal(/datum/station_goal/station_shield)
	if(isnull(goal))
		goal = new
		made_goal = goal
	TEST_ASSERT_NOTNULL(amas_shield_goal(), "The Station Shield goal did not count as wanting satellites.")

	// An airlock out to space: inner door, a two tile chamber, outer door, space, all inside the five tile wide test room
	// Walls seal the chamber and the space tile off from the rest of the room, so only the chamber vents
	for(var/dx in 1 to 4)
		swap(dx, 1, /turf/closed/wall)
		swap(dx, 3, /turf/closed/wall)
	var/obj/machinery/door/airlock/inner = allocate(/obj/machinery/door/airlock, tile(0, 2))
	var/turf/behind = tile(1, 2)
	var/turf/chamber = tile(2, 2)
	var/obj/machinery/door/airlock/outer = allocate(/obj/machinery/door/airlock, tile(3, 2))
	var/turf/space = swap(4, 2, /turf/open/space) // Not space/basic, which skips Initialize and has no air
	var/list/launch = amas_shield_launch_spot(outer)
	TEST_ASSERT_NOTNULL(launch, "An airlock with a two tile chamber that opens onto space was no good for a satellite.")
	TEST_ASSERT_EQUAL(launch[2], space, "The satellite would go out somewhere other than the space tile outside the door.")
	TEST_ASSERT_EQUAL(launch[3], chamber, "The chamber tile was not the one next to the outer door.")
	TEST_ASSERT_NULL(amas_shield_launch_spot(inner), "The inner door, which opens onto no space, counted as a way out.")

	// A satellite waiting to go up holds off any new request
	var/obj/machinery/satellite/meteor_shield/sat = allocate(/obj/machinery/satellite/meteor_shield, behind)
	if(is_station_level(behind.z))
		TEST_ASSERT(!amas_shield_sats_needed(), "Engineers would request more satellites with one still waiting to go up.")
	else
		TEST_ASSERT(amas_shield_sats_needed(), "An off-station satellite blocked the station order.")
	sat.forceMove(space)
	TEST_ASSERT(amas_shield_sats_needed(), "A stranded inactive satellite in space blocked a replacement.")
	sat.forceMove(behind)

	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(chamber, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, chamber, null, engineer_job)
	brain.paused = TRUE
	var/datum/amas_task/deploy_shield_sat/task = new(brain)
	task.sat = sat
	task.launch = launch
	task.target = outer
	engineer.start_pulling(sat)
	TEST_ASSERT_EQUAL(engineer.pulling, sat, "The engineer could not take hold of the satellite.")

	TEST_ASSERT(task.push_out(engineer, outer, space, chamber, behind), "The engineer did not get the satellite out through the airlock: [task.fail_reason].")
	TEST_ASSERT_EQUAL(get_turf(sat), space, "The satellite did not end up in space outside the airlock.")
	TEST_ASSERT(sat.active, "The satellite was not switched on.")
	TEST_ASSERT_EQUAL(get_turf(engineer), chamber, "The engineer did not step back into the airlock.")
	TEST_ASSERT(inner.density, "The inner door was open while the outer one was, venting the station.")
	qdel(task)

	// Neither a humanoid engineer nor a request terminal is required.
	var/obj/machinery/amas_ai_core/old_core = SSamas.ai_core
	var/old_requests = SSamas.shield_sat_requests
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, tile(1, 4))
	SSamas.ai_core.set_machine_stat(NONE)
	SSamas.shield_sat_requests = 0
	SSamas.ai_core.dead = TRUE
	var/offline_order = SSamas.check_shield_request(consoles = list())
	SSamas.ai_core.dead = FALSE
	var/requested = SSamas.check_shield_request(consoles = list())
	var/duplicate = SSamas.check_shield_request(consoles = list())
	SSamas.ai_core = old_core
	SSamas.shield_sat_requests = old_requests
	TEST_ASSERT(!offline_order, "An offline core placed a supply request.")
	TEST_ASSERT(requested && !duplicate, "The core did not request exactly one shield crate.")
	var/datum/supply_order/placed
	for(var/datum/supply_order/order as anything in SSshuttle.request_list)
		if(order.pack == pack)
			placed = order
	TEST_ASSERT_NOTNULL(placed, "No shield satellite request reached cargo.")
	TEST_ASSERT_NULL(placed.paying_account, "The request was not on the cargo budget.")
	TEST_ASSERT(!amas_shield_sats_needed(), "Engineers would request again with a crate already requested.")
	SSshuttle.request_list -= placed
	qdel(placed)
	qdel(brain)

/// The core can buy a single preventive crate without a human ID or a paid request.
/datum/unit_test/amas_preventive_shields

/datum/unit_test/amas_preventive_shields/Run()
	// The unit test room can be on a non-station z level. The core only uses a station console.
	var/list/levels = SSmapping.levels_by_trait(ZTRAIT_STATION)
	var/turf/spot = locate(1, 1, levels[1])
	var/area/old_area = get_area(spot)
	var/area/room = GLOB.areas_by_type[/area/station/engineering/main] || new /area/station/engineering/main
	set_turf_to_area(spot, room)
	var/obj/machinery/modular_computer/console = allocate(/obj/machinery/modular_computer/preset/cargochat/engineering, spot)
	console.set_machine_stat(NONE)
	var/datum/computer_file/program/department_order/program = amas_order_program(console)
	var/obj/machinery/amas_ai_core/old_core = SSamas.ai_core
	var/old_count = SSamas.shield_sat_requests
	var/old_check = SSamas.next_shield_console_check
	var/old_warning = SSamas.meteor_shields_authorized
	var/datum/station_goal/station_shield/goal = SSstation.get_station_goal(/datum/station_goal/station_shield)
	var/old_completed = goal?.completed
	if(goal)
		goal.completed = TRUE
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, get_step(spot, EAST))
	SSamas.ai_core.set_machine_stat(NONE)
	SSamas.meteor_shields_authorized = FALSE
	SSamas.shield_sat_requests = 0
	SSamas.next_shield_console_check = 0
	var/ready = program?.amas_can_order()
	var/needed = amas_shield_sats_needed(20 MINUTES)
	var/early = SSamas.check_shield_request(19 MINUTES, list(console))
	var/paid = SSamas.check_shield_request(20 MINUTES, list())
	SSamas.next_shield_console_check = 0
	var/ordered = SSamas.check_shield_request(20 MINUTES, list(console))
	var/duplicate = SSamas.check_shield_request(21 MINUTES, list(console))
	var/datum/weakref/ref_order = SSamas.pending_supply[DEPARTMENT_ENGINEERING]
	var/datum/supply_order/order = ref_order?.resolve()
	var/correct = order && (order in SSshuttle.shopping_list) && order.department_destination && order.pack.type == /datum/supply_pack/engineering/shield_sat && order.orderer == SSamas.ai_core.name && !program.amas_can_order()
	program?.amas_test_clear_order()
	SSamas.pending_supply -= DEPARTMENT_ENGINEERING
	SSamas.ai_core = old_core
	SSamas.shield_sat_requests = old_count
	SSamas.next_shield_console_check = old_check
	SSamas.meteor_shields_authorized = old_warning
	if(goal)
		goal.completed = old_completed
	set_turf_to_area(spot, old_area)
	TEST_ASSERT(!early && !paid, "Preventive shields were ordered early or billed to Cargo.")
	TEST_ASSERT(ordered && correct && !duplicate, "Expected one free Engineering order (ready=[ready], needed=[needed], ordered=[ordered], correct=[correct], duplicate=[duplicate]).")
