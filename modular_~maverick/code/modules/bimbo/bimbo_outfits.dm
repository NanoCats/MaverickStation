/**
 * Outfits a Bimbo counts as on-theme. The reality overwrite leaves these on.
 * Subtypes count too. is_thematic_piece also keeps LustWish items, dresses, any uniform with "bunny" in its name,
 * and anything named like a skirt, maid outfit, heel, stocking, garter, corset, lingerie or bikini.
 */
GLOBAL_LIST_INIT(bimbo_coded_outfits, typecacheof(list(
	// Uniforms
	/obj/item/clothing/under/costume/ba_cheerleader,
	/obj/item/clothing/under/rank/centcom/ba_cheerleader,
	/obj/item/clothing/under/syndicate/ba_cheerleader,
	/obj/item/clothing/under/costume/seifuku,
	/obj/item/clothing/under/costume/playbunny,
	/obj/item/clothing/under/costume/bunnylewd,
	/obj/item/clothing/under/syndicate/syndibunny,
	/obj/item/clothing/under/rank/cargo/bitrunner/bunnysuit, // "bunrunner suit", the name has no "bunny" in it
	/obj/item/clothing/under/rank/medical/doctor/nurse,
	/obj/item/clothing/under/nt_idol_skirt,
	/obj/item/clothing/under/mikubikini,
	/obj/item/clothing/under/misc/latex_catsuit,
	/obj/item/clothing/under/misc/latex_halfcatsuit,
	// Over-clothing. Bunny suit tailcoats come first.
	/obj/item/clothing/suit/armor/vest/fashion, // a bimbo's armor vest turns into this, see bimbo_fashion_vest_swap()
	/obj/item/clothing/suit/jacket/tailcoat,
	/obj/item/clothing/suit/jacket/det_suit/tailcoat,
	/obj/item/clothing/suit/armor/hop_tailcoat,
	/obj/item/clothing/suit/armor/hos_tailcoat,
	/obj/item/clothing/suit/armor/security_tailcoat,
	/obj/item/clothing/suit/armor/vest/capcarapace/tailcoat_captain,
	/obj/item/clothing/suit/toggle/labcoat/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/chemist/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/cmo/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/coroner/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/genetics/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/paramedic/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/research_director/tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/roboticist/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/science/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/skyrat/security_medic/doctor_tailcoat,
	/obj/item/clothing/suit/toggle/labcoat/virologist/doctor_tailcoat,
	/obj/item/clothing/suit/utility/fire/atmos_tech_tailcoat,
	/obj/item/clothing/suit/utility/fire/ce_tailcoat,
	/obj/item/clothing/suit/croptop,
	/obj/item/clothing/suit/costume/cheongsam_red,
	/obj/item/clothing/suit/costume/cheongsam_blue,
	// Gloves
	/obj/item/clothing/gloves/ba_cheerleader,
	/obj/item/clothing/gloves/evening,
	// Shoes
	/obj/item/clothing/shoes/sneakers/ba_cheerleader,
	/obj/item/clothing/shoes/fancy_heels,
	/obj/item/clothing/shoes/latex_heels,
	/obj/item/clothing/shoes/jackboots/gogo_boots,
	/obj/item/clothing/shoes/jackboots/knee,
	// Headwear and neckwear
	/obj/item/clothing/head/playbunnyears,
	/obj/item/clothing/head/hats/caphat/bunnyears_captain,
	/obj/item/clothing/head/costume/kitty,
	/obj/item/clothing/head/costume/nursehat,
	/obj/item/clothing/neck/tie/bunnytie,
	/obj/item/clothing/neck/bunny_pendant,
	/obj/item/clothing/neck/lace_collar,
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
