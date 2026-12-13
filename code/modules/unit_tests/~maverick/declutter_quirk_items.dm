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
