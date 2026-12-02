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
