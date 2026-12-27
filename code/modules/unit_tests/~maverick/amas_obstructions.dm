/// Units deal with junk in their way by their job: anyone drags loose things aside, engineers take furniture apart, security breaches only when cleared to
/datum/unit_test/amas_obstructions

/datum/unit_test/amas_obstructions/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/blocked = locate(start.x + 1, start.y, start.z)

	// A loose crate in the way gets dragged aside
	var/datum/amas_brain/generic/helper = amas_test_responder(start, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += helper.body
	var/obj/structure/closet/crate/junk = allocate(/obj/structure/closet/crate, blocked)
	var/turf/far = run_loc_floor_top_right
	var/obj/structure/closet/crate/remote_crate = allocate(/obj/structure/closet/crate, far)
	helper.obstruction = far
	helper.obstruction_from = get_step(far, WEST)
	helper.obstruction_started = world.time
	helper.skip_until[REF(helper.obstruction_from)] = world.time + 1 MINUTES
	TEST_ASSERT(!helper.work_obstruction() && !helper.obstruction, "Repeated a failed route to a blocked approach.")
	qdel(remote_crate)
	TEST_ASSERT_EQUAL(length(amas_obstructions_on(blocked)), 1, "A loose crate did not count as in the way.")
	helper.obstruction = blocked
	helper.obstruction_started = world.time
	helper.work_obstruction()
	TEST_ASSERT_NOTEQUAL(get_turf(junk), blocked, "The crate in the way was not dragged aside.")
	helper.work_obstruction()
	TEST_ASSERT_NULL(helper.obstruction, "The unit did not notice the way was clear.")

	// A table in the way gets climbed over: anyone can, it is quick, and it breaks nothing
	var/obj/structure/table/table = allocate(/obj/structure/table, blocked)
	helper.obstruction = blocked
	helper.obstruction_started = world.time
	helper.work_obstruction()
	TEST_ASSERT_EQUAL(helper.climbing_onto, blocked, "The unit did not start climbing over the table in its way.")
	helper.obstruction_work_until = world.time - 1
	helper.work_obstruction()
	TEST_ASSERT_EQUAL(get_turf(helper.body), blocked, "The unit did not end up on the table it climbed.")
	TEST_ASSERT(!QDELETED(table) && table.density, "Climbing over the table broke it or left it walk-through.")
	TEST_ASSERT_NULL(helper.obstruction, "The unit did not move on after climbing over the table.")
	helper.body.forceMove(start)
	qdel(table)

	// An anchored girder: an ordinary unit asks for help and does not try the same girder again, an engineer takes it apart
	var/obj/structure/girder/girder = allocate(/obj/structure/girder, blocked)
	helper.obstruction = blocked
	helper.obstruction_started = world.time
	helper.work_obstruction()
	TEST_ASSERT(SSamas.obstruction_requests[blocked], "A unit that could not clear a girder did not ask engineering.")
	TEST_ASSERT(world.time < helper.obstruction_failed[amas_obstruction_signature(blocked)], "The failed blockage was not remembered.")
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(locate(start.x, start.y + 1, start.z), /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	engineer.obstruction = blocked
	engineer.obstruction_started = world.time
	engineer.work_obstruction()
	TEST_ASSERT(engineer.obstruction_work_until, "The engineer did not start taking the girder apart.")
	engineer.obstruction_work_until = world.time - 1
	engineer.work_obstruction()
	TEST_ASSERT(QDELETED(girder), "The engineer did not take the girder apart.")
	SSamas.obstruction_requests -= blocked

	// Walls, windows and machines are the station, not obstructions
	var/obj/structure/window/fulltile/window = allocate(/obj/structure/window/fulltile, blocked)
	TEST_ASSERT(!length(amas_obstructions_on(blocked)), "A window counted as junk in the way.")
	qdel(window)

	// A breaching charge breaks up a barricade and nothing else, and security only plants one when cleared to
	var/obj/structure/barricade/wooden/barricade = allocate(/obj/structure/barricade/wooden, blocked)
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	TEST_ASSERT(locate(/obj/item/breaching_charge) in officer.body.get_all_contents(), "Security was not issued breaching charges.")
	officer.obstruction = blocked
	officer.obstruction_for = WEAKREF(helper.body)
	TEST_ASSERT(!officer.breach_authorized(), "Security may blow a barricade to reach someone with no stars at green alert.")
	// Red alert alone is not a reason: the way has to lead to someone wanted
	var/old_level = SSsecurity_level.get_current_level_as_number()
	SSsecurity_level.set_level(SEC_LEVEL_RED, announce = FALSE)
	TEST_ASSERT(!officer.breach_authorized(), "Security may blow a barricade at red alert to reach someone with no stars.")
	officer.obstruction_for = null
	TEST_ASSERT(!officer.breach_authorized(), "Security may blow a barricade at red alert with nobody to reach.")
	SSsecurity_level.set_level(old_level, announce = FALSE)
	officer.obstruction_for = WEAKREF(helper.body)
	var/obj/item/breaching_charge/charge = allocate(/obj/item/breaching_charge, blocked)
	charge.detonate()
	TEST_ASSERT(QDELETED(barricade), "The breaching charge left the barricade standing.")
	officer.obstruction = null
