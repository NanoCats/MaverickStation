/// With "Move job and quirk items to case", quirk items go in the job gear case, and vision aids stay put
/datum/unit_test/declutter_quirk_items

/datum/unit_test/declutter_quirk_items/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/quirk/item_quirk/immunodeficiency/quirk = new
	quirk.quirk_holder = target
	quirk.maverick_declutter = TRUE
	quirk.give_item_to_holder(/obj/item/clothing/mask/surgical, list(LOCATION_MASK, LOCATION_HANDS))
	quirk.give_item_to_holder(/obj/item/storage/pill_bottle/immunodeficiency, list(LOCATION_LPOCKET, LOCATION_HANDS))
	TEST_ASSERT_NULL(target.wear_mask, "A decluttered quirk mask was put on the face")
	var/obj/item/storage/briefcase/empty/job_gear/case = locate() in target.held_items
	TEST_ASSERT_NOTNULL(case, "No job gear case in hand after decluttering")
	TEST_ASSERT(locate(/obj/item/clothing/mask/surgical) in case, "The quirk mask is not in the case")
	TEST_ASSERT(locate(/obj/item/storage/pill_bottle/immunodeficiency) in case, "The quirk pill bottle is not in the case")
	quirk.quirk_holder = null
	qdel(quirk)

	var/datum/quirk/item_quirk/nearsighted/eyes = new
	eyes.quirk_holder = target
	eyes.maverick_declutter = TRUE
	eyes.give_item_to_holder(/obj/item/clothing/glasses/regular, list(LOCATION_EYES, LOCATION_HANDS))
	TEST_ASSERT(istype(target.glasses, /obj/item/clothing/glasses/regular), "Prescription glasses went in the case instead of on the face")
	eyes.quirk_holder = null
	qdel(eyes)
	QDEL_NULL(case)

/// With a case choice, held job items and worn weapons go in the job gear case; tanks and bag contents stay
/datum/unit_test/job_case_held_and_weapons

/datum/unit_test/job_case_held_and_weapons/Run()
	var/mob/living/carbon/human/consistent/person = allocate(/mob/living/carbon/human/consistent)
	// The belt and pocket slots need a jumpsuit
	person.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING, disable_warning = TRUE)
	var/obj/item/clipboard/board = allocate(/obj/item/clipboard)
	person.put_in_hands(board)
	var/obj/item/storage/belt/utility/belt_holder = allocate(/obj/item/storage/belt/utility)
	person.equip_to_slot_if_possible(belt_holder, ITEM_SLOT_BELT, disable_warning = TRUE)
	var/obj/item/tank/internals/emergency_oxygen/tank = allocate(/obj/item/tank/internals/emergency_oxygen)
	person.put_in_hands(tank)
	var/obj/item/melee/baton/telescopic/baton = allocate(/obj/item/melee/baton/telescopic)
	person.equip_to_slot_if_possible(baton, ITEM_SLOT_LPOCKET, disable_warning = TRUE)
	var/baton_pocketed = person.l_store == baton
	TEST_ASSERT_EQUAL(person.belt, belt_holder, "Setup failed: the toolbelt did not go on")

	person.case_held_items_and_weapons()
	var/obj/item/storage/briefcase/empty/job_gear/case = person.get_job_gear_case()
	TEST_ASSERT_EQUAL(board.loc, case, "The held clipboard did not go in the case")
	TEST_ASSERT_EQUAL(person.belt, belt_holder, "A belt that is not a weapon was taken off")
	TEST_ASSERT(tank in person.held_items, "The air tank left our hands")
	if(baton_pocketed)
		TEST_ASSERT_EQUAL(baton.loc, case, "The pocketed baton did not go in the case")
