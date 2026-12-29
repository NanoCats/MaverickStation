/// Emagging a vendor unlocks contraband and cuts prices once, and rebuilds keep the cut without stacking it.
/datum/unit_test/emag_vendor_deals

/datum/unit_test/emag_vendor_deals/Run()
	var/obj/machinery/vending/cigarette/vendor = allocate(/obj/machinery/vending/cigarette)
	TEST_ASSERT(length(vendor.product_records), "Test vendor has no products.")
	TEST_ASSERT(length(vendor.hidden_records), "Test vendor has no contraband.")
	TEST_ASSERT(!vendor.extended_inventory, "Test vendor starts with contraband unlocked.")
	var/list/built_prices = record_prices(vendor)

	TEST_ASSERT(vendor.emag_act(null, null), "emag_act did not report success.")
	TEST_ASSERT(vendor.extended_inventory, "Emagging did not unlock contraband.")
	check_prices(vendor, built_prices, "after emag")

	TEST_ASSERT(!vendor.emag_act(null, null), "A second emag_act reported success.")
	check_prices(vendor, built_prices, "after a second emag")

	// reset_prices works out base prices its own way, so take them from a clean vendor.
	var/obj/machinery/vending/cigarette/clean_vendor = allocate(/obj/machinery/vending/cigarette)
	clean_vendor.reset_prices(clean_vendor.product_records, clean_vendor.coin_records + clean_vendor.hidden_records)
	vendor.reset_prices(vendor.product_records, vendor.coin_records + vendor.hidden_records)
	check_prices(vendor, record_prices(clean_vendor), "after reset_prices")

	vendor.RefreshParts()
	check_prices(vendor, built_prices, "after RefreshParts")

	var/obj/machinery/vending/custom/player_vendor = allocate(/obj/machinery/vending/custom)
	player_vendor.emag_act(null, null)
	TEST_ASSERT(!player_vendor.extended_inventory, "A player vendor got contraband unlocked.")

/// Prices keyed by list and product path, so records rebuilt by RefreshParts still line up.
/datum/unit_test/emag_vendor_deals/proc/record_prices(obj/machinery/vending/vendor)
	. = list()
	for(var/datum/data/vending_product/record as anything in vendor.product_records)
		.["product [record.product_path]"] = record.price
	for(var/datum/data/vending_product/record as anything in vendor.coin_records)
		.["premium [record.product_path]"] = record.price
	for(var/datum/data/vending_product/record as anything in vendor.hidden_records)
		.["contraband [record.product_path]"] = record.price

/datum/unit_test/emag_vendor_deals/proc/check_prices(obj/machinery/vending/vendor, list/base_prices, when)
	var/list/current_prices = record_prices(vendor)
	for(var/key in base_prices)
		var/base_price = base_prices[key]
		var/expected = base_price > 0 ? max(round(base_price * MAVERICK_EMAG_VENDOR_PRICE_MULT, 1), 1) : base_price
		TEST_ASSERT_EQUAL(current_prices[key], expected, "[key] has the wrong price [when].")
