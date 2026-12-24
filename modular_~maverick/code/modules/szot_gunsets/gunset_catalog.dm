// The Carwo, Szot and Trappiste gun catalogue on the order console. Every supply pack that sells one of their guns
// is set here and nowhere else, so this file is the whole answer to "how do I get this gun from cargo".
// It loads after the upstream files that first define these packs, so its values win.
//
// Two ways to buy, and only two:
//   Single-Pack  Goodies. One permit-locked gunset, bought privately out of your own account. Cargo
//                cannot put these on the department budget. Listed to weapon permit holders.
//   Crate        Bulk (three gunsets) or the heavy guns, in a locked crate in the maker's livery, bought
//                on the cargo budget. Security and Armory crates open for those departments. The Lanca
//                is the one crate under Imports, and it opens with a weapon permit.
//
// Names:  <Maker> '<Gun>' <Type> Gunset Single-Pack
//         <Maker> '<Gun>' <Type> Gunsets (x3)
//         <Maker> '<Gun>' <Type> Gunset          (a heavy gun sold one to a crate)
// Search "Gunset" on the console to see all of it. The console appends the access lines to each
// description itself.
//
// Prices: packs that gained a case and an ammo box went up about 10 percent; armory crates that went from
// loose guns to three full gunsets went up about 20 percent.

// Single-Packs

/datum/supply_pack/goody/sindano_single
	name = "Carwo 'Sindano' SMG Gunset Single-Pack"
	desc = "A compact .35 Sol burst-fire submachine gun for TerraGov vehicle crews. There isn't much room in an armored vehicle, especially after you put the crew in it. Includes a short magazine, a long magazine, and a box of ammunition."
	cost = PAYCHECK_COMMAND * 31
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/sindano)

/datum/supply_pack/goody/elite_single
	name = "Carwo 'Elite' Marksman Rifle Gunset Single-Pack"
	desc = "A scoped, semi-automatic Cawil marksman rifle. Includes two standard magazines and a box of ammunition."
	cost = PAYCHECK_COMMAND * 46
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/elite)

/datum/supply_pack/goody/renoster_shotgun
	name = "Carwo 'Renoster' Shotgun Gunset Single-Pack"
	desc = "A common modern shotgun used by Terran Government Police. Includes a pouch, a bandolier, and a box of rubber shells."
	cost = PAYCHECK_COMMAND * 15.5
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/renoster)

// The Ystervark is Carwo's police refit of the Renoster, so it ships the same way.
/datum/supply_pack/goody/renoster_shotgun_lesslethal
	name = "Carwo 'Ystervark' LTL Shotgun Gunset Single-Pack"
	desc = "The police refit of the Renoster, modified to only fire less-lethal rounds. Includes a pouch, a bandolier, and a box of beanbag shells."
	cost = PAYCHECK_COMMAND * 9
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/ystervark)

/datum/supply_pack/goody/miecz
	name = "Szot 'Miecz' SMG Gunset Single-Pack"
	desc = "Contains one Miecz Submachinegun, one of the newest guns to make it out of the PSC. Due to import fees and general rarity, this one's gonna be expensive. Includes two magazines and a box of ammunition."
	cost = PAYCHECK_COMMAND * 14
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/szot_case/miecz)

/datum/supply_pack/goody/shotgun_revolver
	name = "Szot 'Bóbr' 12 GA Revolver Gunset Single-Pack"
	desc = "Contains 1 Bóbr revolver, chambered in 12 gauge. For when you really want the power of a shotgun in the palm of your hand. Comes in a compact gunset with a box of beanbag shells."
	cost = PAYCHECK_COMMAND * 22
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/szot_case/compact/bobr)

// Trappiste's two .35 Sol handguns. Bubber sold them as loose Single Packs at PAYCHECK_COMMAND * 10 each,
// and Skyrat's security three-packs at CARGO_CRATE_VALUE * 12, until Bubber removed both. These are those
// prices with the markup above, since each gun now comes in a gunset with its ammunition.

/datum/supply_pack/goody/sol_pistol_single
	name = "Trappiste 'Wespe' Pistol Gunset Single-Pack"
	desc = "The standard issue service pistol of the Terran Government's various military branches, with an attached light. Includes a spare magazine, a box of ammunition and a box of rubber rounds."
	cost = PAYCHECK_COMMAND * 11
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/wespe)

/datum/supply_pack/goody/sol_revolver_single
	name = "Trappiste 'Eland' Revolver Gunset Single-Pack"
	desc = "A stubby eight shot revolver chiefly found in the hands of private security forces, thanks to its cheap price and decent stopping power. Includes a box of ammunition and a box of rubber rounds."
	cost = PAYCHECK_COMMAND * 11
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/eland)

// Crates

/datum/supply_pack/security/armory/sindano_pack
	name = "Carwo 'Sindano' SMG Gunsets (x3)"
	desc = "Three .35 Sol Sindano submachine gun gunsets, one per person. Each has one short and one long magazine and a box of ammunition."
	cost = CARGO_CRATE_VALUE * 35
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/sindano = 3)
	crate_name = "Carwo 'Sindano' gunsets crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo

/datum/supply_pack/security/armory/infanterie_pack
	name = "Carwo 'Infanterie' Battle Rifle Gunsets (x3)"
	desc = "Three .40 Sol Carwo-Cawil battle rifle gunsets, one per person. Each has a short and a standard magazine and a box of ammunition."
	cost = CARGO_CRATE_VALUE * 60
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/infanterie = 3)
	crate_name = "Carwo 'Infanterie' gunsets crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo

/datum/supply_pack/security/armory/peacekeepers
	name = "Carwo 'Renoster' Shotgun Gunsets (x3)"
	desc = "Three Renoster shotgun gunsets. Each includes a pouch, a bandolier, and a box of rubber shells."
	cost = CARGO_CRATE_VALUE * 12
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/renoster = 3)
	crate_name = "Carwo 'Renoster' gunsets crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo

/datum/supply_pack/security/armory/peacekeepers_plus
	name = "Carwo 'Ystervark' LTL Shotgun Gunsets (x3)"
	desc = "Three Ystervark less-lethal shotgun gunsets, one per person. Each has a pouch, a bandolier, and a box of beanbag shells."
	cost = CARGO_CRATE_VALUE * 12
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/ystervark = 3)
	crate_name = "Carwo 'Ystervark' gunsets crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo

// Upstream shipped the launcher bare. The gunset has it loaded with practice shells as before, a spare
// magazine, and smoke and riot shells. No HE on purpose; Security prints that at the ammo workbench.
/datum/supply_pack/security/armory/kiboko
	name = "Carwo 'Kiboko' Grenade Launcher Gunset"
	cost = CARGO_CRATE_VALUE * 45
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/kiboko)
	crate_name = "Carwo 'Kiboko' gunset crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/carwo

/datum/supply_pack/security/wespe
	name = "Trappiste 'Wespe' Pistol Gunsets (x3)"
	desc = "Three Wespe pistol gunsets, one per officer. Each has a spare magazine, a box of ammunition and a box of rubber rounds."
	cost = CARGO_CRATE_VALUE * 14.5
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/wespe = 3)
	crate_name = "Trappiste 'Wespe' gunsets crate"
	crate_type = /obj/structure/closet/crate/secure/weapon

/datum/supply_pack/security/eland
	name = "Trappiste 'Eland' Revolver Gunsets (x3)"
	desc = "Three Eland revolver gunsets, one per officer. Each has a box of ammunition and a box of rubber rounds."
	cost = CARGO_CRATE_VALUE * 14.5
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/trappiste_case/eland = 3)
	crate_name = "Trappiste 'Eland' gunsets crate"
	crate_type = /obj/structure/closet/crate/secure/weapon

/datum/supply_pack/security/miecz
	name = "Szot 'Miecz' SMG Gunsets (x3)"
	desc = "Three Miecz submachine gun gunsets, one per person. Each has two magazines and a box of ammunition."
	cost = CARGO_CRATE_VALUE * 15
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/szot_case/miecz = 3)
	crate_name = "Szot 'Miecz' gunsets crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/szot

// Szot ships to anyone who can pay, which is how its guns end up as contraband. The Lanca stays on the
// cargo budget under Imports, as upstream had it, but the crate now takes a weapon permit to open.
/datum/supply_pack/imports/riflecrate
	name = "Szot 'Lanca' Battle Rifle Gunset"
	desc = "Need some more reliable firepower than the standard Sakhno? Look no further than these bad boys. Featuring a more modern semi-automatic action, these babies will be sure to make anyone regret messing with you. Includes two magazines and a box of ammunition."
	cost = 3100
	access = ACCESS_WEAPONS
	access_view = ACCESS_WEAPONS
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/szot_case/lanca)
	crate_name = "Szot 'Lanca' gunset crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/szot

/datum/supply_pack/security/armory/antimatcrate
	name = "Szot 'Wyłom' Anti-Materiel Rifle Gunset"
	desc = "Do you have a hard target that you need dead? That ion gun not stopping the bad guy with a mech? Buy this to acquire a singular Wyłom in a gunset, with two spare magazines and a box of ammunition."
	cost = 8250
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/szot_case/wylom)
	crate_name = "Szot 'Wylom' gunset crate"
	crate_type = /obj/structure/closet/crate/secure/weapon/szot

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
