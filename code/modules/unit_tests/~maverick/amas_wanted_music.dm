/// Every star count has a music tier, and every tier has music to play, shipped or dropped in
/datum/unit_test/amas_wanted_music

/datum/unit_test/amas_wanted_music/Run()
	amas_test_reset_wanted()
	for(var/tier in list(AMAS_MUSIC_LOW, AMAS_MUSIC_MID, AMAS_MUSIC_HIGH, AMAS_MUSIC_LOCKON))
		TEST_ASSERT_NOTNULL(amas_wanted_music_shipped(tier), "No loop ships for the [tier] tier.")
		TEST_ASSERT(isfile(SSamas.wanted_music_file(tier)), "The [tier] tier has no music to play.")
		if(!SSamas.wanted_music_custom[tier])
			TEST_ASSERT(SSamas.wanted_music_bar(tier) > 0, "The shipped [tier] loop has no bar length to time a change by.")
	TEST_ASSERT(isfile(SSamas.wanted_music_stinger), "There is no stinger for a change up a tier.")

	// Drop-in names: the tier, then a separator and anything
	TEST_ASSERT(amas_music_file_for("low.ogg", AMAS_MUSIC_LOW), "low.ogg did not count as low tier music.")
	TEST_ASSERT(amas_music_file_for("low_rooftops.ogg", AMAS_MUSIC_LOW), "low_rooftops.ogg did not count as low tier music.")
	TEST_ASSERT(amas_music_file_for("Mid - Night Drive.MP3", AMAS_MUSIC_MID), "A capitalised mp3 with a dash did not count.")
	TEST_ASSERT(!amas_music_file_for("lockon.ogg", AMAS_MUSIC_LOW), "lockon.ogg counted as low tier music.")
	TEST_ASSERT(!amas_music_file_for("lowkey.ogg", AMAS_MUSIC_LOW), "lowkey.ogg counted as low tier music.")
	TEST_ASSERT(!amas_music_file_for("low.txt", AMAS_MUSIC_LOW), "A text file counted as music.")
	TEST_ASSERT(amas_music_file_for("Medium.ogg", AMAS_MUSIC_MID), "Medium.ogg did not count as mid tier music.")
	TEST_ASSERT(amas_music_file_for("low.ogg.ogg", AMAS_MUSIC_LOW), "A doubled extension did not count.")
	TEST_ASSERT(amas_music_file_for("Lock-On.ogg", AMAS_MUSIC_LOCKON), "Lock-On.ogg did not count as lock-on music.")
	TEST_ASSERT(!amas_music_file_for("medic.ogg", AMAS_MUSIC_MID), "medic.ogg counted as mid tier music.")
	TEST_ASSERT(amas_music_folder_for("Medium/", AMAS_MUSIC_MID), "A Medium folder did not count for the mid tier.")
	TEST_ASSERT(amas_music_rank(AMAS_MUSIC_LOCKON) > amas_music_rank(AMAS_MUSIC_HIGH), "Lock on does not rank above high.")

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
