/// Checks that cargo bay markings are told apart from other floor decals, and that deliveries take marked tiles first.
/datum/unit_test/marked_cargo_bays

/datum/unit_test/marked_cargo_bays/Run()
	var/turf/plain = run_loc_floor_bottom_left
	var/turf/bot_tile = get_step(plain, EAST)
	var/turf/delivery_tile = get_step(bot_tile, EAST)
	var/turf/arrows_tile = get_step(delivery_tile, EAST)

	add_decal(bot_tile, "bot")
	add_decal(delivery_tile, "delivery_red")
	add_decal(arrows_tile, "arrows")

	TEST_ASSERT(!turf_is_cargo_bay(plain), "A plain floor was read as a cargo bay.")
	TEST_ASSERT(turf_is_cargo_bay(bot_tile), "A bot marking was not read as a cargo bay.")
	TEST_ASSERT(turf_is_cargo_bay(delivery_tile), "A red delivery marking was not read as a cargo bay.")
	TEST_ASSERT(!turf_is_cargo_bay(arrows_tile), "An arrows decal was read as a cargo bay.")

	remove_decal(bot_tile, "bot")
	TEST_ASSERT(!turf_is_cargo_bay(bot_tile), "A tile kept its cargo bay marking after the decal was removed.")
	remove_decal(delivery_tile, "delivery_red")
	remove_decal(arrows_tile, "arrows")

	// Marked tiles go first, then everything else.
	var/list/empty_turfs = list(plain, delivery_tile, arrows_tile)
	var/list/marked_bays = list(delivery_tile)
	TEST_ASSERT_EQUAL(take_cargo_turf(empty_turfs, marked_bays), delivery_tile, "A free marked bay was not used first.")
	TEST_ASSERT(!(delivery_tile in empty_turfs), "A used bay stayed in the free tile list.")
	TEST_ASSERT_EQUAL(length(marked_bays), 0, "A used bay stayed in the bay list.")
	var/turf/random_pick = take_cargo_turf(empty_turfs, marked_bays)
	TEST_ASSERT(random_pick == plain || random_pick == arrows_tile, "Full bays did not fall back to the free tiles.")
	TEST_ASSERT_EQUAL(length(empty_turfs), 1, "The fallback pick did not use up a free tile.")

/datum/unit_test/marked_cargo_bays/proc/add_decal(turf/target, icon_state)
	target.AddElement(/datum/element/decal, 'icons/turf/decals.dmi', icon_state, SOUTH, null, TURF_DECAL_LAYER, 255, null, null, FALSE, null)

/datum/unit_test/marked_cargo_bays/proc/remove_decal(turf/target, icon_state)
	target.RemoveElement(/datum/element/decal, 'icons/turf/decals.dmi', icon_state, SOUTH, null, TURF_DECAL_LAYER, 255, null, null, FALSE, null)
