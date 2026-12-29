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
	TEST_ASSERT_NULL(automaton.shoes, "The suit's boots did not pull in.")
	var/list/missing = brain.missing_clothes()
	TEST_ASSERT(!("[ITEM_SLOT_FEET]" in missing), "A unit whose MODsuit boots stand in for its shoes counted its shoes as lost.")
