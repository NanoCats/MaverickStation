// The Carwo case in its factory yellow, now painted rather than drawn, so a gunset can match its
// contents. The default colours are as close to the original sprite as a single GAGS colour can get:
// the authored ramp is not a scalar multiple of its lightest shade, so a neutral layer cannot
// reproduce it exactly. See the notes in the greyscale config.

#define CARWO_CASE_YELLOW "#EADB83#A52F2D"
/// SolGov blue hull with dark latches, the colour of the guns inside, so a gunset matches its contents
/// until somebody paints it otherwise.
#define CARWO_CASE_SOLGOV "#396E80#353E43"
/// The livery for the gunsets Maverick adds: the surplus signature case's shell, which is greyscale
/// all the way down, so the colour you pick is the colour you get. Skyrat's yellow originals keep their
/// own warm art. The compile time icon is a sheet of the shell already painted at these defaults, so the
/// loadout menu and spawn menu show the real case rather than one bare layer. The shell has no inhand sprite of its own, so these fall back to the plain gun case's.
#define CARWO_NEUTRAL_LIVERY \
	icon = 'modular_~maverick/icons/obj/carwo_case_preview.dmi'; \
	icon_state = "case_signature"; \
	post_init_icon_state = "case_signature"; \
	greyscale_config = /datum/greyscale_config/signature_case; \
	greyscale_config_inhand_left = null; \
	greyscale_config_inhand_right = null; \
	greyscale_colors = CARWO_CASE_SOLGOV; \
	lefthand_file = /obj/item/storage/toolbox/guncase::lefthand_file; \
	righthand_file = /obj/item/storage/toolbox/guncase::righthand_file; \
	inhand_icon_state = /obj/item/storage/toolbox/guncase::inhand_icon_state; \
	worn_icon_state = /obj/item/storage/toolbox/guncase::worn_icon_state
/// How much of a beating the case takes before its lock gives way
#define CARWO_CASE_LOCK_STRENGTH 250

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case
	greyscale_config = /datum/greyscale_config/carwo_case
	// GAGS previews read this rather than icon_state. Without it the map and loadout previews ask the
	// config for a blank state and fail.
	post_init_icon_state = "case_carwo"
	greyscale_config_inhand_left = /datum/greyscale_config/carwo_case_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/carwo_case_righthand
	greyscale_colors = CARWO_CASE_YELLOW
	// No NO_NEW_GAGS_PREVIEW_1 here. That flag makes SSgreyscale_previews skip the type, and the
	// loadout menu builds its preview from the type's compile time icon_state, which for this case is
	// still Skyrat's plain guncase. The result was a generic case in the menu and a painted one in
	// hand. Five subtypes is a cheap preview to generate.
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1
	// Carwo sell these as a product rather than issuing them, so out of the box the lock answers to
	// any ID at all, the same way an airlock with no access set is a public door. It still has to be
	// worked deliberately, the lamp on the lid says which way it is set, and a case handed out through
	// the loadout gets stamped to whoever it was issued to.
	case_lock = TRUE
	req_access = null
	required_trim = null
	// Indestructible in the same way the signature cases are: hitting it pops the lock rather than
	// destroying the case, so the guns inside can always be got at and never simply deleted.
	max_integrity = CARWO_CASE_LOCK_STRENGTH
	resistance_flags = INDESTRUCTIBLE

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)
	calibrate_storage()

/**
 * Sizes the case to exactly the kit it shipped with, and no more.
 *
 * The stock guncase holds four things, which is one bulky gun and almost nothing else, while every
 * Carwo gunset (upstream's included) spawns more than that by writing straight into contents. So the
 * cases arrived overfull and could never be repacked once anything came out.
 *
 * Rather than hand-tune a number per gunset and watch it drift the next time someone edits the
 * contents, this measures what is actually inside at roundstart. A gunset can always be put back
 * exactly as it came, and nothing beyond that fits: these are calibrated cases, not luggage.
 *
 * An empty case keeps the stock limits, since there is nothing to measure.
 */
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/proc/calibrate_storage()
	if(isnull(atom_storage) || !length(contents))
		return
	var/slots = 0
	var/total = 0
	var/biggest = WEIGHT_CLASS_TINY
	for(var/obj/item/packed in contents)
		slots++
		total += packed.w_class
		biggest = max(biggest, packed.w_class)
	atom_storage.max_slots = slots
	atom_storage.max_total_storage = total
	atom_storage.max_specific_storage = biggest

// Maverick's gunsets: the gun ships loaded, the way most weapons you can buy do, with two spare
// magazines and boxes to fill them. Skyrat's own Sindano and magless Kiboko cases are left alone; the
// magless one is the armory's, which spawns its magazines separately.

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/kiboko
	name = "\improper Carwo 'Kiboko' gunset"
	desc = "A thick Pelican case in SolGov blue. The label lists a Kiboko grenade launcher and .980 Tydhouer ammunition."

	CARWO_NEUTRAL_LIVERY

	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_grenade_launcher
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
	desc = "A thick Pelican case in SolGov blue. The packing label lists a Carwo-Cawil Infanterie battle rifle and .40 Sol ammunition."

	CARWO_NEUTRAL_LIVERY

	// Loads the long magazine by default
	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_rifle
	extra_to_spawn = /obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/infanterie/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty = 1,
		/obj/item/ammo_box/magazine/c40sol_rifle/starts_empty = 1,
		/obj/item/ammo_box/c40sol = 1,
		/obj/item/ammo_box/c40sol/pierce = 1,
		/obj/item/ammo_box/c40sol/incendiary = 1,
		/obj/item/ammo_box/c40sol/fragmentation = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/elite
	name = "\improper Cawil 'Elite' marksman gunset"
	desc = "A thick Pelican case in SolGov blue. The packing label lists a Cawil Elite marksman rifle and .40 Sol ammunition."

	CARWO_NEUTRAL_LIVERY

	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_rifle/marksman
	extra_to_spawn = /obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/elite/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/magazine/c40sol_rifle/standard/starts_empty = 2,
		/obj/item/ammo_box/c40sol = 1,
		/obj/item/ammo_box/c40sol/pierce = 1,
		/obj/item/ammo_box/c40sol/incendiary = 1,
	), src)

// The type path says Outomaties after the sprite, but the gun itself is the Qarad
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/outomaties
	name = "\improper Carwo 'Qarad' gunset"
	desc = "A thick Pelican case in SolGov blue. QARAD is stamped on the lid above the packing list for a light machine gun and its ammunition."

	CARWO_NEUTRAL_LIVERY

	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_rifle/machinegun
	extra_to_spawn = /obj/item/ammo_box/magazine/c40sol_rifle/drum/starts_empty

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/outomaties/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/magazine/c40sol_rifle/drum/starts_empty = 2,
		/obj/item/ammo_box/c40sol = 1,
		/obj/item/ammo_box/c40sol/pierce = 1,
		/obj/item/ammo_box/c40sol/fragmentation = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster
	name = "\improper Carwo 'Renoster' gunset"
	desc = "A thick Pelican case in SolGov blue. The factory label lists a Renoster shotgun and shells."

	CARWO_NEUTRAL_LIVERY

	weapon_to_spawn = /obj/item/gun/ballistic/shotgun/riot/sol

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/advanced/s12gauge = 1,
		/obj/item/ammo_box/advanced/s12gauge/buckshot = 1,
		/obj/item/ammo_box/advanced/s12gauge/rubber = 1,
		/obj/item/ammo_box/advanced/s12gauge/bean = 1,
	), src)

// The same shotgun with the safeties filed off: military ammunition, the tube already full of milspec
// slugs, and no factory label. Leadership's naming.
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/fuck_you_die
	name = "unlabeled 'Renoster' gunset"
	desc = "A thick Pelican case in SolGov blue. Someone has scratched a crude illustration of a shotgun-wielding humanoid surrounded by explosions and corpses into its surface. Various permutations of \"HAHAHAHAHAHAHA\" accompany the illustration in a crude transcription of manic laughter. The manufacturer's original labeling is conspicuously absent. You suspect this particular gunset was assembled without official authorization. You feel like you shouldn't have it at all, actually."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/fuck_you_die/PopulateContents()
	var/obj/item/gun/ballistic/shotgun/riot/sol/renoster = new weapon_to_spawn (src)
	// Swap the factory shells in the tube and chamber for milspec slugs
	var/obj/item/ammo_box/magazine/tube = renoster.magazine
	for(var/shell in tube.stored_ammo)
		if(isdatum(shell))
			qdel(shell)
	tube.stored_ammo.Cut()
	tube.top_off(/obj/item/ammo_casing/shotgun/milspec)
	if(renoster.chambered)
		QDEL_NULL(renoster.chambered)
		renoster.chamber_round()
	renoster.update_appearance()

	generate_items_inside(list(
		/obj/item/ammo_box/advanced/s12gauge/milspec = 1,
		/obj/item/ammo_box/advanced/s12gauge/milspec_buckshot = 1,
		/obj/item/ammo_box/advanced/s12gauge/precision_incendiary = 1,
		/obj/item/ammo_box/advanced/s12gauge/frag12 = 1,
		/obj/item/ammo_box/advanced/s12gauge/antitide = 1,
	), src)

// Skyrat's Sindano case stays yellow, since that one is theirs. This is the same set in Maverick's
// livery with the gun loaded, so the loadout's Carwo row matches.
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/sindano/loaded
	desc = "A thick Pelican case in SolGov blue. The label lists a Sindano submachine gun and .35 Sol ammunition."
	CARWO_NEUTRAL_LIVERY

	weapon_to_spawn = /obj/item/gun/ballistic/automatic/sol_smg

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/sindano/loaded/PopulateContents()
	new weapon_to_spawn (src)

	generate_items_inside(list(
		/obj/item/ammo_box/magazine/c35sol_pistol/stendo/starts_empty = 2,
		/obj/item/ammo_box/c35sol = 1,
		/obj/item/ammo_box/c35sol/incapacitator = 1,
	), src)

// Cargo's version of the gunsets. Same case, but the lock answers to a weapons permit instead of any ID,
// because these arrive through the order console rather than the loadout. Access is set on each type
// rather than patched in at delivery, so a case spawned any other way behaves the same.
/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit
	name = "weapons permit gunset"
	desc = "A thick Pelican case in SolGov blue. There's a weapons permit reader set into the lid."
	CARWO_NEUTRAL_LIVERY

	weapon_to_spawn = null
	extra_to_spawn = null
	req_access = list(ACCESS_WEAPONS)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/Initialize(mapload)
	. = ..()
	// Cargo's single-packs put a permit pin in any gun they ship. With the gun inside a case that pass
	// cannot see it, so the case does it.
	if(!CONFIG_GET(flag/permit_pins))
		return
	for(var/obj/item/gun/packed in contents)
		QDEL_NULL(packed.pin)
		packed.pin = new /obj/item/firing_pin/permit_pin(packed)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/sindano
	name = "\improper Carwo 'Sindano' gunset"
	desc = "A thick Pelican case in SolGov blue with a weapons permit reader set into the lid. The label lists a Sindano submachine gun and .35 Sol ammunition."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/sindano/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/sol_smg = 1,
		/obj/item/ammo_box/magazine/c35sol_pistol = 1,
		/obj/item/ammo_box/magazine/c35sol_pistol/stendo = 1,
		/obj/item/ammo_box/c35sol = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/elite
	name = "\improper Cawil 'Elite' marksman gunset"
	desc = "A thick Pelican case in SolGov blue with a weapons permit reader set into the lid. The packing label lists a Cawil Elite marksman rifle and .40 Sol ammunition."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/elite/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/sol_rifle/marksman = 1,
		/obj/item/ammo_box/magazine/c40sol_rifle/standard = 2,
		/obj/item/ammo_box/c40sol = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/kiboko
	name = "\improper Carwo 'Kiboko' gunset"
	desc = "A thick Pelican case in SolGov blue with a weapons permit reader set into the lid. The label lists a Kiboko grenade launcher and .980 Tydhouer ammunition."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/kiboko/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/sol_grenade_launcher = 1,
		/obj/item/ammo_box/magazine/c980_grenade/starts_empty = 1,
		/obj/item/ammo_box/c980grenade/smoke = 1,
		/obj/item/ammo_box/c980grenade/riot = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/infanterie
	name = "\improper Carwo-Cawil 'Infanterie' gunset"
	desc = "A thick Pelican case in SolGov blue with a weapons permit reader set into the lid. The packing label lists a Carwo-Cawil Infanterie battle rifle and .40 Sol ammunition."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/infanterie/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/automatic/sol_rifle = 1,
		/obj/item/ammo_box/magazine/c40sol_rifle/standard = 1,
		/obj/item/ammo_box/magazine/c40sol_rifle = 1,
		/obj/item/ammo_box/c40sol = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/renoster
	name = "\improper Carwo 'Renoster' gunset"
	desc = "A thick Pelican case in SolGov blue with a weapons permit reader set into the lid. The factory label lists a Renoster shotgun and shells."

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/renoster/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/shotgun/riot/sol = 1,
		/obj/item/storage/pouch/ammo = 1,
		/obj/item/storage/belt/bandolier = 1,
		/obj/item/ammo_box/advanced/s12gauge/rubber = 1,
	), src)

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/ystervark
	name = "\improper Carwo 'Ystervark' gunset"
	desc = "A thick Pelican case in safety orange with blue latches and a weapons permit reader set into the lid. The label lists a Ystervark less-lethal shotgun and beanbag shells."
	// Safety orange with the gun's own blue on the latches, so the less-lethal specialty product is told
	// apart from the rest of the SolGov blue range at a glance. The preview sheet is that same default.
	icon = 'modular_~maverick/icons/obj/ystervark_case_preview.dmi'
	greyscale_colors = "#F88040#2666D6"

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/ystervark/PopulateContents()
	generate_items_inside(list(
		/obj/item/gun/ballistic/shotgun/riot/sol/lesslethal = 1,
		/obj/item/storage/pouch/ammo = 1,
		/obj/item/storage/belt/bandolier = 1,
		/obj/item/ammo_box/advanced/s12gauge/bean = 1,
	), src)

#undef CARWO_CASE_YELLOW
#undef CARWO_CASE_SOLGOV
#undef CARWO_NEUTRAL_LIVERY
#undef CARWO_CASE_LOCK_STRENGTH
