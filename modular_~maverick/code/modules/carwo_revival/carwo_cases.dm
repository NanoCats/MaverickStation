// The Carwo case in its factory yellow, now painted rather than drawn, so a gunset can match its
// contents. The default colours are as close to the original sprite as a single GAGS colour can get:
// the authored ramp is not a scalar multiple of its lightest shade, so a neutral layer cannot
// reproduce it exactly. See the notes in the greyscale config.

#define CARWO_CASE_YELLOW "#EADB83#A52F2D"
/// SolGov teal hull with darker latches, the colour of the guns inside, so a gunset matches its contents
/// until somebody paints it otherwise.
#define CARWO_CASE_SOLGOV "#396E80#2A3F4A"
/// The livery for the gunsets Maverick adds: the surplus signature case's shell, which is greyscale
/// all the way down, so the colour you pick is the colour you get. Skyrat's yellow originals keep their
/// own warm art. The shell has no inhand sprite of its own, so these fall back to the plain gun case's.
#define CARWO_NEUTRAL_LIVERY \
	icon = 'modular_~maverick/icons/obj/signature_case_gags.dmi'; \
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

// The Kiboko ships in the neutral livery, ready to be painted to match the launcher, and unlike the magless armory
// case it comes with something to put in it.

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/kiboko
	name = "\improper Carwo 'Kiboko' gunset"
	desc = "A thick blue gun case with foam inserts laid out to fit a grenade launcher and a \
		generous assortment of things to put through it."

	CARWO_NEUTRAL_LIVERY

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

	CARWO_NEUTRAL_LIVERY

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

	CARWO_NEUTRAL_LIVERY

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

	CARWO_NEUTRAL_LIVERY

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

	CARWO_NEUTRAL_LIVERY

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
#undef CARWO_CASE_SOLGOV
#undef CARWO_NEUTRAL_LIVERY
#undef CARWO_CASE_LOCK_STRENGTH
