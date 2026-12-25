/// Trappiste's vibrant factory yellow on the body, as on Skyrat's yellow Trappiste case. The latches are a
/// darker red than that case's, and the five squares on the lid keep its red.
#define TRAPPISTE_COMPACT_COLORS "#DEB63D#35373E#A52C37"

// Trappiste Fabriek's two .35 Sol handguns, the Wespe pistol and the Eland revolver, back on the order
// console. Bubber took them off it along with most Sol weapons. They ship the way Carwo's and Szot's
// guns do now: one permit-locked gunset per gun. The lock, the calibrated storage, the permit pin and
// the loadout keying all live on the Carwo permit case, so Trappiste borrows it as its parent type
// rather than copying it, the same as Szot does. The path is what names the maker; nothing here is Carwo.
//
// The Skild and the Takbok are not sold, because Bubber never sold either of them. They have loadout
// gunsets for testing.
//
// The case is Trappiste's own recolourable compact case (see the greyscale config). The compile time
// sprite is a sheet of it already painted at the default colours, so the spawn menu and the loadout show
// the case that spawns. Both are made by maverick/trappiste-tools/make_trappiste_case.py in the Claude
// project files.
/obj/item/storage/toolbox/guncase/skyrat/trappiste_case
	parent_type = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit
	name = "\improper Trappiste Fabriek gunset"
	desc = "A compact Pelican case in Trappiste yellow with a weapons permit reader set into the lid."
	icon = 'modular_~maverick/icons/obj/trappiste_case_preview.dmi'
	icon_state = "case_trappiste_compact"
	post_init_icon_state = "case_trappiste_compact"
	greyscale_config = /datum/greyscale_config/trappiste_case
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

// The Skild and the Takbok are not sold, but they are recolourable now, so they get gunsets for testing
// from the loadout like every gun under development. Each has every kind of .585 box to try.

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/skild
	name = "\improper Trappiste 'Skild' gunset"
	desc = "A compact Pelican case in Trappiste yellow with a weapons permit reader set into the lid. The label lists a Skild heavy pistol and .585 Trappiste ammunition."

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/skild/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/pistol/trappiste = 1,
		/obj/item/ammo_box/magazine/c585trappiste_pistol = 2,
		/obj/item/ammo_box/c585trappiste = 1,
		/obj/item/ammo_box/c585trappiste/incapacitator = 1,
		/obj/item/ammo_box/c585trappiste/hollowpoint = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/takbok
	name = "\improper Trappiste 'Takbok' gunset"
	desc = "A compact Pelican case in Trappiste yellow with a weapons permit reader set into the lid. The label lists a Takbok revolver and .585 Trappiste ammunition."

/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/takbok/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/revolver/takbok = 1,
		/obj/item/ammo_box/c585trappiste = 1,
		/obj/item/ammo_box/c585trappiste/incapacitator = 1,
		/obj/item/ammo_box/c585trappiste/hollowpoint = 1,
	), src)

// Loadout copies for testing. No access of their own, so the case keys to whoever spawns with it.
/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/wespe/loadout
	req_access = null
/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/eland/loadout
	req_access = null
/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/skild/loadout
	req_access = null
/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/takbok/loadout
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

/datum/loadout_item/weaponry/trappiste/skild
	name = "Skild Heavy Pistol Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/trappiste_case/skild/loadout

/datum/loadout_item/weaponry/trappiste/takbok
	name = "Takbok Revolver Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/trappiste_case/takbok/loadout

// Skyrat's own yellow Trappiste gunsets (the Skild case on the head of security's steal list, the
// expeditionary corps' case, and the rest) take the same recolourable look, so every Trappiste case in
// the game matches and can be painted. Their contents and paths are unchanged.
/obj/item/storage/toolbox/guncase/skyrat/pistol/trappiste_small_case
	icon = 'modular_~maverick/icons/obj/trappiste_case_preview.dmi'
	icon_state = "case_trappiste_compact"
	post_init_icon_state = "case_trappiste_compact"
	greyscale_config = /datum/greyscale_config/trappiste_case
	greyscale_colors = TRAPPISTE_COMPACT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1

/obj/item/storage/toolbox/guncase/skyrat/pistol/trappiste_small_case/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)

#undef TRAPPISTE_COMPACT_COLORS
