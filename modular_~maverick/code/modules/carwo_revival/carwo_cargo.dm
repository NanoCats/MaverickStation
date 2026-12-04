// Carwo sells to civilians in its own flavour text but had nothing on the order console except the
// Renoster. These put the rest of the catalogue back, priced well above the Lanca single-order at
// 2500 since they all hit harder than it does. The Qarad stays off the console on purpose.

/datum/supply_pack/imports/cawil_battle_rifle
	name = "Carwo-Cawil Battle Rifle Single-Order"
	desc = "A heavy .40 Sol battle rifle, the standard infantry arm of half of TerraGov. Carwo opened \
		its military line to civilian sale some years ago and has been quietly delighted with the margins ever since."
	cost = 4500
	contains = list(
		/obj/item/gun/ballistic/automatic/sol_rifle,
		/obj/item/ammo_box/magazine/c40sol_rifle/standard,
	)
	crate_type = /obj/structure/closet/crate/secure/weapon
	crate_name = "battle rifle crate"
	access_view = ACCESS_WEAPONS

/datum/supply_pack/imports/cawil_marksman
	name = "Cawil Marksman Rifle Single-Order"
	desc = "The marksman pattern of the Cawil. Semi-automatic, scoped, and a good deal more accurate \
		than the rifle it is built from. Takes any standard TerraGov rifle magazine."
	cost = 4000
	contains = list(
		/obj/item/gun/ballistic/automatic/sol_rifle/marksman,
		/obj/item/ammo_box/magazine/c40sol_rifle,
	)
	crate_type = /obj/structure/closet/crate/secure/weapon
	crate_name = "marksman rifle crate"
	access_view = ACCESS_WEAPONS

/datum/supply_pack/imports/sindano_smg
	name = "Sindano Submachine Gun Single-Order"
	desc = "A compact .35 Sol burst-fire submachine gun. Popular with TerraGov vehicle crews and \
		anyone else who has to fight in a corridor."
	cost = 2500
	contains = list(
		/obj/item/gun/ballistic/automatic/sol_smg,
		/obj/item/ammo_box/magazine/c35sol_pistol,
	)
	crate_type = /obj/structure/closet/crate/secure/weapon
	crate_name = "submachine gun crate"
	access_view = ACCESS_WEAPONS

/datum/supply_pack/imports/kiboko_launcher
	name = "Kiboko Grenade Launcher Single-Order"
	desc = "A .980 Tydhouer grenade launcher with a rangefinder, so the shell goes off where you \
		tell it to rather than where it lands. Shells are sold separately, for obvious reasons."
	cost = 5000
	contains = list(
		/obj/item/gun/ballistic/automatic/sol_grenade_launcher,
		/obj/item/ammo_box/magazine/c980_grenade,
	)
	crate_type = /obj/structure/closet/crate/secure/weapon
	crate_name = "grenade launcher crate"
	access_view = ACCESS_WEAPONS

/datum/supply_pack/imports/kiboko_he_shells
	name = ".980 Tydhouer High Explosive Box"
	desc = "Four high explosive shells for the Kiboko. Carwo's lawyers would like it noted that these \
		are sold for demolition work."
	cost = 3000
	contains = list(/obj/item/ammo_box/c980grenade/explosive)
	crate_type = /obj/structure/closet/crate/secure/weapon
	crate_name = "high explosive shell crate"
	access_view = ACCESS_WEAPONS

// Ammunition to keep them fed. These are the listings Skyrat last shipped, at the prices it last
// charged, restored after they were removed downstream along with the guns they supplied.

/datum/supply_pack/security/lethalsolrifles
	name = ".40 Ammunition Crates"
	desc = "Four boxes of .40 Sol Long, plus one each of match and incendiary."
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
	desc = "Three boxes of .35 Sol Short and three of ripper."
	cost = CARGO_CRATE_VALUE * 10
	access = ACCESS_SECURITY
	contains = list(
		/obj/item/ammo_box/c35sol = 3,
		/obj/item/ammo_box/c35sol/ripper = 3,
	)
	crate_name = ".35 ammo crate"

/datum/supply_pack/security/armory/kiboko_riot
	name = "Kiboko .980 Riot Pack"
	desc = "Three boxes of .980 Tydhouer tear gas shells, for when the crowd needs to disperse faster than it wants to."
	cost = CARGO_CRATE_VALUE * 8
	contains = list(/obj/item/ammo_box/c980grenade/riot = 3)
	crate_name = "kiboko riot pack"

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

// Single boxes of Sol ammunition from Vitezstvi, beside the .980 shells they still sell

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

// The riot pack's mean older sibling. Priced so it hurts: a lone HE box is already 3000.
/datum/supply_pack/security/armory/kiboko_breaching
	name = "Kiboko .980 Breaching Pack"
	desc = "Two boxes of .980 Tydhouer high explosive and two of shrapnel. Carwo's paperwork describes this \
		as an obstacle clearance kit. Nobody who has seen it used calls it that."
	cost = CARGO_CRATE_VALUE * 40
	contains = list(
		/obj/item/ammo_box/c980grenade/explosive = 2,
		/obj/item/ammo_box/c980grenade/shrapnel = 2,
	)
	crate_name = "kiboko breaching pack"
