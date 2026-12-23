/// The mech pilot suit is back in the RoboVend's contraband.
/datum/unit_test/robo_wardrobe_mech_suit

/datum/unit_test/robo_wardrobe_mech_suit/Run()
	var/obj/machinery/vending/wardrobe/robo_wardrobe/vendor = allocate(/obj/machinery/vending/wardrobe/robo_wardrobe)
	for(var/datum/data/vending_product/record as anything in vendor.hidden_records)
		if(record.product_path == /obj/item/clothing/under/costume/mech_suit)
			return
	TEST_FAIL("The RoboVend has no mech pilot suit in its contraband")
