/// Units deal with junk in their way by their job: anyone drags loose things aside, engineers take furniture apart, security breaches only when cleared to
/datum/unit_test/amas_obstructions

/datum/unit_test/amas_obstructions/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/blocked = locate(start.x + 1, start.y, start.z)

	// A loose crate in the way gets dragged aside
	var/datum/amas_brain/generic/porter = amas_test_responder(start, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += porter.body
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, blocked)
	TEST_ASSERT_EQUAL(length(amas_obstructions_on(blocked)), 1, "A loose crate did not count as in the way.")
	porter.obstruction = blocked
	porter.obstruction_started = world.time
	porter.work_obstruction()
	TEST_ASSERT_NOTEQUAL(get_turf(crate), blocked, "The crate in the way was not dragged aside.")
	porter.work_obstruction()
	TEST_ASSERT_NULL(porter.obstruction, "The unit did not notice the way was clear.")

	// An anchored table: an ordinary unit asks for help and does not try the same table again, an engineer takes it apart
	var/obj/structure/table/table = allocate(/obj/structure/table, blocked)
	porter.obstruction = blocked
	porter.obstruction_started = world.time
	porter.work_obstruction()
	TEST_ASSERT(SSamas.obstruction_requests[blocked], "A unit that could not clear a table did not ask engineering.")
	TEST_ASSERT(world.time < porter.obstruction_failed[amas_obstruction_signature(blocked)], "The failed blockage was not remembered.")
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(locate(start.x, start.y + 1, start.z), /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	engineer.obstruction = blocked
	engineer.obstruction_started = world.time
	engineer.work_obstruction()
	TEST_ASSERT(engineer.obstruction_work_until, "The engineer did not start taking the table apart.")
	engineer.obstruction_work_until = world.time - 1
	engineer.work_obstruction()
	TEST_ASSERT(QDELETED(table), "The engineer did not take the table apart.")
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
	officer.obstruction_for = WEAKREF(porter.body)
	TEST_ASSERT(!officer.breach_authorized(), "Security may blow a barricade to reach someone with no stars at green alert.")
	var/obj/item/breaching_charge/charge = allocate(/obj/item/breaching_charge, blocked)
	charge.detonate()
	TEST_ASSERT(QDELETED(barricade), "The breaching charge left the barricade standing.")
	officer.obstruction = null
