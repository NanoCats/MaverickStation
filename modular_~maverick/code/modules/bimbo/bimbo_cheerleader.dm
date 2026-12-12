/// Every cheerleader outfit, glove and sneaker variant. The Bimbo overwrite leaves these on, and LustWish sells the plain set.
GLOBAL_LIST_INIT(bimbo_cheerleader_pieces, typecacheof(list(
	/obj/item/clothing/under/costume/ba_cheerleader,
	/obj/item/clothing/under/rank/centcom/ba_cheerleader,
	/obj/item/clothing/under/syndicate/ba_cheerleader,
	/obj/item/clothing/gloves/ba_cheerleader,
	/obj/item/clothing/shoes/sneakers/ba_cheerleader,
)))

/// The plain cheerleader set goes in the LustWish Outfits tab
/obj/machinery/vending/dorms/build_inventories(start_empty)
	var/static/list/cheer_set = list(
		/obj/item/clothing/under/costume/ba_cheerleader = 5,
		/obj/item/clothing/gloves/ba_cheerleader = 5,
		/obj/item/clothing/shoes/sneakers/ba_cheerleader = 5,
	)
	for(var/list/category as anything in product_categories)
		if(category["name"] != "Outfits")
			continue
		for(var/path in cheer_set)
			category["products"][path] = cheer_set[path]
		break
	for(var/path in cheer_set)
		products[path] = cheer_set[path]
	return ..()
