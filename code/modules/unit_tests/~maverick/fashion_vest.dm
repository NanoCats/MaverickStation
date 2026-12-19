/// The fashion armor vest is a real armor vest with two GAGS colours on the item and when worn
/datum/unit_test/fashion_vest

/datum/unit_test/fashion_vest/Run()
	var/obj/item/clothing/suit/armor/vest/fashion/vest = allocate(/obj/item/clothing/suit/armor/vest/fashion)
	var/obj/item/clothing/suit/armor/vest/stock = allocate(/obj/item/clothing/suit/armor/vest)
	TEST_ASSERT_EQUAL(vest.get_armor_rating(BULLET), stock.get_armor_rating(BULLET), "The fashion vest does not stop bullets like a stock vest")
	for(var/config_type in list(/datum/greyscale_config/fashion_vest, /datum/greyscale_config/fashion_vest/worn))
		var/datum/greyscale_config/config = SSgreyscale.configurations["[config_type]"]
		TEST_ASSERT_NOTNULL(config, "[config_type] did not load")
		TEST_ASSERT_EQUAL(config.expected_colors, 2, "[config_type] should take two colours")
	TEST_ASSERT_EQUAL(length(SSgreyscale.ParseColorString(vest.greyscale_colors)), 2, "The vest's default colours are not two colours")
	var/mob/living/carbon/human/consistent/wearer = allocate(/mob/living/carbon/human/consistent)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(vest, ITEM_SLOT_OCLOTHING, disable_warning = TRUE), "Could not wear the fashion vest")
