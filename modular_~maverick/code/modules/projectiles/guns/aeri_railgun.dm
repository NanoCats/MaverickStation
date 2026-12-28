/// Object sprite and its light overlays.
#define AERI_RAILGUN_ICON 'modular_~maverick/icons/obj/weapons/guns/aeri_railgun.dmi'
/// Time to form the next slug after a shot. Matches the Lanca's fire delay.
#define AERI_RAILGUN_SYNTH_TIME (1 SECONDS)
/// Bullet armor (0-100) at or above which the smart system swaps to penetrator slugs.
#define AERI_RAILGUN_AP_ARMOR_THRESHOLD 30
/// Impact slugs explode, so the smart system will not pick them for anything this close (in tiles).
#define AERI_RAILGUN_IMPACT_SAFE_DISTANCE 2
/// Refactory metal (in sheets) a protean wielder gives up for each slug, when she has it to spare.
#define AERI_RAILGUN_METAL_PER_SLUG 0.25
/// The gun only takes metal while the refactory holds more than this, so it never starves her.
#define AERI_RAILGUN_METAL_RESERVE 3
/// Sound played as the next slug forms in the rails.
#define AERI_RAILGUN_SYNTH_SOUND 'sound/items/modsuit/loader_charge.ogg'
/// Volume of the synthesis whine.
#define AERI_RAILGUN_SYNTH_VOLUME 35
/// Teal from the rail lights, used for tracers and muzzle flash.
#define AERI_RAILGUN_TEAL "#3ff5dc"
/// Caliber string for the internal slug. Nothing else accepts it.
#define AERI_RAILGUN_CALIBER "aeri_railgun"
/// Maker mark, in the same style as the manufacturer strings in manufacturer_strings.dm.
#define COMPANY_AERI "It has a cyan label inscribed with \"property of <b>[span_cyan("Aeri Consultations and Services")]</b>\"."

/**
 * Aeri's railgun
 *
 * A heavy coilgun that forms one slug at a time in its rails. There is no magazine
 * and no shot count: after each shot the next slug forms over AERI_RAILGUN_SYNTH_TIME,
 * and the rails flash red until it is ready.
 * There is no fire selector either. The targeting computer reads whatever the wielder
 * clicks and re-forms the waiting slug to suit it.
 * The firing pin only answers to proteans.
 */
/obj/item/gun/aeri_railgun
	name = "\improper Aeri's railgun"
	desc = "A boxy twin-rail coilgun in white and gold, its barrel split by a channel of glowing coils. It has no magazine; it forms one slug at a time in the rails, and a targeting computer shapes that slug for whatever you aim at."
	icon = AERI_RAILGUN_ICON
	icon_state = "aeri_railgun"
	inhand_icon_state = "aeri_railgun"
	worn_icon_state = "aeri_railgun"
	lefthand_file = 'modular_~maverick/icons/mob/inhands/weapons/aeri_railgun_lefthand.dmi'
	righthand_file = 'modular_~maverick/icons/mob/inhands/weapons/aeri_railgun_righthand.dmi'
	worn_icon = 'modular_~maverick/icons/mob/clothing/back/aeri_railgun.dmi'
	SET_BASE_PIXEL(-8, 0) // 48 pixels wide, like the Lanca
	w_class = WEIGHT_CLASS_BULKY
	weapon_weight = WEAPON_HEAVY
	slot_flags = ITEM_SLOT_BACK | ITEM_SLOT_SUITSTORE
	resistance_flags = FIRE_PROOF | ACID_PROOF
	pin = /obj/item/firing_pin/protean
	fire_sound = 'modular_skyrat/modules/sec_haul/sound/rail.ogg'
	fire_delay = AERI_RAILGUN_SYNTH_TIME
	light_color = AERI_RAILGUN_TEAL
	/// TRUE while the next slug is forming. The gun cannot fire until it finishes.
	var/synthesizing = FALSE

/obj/item/gun/aeri_railgun/Initialize(mapload)
	. = ..()
	chambered = new /obj/item/ammo_casing/aeri_railgun(src)
	update_appearance()
	AddElement(/datum/element/update_icon_updates_onmob)

/obj/item/gun/aeri_railgun/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_AERI)

/obj/item/gun/aeri_railgun/examine(mob/user)
	. = ..()
	if(synthesizing || !chambered?.loaded_projectile)
		. += span_notice("The rails are flashing red. The next slug is still forming.")
		return
	var/obj/projectile/bullet/aeri_railgun/slug = chambered.loaded_projectile
	. += span_notice("The rails glow teal around a <b>[slug.slug_mode]</b> slug.")

/obj/item/gun/aeri_railgun/examine_more(mob/user)
	. = ..()
	. += "Gold bands ring the rails. The coil channel between them glows teal when a slug is ready, and flashes red while the next one forms."
	. += "The targeting computer reads armor, construction and mass on whatever the wielder points at. Doors and windows get breaching slugs, armored targets get penetrators, and vehicles or very large creatures get explosive impact slugs. It refuses impact slugs at point blank."
	. += "Each slug is spun out of the rails themselves. A protean wielder with nanite mass to spare will feel the gun sip a little of it."

/obj/item/gun/aeri_railgun/can_shoot()
	return !synthesizing && !isnull(chambered?.loaded_projectile)

/obj/item/gun/aeri_railgun/shoot_with_empty_chamber(mob/living/user)
	if(!synthesizing)
		return ..()
	balloon_alert(user, "slug forming!")

/obj/item/gun/aeri_railgun/fire_gun(atom/target, mob/living/user, flag, params)
	if(!QDELETED(target) && istype(user) && can_shoot() && pin?.pin_auth(user))
		smart_select(target, user)
	return ..()

/obj/item/gun/aeri_railgun/handle_chamber(empty_chamber = TRUE, from_firing = TRUE, chamber_next_round = TRUE)
	if(from_firing)
		start_synthesis()

/// Clears the rails and starts forming the next slug.
/obj/item/gun/aeri_railgun/proc/start_synthesis()
	synthesizing = TRUE
	update_appearance()
	playsound(src, AERI_RAILGUN_SYNTH_SOUND, AERI_RAILGUN_SYNTH_VOLUME, TRUE)
	addtimer(CALLBACK(src, PROC_REF(finish_synthesis)), AERI_RAILGUN_SYNTH_TIME, TIMER_UNIQUE)

/// The next slug is ready. Sips a little metal from a protean wielder if she can spare it.
/obj/item/gun/aeri_railgun/proc/finish_synthesis()
	synthesizing = FALSE
	chambered?.newshot()
	sip_protean_metal()
	update_appearance()

/**
 * Takes AERI_RAILGUN_METAL_PER_SLUG sheets from a protean holder's refactory.
 *
 * Never blocks a shot: if she is at or below AERI_RAILGUN_METAL_RESERVE, the slug is free.
 */
/obj/item/gun/aeri_railgun/proc/sip_protean_metal()
	if(!is_species(loc, /datum/species/protean))
		return
	var/mob/living/carbon/human/protean = loc
	var/obj/item/organ/stomach/protean/refactory = protean.get_organ_slot(ORGAN_SLOT_STOMACH)
	if(!istype(refactory))
		return
	if(refactory.metal - AERI_RAILGUN_METAL_PER_SLUG < AERI_RAILGUN_METAL_RESERVE)
		return
	refactory.metal -= AERI_RAILGUN_METAL_PER_SLUG

/// Re-forms the waiting slug to suit the clicked atom. Only tells the wielder when the slug type changes.
/obj/item/gun/aeri_railgun/proc/smart_select(atom/target, mob/living/user)
	var/wanted_slug = classify_target(target, user)
	if(wanted_slug == /obj/projectile/bullet/aeri_railgun/impact && get_dist(user, target) <= AERI_RAILGUN_IMPACT_SAFE_DISTANCE)
		wanted_slug = /obj/projectile/bullet/aeri_railgun/penetrator
	if(chambered.projectile_type == wanted_slug)
		return
	chambered.projectile_type = wanted_slug
	QDEL_NULL(chambered.loaded_projectile)
	chambered.newshot()
	var/obj/projectile/bullet/aeri_railgun/slug = chambered.loaded_projectile
	balloon_alert(user, slug.slug_mode)

/**
 * Decides which slug suits the clicked atom.
 *
 * Returns a projectile typepath, never null. Clicking an open floor checks what is
 * standing on it, so aiming at a tile still reads the person on that tile.
 */
/obj/item/gun/aeri_railgun/proc/classify_target(atom/target, mob/living/user)
	if(isturf(target))
		return classify_turf(target, user)
	if(isliving(target))
		return classify_living(target, user)
	if(istype(target, /obj/vehicle))
		return /obj/projectile/bullet/aeri_railgun/impact
	if(istype(target, /obj/machinery) || istype(target, /obj/structure))
		return /obj/projectile/bullet/aeri_railgun/breaching
	return /obj/projectile/bullet/aeri_railgun

/// Turf handling: walls get impact slugs, floors defer to whatever is standing on them.
/obj/item/gun/aeri_railgun/proc/classify_turf(turf/target_turf, mob/living/user)
	if(isclosedturf(target_turf))
		return /obj/projectile/bullet/aeri_railgun/impact
	for(var/mob/living/occupant in target_turf)
		if(occupant.stat != DEAD)
			return classify_living(occupant, user)
	if(locate(/obj/vehicle) in target_turf)
		return /obj/projectile/bullet/aeri_railgun/impact
	if((locate(/obj/machinery/door) in target_turf) || (locate(/obj/structure/window) in target_turf))
		return /obj/projectile/bullet/aeri_railgun/breaching
	return /obj/projectile/bullet/aeri_railgun

/// Living handling: big things get impact, silicons and armored targets get penetrators.
/obj/item/gun/aeri_railgun/proc/classify_living(mob/living/target, mob/living/user)
	if(target.stat == DEAD)
		return /obj/projectile/bullet/aeri_railgun
	if(target.mob_size >= MOB_SIZE_LARGE)
		return /obj/projectile/bullet/aeri_railgun/impact
	if(issilicon(target))
		return /obj/projectile/bullet/aeri_railgun/penetrator
	if(target.getarmor(user.zone_selected, BULLET) >= AERI_RAILGUN_AP_ARMOR_THRESHOLD)
		return /obj/projectile/bullet/aeri_railgun/penetrator
	return /obj/projectile/bullet/aeri_railgun

/obj/item/gun/aeri_railgun/update_overlays()
	. = ..()
	var/light_state = synthesizing ? "[icon_state]_synth" : "[icon_state]_ready"
	. += light_state
	. += emissive_appearance(icon, light_state, src, alpha = src.alpha)

/obj/item/gun/aeri_railgun/worn_overlays(mutable_appearance/standing, isinhands, icon_file, bodyshape = NONE)
	. = ..()
	var/base_state = isinhands ? inhand_icon_state : worn_icon_state
	var/light_state = synthesizing ? "[base_state]_lights_synth" : "[base_state]_lights"
	. += mutable_appearance(icon_file, light_state)
	. += emissive_appearance(icon_file, light_state, src, alpha = src.alpha)

// The internal slug. One lives in the rails for the gun's whole life and is re-formed after every shot.

/obj/item/ammo_casing/aeri_railgun
	name = "railgun slug"
	desc = "A slug of rail metal, still warm from forming."
	caliber = AERI_RAILGUN_CALIBER
	projectile_type = /obj/projectile/bullet/aeri_railgun
	muzzle_flash_color = AERI_RAILGUN_TEAL
	firing_effect_type = /obj/effect/temp_visual/dir_setting/firing_effect/blue

// Projectiles. All hitscan with a teal trail, like the slug outran its own light.

/obj/projectile/bullet/aeri_railgun
	name = "railgun slug"
	icon_state = null
	damage = 40
	armour_penetration = 15
	hitscan = TRUE
	tracer_type = /obj/effect/projectile/tracer/laser/blue
	muzzle_type = /obj/effect/projectile/muzzle/laser/blue
	impact_type = /obj/effect/projectile/impact/laser/blue
	impact_effect_type = null
	hitscan_light_intensity = 3
	hitscan_light_color_override = AERI_RAILGUN_TEAL
	muzzle_flash_color_override = AERI_RAILGUN_TEAL
	impact_light_color_override = AERI_RAILGUN_TEAL
	/// Short name shown to the wielder when the targeting computer picks this slug.
	var/slug_mode = "standard"

/obj/projectile/bullet/aeri_railgun/penetrator
	name = "railgun penetrator slug"
	damage = 35
	armour_penetration = 75
	slug_mode = "penetrator"

/obj/projectile/bullet/aeri_railgun/breaching
	name = "railgun breaching slug"
	damage = 10
	armour_penetration = 0
	demolition_mod = 200 // 2000 damage to objects: one shot opens an airlock
	hitsound = 'sound/items/weapons/sonic_jackhammer.ogg'
	slug_mode = "breaching"

/obj/projectile/bullet/aeri_railgun/impact
	name = "railgun impact slug"
	damage = 50
	armour_penetration = 30
	demolition_mod = 4
	slug_mode = "impact"

/obj/projectile/bullet/aeri_railgun/impact/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..()
	explosion(target, devastation_range = -1, heavy_impact_range = -1, light_impact_range = 1, flame_range = 0, flash_range = 1, adminlog = FALSE, explosion_cause = src)

// Firing pin. Built in and not removable; any protean can fire it.

/obj/item/firing_pin/protean
	name = "nanite-link firing pin"
	desc = "A firing pin that reads the wielder's body for protean nanite signatures."
	fail_message = "nanite link failed!"
	pin_removable = FALSE

/obj/item/firing_pin/protean/pin_auth(mob/living/user)
	return is_species(user, /datum/species/protean)

#undef AERI_RAILGUN_ICON
#undef AERI_RAILGUN_SYNTH_TIME
#undef AERI_RAILGUN_AP_ARMOR_THRESHOLD
#undef AERI_RAILGUN_IMPACT_SAFE_DISTANCE
#undef AERI_RAILGUN_METAL_PER_SLUG
#undef AERI_RAILGUN_METAL_RESERVE
#undef AERI_RAILGUN_SYNTH_SOUND
#undef AERI_RAILGUN_SYNTH_VOLUME
#undef AERI_RAILGUN_TEAL
#undef AERI_RAILGUN_CALIBER
#undef COMPANY_AERI
