/// Copy Status turns the stat panel's entries into plain lines, keeping link labels and same_line joins
/datum/unit_test/copy_status_text

/datum/unit_test/copy_status_text/Run()
	var/list/entries = list(
		list("Map: Test Station", " (Feedback)", "action=openLink&link=x"),
		list("same_line", " | (View in Browser)", "action=openWebMap"),
		"Round ID: 7",
		"",
		"Build: 26.1-snapshot-7",
	)
	var/expected = "Map: Test Station (Feedback) | (View in Browser)\nRound ID: 7\n\nBuild: 26.1-snapshot-7"
	TEST_ASSERT_EQUAL(maverick_flatten_status(entries), expected, "Copy Status flattened the panel wrong")
