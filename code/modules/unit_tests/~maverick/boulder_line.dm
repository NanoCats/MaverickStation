/// Collect from both processors, without minting points or clearing an unanchored machine.
/datum/unit_test/maverick_boulder_line/Run()
	var/turf/spot = get_step(run_loc_floor_bottom_left, EAST)
	var/obj/machinery/mineral/boulder_console/console = allocate(/obj/machinery/mineral/boulder_console, spot)
	var/obj/machinery/bouldertech/refinery/refinery = allocate(/obj/machinery/bouldertech/refinery, get_step(spot, NORTH))
	var/obj/machinery/bouldertech/refinery/smelter/smelter = allocate(/obj/machinery/bouldertech/refinery/smelter, get_step(spot, EAST))
	refinery.points_held = 17
	smelter.points_held = 31
	smelter.set_anchored(FALSE)
	TEST_ASSERT_EQUAL(console.line_points(), 17, "Unanchored machines must be excluded.")
	smelter.set_anchored(TRUE)
	TEST_ASSERT_EQUAL(console.line_points(), 48, "The display should include both machines.")
	TEST_ASSERT_EQUAL(refinery.points_held, 17, "Viewing the balance took points.")
	TEST_ASSERT_EQUAL(console.line_points(collect = TRUE), 48, "Collection lost points.")
	TEST_ASSERT_EQUAL(console.line_points(collect = TRUE), 0, "Repeated swipes duplicated points.")
	TEST_ASSERT_EQUAL(smelter.points_held, 0, "A direct swipe could still pay out.")
