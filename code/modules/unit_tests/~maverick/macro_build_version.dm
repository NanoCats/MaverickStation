/// Macro recordings name the same build as the Status tab, so a recording can be matched to the snapshot it came from
/datum/unit_test/macro_build_version

/datum/unit_test/macro_build_version/Run()
	var/list/version = amas_game_version()
	TEST_ASSERT_EQUAL(version["build"], maverick_build_text(), "The recording's build is not the Status tab's Build line")
	TEST_ASSERT(findtext(version["build"], MAVERICK_VERSION) == 1, "The recording's build does not start with the Maverick version")
