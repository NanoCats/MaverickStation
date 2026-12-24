/// Trappiste factory yellow on the body, their red on the latches and on the X. Taken
/// from Skyrat's yellow Trappiste case so the two read as the same maker. The shell's main body shade is
/// 199 grey, so its red channel cannot reach the original's 222. The default keeps the original's hue
/// instead and lands a little darker: (199, 163, 54) against (222, 182, 61).
#define TRAPPISTE_COMPACT_COLORS "#FFD146#E33C4B#A52C37"

// Trappiste Fabriek's two .35 Sol handguns, the Wespe pistol and the Eland revolver, back on the order
// console. Bubber took them off it along with most Sol weapons. They ship the way Carwo's and Szot's
// guns do now: one permit-locked gunset per gun. The lock, the calibrated storage, the permit pin and
// the loadout keying all live on the Carwo permit case, so Trappiste borrows it as its parent type
// rather than copying it, the same as Szot does. The path is what names the maker; nothing here is Carwo.
//
// The Skild and the Takbok stay where they are. Bubber never sold either of them.
//
// The case is the compact signature shell, recolourable, painted in Trappiste's colours. The compile
// time sprite is a sheet of that shell already painted at the default colours, so the spawn menu and
// the loadout show the case that spawns. It is made by maverick/trappiste-tools/render_case.py in the
// Claude project files.
/obj/item/storage/toolbox/guncase/skyrat/trappiste_case
	parent_type = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit
	name = "\improper Trappiste Fabriek gunset"
	desc = "A compact Pelican case in Trappiste yellow with a weapons permit reader set into the lid."
	icon = 'modular_~maverick/icons/obj/trappiste_case_preview.dmi'
	icon_state = "case_signature_compact"
	post_init_icon_state = "case_signature_compact"
	greyscale_config = /datum/greyscale_config/signature_case/compact
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = TRAPPISTE_COMPACT_COLORS
	lefthand_file = /obj/item/storage/toolbox/guncase::lefthand_file
	righthand_file = /obj/item/storage/toolbox/guncase::righthand_file
	inhand_icon_state = /obj/item/storage/toolbox/guncase::inhand_icon_state
	worn_icon_state = /obj/item/storage/toolbox/guncase::worn_icon_state
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/Initialize(mapload)
	. = ..()
	// The case is small enough for a backpack, which by default means it cannot hold anything its own
	// size. The gun and the ammo boxes are that size, so without this nothing could be packed back in.
	atom_storage?.allow_big_nesting = TRUE

// Both guns ship loaded, with a box of lethal and a box of rubber to refill them. The Wespe also gets a
// spare magazine, as its old cargo pack did.

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/wespe
	name = "\improper Trappiste 'Wespe' gunset"
	desc = "A compact Pelican case in Trappiste yellow with a weapons permit reader set into the lid. The label lists a Wespe pistol and .35 Sol Short ammunition."

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/wespe/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/pistol/sol = 1,
		/obj/item/ammo_box/magazine/c35sol_pistol = 1,
		/obj/item/ammo_box/c35sol = 1,
		/obj/item/ammo_box/c35sol/incapacitator = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/eland
	name = "\improper Trappiste 'Eland' gunset"
	desc = "A compact Pelican case in Trappiste yellow with a weapons permit reader set into the lid. The label lists an Eland revolver and .35 Sol Short ammunition."

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/eland/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/revolver/sol = 1,
		/obj/item/ammo_box/c35sol = 1,
		/obj/item/ammo_box/c35sol/incapacitator = 1,
	), src)

// Loadout copies for testing. No access of their own, so the case keys to whoever spawns with it.
/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/wespe/loadout
	req_access = null
/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/eland/loadout
	req_access = null

/datum/loadout_item/weaponry/trappiste
	abstract_type = /datum/loadout_item/weaponry/trappiste
	required_staff_tier = LOADOUT_STAFF_ADMIN

/datum/loadout_item/weaponry/trappiste/wespe
	name = "Wespe Pistol Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/trappiste_case/wespe/loadout

/datum/loadout_item/weaponry/trappiste/eland
	name = "Eland Revolver Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/trappiste_case/eland/loadout

#undef TRAPPISTE_COMPACT_COLORS
