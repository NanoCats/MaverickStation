// One place for what every gunset is called and costs on the order console, so the listings read as one
// catalogue instead of five naming styles. The pattern:
//   single:      <Maker> '<Gun>' <Type> Gunset
//   three-pack:  <Maker> '<Gun>' <Type> Gunsets (x3)
// and the crate that arrives is named for its maker. This file loads after every file that defines these
// packs, so its values win.
//
// Prices: packs that gained a case and an ammo box went up about 10 percent; armory crates that went from
// loose guns to three full gunsets went up about 20 percent.

#define CARWO_CRATE "Carwo Defense Systems crate"
#define SZOT_CRATE "Szot Dynamica crate"

// Company imports name themselves from their item at startup, so these set the name afterwards.
/datum/supply_pack/company_import/sol_defense/gunsets/sindano/New()
	. = ..()
	name = "Carwo 'Sindano' SMG Gunset"

/datum/supply_pack/company_import/sol_defense/gunsets/sindano
	cost = PAYCHECK_COMMAND * 31

/datum/supply_pack/company_import/sol_defense/gunsets/elite/New()
	. = ..()
	name = "Carwo 'Elite' Marksman Rifle Gunset"

/datum/supply_pack/company_import/sol_defense/gunsets/elite
	cost = PAYCHECK_COMMAND * 46

/datum/supply_pack/goody/renoster_shotgun/New()
	. = ..()
	name = "Carwo 'Renoster' Shotgun Gunset"

/datum/supply_pack/goody/renoster_shotgun
	cost = PAYCHECK_COMMAND * 15.5

/datum/supply_pack/security/armory/sindano_pack
	name = "Carwo 'Sindano' SMG Gunsets (x3)"
	crate_name = CARWO_CRATE

/datum/supply_pack/security/armory/infanterie_pack
	name = "Carwo 'Infanterie' Battle Rifle Gunsets (x3)"
	crate_name = CARWO_CRATE

/datum/supply_pack/security/armory/peacekeepers
	name = "Carwo 'Renoster' Shotgun Gunsets (x3)"
	cost = CARGO_CRATE_VALUE * 12
	crate_name = CARWO_CRATE

/datum/supply_pack/security/armory/kiboko
	name = "Carwo 'Kiboko' Grenade Launcher Gunset"
	cost = CARGO_CRATE_VALUE * 45
	crate_name = CARWO_CRATE

/datum/supply_pack/imports/riflecrate
	name = "Szot 'Lanca' Battle Rifle Gunset"
	cost = 3100
	crate_name = SZOT_CRATE

/datum/supply_pack/goody/miecz
	name = "Szot 'Miecz' SMG Gunset"

/datum/supply_pack/security/miecz
	name = "Szot 'Miecz' SMG Gunsets (x3)"
	crate_name = SZOT_CRATE

/datum/supply_pack/goody/shotgun_revolver
	name = "Szot 'Bóbr' 12 GA Revolver Gunset"
	cost = PAYCHECK_COMMAND * 22

/datum/supply_pack/security/armory/antimatcrate
	name = "Szot 'Wyłom' Anti-Materiel Rifle Gunset"
	cost = 8250
	crate_name = SZOT_CRATE

// The .27-54 box held 18 rounds, two short of one Miecz magazine. It now refills both magazines a Miecz
// gunset ships with.
/obj/item/ammo_box/c27_54cesarzowa
	max_ammo = 40

#undef CARWO_CRATE
#undef SZOT_CRATE
