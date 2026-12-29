/// The Fleshmind (wireweed) event has no player minimum and takes its earliest start from the Maverick config.
/datum/unit_test/fleshmind_config

/datum/unit_test/fleshmind_config/Run()
	var/datum/round_event_control/fleshmind/event = new
	TEST_ASSERT_EQUAL(event.min_players, 0, "The Fleshmind event kept a player minimum")
	TEST_ASSERT_EQUAL(event.earliest_start, CONFIG_GET(number/maverick_fleshmind_earliest_minutes) * (1 MINUTES), "The Fleshmind event ignored MAVERICK_FLESHMIND_EARLIEST_MINUTES")
	qdel(event)

/// No random event the storyteller or the events subsystem holds has a player minimum.
/datum/unit_test/no_event_player_minimums

/datum/unit_test/no_event_player_minimums/Run()
	for(var/datum/round_event_control/event as anything in SSgamemode.control | SSevents.control)
		TEST_ASSERT_EQUAL(event.min_players, 0, "[event.type] kept a player minimum")
