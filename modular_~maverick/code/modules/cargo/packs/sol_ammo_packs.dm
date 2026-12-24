// Sol and Kiboko ammunition on the order console. Skyrat last shipped these listings, at these prices.
// Bubber removed them along with the guns they fed, and Maverick restored them on Dec 3 2026. They were
// lost again by accident in the Szot gunsets change on Dec 9, and are back here in a file of their own so
// a later gun change cannot take them with it. Names follow the plain ammo names in
// modular_~maverick/code/modules/projectiles/ammunition/plain_ammo_names.dm.

/datum/supply_pack/security/lethalsolrifles
	name = ".40 Ammunition Crates"
	desc = "Four boxes of .40 Sol Long, plus one each of armor-piercing and incendiary."
	cost = CARGO_CRATE_VALUE * 10
	access = ACCESS_SECURITY
	contains = list(
		/obj/item/ammo_box/c40sol = 4,
		/obj/item/ammo_box/c40sol/pierce = 1,
		/obj/item/ammo_box/c40sol/incendiary = 1,
	)
	crate_name = ".40 ammo crate"

/datum/supply_pack/security/lethalsolpistols
	name = ".35 Ammunition Crates"
	desc = "Three boxes of .35 Sol Short and three of hollow-point."
	cost = CARGO_CRATE_VALUE * 10
	access = ACCESS_SECURITY
	contains = list(
		/obj/item/ammo_box/c35sol = 3,
		/obj/item/ammo_box/c35sol/ripper = 3,
	)
	crate_name = ".35 ammo crate"

/datum/supply_pack/security/armory/kiboko_riot
	name = "Kiboko .980 Riot Pack"
	desc = "Three boxes of .980 Tydhouer tear gas shells for the Kiboko."
	cost = CARGO_CRATE_VALUE * 8
	contains = list(/obj/item/ammo_box/c980grenade/riot = 3)
	crate_name = "kiboko riot pack"

// High explosive is not something the crew can buy a box of off the shelf, so the single box lives in
// the armory with the multi-packs.
/datum/supply_pack/security/armory/kiboko_he_shells
	name = ".980 Tydhouer High Explosive Box"
	desc = "Four high explosive shells for the Kiboko. Carwo's lawyers would like it noted that these are sold for demolition work. Blowing an assistant's limbs off counts as demolition, right?"
	cost = 3000
	contains = list(/obj/item/ammo_box/c980grenade/explosive)
	crate_name = "high explosive shell crate"

// The riot pack's mean older sibling. Priced so it hurts: a lone HE box is already 3000.
/datum/supply_pack/security/armory/kiboko_assault
	name = "Kiboko .980 Assault Pack"
	desc = "Two boxes of .980 Tydhouer high explosive grenades and two of shrapnel. You can almost sense the terror of a future hostage you 'rescue' with these."
	cost = CARGO_CRATE_VALUE * 40
	contains = list(
		/obj/item/ammo_box/c980grenade/explosive = 2,
		/obj/item/ammo_box/c980grenade/shrapnel = 2,
	)
	crate_name = "kiboko assault pack"

// Empty Sol magazines, one per order, alongside the Kiboko ones upstream still sells

/datum/supply_pack/company_import/sol_defense/magazines/c35_mag
	item_type = /obj/item/ammo_box/magazine/c35sol_pistol/starts_empty

/datum/supply_pack/company_import/sol_defense/magazines/c35_extended
	item_type = /obj/item/ammo_box/magazine/c35sol_pistol/stendo/starts_empty

/datum/supply_pack/company_import/sol_defense/magazines/sol_rifle_short
	item_type = /obj/item/ammo_box/magazine/c40sol_rifle/starts_empty

/datum/supply_pack/company_import/sol_defense/magazines/sol_rifle_standard
	item_type = /obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty
	cost = PAYCHECK_COMMAND

/datum/supply_pack/company_import/sol_defense/magazines/sol_rifle_drum
	item_type = /obj/item/ammo_box/magazine/c40sol_rifle/drum/starts_empty
	cost = PAYCHECK_CREW * 6
	order_flags = ORDER_CONTRABAND

// Single boxes of Sol ammunition from Vitezstvi, beside the other ammunition they sell

/datum/supply_pack/company_import/vitezstvi/sol_ammo
	cost = PAYCHECK_CREW

/datum/supply_pack/company_import/vitezstvi/sol_ammo/sol35
	item_type = /obj/item/ammo_box/c35sol

/datum/supply_pack/company_import/vitezstvi/sol_ammo/sol35_disabler
	item_type = /obj/item/ammo_box/c35sol/incapacitator

/datum/supply_pack/company_import/vitezstvi/sol_ammo/sol35_ripper
	item_type = /obj/item/ammo_box/c35sol/ripper

/datum/supply_pack/company_import/vitezstvi/sol_ammo/sol40
	item_type = /obj/item/ammo_box/c40sol

/datum/supply_pack/company_import/vitezstvi/sol_ammo/sol40_fragmentation
	item_type = /obj/item/ammo_box/c40sol/fragmentation

/datum/supply_pack/company_import/vitezstvi/sol_ammo/sol40_incendiary
	item_type = /obj/item/ammo_box/c40sol/incendiary

/datum/supply_pack/company_import/vitezstvi/sol_ammo/sol40_pierce
	item_type = /obj/item/ammo_box/c40sol/pierce
