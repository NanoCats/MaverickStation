/*
 * Emagged vending machines give you cheaper items and unlock the contraband wire.
 *
 * On emag, the contraband stock opens up (the same as pulsing the contraband wire)
 * and every price drops by MAVERICK_EMAG_VENDOR_PRICE_MULT, set in
 * code/__DEFINES/~~~maverick_defines/vending.dm. The discount lives on the product
 * records, so it is put back on whenever upstream rebuilds them: a part refresh
 * (build_inventories) or an inflation reprice (reset_prices). Both of those start
 * again from the base price, so the discount never stacks.
 *
 * Player vendors (/obj/machinery/vending/custom) are left out. Their prices are set by
 * the player who stocked them and paid to them, so a discount would steal from a player.
 */

/obj/machinery/vending/emag_act(mob/user, obj/item/card/emag/emag_card)
	. = ..()
	if(!. || !maverick_emag_deals_apply())
		return
	extended_inventory = TRUE
	maverick_apply_emag_discount(product_records + coin_records + hidden_records)
	update_static_data_for_all_viewers()

/obj/machinery/vending/build_inventories(start_empty = FALSE)
	. = ..()
	if((obj_flags & EMAGGED) && maverick_emag_deals_apply())
		maverick_apply_emag_discount(product_records + coin_records + hidden_records)

/obj/machinery/vending/reset_prices(list/recordlist, list/premiumlist)
	. = ..()
	if((obj_flags & EMAGGED) && maverick_emag_deals_apply())
		maverick_apply_emag_discount(recordlist + premiumlist)

/// Whether emagging this vendor unlocks the deals and the contraband stock.
/obj/machinery/vending/proc/maverick_emag_deals_apply()
	return TRUE

/obj/machinery/vending/custom/maverick_emag_deals_apply()
	return FALSE

/// The balloon text shown when this vendor is emagged.
/obj/machinery/vending/proc/maverick_emag_alert_text()
	return maverick_emag_deals_apply() ? "deals and contraband unlocked" : "product lock disabled"

/// Cuts the price of every record in the list. Free items stay free; paid items never drop below 1.
/obj/machinery/vending/proc/maverick_apply_emag_discount(list/datum/data/vending_product/records)
	for(var/datum/data/vending_product/record as anything in records)
		if(record.price <= 0)
			continue
		record.price = max(round(record.price * MAVERICK_EMAG_VENDOR_PRICE_MULT, 1), 1)
