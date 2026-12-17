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
