/// A hat that fits several slots goes back on the head when the MOD helmet folds away, instead of dropping to the floor.
/datum/unit_test/mod_overslot_multislot

/datum/unit_test/mod_overslot_multislot/Run()
	var/mob/living/carbon/human/consistent/wearer = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/ears/kinky_headphones/headphones = allocate(/obj/item/clothing/ears/kinky_headphones)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(headphones, ITEM_SLOT_HEAD, disable_warning = TRUE), "Could not put the headphones on the head.")
	var/obj/item/mod/control/pre_equipped/standard/suit = allocate(/obj/item/mod/control/pre_equipped/standard)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(suit, ITEM_SLOT_BACK, disable_warning = TRUE), "Could not put the MODsuit on.")
	var/obj/item/helmet = suit.get_part_from_slot(ITEM_SLOT_HEAD)
	TEST_ASSERT(suit.deploy(null, helmet, instant = TRUE), "The helmet did not deploy.")
	TEST_ASSERT_EQUAL(wearer.head, helmet, "The helmet is not on the head.")
	TEST_ASSERT(suit.retract(null, helmet, instant = TRUE), "The helmet did not retract.")
	TEST_ASSERT_EQUAL(wearer.head, headphones, "The headphones did not go back on the head.")
