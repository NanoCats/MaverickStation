/// A lit cigarette notices a fuel tank next to it, but not one across the room or an empty one
/datum/unit_test/cigarette_fueltank

/datum/unit_test/cigarette_fueltank/Run()
	var/obj/item/cigarette/cig = allocate(/obj/item/cigarette, run_loc_floor_bottom_left)
	TEST_ASSERT_NULL(cig.find_ignitable_fueltank(), "Found a fuel tank before any was placed")

	var/turf/far_turf = locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	allocate(/obj/structure/reagent_dispensers/fueltank, far_turf)
	TEST_ASSERT_NULL(cig.find_ignitable_fueltank(), "A fuel tank three tiles away counted as next to the cigarette")

	var/turf/near_turf = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/structure/reagent_dispensers/fueltank/near_tank = allocate(/obj/structure/reagent_dispensers/fueltank, near_turf)
	TEST_ASSERT_EQUAL(cig.find_ignitable_fueltank(), near_tank, "The fuel tank next to the cigarette was not found")

	near_tank.reagents.clear_reagents()
	TEST_ASSERT_NULL(cig.find_ignitable_fueltank(), "An empty fuel tank still counted as able to explode")
