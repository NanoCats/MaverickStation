/// Checks that stock MULEbots get swapped for the custom one and keep their state.
/datum/unit_test/mule_custom_swap

/datum/unit_test/mule_custom_swap/Run()
	var/mob/living/basic/bot/mulebot/stock = allocate(/mob/living/basic/bot/mulebot, run_loc_floor_bottom_left)
	stock.set_id("TESTMULE")
	stock.mulebot_delivery_flags = MULEBOT_AUTO_PICKUP_MODE
	stock.wires.cut(WIRE_AVOIDANCE)
	var/obj/item/stock_parts/power_store/old_cell = stock.cell
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, run_loc_floor_bottom_left)
	stock.load(crate)
	TEST_ASSERT_EQUAL(stock.load, crate, "Stock mule did not load the test crate.")

	var/mob/living/basic/bot/mulebot/custom/mule = SSmule_custom.swap(stock)
	TEST_ASSERT_NOTNULL(mule, "Swap made no custom mule.")
	allocated += mule
	TEST_ASSERT(QDELETED(stock), "Stock mule was not deleted after the swap.")
	TEST_ASSERT_EQUAL(get_turf(mule), run_loc_floor_bottom_left, "Custom mule spawned in the wrong place.")
	TEST_ASSERT_EQUAL(mule.id, "TESTMULE", "Custom mule did not keep the ID.")
	TEST_ASSERT_EQUAL(mule.mulebot_delivery_flags, MULEBOT_AUTO_PICKUP_MODE, "Custom mule did not keep its delivery settings.")
	TEST_ASSERT(mule.wires.is_cut(WIRE_AVOIDANCE), "Custom mule did not keep its cut wires.")
	TEST_ASSERT_EQUAL(mule.cell, old_cell, "Custom mule did not keep the cell.")
	TEST_ASSERT_EQUAL(mule.load, crate, "Custom mule did not keep the cargo.")

	var/mob/living/basic/bot/mulebot/paranormal/ghost_mule = allocate(/mob/living/basic/bot/mulebot/paranormal, run_loc_floor_bottom_left)
	TEST_ASSERT_NULL(SSmule_custom.swap(ghost_mule), "The paranormal mule should not be swapped.")

/// Checks the route pass only carries the access the route's doors need.
/datum/unit_test/mule_custom_route_pass

/datum/unit_test/mule_custom_route_pass/Run()
	var/turf/medical_spot = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/turf/security_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/turf/cargo_spot = locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/machinery/door/airlock/medical_door = allocate(/obj/machinery/door/airlock, medical_spot)
	medical_door.req_access = list(ACCESS_MEDICAL)
	var/obj/machinery/door/airlock/security_door = allocate(/obj/machinery/door/airlock, security_spot)
	security_door.req_access = list(ACCESS_SECURITY)
	var/obj/machinery/door/airlock/cargo_door = allocate(/obj/machinery/door/airlock, cargo_spot)
	cargo_door.req_access = list(ACCESS_CARGO)

	var/list/path = list(run_loc_floor_bottom_left, medical_spot, security_spot, cargo_spot)
	var/list/pass = mule_custom_route_pass(path, list(ACCESS_CARGO), list(ACCESS_MEDICAL, ACCESS_ENGINEERING))
	TEST_ASSERT((ACCESS_MEDICAL in pass), "Route pass is missing the medical door's access.")
	TEST_ASSERT(!(ACCESS_ENGINEERING in pass), "Route pass carries access no door on the route needs.")
	TEST_ASSERT(!(ACCESS_SECURITY in pass), "Route pass carries access that was never offered.")
	TEST_ASSERT(!(ACCESS_CARGO in pass), "Route pass repeats access the mule already has.")

/// Checks departmental crates are read right, and Auto Deliver starts only when it should.
/datum/unit_test/mule_custom_auto_deliver

/datum/unit_test/mule_custom_auto_deliver/Run()
	var/goal = /area/station/medical/medbay/central
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/medical/medipen_variety]
	var/datum/supply_order/order = new(pack, "Tester", "Medical Doctor", null, "test", null, goal, manifest_can_fail = FALSE)
	var/obj/structure/closet/crate/crate = order.generate(run_loc_floor_bottom_left)
	allocated += crate
	TEST_ASSERT_EQUAL(mule_custom_get_crate_goal(crate), goal, "Departmental crate goal was not read off its delivery lock.")
	TEST_ASSERT_EQUAL(mule_custom_pack_from_manifest(crate.manifest?.resolve()), pack, "Pack was not read off the shipping manifest.")
	qdel(order)

	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, run_loc_floor_bottom_left)
	TEST_ASSERT(LAZYLEN(mule.ai_controller.behavior_nodes), "Custom mule did not load its behavior tree.")
	mule.bot_control("auto_deliver")
	TEST_ASSERT(!mule.auto_deliver, "Auto Deliver started with nothing loaded.")

	mule.load(crate)
	TEST_ASSERT_EQUAL(mule.auto_goal_area, goal, "Loading the crate did not set the goal area.")
	mule.bot_control("auto_deliver")
	TEST_ASSERT(mule.auto_deliver, "Auto Deliver did not start with a departmental crate loaded.")
	TEST_ASSERT_EQUAL(mule.mode, BOT_DELIVER, "Auto Deliver did not put the mule in delivery mode.")

	mule.bot_reset()
	mule.unload(0)
	TEST_ASSERT(!mule.auto_deliver, "Unloading did not clear Auto Deliver.")
	TEST_ASSERT_NULL(mule.auto_goal_area, "Unloading did not clear the goal area.")

/**
 * Checks the trip record: a trip counts as having left only once the mule gets clear of where it started, a trip with
 * no load and no destination counts as unassigned, Return Home on a delivery ends it as recalled and drops its
 * destination, and switching off mid-trip drops the destination too.
 */
/datum/unit_test/mule_custom_trip

/datum/unit_test/mule_custom_trip/Run()
	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, run_loc_floor_bottom_left)
	mule.turn_on()

	mule.begin_trip(MULE_TRIP_EMPTY, null)
	TEST_ASSERT(!mule.trip.assigned(), "An empty trip with nowhere to go counts as assigned.")
	mule.note_trip_step()
	TEST_ASSERT(!mule.trip.left_origin, "A mule that has not moved counts as having left.")
	mule.forceMove(locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	mule.note_trip_step()
	TEST_ASSERT(mule.trip.left_origin, "A mule three tiles out does not count as having left.")
	mule.end_trip("test done")
	TEST_ASSERT_NULL(mule.trip, "Ending a trip left it in place.")
	TEST_ASSERT(findtext(mule.trip_history[length(mule.trip_history)], "test done"), "The ended trip is not in the history.")

	// A recall mid-delivery drops the old destination
	mule.set_destination("Somewhere Stale")
	mule.update_bot_mode(new_mode = BOT_DELIVER)
	mule.begin_trip(MULE_TRIP_EMPTY, "Somewhere Stale")
	TEST_ASSERT(mule.trip.assigned(), "A trip with a destination counts as unassigned.")
	mule.bot_control("home")
	TEST_ASSERT(findtext(mule.trip_history[length(mule.trip_history)], "recalled"), "Return Home did not end the delivery as recalled.")
	TEST_ASSERT_NOTEQUAL(mule.ai_controller.blackboard[BB_MULEBOT_DESTINATION_BEACON], "Somewhere Stale", "Return Home kept the old destination.")
	TEST_ASSERT(mule.recalled, "The trip home is not marked as a recall.")

	// Switching off mid-trip drops the destination
	mule.bot_reset()
	mule.set_destination("Another Stale Spot")
	mule.begin_trip(MULE_TRIP_EMPTY, "Another Stale Spot")
	mule.turn_off()
	TEST_ASSERT_NULL(mule.trip, "Switching off left the trip running.")
	TEST_ASSERT_NULL(mule.ai_controller.blackboard[BB_MULEBOT_DESTINATION_BEACON], "Switching off kept the destination.")

/// A receiving windoor only blocks a delivery from its own edge.
/datum/unit_test/mule_custom_delivery_window

/datum/unit_test/mule_custom_delivery_window/Run()
	var/obj/machinery/navbeacon/beacon = allocate(/obj/machinery/navbeacon, run_loc_floor_bottom_left)
	var/turf/drop = get_step(beacon, NORTH)
	var/obj/machinery/door/window/window = allocate(/obj/machinery/door/window, drop)
	window.setDir(NORTH)
	TEST_ASSERT(mule_custom_drop_clear(drop, beacon), "A delivery window on the far side blocked a crate.")
	window.setDir(SOUTH)
	TEST_ASSERT(!mule_custom_drop_clear(drop, beacon), "A closed window on the near side was ignored.")
	window.setDir(NORTH)
	// Snapshot 147: Meta's engineering drop square also has a plain window along one side, which leaves it open to a crate
	var/obj/structure/window/reinforced/side = allocate(/obj/structure/window/reinforced/spawner/directional/east, drop)
	TEST_ASSERT(mule_custom_drop_clear(drop, beacon), "A window along the side of the drop square blocked a crate.")
	side.setDir(SOUTH)
	TEST_ASSERT(!mule_custom_drop_clear(drop, beacon), "A window on the beacon's edge of the drop square was ignored.")
	qdel(side)
	allocate(/obj/structure/closet/crate, drop)
	TEST_ASSERT(!mule_custom_drop_clear(drop, beacon), "A second shipment would land inside the first.")
	var/mob/living/basic/bot/mulebot/custom/first = allocate(/mob/living/basic/bot/mulebot/custom, run_loc_floor_bottom_left)
	var/mob/living/basic/bot/mulebot/custom/second = allocate(/mob/living/basic/bot/mulebot/custom, run_loc_floor_bottom_left)
	// The unit-test room is indestructible turf, not the ordinary floor used by Cargo.
	var/turf/left = locate(beacon.x + 3, beacon.y + 1, beacon.z)
	var/turf/right = locate(beacon.x + 3, beacon.y + 2, beacon.z)
	var/old_left = left.type
	var/old_right = right.type
	left = left.ChangeTurf(/turf/open/floor/iron)
	right = right.ChangeTurf(/turf/open/floor/iron)
	first.parking_target = mule_custom_parking(first, beacon)
	var/turf/other = mule_custom_parking(second, beacon)
	left.ChangeTurf(old_left)
	right.ChangeTurf(old_right)
	TEST_ASSERT_NOTNULL(first.parking_target, "No room to park on an empty test floor.")
	TEST_ASSERT(other && other != first.parking_target, "Both MULEs reserved the same square.")
