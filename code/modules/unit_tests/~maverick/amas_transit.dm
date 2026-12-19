/// AMAS bodies plan a transit tube trip to a place they cannot walk to, board, ride and get off at the right stop
/datum/unit_test/amas_transit_tube

/datum/unit_test/amas_transit_tube/Run()
	var/obj/structure/transit_tube/station/board
	var/obj/structure/transit_tube/station/exit
	for(var/obj/structure/transit_tube/station/station as anything in GLOB.amas.tube_stations)
		if(!is_station_level(station.z))
			continue
		var/list/linked = station.amas_linked_stations()
		if(length(linked))
			board = station
			exit = linked[1]
			break
	if(isnull(board))
		TEST_NOTICE(src, "This map has no transit tube line on the station level, skipping.")
		return
	TEST_ASSERT(board in exit.amas_linked_stations(), "A tube line only links one way.")

	var/turf/board_spot = board.amas_board_spot()
	var/turf/exit_spot = exit.amas_board_spot()
	var/datum/amas_brain/brain = amas_test_responder(board_spot, /datum/job/station_engineer, /datum/amas_brain)
	allocated += brain.body
	brain.body.forceMove(board_spot)

	// Planning: board at the station we stand at, get off at the other end
	var/datum/amas_tube_trip/trip = brain.plan_tube_trip(exit_spot)
	TEST_ASSERT_NOTNULL(trip, "No tube trip was planned to the far end of a tube line.")
	TEST_ASSERT_EQUAL(trip.board_ref.resolve(), board, "The trip boards at the wrong station.")
	TEST_ASSERT_EQUAL(trip.exit_ref.resolve(), exit, "The trip gets off at the wrong station.")
	qdel(trip)

	// A failed walk turns into a tube trip, once per target
	brain.path_failed(exit_spot)
	TEST_ASSERT_NOTNULL(brain.tube_trip, "A failed walk did not plan a tube trip.")
	TEST_ASSERT_EQUAL(brain.unreachable[REF(exit_spot)], null, "The target counted as unreachable while a tube trip was planned.")

	// Ride it, one brain tick a second
	var/rode = FALSE
	for(var/i in 1 to 90)
		if(brain.ride_tube())
			rode = TRUE
		else if(brain.tube_trip)
			brain.work_tube_trip()
		else
			break
		sleep(1 SECONDS)
	TEST_ASSERT(rode, "The unit never got in a pod.")
	TEST_ASSERT(get_dist(brain.body, exit) <= 1, "The unit did not get off at the far station. It is at [AREACOORD(brain.body)], the far station at [AREACOORD(exit)].")
	TEST_ASSERT_NULL(brain.tube_trip, "The tube trip was not cleared after getting off.")
	TEST_ASSERT(!istype(brain.body.loc, /obj/structure/transit_tube_pod), "The unit is still in the pod.")
