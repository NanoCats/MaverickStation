/// Every star count has a music tier, and every tier has music to play, shipped or dropped in
/datum/unit_test/amas_wanted_music

/datum/unit_test/amas_wanted_music/Run()
	amas_test_reset_wanted()
	for(var/tier in list(AMAS_MUSIC_LOW, AMAS_MUSIC_MID, AMAS_MUSIC_HIGH, AMAS_MUSIC_LOCKON))
		TEST_ASSERT_NOTNULL(GLOB.amas_wanted_music_shipped[tier], "No loop ships for the [tier] tier.")
		TEST_ASSERT(isfile(SSamas.wanted_music_file(tier)), "The [tier] tier has no music to play.")

	var/mob/living/carbon/human/suspect = amas_test_person(run_loc_floor_bottom_left, "Music Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	var/list/expected = list(AMAS_MUSIC_LOW, AMAS_MUSIC_LOW, AMAS_MUSIC_MID, AMAS_MUSIC_MID, AMAS_MUSIC_HIGH, AMAS_MUSIC_LOCKON)
	for(var/star_count in 1 to AMAS_STARS_MAX)
		entry.stars = star_count
		TEST_ASSERT_EQUAL(entry.get_music_tier(), expected[star_count], "[star_count] stars picked the wrong music.")
	entry.stars = 2
	entry.locked_on = TRUE
	TEST_ASSERT_EQUAL(entry.get_music_tier(), AMAS_MUSIC_LOCKON, "Being locked on did not play the lock on music.")
	entry.locked_on = FALSE

	// Nobody at the screen: nothing plays, and nothing breaks
	entry.update_music(null)
	TEST_ASSERT_NULL(entry.music_tier, "Music was set playing for nobody.")
	amas_test_reset_wanted()
