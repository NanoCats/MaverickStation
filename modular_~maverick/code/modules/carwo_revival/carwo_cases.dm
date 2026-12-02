// The Carwo case in its factory yellow, now painted rather than drawn, so a gunset can match its
// contents. The default colours are as close to the original sprite as a single GAGS colour can get:
// the authored ramp is not a scalar multiple of its lightest shade, so a neutral layer cannot
// reproduce it exactly. See the notes in the greyscale config.

#define CARWO_CASE_YELLOW "#EADB83#A52F2D"
#define CARWO_CASE_BLUE "#396E80#A52F2D"

// The stock guncase holds four things, which is one bulky gun and almost nothing else. Every Carwo
// gunset, upstream's included, already spawns more than that by writing straight into contents, so
// the case arrives full and cannot be repacked once you take anything out. The case is described as
// having foam inserts for "a weapon, magazines, and gear", so let it actually hold that.
/datum/storage/toolbox/guncase/carwo_large
	max_slots = 10
	max_total_storage = 20

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case
	storage_type = /datum/storage/toolbox/guncase/carwo_large
	greyscale_config = /datum/greyscale_config/carwo_case
	greyscale_config_inhand_left = /datum/greyscale_config/carwo_case_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/carwo_case_righthand
	greyscale_colors = CARWO_CASE_YELLOW
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)

// The Kiboko ships in Carwo's blue livery, matching the launcher, and unlike the magless armory
// case it comes with something to put in it.

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/kiboko
	name = "\improper Carwo 'Kiboko' gunset"
	desc = "A thick blue gun case with foam inserts laid out to fit a grenade launcher and a \
		generous assortment of things to put through it."

	greyscale_colors = CARWO_CASE_BLUE

	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_grenade_launcher/no_mag
	extra_to_spawn = /obj/item/ammo_box/magazine/c980_grenade/starts_empty

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/kiboko/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/magazine/c980_grenade/starts_empty = 2,
		/obj/item/ammo_box/c980grenade/explosive = 1,
		/obj/item/ammo_box/c980grenade/shrapnel = 1,
		/obj/item/ammo_box/c980grenade/shrapnel/phosphor = 1,
		/obj/item/ammo_box/c980grenade/smoke = 1,
		/obj/item/ammo_box/c980grenade/riot = 1,
	), src)

// The rest of the catalogue in gunset form, so a Carwo weapon can be handed over ready to use
// instead of as a bare gun with nothing to feed it.

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/infanterie
	name = "\improper Carwo-Cawil 'Infanterie' gunset"

	greyscale_colors = CARWO_CASE_BLUE

	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_rifle/no_mag
	extra_to_spawn = /obj/item/ammo_box/magazine/c40sol_rifle

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/infanterie/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/magazine/c40sol_rifle = 1,
		/obj/item/ammo_box/magazine/c40sol_rifle/starts_empty = 2,
		/obj/item/ammo_box/c40sol = 1,
		/obj/item/ammo_box/c40sol/pierce = 1,
		/obj/item/ammo_box/c40sol/incendiary = 1,
		/obj/item/ammo_box/c40sol/fragmentation = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/elite
	name = "\improper Cawil 'Elite' marksman gunset"

	greyscale_colors = CARWO_CASE_BLUE

	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_rifle/marksman/no_mag
	extra_to_spawn = /obj/item/ammo_box/magazine/c40sol_rifle/standard

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/elite/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/magazine/c40sol_rifle/standard = 1,
		/obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty = 2,
		/obj/item/ammo_box/c40sol = 1,
		/obj/item/ammo_box/c40sol/pierce = 1,
		/obj/item/ammo_box/c40sol/incendiary = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/outomaties
	name = "\improper Carwo 'Outomaties' gunset"

	greyscale_colors = CARWO_CASE_BLUE

	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_rifle/machinegun/no_mag
	extra_to_spawn = /obj/item/ammo_box/magazine/c40sol_rifle/drum

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/outomaties/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/magazine/c40sol_rifle/drum = 1,
		/obj/item/ammo_box/magazine/c40sol_rifle/drum/starts_empty = 1,
		/obj/item/ammo_box/c40sol = 1,
		/obj/item/ammo_box/c40sol/pierce = 1,
		/obj/item/ammo_box/c40sol/fragmentation = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster
	name = "\improper Carwo 'Renoster' gunset"

	greyscale_colors = CARWO_CASE_BLUE

	weapon_to_spawn = /obj/item/gun/ballistic/shotgun/riot/sol

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/advanced/s12gauge = 1,
		/obj/item/ammo_box/advanced/s12gauge/buckshot = 1,
		/obj/item/ammo_box/advanced/s12gauge/incendiary = 1,
		/obj/item/ammo_box/advanced/s12gauge/frag12 = 1,
		/obj/item/ammo_box/advanced/s12gauge/bean = 1,
	), src)

#undef CARWO_CASE_YELLOW
#undef CARWO_CASE_BLUE
