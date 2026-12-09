#define SZOT_CASE_COLORS "#83825E#545461"
/// Body, latches, and the X on the lid in Szot purple
#define SZOT_COMPACT_COLORS "#83825E#545461#7E1980"

// Szot Dynamica's guns ship the same way Carwo's do: one permit-locked gunset per gun, so a crate of
// three is plainly meant to outfit three people. The case is the QM's Szot case, recolourable.
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot
	name = "\improper Szot Dynamica gunset"
	desc = "A thick Pelican case in Szot olive with a weapons permit reader set into the lid."
	// The compile time sprite is the original art, which the GAGS default reproduces exactly, so the
	// loadout and spawn menus show the same case that spawns.
	icon = 'modular_zubbers/icons/obj/szot_case.dmi'
	icon_state = "case_szot"
	post_init_icon_state = "case_szot"
	greyscale_config = /datum/greyscale_config/szot_case
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = SZOT_CASE_COLORS
	lefthand_file = /obj/item/storage/toolbox/guncase::lefthand_file
	righthand_file = /obj/item/storage/toolbox/guncase::righthand_file
	inhand_icon_state = /obj/item/storage/toolbox/guncase::inhand_icon_state
	worn_icon_state = /obj/item/storage/toolbox/guncase::worn_icon_state

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/lanca
	name = "\improper Szot 'Lanca' gunset"
	desc = "A thick Pelican case in Szot olive with a weapons permit reader set into the lid. The label lists a Lanca battle rifle and .310 Strilka ammunition."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/lanca/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/lanca = 1,
		/obj/item/ammo_box/magazine/lanca = 2,
		/obj/item/ammo_box/c310_cargo_box = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/miecz
	name = "\improper Szot 'Miecz' gunset"
	desc = "A thick Pelican case in Szot olive with a weapons permit reader set into the lid. The label lists a Miecz submachine gun and .27-54 Cesarzowa ammunition."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/miecz/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/miecz = 1,
		/obj/item/ammo_box/magazine/miecz = 2,
		/obj/item/ammo_box/c27_54cesarzowa = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/wylom
	name = "\improper Szot 'Wyłom' gunset"
	desc = "A thick Pelican case in Szot olive with a weapons permit reader set into the lid. The label lists a Wyłom anti-materiel rifle and .60 Strela ammunition."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/wylom/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/wylom = 1,
		/obj/item/ammo_box/magazine/wylom = 2,
		/obj/item/ammo_box/c60strela = 1,
	), src)

/// Small guns get the compact shell, so a revolver does not rattle around in a rifle case.
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/compact
	name = "compact Szot Dynamica gunset"
	desc = "A compact Pelican case in Szot olive with a weapons permit reader set into the lid."
	icon = 'modular_~maverick/icons/obj/szot_case_preview.dmi'
	icon_state = "case_szot_compact"
	post_init_icon_state = "case_szot_compact"
	greyscale_config = /datum/greyscale_config/signature_case/compact
	greyscale_colors = SZOT_COMPACT_COLORS
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/compact/bobr
	name = "\improper Szot 'Bóbr' gunset"
	desc = "A compact Pelican case in Szot olive with a weapons permit reader set into the lid. The label lists a Bóbr 12 gauge revolver and shells."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/compact/bobr/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/revolver/shotgun_revolver = 1,
		/obj/item/ammo_box/advanced/s12gauge/bean = 1,
	), src)

// Loadout copies for testing. No access of their own, so the case keys to whoever spawns with it.
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/lanca/loadout
	req_access = null
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/miecz/loadout
	req_access = null
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/wylom/loadout
	req_access = null
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/compact/bobr/loadout
	req_access = null

/datum/loadout_item/weaponry/szot
	abstract_type = /datum/loadout_item/weaponry/szot
	required_staff_tier = LOADOUT_STAFF_ADMIN

/datum/loadout_item/weaponry/szot/lanca
	name = "Lanca Battle Rifle Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/lanca/loadout

/datum/loadout_item/weaponry/szot/miecz
	name = "Miecz Submachine Gun Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/miecz/loadout

/datum/loadout_item/weaponry/szot/wylom
	name = "Wyłom Anti-Materiel Rifle Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/wylom/loadout

/datum/loadout_item/weaponry/szot/bobr
	name = "Bóbr 12 GA Revolver Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/compact/bobr/loadout

/// Loose .60 Strela, so the Wylom gunset carries reserve ammunition like the others. Drawn in Szot's box
/// style: the brown lid and grey tray of the Cesarzowa box, with three fat purple steel-tipped rounds.
/obj/item/ammo_box/c60strela
	name = "ammo box (.60 Strela)"
	desc = "A box of .60 Strela anti-materiel rounds, holds six cartridges."
	icon = 'modular_~maverick/icons/obj/weapons/guns/ammo/szot_strela.dmi'
	icon_state = "60strela_box"
	multiple_sprites = AMMO_BOX_FULL_EMPTY
	w_class = WEIGHT_CLASS_NORMAL
	caliber = CALIBER_60STRELA
	ammo_type = /obj/item/ammo_casing/p60strela
	max_ammo = 6

// Cargo. The order console appends the access lines itself.
/datum/supply_pack/imports/riflecrate
	desc = "Need some more reliable firepower than the standard Sakhno? Look no further than these bad boys. Featuring a more modern semi-automatic action, these babies will be sure to make anyone regret messing with you."
	cost = 2800
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/lanca)

/datum/supply_pack/goody/miecz
	desc = "Contains one Miecz Submachinegun, one of the newest guns to make it out of the PSC. Due to import fees and general rarity, this one's gonna be expensive. Comes in a gunset with two magazines and a box of ammunition."
	cost = PAYCHECK_COMMAND * 14
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/miecz)

/datum/supply_pack/security/miecz
	desc = "Three Miecz submachine gun gunsets, one per person. Each has two magazines and a box of ammunition."
	cost = CARGO_CRATE_VALUE * 15
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/miecz = 3)

/datum/supply_pack/goody/shotgun_revolver
	desc = "Contains 1 Bóbr revolver, chambered in 12 gauge. For when you really want the power of a shotgun in the palm of your hand. Comes in a compact gunset with a box of beanbag shells."
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/compact/bobr)

/datum/supply_pack/security/armory/antimatcrate
	desc = "Do you have a hard target that you need dead? That ion gun not stopping the bad guy with a mech? Buy this to acquire a singular Wyłom in a gunset, with two spare magazines and a box of ammunition."
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/szot/wylom)

#undef SZOT_CASE_COLORS
#undef SZOT_COMPACT_COLORS
