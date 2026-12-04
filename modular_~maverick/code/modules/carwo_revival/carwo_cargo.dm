// Carwo sells to civilians in its own flavour text but had nothing on the order console except the
// Renoster. These put the rest of the catalogue back, priced well above the Lanca single-order at
// 2500 since they all hit harder than it does. The Qarad stays off the console on purpose.

// Where the Carwo catalogue sits on the console:
//   Company Imports (Sol Defense)  the lighter guns, sold singly to the crew as permit-locked gunsets
//                                  with ordinary ball ammunition only
//   Armory                         the heavy military weapons and anything bought in bulk, in the same
//                                  three-guns-and-spares shape as the rest of the armory's crates
// These were left under Imports when the guns were removed, which was before Company Imports existed,
// and the crates only set access_view (who can see the listing) with nothing locking the crate.

/datum/supply_pack/company_import/sol_defense/gunsets
	access_view = ACCESS_WEAPONS
	cost = PAYCHECK_COMMAND * 28

/datum/supply_pack/company_import/sol_defense/gunsets/sindano
	item_type = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/sindano
	desc = "A compact .35 Sol burst-fire submachine gun for TerraGov vehicle crews. There isn't much room in an armored vehicle, especially after you put the crew in it. Includes a short magazine, a long magazine, and a box of ammunition. Requires Weapon Permit access to purchase."

/datum/supply_pack/company_import/sol_defense/gunsets/elite
	item_type = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/elite
	cost = PAYCHECK_COMMAND * 42
	desc = "A scoped, semi-automatic Cawil marksman rifle. Includes two standard magazines and a box of ammunition. Requires Weapon Permit access to purchase."

/datum/supply_pack/security/armory/sindano_pack
	access_view = ACCESS_WEAPONS
	name = "Sindano Submachine Gun Crate"
	desc = "Three .35 Sol Sindano submachine gun gunsets, one per person. Each has one short and one long magazine and a box of ammunition. Requires Armory access to open, or Weapon Permit access to purchase."
	cost = CARGO_CRATE_VALUE * 35
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/sindano = 3)
		/obj/item/gun/ballistic/automatic/sol_smg = 3,
		/obj/item/ammo_box/magazine/c35sol_pistol = 3,
		/obj/item/ammo_box/magazine/c35sol_pistol/stendo = 3,
		/obj/item/ammo_box/c35sol = 3,
	)
	crate_name = "sindano crate"

/datum/supply_pack/security/armory/infanterie_pack
	access_view = ACCESS_WEAPONS
	name = "Carwo-Cawil Battle Rifle Crate"
	desc = "Three .40 Sol Carwo-Cawil battle rifle gunsets, one per person. Each has a short and a standard magazine and a box of ammunition. Requires Armory access to open, or Weapon Permit access to purchase."
	cost = CARGO_CRATE_VALUE * 60
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/infanterie = 3)
		/obj/item/gun/ballistic/automatic/sol_rifle = 3,
		/obj/item/ammo_box/magazine/c40sol_rifle/standard = 3,
		/obj/item/ammo_box/magazine/c40sol_rifle = 3,
		/obj/item/ammo_box/c40sol = 3,
	)
	crate_name = "battle rifle crate"

// Upstream's armory Kiboko crate shipped the launcher bare. It comes in the gunset now: loaded with
// practice shells as before, a spare magazine, and smoke and riot shells. No HE here on purpose;
// security prints that at the ammo workbench.
/datum/supply_pack/security/armory/kiboko
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/kiboko)

// The Lanca is Bubber's, and it had the same flaw: access_view hides the listing but nothing locked the
// crate, so the gun came out loose. Same fix, applied here so Bubber's file stays as it is.
/datum/supply_pack/imports/riflecrate
	desc = "Need some more reliable firepower than the standard Sakhno? Look no further than these bad boys. Featuring a more modern semi-automatic action, these babies will be sure to make anyone regret messing with you. Requires Weapon Permit access to purchase."
	cost = 2800
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/lanca)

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
/datum/supply_pack/security/armory/kiboko_assault
	name = "Kiboko .980 Assault Pack"
	desc = "Two boxes of .980 Tydhouer high explosive grenades and two of shrapnel. You can almost sense the terror of a future hostage you 'rescue' with these."
	cost = CARGO_CRATE_VALUE * 40
	contains = list(
		/obj/item/ammo_box/c980grenade/explosive = 2,
		/obj/item/ammo_box/c980grenade/shrapnel = 2,
	)
	crate_name = "kiboko assault pack"
