// Printable Sol magazines, restored. Skyrat shipped all four and they were deleted along with the
// guns, in the same sweep that took the techweb nodes that unlocked them. The Kiboko magazines were
// put back upstream afterwards and these were not, so the Sindano and the Cawil could be bought but
// never printed. Same names and plastic costs as before; the short ones come in with the riot
// suppression node beside the Kiboko magazine, the long ones one step later with exotic ammo.

/datum/design/sol35_mag_pistol
	name = "Sol .35 Short Pistol Magazine"
	desc = "A magazine for compatible Sol .35 Short Weaponry."
	build_type = PROTOLATHE | AWAY_LATHE
	inherit_materials = DESIGN_DONT_INHERIT_MATS
	materials = list(/datum/material/plastic = SHEET_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/ammo_box/magazine/c35sol_pistol/starts_empty
	category = list(
		RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

/datum/design/sol35_mag_ext_pistol
	name = "Sol .35 Short Extended Pistol Magazine"
	desc = "An extended capacity magazine for compatible Sol .35 Short Weaponry."
	build_type = PROTOLATHE | AWAY_LATHE
	inherit_materials = DESIGN_DONT_INHERIT_MATS
	materials = list(/datum/material/plastic = SHEET_MATERIAL_AMOUNT * 10)
	build_path = /obj/item/ammo_box/magazine/c35sol_pistol/stendo/starts_empty
	category = list(
		RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

/datum/design/sol40_mag_rifle
	name = "Sol .40 Rifle Magazine"
	desc = "A short Sol .40 Rifle magazine for compatible Weaponry."
	build_type = PROTOLATHE | AWAY_LATHE
	inherit_materials = DESIGN_DONT_INHERIT_MATS
	materials = list(/datum/material/plastic = SHEET_MATERIAL_AMOUNT * 5)
	build_path = /obj/item/ammo_box/magazine/c40sol_rifle/starts_empty
	category = list(
		RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

/datum/design/sol40_mag_standard_rifle
	name = "Sol .40 Rifle Standard Magazine"
	desc = "A regular sized Sol .40 Rifle magazine for compatible Weaponry."
	build_type = PROTOLATHE | AWAY_LATHE
	inherit_materials = DESIGN_DONT_INHERIT_MATS
	materials = list(/datum/material/plastic = SHEET_MATERIAL_AMOUNT * 10)
	build_path = /obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty
	category = list(
		RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_AMMO
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

/datum/techweb_node/riot_supression/New()
	unlocked_designs += list(
		/datum/design/sol35_mag_pistol,
		/datum/design/sol40_mag_rifle,
	)
	. = ..()

/datum/techweb_node/exotic_ammo/New()
	unlocked_designs += list(
		/datum/design/sol35_mag_ext_pistol,
		/datum/design/sol40_mag_standard_rifle,
	)
	. = ..()
