// One place for what every gunset is called and costs on the order console, so the listings read as one
// catalogue instead of five naming styles. The pattern:
//   single:      <Maker> '<Gun>' <Type> Gunset
//   three-pack:  <Maker> '<Gun>' <Type> Gunsets (x3)
// and the crate that arrives says what is in it, in the maker's livery. This file loads after every file that defines these
// packs, so its values win.
//
// Prices: packs that gained a case and an ammo box went up about 10 percent; armory crates that went from
// loose guns to three full gunsets went up about 20 percent.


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
	crate_name = "Carwo 'Sindano' gunsets crate"

/datum/supply_pack/security/armory/infanterie_pack
	name = "Carwo 'Infanterie' Battle Rifle Gunsets (x3)"
	crate_name = "Carwo 'Infanterie' gunsets crate"

/datum/supply_pack/security/armory/peacekeepers
	name = "Carwo 'Renoster' Shotgun Gunsets (x3)"
	cost = CARGO_CRATE_VALUE * 12
	crate_name = "Carwo 'Renoster' gunsets crate"

// The Ystervark is Carwo's police refit of the Renoster, so it ships the same way.
/datum/supply_pack/goody/renoster_shotgun_lesslethal/New()
	. = ..()
	name = "Carwo 'Ystervark' LTL Shotgun Gunset"

/datum/supply_pack/goody/renoster_shotgun_lesslethal
	desc = "The police refit of the Renoster, modified to only fire less-lethal rounds. Includes a pouch, a bandolier, and a box of beanbag shells."
	cost = PAYCHECK_COMMAND * 9
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/ystervark)

/datum/supply_pack/security/armory/peacekeepers_plus
	name = "Carwo 'Ystervark' LTL Shotgun Gunsets (x3)"
	desc = "Three Ystervark less-lethal shotgun gunsets, one per person. Each has a pouch, a bandolier, and a box of beanbag shells."
	cost = CARGO_CRATE_VALUE * 12
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/ystervark = 3)
	crate_name = "Carwo 'Ystervark' gunsets crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo

/datum/supply_pack/security/armory/kiboko
	name = "Carwo 'Kiboko' Grenade Launcher Gunset"
	cost = CARGO_CRATE_VALUE * 45
	crate_name = "Carwo 'Kiboko' gunset crate"

/datum/supply_pack/imports/riflecrate
	name = "Szot 'Lanca' Battle Rifle Gunset"
	cost = 3100
	crate_name = "Szot 'Lanca' gunset crate"

/datum/supply_pack/goody/miecz
	name = "Szot 'Miecz' SMG Gunset"

/datum/supply_pack/security/miecz
	name = "Szot 'Miecz' SMG Gunsets (x3)"
	crate_name = "Szot 'Miecz' gunsets crate"

/datum/supply_pack/goody/shotgun_revolver
	name = "Szot 'Bóbr' 12 GA Revolver Gunset"
	cost = PAYCHECK_COMMAND * 22

/datum/supply_pack/security/armory/antimatcrate
	name = "Szot 'Wyłom' Anti-Materiel Rifle Gunset"
	cost = 8250
	crate_name = "Szot 'Wylom' gunset crate"

// The .27-54 box held 18 rounds, two short of one Miecz magazine. It now refills both magazines a Miecz
// gunset ships with.
/obj/item/ammo_box/c27_54cesarzowa
	max_ammo = 40


// Maker crates. Same as the weapons crate, painted in the maker's livery: Carwo in SolGov blue with slate
// straps and a gold Sol sun, Szot in its olive with purple straps and the gold three point crown.
/obj/structure/closet/crate/secure/weapon/carwo
	name = "\improper Carwo Defense Systems crate"
	desc = "A secure weapons crate in SolGov blue, with a gold Sol sun stencilled on the lid."
	icon = 'modular_~maverick/icons/obj/storage/maker_crates.dmi'
	icon_state = "carwo_weaponcrate"
	base_icon_state = "carwo_weaponcrate"

/obj/structure/closet/crate/secure/weapon/szot
	name = "\improper Szot Dynamica crate"
	desc = "A secure weapons crate in Szot olive with purple straps and a gold three point crown on the lid."
	icon = 'modular_~maverick/icons/obj/storage/maker_crates.dmi'
	icon_state = "szot_weaponcrate"
	base_icon_state = "szot_weaponcrate"

/datum/supply_pack/security/armory/sindano_pack
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo
/datum/supply_pack/security/armory/infanterie_pack
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo
/datum/supply_pack/security/armory/peacekeepers
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo
/datum/supply_pack/security/armory/kiboko
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo
/datum/supply_pack/imports/riflecrate
	crate_type = /obj/structure/closet/crate/secure/weapon/szot
/datum/supply_pack/security/miecz
	crate_type = /obj/structure/closet/crate/secure/weapon/szot
/datum/supply_pack/security/armory/antimatcrate
	crate_type = /obj/structure/closet/crate/secure/weapon/szot
