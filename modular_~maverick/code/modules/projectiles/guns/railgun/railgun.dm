// The FLUX Linear: the commercial railgun from FLUX (Flux Arms Division). A heavy single shot magnetic rifle: one slug per magazine, so every shot is a reload.
// Recolourable (GAGS). The default colours reproduce the art exactly, Carwo style: colour 1 is the body,
// colour 2 the yellow accents. The rails, grip and lights do not recolour.

/obj/item/gun/ballistic/automatic/railgun
	name = "FLUX Linear"
	desc = "A high-powered, cartridge-fed railgun, perfect for those seeking a more unusual yet exceptionally lethal weapon who also possess a frankly irresponsible amount of disposable income. All you need to know is: magnets, and it does horrible things to whatever it's pointed at."
	// The compile time icon is the art at the default colours, so the spawn menu shows what spawns.
	icon = 'modular_~maverick/icons/obj/weapons/guns/railgun_preview.dmi'
	icon_state = "railgun"
	post_init_icon_state = "railgun"
	inhand_icon_state = "railgun"
	worn_icon_state = "railgun"
	greyscale_config = /datum/greyscale_config/railgun
	greyscale_config_inhand_left = /datum/greyscale_config/railgun_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/railgun_righthand
	greyscale_config_worn = /datum/greyscale_config/railgun_worn
	greyscale_colors = "#9BA1AB#F2D27A"
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1
	SET_BASE_PIXEL(-8, 0) // 48 pixels wide, like the Lanca
	w_class = WEIGHT_CLASS_BULKY
	weapon_weight = WEAPON_HEAVY
	slot_flags = ITEM_SLOT_BACK | ITEM_SLOT_SUITSTORE
	accepted_magazine_type = /obj/item/ammo_box/magazine/railgun
	bolt_type = BOLT_TYPE_OPEN // the slug rides in the magazine and fires straight from it
	show_bolt_icon = FALSE
	mag_display = TRUE
	can_suppress = FALSE
	fire_sound = 'modular_skyrat/modules/sec_haul/sound/rail.ogg'
	fire_sound_volume = 90
	burst_size = 1
	fire_delay = 1.5 SECONDS
	actions_types = list()
	recoil = 1
	spread = 0
	light_color = COLOR_WHITE
	/// Soft hum while the gun is in someone's hand.
	var/datum/looping_sound/railgun_hum/hum
	/// TRUE for the moment after a shot while an electric arc lights the coils blue.
	var/arcing = FALSE

/obj/item/gun/ballistic/automatic/railgun/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/gags_recolorable)
	AddElement(/datum/element/update_icon_updates_onmob)
	hum = new(src)

/obj/item/gun/ballistic/automatic/railgun/Destroy()
	QDEL_NULL(hum)
	return ..()

/obj/item/gun/ballistic/automatic/railgun/equipped(mob/user, slot, initial)
	. = ..()
	update_railgun_hum(src, hum)

/obj/item/gun/ballistic/automatic/railgun/dropped(mob/user, silent)
	. = ..()
	update_railgun_hum(src, hum)

/obj/item/gun/ballistic/automatic/railgun/fire_sounds()
	. = ..()
	play_railgun_report(src)
	arcing = TRUE
	update_appearance()
	start_railgun_arc(src, CALLBACK(src, PROC_REF(end_arc)))

/// The arc after a shot is over: the coils go back to their usual colour.
/obj/item/gun/ballistic/automatic/railgun/proc/end_arc()
	arcing = FALSE
	update_appearance()

/obj/item/gun/ballistic/automatic/railgun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_FLUX)

/obj/item/gun/ballistic/automatic/railgun/examine_more(mob/user)
	. = ..()
	. += "FLUX makes experimental electromagnetic weapons and electric vehicles, and sells its arms under the Flux Arms Division name. The Linear is its flagship: clean lines, exposed rails and a price to match."
	. += "The coil channel between the rails glows teal when a slug is seated, and red once it is spent. The Linear has no internal power: each cartridge is a battery and a casket for one ferro-slug, spent together on the shot. Spent cartridges go back to an ammo bench to be refilled."

/// The coil channel: teal with a slug seated, red once it is spent, like the GTA V railgun's barrel after a shot.
/obj/item/gun/ballistic/automatic/railgun/update_overlays()
	. = ..()
	var/light_state = chambered?.loaded_projectile ? "[icon_state]_ready" : "[icon_state]_spent"
	if(arcing)
		. += railgun_arc_overlays(icon, "[icon_state]_ready", src)
		return
	. += light_state
	. += emissive_appearance(icon, light_state, src, alpha = min(src.alpha, 90), effect_type = EMISSIVE_NO_BLOOM) // a faint glow in the dark, not a lamp

/obj/item/gun/ballistic/automatic/railgun/no_mag
	spawnwithmagazine = FALSE

// The FLUX Linear gunset: the Maverick neutral gun case shell (the same one the Carwo gunsets use), in FLUX colours.
// It is GAGS, so the loadout livery can repaint it and the gun inside together. Admin Weaponry loadout entry for testing.

/// Graphite hull, teal latches: the colours of the Linear's coil lights.
#define FLUX_CASE_COLORS "#3A3F47#3FF5DC"

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/flux_linear
	name = "\improper FLUX Linear gunset"
	desc = "A graphite Flux Arms Division case with teal latches. The packing label lists a FLUX Linear, a spare cartridge and a box of 20mm ferro-slugs."
	// The shell's compile time icon, painted at the FLUX defaults so the spawn menu shows the real case.
	icon = 'modular_~maverick/icons/obj/weapons/guns/railgun_case_preview.dmi'
	icon_state = "case_signature"
	post_init_icon_state = "case_signature"
	greyscale_config = /datum/greyscale_config/signature_case
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = FLUX_CASE_COLORS
	lefthand_file = /obj/item/storage/toolbox/guncase::lefthand_file
	righthand_file = /obj/item/storage/toolbox/guncase::righthand_file
	inhand_icon_state = /obj/item/storage/toolbox/guncase::inhand_icon_state
	worn_icon_state = /obj/item/storage/toolbox/guncase::worn_icon_state
	weapon_to_spawn = /obj/item/gun/ballistic/automatic/railgun
	extra_to_spawn = /obj/item/ammo_box/magazine/railgun

/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/flux_linear/PopulateContents()
	new weapon_to_spawn(src)
	new /obj/item/ammo_box/magazine/railgun(src)
	new /obj/item/ammo_box/railgun(src)

#undef FLUX_CASE_COLORS
