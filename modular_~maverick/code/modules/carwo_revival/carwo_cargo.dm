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
	desc = "A compact .35 Sol burst-fire submachine gun for TerraGov vehicle crews. There isn't much room in an armored vehicle, especially after you put the crew in it. Includes a short magazine, a long magazine, and a box of ammunition."

/datum/supply_pack/company_import/sol_defense/gunsets/elite
	item_type = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/elite
	cost = PAYCHECK_COMMAND * 42
	desc = "A scoped, semi-automatic Cawil marksman rifle. Includes two standard magazines and a box of ammunition."

/datum/supply_pack/security/armory/sindano_pack
	access_view = ACCESS_WEAPONS
	name = "Sindano Submachine Gun Crate"
	desc = "Three .35 Sol Sindano submachine gun gunsets, one per person. Each has one short and one long magazine and a box of ammunition."
	cost = CARGO_CRATE_VALUE * 35
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/sindano = 3)
	crate_name = "sindano crate"

/datum/supply_pack/security/armory/infanterie_pack
	access_view = ACCESS_WEAPONS
	name = "Carwo-Cawil Battle Rifle Crate"
	desc = "Three .40 Sol Carwo-Cawil battle rifle gunsets, one per person. Each has a short and a standard magazine and a box of ammunition."
	cost = CARGO_CRATE_VALUE * 60
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/infanterie = 3)
	crate_name = "battle rifle crate"

// Upstream's armory Kiboko crate shipped the launcher bare. It comes in the gunset now: loaded with
// practice shells as before, a spare magazine, and smoke and riot shells. No HE here on purpose;
// security prints that at the ammo workbench.
/datum/supply_pack/security/armory/kiboko
	contains = list(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/kiboko)

