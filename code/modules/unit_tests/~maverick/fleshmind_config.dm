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

/// An admin-started outbreak refuses a wall, and takes a clear floor as asked.
/datum/unit_test/fleshmind_outbreak_turf

/datum/unit_test/fleshmind_outbreak_turf/Run()
	var/turf/open/floor = run_loc_floor_bottom_left
	TEST_ASSERT_EQUAL(maverick_fleshmind_outbreak_turf(floor), floor, "A clear floor was refused for an outbreak")
	var/old_type = floor.type
	var/turf/wall = floor.ChangeTurf(/turf/closed/wall)
	var/turf/wall_result = maverick_fleshmind_outbreak_turf(wall)
	wall.ChangeTurf(old_type)
	TEST_ASSERT_NULL(wall_result, "A wall was accepted for an outbreak")
