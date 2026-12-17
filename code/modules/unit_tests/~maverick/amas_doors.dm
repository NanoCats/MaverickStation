/// The AMAS core answers "request the AI open this door": it opens for someone with access, turns away the wanted and the unauthorised, and bolts a bolted door again once they are done
/datum/unit_test/amas_doors
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_doors/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/datum/unit_test/amas_doors/Run()
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	amas_test_reset_wanted()
	TEST_ASSERT(!SSamas.player_ai_on_duty(), "A player AI is on duty in the test round.")

	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(2, 2))
	door.req_access = list(ACCESS_VAULT)
	door.bolt()
	allocate(/obj/machinery/camera, get_step(run_loc_floor_bottom_left, NORTH))
	var/mob/living/carbon/human/captain = amas_test_person(tile(1, 2), "Door Captain")
	allocated += captain
	captain.equip_to_slot_or_del(new /obj/item/card/id/advanced/gold/captains_spare(captain), ITEM_SLOT_ID)
	var/mob/living/carbon/human/stranger = amas_test_person(tile(3, 2), "Door Stranger")
	allocated += stranger

	TEST_ASSERT_EQUAL(SSamas.door_request_refusal(door, stranger), "your ID does not have access here", "The core would open a vault door for someone with no ID.")
	TEST_ASSERT_NULL(SSamas.door_request_refusal(door, captain), "The core would not open a vault door for the captain.")
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(captain)
	entry.add_charge("Door test", 1, "test", captain)
	TEST_ASSERT_EQUAL(SSamas.door_request_refusal(door, captain), "you are wanted by security", "The core would open a door for someone wanted by security.")
	amas_test_reset_wanted()

	// Offline, the core answers nothing
	var/obj/machinery/amas_ai_core/core = SSamas.ai_core
	SSamas.ai_core = null
	TEST_ASSERT(!SSamas.door_requested(door, captain), "An offline AMAS core took a door request.")
	SSamas.ai_core = core

	var/escorts_before = length(SSamas.door_escorts)
	TEST_ASSERT(SSamas.answer_door_request(WEAKREF(door), WEAKREF(captain)), "The core did not open the vault door for the captain.")
	TEST_ASSERT(!door.locked, "The core did not unbolt the vault door for the captain.")
	TEST_ASSERT_EQUAL(length(SSamas.door_escorts), escorts_before + 1, "The core did not keep watch on the door it unbolted.")
	var/datum/amas_door_escort/escort = SSamas.door_escorts[length(SSamas.door_escorts)]
	sleep(2 SECONDS)

	// Through the door and back out again
	captain.forceMove(get_turf(door))
	escort.check()
	TEST_ASSERT(escort.went_in, "The core did not see the captain go through.")
	TEST_ASSERT(!door.locked, "The core bolted the door with the captain still in it.")
	captain.forceMove(tile(0, 2))
	escort.check()
	TEST_ASSERT(door.density, "The core did not close the door after the captain came back out.")
	TEST_ASSERT(door.locked, "The core did not bolt the vault door again after the captain came back out.")
	TEST_ASSERT(QDELETED(escort), "The core kept watching a door it had already bolted.")

/datum/unit_test/amas_doors/Destroy()
	SSamas.ai_core = old_core
	return ..()
