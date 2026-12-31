/**
 * Aeri's notes after snapshot 93: doors the core opens shutting before the unit gets through, and units left naked.
 */
/datum/unit_test/amas_snap93
	abstract_type = /datum/unit_test/amas_snap93

/datum/unit_test/amas_snap93/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// A door the core opened for a unit stays open past its own timer until the unit is through, then shuts
/datum/unit_test/amas_snap93/door_hold

/datum/unit_test/amas_snap93/door_hold/Run()
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(1, 0))
	var/mob/living/carbon/human/unit = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	door.open()
	TEST_ASSERT(!door.density, "The airlock did not open.")
	new /datum/amas_door_hold(door, unit)
	sleep(10 SECONDS)
	TEST_ASSERT(!door.density, "The airlock shut on its own timer while the unit it was opened for still had to come through.")
	unit.forceMove(tile(1, 0))
	sleep(2 SECONDS)
	unit.forceMove(tile(2, 0))
	sleep(5 SECONDS)
	TEST_ASSERT(door.density, "The airlock stayed open after the unit had gone through.")

/// A unit whose route door the core opened steps into the doorway at once, where the door cannot shut on it
/datum/unit_test/amas_snap93/route_door_step

/datum/unit_test/amas_snap93/route_door_step/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(tile(0, 0), janitor)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/janitor(automaton, tile(0, 0), null, janitor)
	brain.paused = TRUE
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(1, 0))
	var/obj/item/trash = allocate(/obj/item/trash/candy, tile(4, 0))
	brain.waiting_door = WEAKREF(door)
	brain.waiting_target = WEAKREF(trash)
	brain.door_retry_at = world.time + 10 SECONDS
	door.open()
	brain.check_route_door()
	TEST_ASSERT_EQUAL(get_turf(automaton), get_turf(door), "The unit did not step into the doorway once the door opened for it.")

/// A unit whose jumpsuit and shoes are gone takes new ones from a wardrobe vendor and puts them on
/datum/unit_test/amas_snap93/redress

/datum/unit_test/amas_snap93/redress/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(tile(0, 0), janitor)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/janitor(automaton, tile(0, 0), null, janitor)
	brain.paused = TRUE
	TEST_ASSERT_NOTNULL(automaton.w_uniform, "The janitor unit started without a jumpsuit.")
	qdel(automaton.w_uniform)
	qdel(automaton.shoes)
	var/list/missing = brain.missing_clothes()
	TEST_ASSERT_EQUAL(length(missing), 2, "A unit with no jumpsuit or shoes did not miss both.")
	var/obj/machinery/vending/wardrobe/jani_wardrobe/vendor = allocate(/obj/machinery/vending/wardrobe/jani_wardrobe, tile(3, 0))
	vendor.set_machine_stat(NONE)
	TEST_ASSERT_EQUAL(brain.find_clothes_vendor(missing), vendor, "A unit with its clothes gone did not find the JaniDrobe.")
	var/datum/amas_task/redress/redress = new(brain)
	redress.target = vendor
	redress.do_job(automaton)
	TEST_ASSERT_NOTNULL(automaton.w_uniform, "The unit did not put on a jumpsuit from the vendor.")
	TEST_ASSERT_NOTNULL(automaton.shoes, "The unit did not put on shoes from the vendor.")
	TEST_ASSERT(!length(brain.missing_clothes()), "The unit still misses clothes after dressing.")
	allocated += automaton.w_uniform
	allocated += automaton.shoes
	qdel(redress)

/// A unit whose built-in MODsuit took the place of its shoes does not go for new shoes when the boots pull in
/datum/unit_test/amas_snap93/redress_suit_boots

/datum/unit_test/amas_snap93/redress_suit_boots/Run()
	var/datum/job/atmos = SSjob.get_job_type(/datum/job/atmospheric_technician)
	var/mob/living/carbon/human/automaton = create_amas_automaton(tile(0, 0), atmos)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/atmospherics(automaton, tile(0, 0), null, atmos)
	brain.paused = TRUE
	var/obj/item/mod/control/suit = amas_give_built_in_suit(automaton, /obj/item/mod/control/pre_equipped/atmospheric)
	TEST_ASSERT(istype(suit), "The atmos unit did not get its built-in suit.")
	var/obj/item/boots = suit.get_part_from_slot(ITEM_SLOT_FEET)
	TEST_ASSERT_NOTNULL(boots, "The atmos suit has no boots.")
	suit.retract(null, boots, instant = TRUE)
	TEST_ASSERT_EQUAL(boots.loc, suit, "The suit's boots did not pull in.")
	qdel(automaton.shoes)
	var/list/missing = brain.missing_clothes()
	TEST_ASSERT(!("[ITEM_SLOT_FEET]" in missing), "A unit whose MODsuit boots stand in for its shoes counted its shoes as lost.")

/// Leadership's call after snapshot 93: officers carry the security MODsuit in their frame, with its jetpack and a holster on the chestplate
/datum/unit_test/amas_snap93/officer_suit
	/// Turfs the test made into space, to put back
	var/list/spaced = list()

/datum/unit_test/amas_snap93/officer_suit/Destroy()
	for(var/turf/spot as anything in spaced)
		spot.ChangeTurf(spaced[spot])
	return ..()

/datum/unit_test/amas_snap93/officer_suit/Run()
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(tile(0, 1), officer_job)
	allocated += officer
	var/datum/amas_brain/security/brain = new /datum/amas_brain/security(officer, tile(0, 1), null, officer_job)
	brain.paused = TRUE
	var/obj/item/mod/control/suit = officer.back
	TEST_ASSERT(amas_is_built_in_suit(suit), "The officer was not built with its MODsuit.")
	TEST_ASSERT(istype(suit, /obj/item/mod/control/pre_equipped/security), "The officer's built-in suit is not the security MODsuit.")
	TEST_ASSERT(locate(/obj/item/mod/module/storage/large_capacity) in suit.modules, "The officer's suit did not get the full-size storage module.")
	TEST_ASSERT_NULL(amas_suit_jetpack(officer), "The officer's suit was running indoors with nothing calling for it.")
	TEST_ASSERT(istype(officer.s_store, /obj/item/gun), "The officer's sidearm is not holstered.")
	// Snapshot 132: the suit stays folded until something calls for it, like the jetpack
	brain.want_suit()
	sleep(2 SECONDS)
	brain.start_jetpack()
	sleep(0.5 SECONDS)
	var/obj/item/mod/module/jetpack/jetpack = amas_suit_jetpack(officer)
	TEST_ASSERT_NOTNULL(jetpack, "The officer's suit has no running jetpack module once it is on.")
	TEST_ASSERT(jetpack.active, "The officer's jetpack is not switched on.")
	TEST_ASSERT(istype(officer.s_store, /obj/item/gun), "The officer's sidearm is not holstered on the suit.")
	for(var/obj/item/thing in get_turf(officer))
		TEST_FAIL("The officer dropped [thing] on the floor when its suit went on.")

	// Routes cross open space only to reach something out there
	var/obj/item/indoors = allocate(/obj/item/trash/candy, tile(4, 1))
	TEST_ASSERT(!brain.may_cross_space(indoors), "The officer would take a route through space to reach something indoors.")
	for(var/dx in 1 to 3)
		for(var/dy in 2 to 4)
			var/turf/spot = tile(dx, dy)
			spaced[spot] = spot.type
			spot.ChangeTurf(/turf/open/space)
	var/obj/item/outside = allocate(/obj/item/trash/candy, tile(2, 3))
	TEST_ASSERT(brain.may_cross_space(outside), "An officer with a running jetpack would not cross space to reach something out there.")

	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/sweeper = create_amas_automaton(tile(0, 0), janitor)
	allocated += sweeper
	var/datum/amas_brain/sweeper_brain = new /datum/amas_brain/janitor(sweeper, tile(0, 0), null, janitor)
	sweeper_brain.paused = TRUE
	TEST_ASSERT(!sweeper_brain.may_cross_space(outside), "A unit with no jetpack would take a route through space.")

	// The officer flies out to it, and does not drift once there
	var/flight_ends = world.time + 15 SECONDS
	while(get_dist(officer, outside) > 1 && world.time < flight_ends)
		if(!brain.move_loop)
			brain.path_to(outside)
		sleep(0.5 SECONDS)
	TEST_ASSERT(get_dist(officer, outside) <= 1, "The officer did not fly out to the thing in space. It is at [officer.x - run_loc_floor_bottom_left.x],[officer.y - run_loc_floor_bottom_left.y].")
	TEST_ASSERT(isspaceturf(get_turf(officer)), "The officer did not go out into space.")
	TEST_ASSERT(officer.Process_Spacemove(NONE), "The officer in space cannot move under its own power.")
	TEST_ASSERT(!brain.check_adrift(), "The officer with a running jetpack counted itself adrift.")
	brain.stop_moving()
	TEST_ASSERT(brain.may_cross_space(indoors), "An officer out in space would not cross space to get back inside.")
