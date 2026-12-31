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
	/obj/item/clothing/gloves/cat,
	/obj/item/clothing/gloves/ba_cheerleader,
	/obj/item/clothing/gloves/evening,
	/obj/item/clothing/gloves/cat,
	/obj/item/clothing/gloves/ring, // rings sit in the glove slot, and a bimbo keeps her jewelry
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

/**
 * Worn things the LustWish sells (subtypes count too). The overwrite leaves them on, since you already picked them.
 * The icon path check in is_thematic_piece misses most of these, because collars and mittens use TG or GAGS icons.
 * Keep this in step with the LustWish stock lists in modular_skyrat and modular_zubbers.
 */
GLOBAL_LIST_INIT(bimbo_lustwish_stock, typecacheof(list(
	/obj/item/clothing/ears/kinky_headphones,
	/obj/item/clothing/erp_leash,
	/obj/item/clothing/glasses/blindfold/kinky,
	/obj/item/clothing/glasses/hypno,
	/obj/item/clothing/glasses/nice_goggles,
	/obj/item/clothing/gloves/ball_mittens,
	/obj/item/clothing/gloves/evening,
	/obj/item/clothing/gloves/latex_gloves,
	/obj/item/clothing/gloves/mikugloves,
	/obj/item/clothing/head/costume/kitty,
	/obj/item/clothing/head/costume/rabbitears,
	/obj/item/clothing/head/costume/skyrat/maid,
	/obj/item/clothing/head/deprivation_helmet,
	/obj/item/clothing/head/domina_cap,
	/obj/item/clothing/head/mikuhair,
	/obj/item/clothing/head/playbunnyears,
	/obj/item/clothing/mask/ballgag,
	/obj/item/clothing/mask/bridle,
	/obj/item/clothing/mask/gas/bdsm_mask,
	/obj/item/clothing/mask/leatherwhip,
	/obj/item/clothing/mask/muzzle/ring,
	/obj/item/clothing/neck/flower_collar,
	/obj/item/clothing/neck/human_petcollar,
	/obj/item/clothing/neck/inferno_collar,
	/obj/item/clothing/neck/kink_collar,
	/obj/item/clothing/neck/mind_collar,
	/obj/item/clothing/neck/size_collar,
	/obj/item/clothing/neck/tie/bunnytie,
	/obj/item/clothing/sextoy/buttplug,
	/obj/item/clothing/sextoy/dildo,
	/obj/item/clothing/sextoy/eggvib,
	/obj/item/clothing/sextoy/fleshlight,
	/obj/item/clothing/sextoy/magic_wand,
	/obj/item/clothing/sextoy/nipple_clamps,
	/obj/item/clothing/sextoy/vibrator,
	/obj/item/clothing/sextoy/vibroring,
	/obj/item/clothing/shoes/jackboots/knee,
	/obj/item/clothing/shoes/jackboots/toeless,
	/obj/item/clothing/shoes/latex_heels,
	/obj/item/clothing/shoes/latex_socks,
	/obj/item/clothing/shoes/sneakers/mikuleggings,
	/obj/item/clothing/strapon,
	/obj/item/clothing/suit/corset,
	/obj/item/clothing/suit/jacket/tailcoat,
	/obj/item/clothing/suit/mikujacket,
	/obj/item/clothing/suit/straight_jacket/kinky_sleepbag,
	/obj/item/clothing/suit/straight_jacket/latex_straight_jacket,
	/obj/item/clothing/suit/straight_jacket/shackles,
	/obj/item/clothing/under/costume/bunnylewd,
	/obj/item/clothing/under/costume/jabroni,
	/obj/item/clothing/under/costume/lewdmaid,
	/obj/item/clothing/under/costume/loincloth/cloth/sensor,
	/obj/item/clothing/under/costume/loincloth/sensor,
	/obj/item/clothing/under/costume/maid,
	/obj/item/clothing/under/costume/playbunny/greyscale,
	/obj/item/clothing/under/mikubikini,
	/obj/item/clothing/under/misc/latex_catsuit,
	/obj/item/clothing/under/misc/latex_halfcatsuit,
	/obj/item/clothing/under/misc/skyrat/gear_harness,
	/obj/item/clothing/under/pants/skyrat/chaps,
	/obj/item/clothing/under/rank/civilian/janitor/maid,
	/obj/item/clothing/under/stripper_outfit,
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
