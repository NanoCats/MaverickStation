// FLUX 20mm railgun slugs, shared by the FLUX Linear and the FLUX XR-0.
//
// Every slug is hitscan: a thin pale bolt from muzzle to target, like the GTA V railgun's. The Linear only ever fires the tungsten slug.
// The exotic slugs are formed by the XR-0's targeting computer and nothing else makes them.

/// Pale white of the bolt and its light, like the GTA V railgun's beam.
#define RAILGUN_BOLT_LIGHT "#fff0f6"
/// Orange of the impact light.
#define RAILGUN_IMPACT_LIGHT "#ffa040"
/// How long the iconoclast effect lasts on things the slug cannot lodge in, like a basic mob wizard.
#define ICONOCLAST_LOOSE_DURATION (30 SECONDS)
/// Caliber string for railgun slugs. Nothing else accepts it. Players see it in the combat information readout.
#define CALIBER_RAILGUN "20mm ferro-slug"
/// Icon file for the magazine, the loose slug and the slug box.
#define RAILGUN_AMMO_ICON 'modular_~maverick/icons/obj/weapons/guns/railgun_ammo.dmi'

/obj/item/ammo_casing/railgun_slug
	name = "20mm ferro-slug"
	desc = "A single 20mm tungsten-cored ferro-slug, shaped to ride the rails of a FLUX railgun."
	icon = RAILGUN_AMMO_ICON
	icon_state = "railgun_slug"
	caliber = CALIBER_RAILGUN
	projectile_type = /obj/projectile/bullet/railgun
	muzzle_flash_color = COLOR_WHITE
	firing_effect_type = /obj/effect/temp_visual/dir_setting/firing_effect
	/// If TRUE the slug is the whole round and nothing is left to eject. The prototype's fused cartridge turns this off.
	var/caseless = TRUE

/obj/item/ammo_casing/railgun_slug/Initialize(mapload)
	. = ..()
	if(caseless)
		AddElement(/datum/element/caseless)

/obj/item/ammo_box/magazine/railgun
	name = "FLUX Linear cartridge"
	desc = "The FLUX Linear's power cartridge: a battery and a very expensive casket for one 20mm ferro-slug. Firing spends the slug and the charge together, so every shot is a fresh cartridge. An ammo bench refills it."
	icon = RAILGUN_AMMO_ICON
	icon_state = "railgun_mag"
	w_class = WEIGHT_CLASS_TINY
	ammo_type = /obj/item/ammo_casing/railgun_slug
	caliber = CALIBER_RAILGUN
	max_ammo = 1

/obj/item/ammo_box/magazine/railgun/empty
	start_empty = TRUE

/obj/item/ammo_box/railgun
	name = "ammo box (20mm ferro-slugs)"
	desc = "A small box of 20mm tungsten-cored ferro-slugs for FLUX cartridges."
	icon = RAILGUN_AMMO_ICON
	icon_state = "railgun_slug_box"
	w_class = WEIGHT_CLASS_SMALL
	ammo_type = /obj/item/ammo_casing/railgun_slug
	caliber = CALIBER_RAILGUN
	max_ammo = 6

// Projectiles

/// Tungsten. The standard kinetic slug, and the only one the Linear fires. A dense tungsten slug that bursts on impact:
/// it wounds, and it can take off a limb that is already badly hurt, but it cannot kill a healthy person in one hit.
/obj/projectile/bullet/railgun
	name = "tungsten slug"
	icon_state = null
	damage = 55
	armour_penetration = 20
	wound_bonus = 15
	exposed_wound_bonus = 10
	dismemberment = 25
	demolition_mod = 2
	hitscan = TRUE
	tracer_type = /obj/effect/projectile/tracer/railgun
	muzzle_type = /obj/effect/projectile/muzzle/railgun
	impact_type = /obj/effect/projectile/impact/sniper
	impact_effect_type = null
	hitscan_light_intensity = 2
	hitscan_light_range = 0.5
	hitscan_light_color_override = RAILGUN_BOLT_LIGHT
	muzzle_flash_color_override = COLOR_WHITE
	impact_light_color_override = RAILGUN_IMPACT_LIGHT
	/// Short name for the slug, used in "A [slug_name] slug materializes in the barrel."
	var/slug_name = "tungsten"
	/// If TRUE, the slug bursts on impact with a small flash and bang. Purely the look and sound:
	/// the burst's harm is already in the slug's wound and dismemberment numbers.
	var/burst_on_hit = TRUE
	/// How long the XR-0 takes to form this slug. The complicated slugs take longer: this is their balance, in place of cooldowns.
	var/form_time = 1.5 SECONDS
	/// Icon state in the ammo icon file for the XR-0's slug menu.
	var/radial_icon_state = "radial_tungsten"
	/// How many times the usual refactory metal the XR-0 takes from a protean to form this slug.
	var/metal_multiplier = 1
	/// Colour of the slug's name on the XR-0's examine line. Mid tones, so it reads on light and dark chat.
	var/slug_color = "#8c96a8"
	/// Flavour and function, shown by the "?" button in the XR-0's slug menu.
	var/slug_info = "A standard lethal slug made of dark grey tungsten carbide. Most living things <i>hate</i> having one of these shoved through them at 3,500 m/s."

/obj/projectile/bullet/railgun/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..()
	if(!burst_on_hit || pierce_hit)
		return
	var/turf/hit_turf = get_turf(target)
	if(!hit_turf)
		return
	new /obj/effect/temp_visual/explosion/fast(hit_turf)
	playsound(hit_turf, 'sound/effects/explosion/explosion2.ogg', 40, TRUE, -2)

// Space vines lie flat on the floor, so ordinary bullets only touch the one that was clicked. A railgun slug tears
// through every vine along its path instead, and keeps going to whatever it was aimed at.

/obj/projectile/bullet/railgun/can_hit_target(atom/target, direct_target = FALSE, ignore_loc = FALSE, cross_failed = FALSE)
	. = ..()
	if(. || !istype(target, /obj/structure/spacevine) || QDELETED(target) || impacted[target.weak_reference])
		return
	if(!ignore_loc && loc != target.loc)
		return
	return TRUE

/obj/projectile/bullet/railgun/prehit_pierce(atom/target)
	if(!istype(target, /obj/structure/spacevine))
		return ..()
	pierces -= 1 // the projectile counts this pierce next; a vine should not use up an iridium slug's one pierce
	return PROJECTILE_PIERCE_HIT

/// XR-0 only. Hammer: a heavy kinetic slug for simple and basic mobs, the creatures that have no limbs to wound
/// and no armour to beat. It hits them half again as hard; against anyone else it is a plain heavy slug.
/obj/projectile/bullet/railgun/hammer
	name = "hammer slug"
	damage = 55
	armour_penetration = 10
	wound_bonus = CANT_WOUND
	exposed_wound_bonus = 0
	dismemberment = 0
	slug_name = "hammer"
	form_time = 1.5 SECONDS
	radial_icon_state = "radial_hammer"
	slug_color = "#b07a45"
	slug_info = "An exceptionally blunt, heavy slug optimized for hunting big game. Particularly effective against the galaxy's more unpleasant wildlife."
	burst_on_hit = FALSE
	/// Damage multiplier against simple and basic mobs.
	var/creature_multiplier = 1.5

/obj/projectile/bullet/railgun/hammer/prehit_pierce(atom/target)
	. = ..()
	if(isliving(target) && !iscarbon(target) && !issilicon(target))
		damage = initial(damage) * creature_multiplier

/// XR-0 only. Mauler: the hollow point analogue. It mushrooms in soft tissue, so it wounds far more often,
/// but armour counts double against it.
/obj/projectile/bullet/railgun/mauler
	name = "mauler slug"
	damage = 70
	armour_penetration = 0
	weak_against_armour = TRUE
	wound_bonus = 25
	exposed_wound_bonus = 25
	dismemberment = 35
	slug_name = "mauler"
	form_time = 2 SECONDS
	radial_icon_state = "radial_mauler"
	slug_color = "#3a5fc0"
	slug_info = "A hollow-point analogue that makes an awful mess of anyone unfortunate enough to be caught without armor. Arguably the most unpleasant of the lot to be hit by."

/// XR-0 only. Iridium-alloy piercing: an armour piercer for armoured crew, silicons and exosuits.
/// It keeps going after the first body and can hit one more behind it.
/obj/projectile/bullet/railgun/iridium
	name = "iridium-alloy piercing slug"
	damage = 50
	armour_penetration = 70
	wound_bonus = 0
	exposed_wound_bonus = 0
	dismemberment = 0
	demolition_mod = 3
	projectile_piercing = PASSMOB
	max_pierces = 1
	slug_name = "iridium-alloy piercing"
	form_time = 3 SECONDS
	radial_icon_state = "radial_iridium"
	metal_multiplier = 2
	slug_color = "#a07ee0"
	slug_info = "An iridium-alloy armor-piercing round that treats body armor as a polite suggestion. Punches through armored personnel, exosuits and cyborgs. May overpenetrate targets."
	burst_on_hit = FALSE

/// XR-0 only. Frangible: a breaching slug that shatters on hard surfaces. Opens walls, doors, windows and
/// machines; weak against people.
/obj/projectile/bullet/railgun/frangible
	name = "frangible slug"
	damage = 15
	armour_penetration = 0
	wound_bonus = 0
	exposed_wound_bonus = 0
	dismemberment = 0
	demolition_mod = 200 // 3000 damage to objects: one shot opens an airlock
	hitsound = 'sound/items/weapons/sonic_jackhammer.ogg'
	slug_name = "frangible"
	form_time = 2 SECONDS
	radial_icon_state = "radial_frangible"
	metal_multiplier = 1.5
	slug_color = "#4a7fe0"
	slug_info = "A specialized breaching slug that shatters against hard surfaces. Opens doors, windows, walls and machinery. Cannot close them again afterwards."

/// XR-0 only. HEDP: high explosive, dual purpose. Impact damage plus a small blast, for megafauna, vehicles,
/// walls and clustered targets. The blast spares no one, so the gun will not fire it point blank.
/obj/projectile/bullet/railgun/hedp
	name = "HEDP slug"
	damage = 50
	armour_penetration = 30
	dismemberment = 30
	demolition_mod = 4
	slug_name = "HEDP"
	form_time = 4 SECONDS
	radial_icon_state = "radial_hedp"
	metal_multiplier = 2
	slug_color = "#ff8a2b"
	slug_info = "A versatile military munition engineered to defeat both armored vehicles and unarmored personnel with a single explosive projectile. Mind the blast radius."
	burst_on_hit = FALSE

/obj/projectile/bullet/railgun/hedp/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..()
	explosion(target, devastation_range = -1, heavy_impact_range = -1, light_impact_range = 1, flame_range = 0, flash_range = 1, adminlog = FALSE, explosion_cause = src)

/// XR-0 only, and kept rare: the targeting computer only forms one for a cyborg or for something with a real
/// weakness to EMP (the fleshmind's wireweed, its machines and its mobs), and it takes a long time to form.
/// A light EMP on the target alone, with no spread.
/obj/projectile/bullet/railgun/ion
	name = "ion slug"
	damage = 20
	armour_penetration = 30
	wound_bonus = 0
	exposed_wound_bonus = 0
	dismemberment = 0
	slug_name = "ion"
	form_time = 10 SECONDS
	radial_icon_state = "radial_ion"
	slug_color = "#36a9ff"
	slug_info = "An exceedingly complex, sabot-mounted electromagnetic pulse munition that ruins the day of anything with electronic gizmos built into it. The additional complexity drastically increases the time and material required to print this projectile type."
	metal_multiplier = 4
	burst_on_hit = FALSE

/obj/projectile/bullet/railgun/ion/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..()
	if(QDELETED(target))
		return
	// The pulse is the slug's own charge dumping into what it hit. It does not spread to anyone nearby.
	log_combat(firer, target, "hit with an EMP", src)
	target.emp_act(EMP_LIGHT)

/// XR-0 only. Iconoclast: a slug etched with anathema runes. It does very little harm, but it lodges in whoever it hits,
/// and while it stays there they are wrapped in antimagic: they cannot cast, and other people's spells bounce off them.
/// It digs in through armour and into targets that normally shrug off embeds. Pulling it out follows the usual rules.
/// Things it cannot lodge in, like a basic mob wizard, get the same suppression for ICONOCLAST_LOOSE_DURATION instead.
/obj/projectile/bullet/railgun/iconoclast
	name = "iconoclast slug"
	damage = 10
	armour_penetration = 30
	wound_bonus = 0
	exposed_wound_bonus = 0
	dismemberment = 0
	shrapnel_type = /obj/item/shrapnel/bullet/iconoclast
	embed_type = /datum/embedding/bullet/iconoclast
	slug_name = "iconoclast"
	form_time = 6 SECONDS
	radial_icon_state = "radial_iconoclast"
	metal_multiplier = 3
	slug_color = "#8f5bff"
	slug_info = "A somewhat esoteric, rune-etched projectile designed to combat practitioners of the occult and horrors from beyond conventional reality. Inflicts minimal physical damage but readily embeds itself in its target, suppressing magical abilities until extracted."
	burst_on_hit = FALSE

/obj/projectile/bullet/railgun/iconoclast/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..() // the parent call is where the slug lodges, if it can
	if(!isliving(target) || QDELETED(target))
		return
	var/mob/living/victim = target
	log_combat(firer, victim, "suppressed the magic of", src)
	if(iconoclast_lodged_in(victim))
		return
	victim.apply_status_effect(/datum/status_effect/iconoclast, ICONOCLAST_LOOSE_DURATION)

/// The iconoclast slug always lodges: its runes bite through armour, and into targets that normally resist embeds.
/// Unlike other bullets it is not hidden: the victim gets the embedded object alert and it shows on examine, so they know
/// why their magic is gone and how to fix it. It jostles like a thrown knife, falls out on its own like any bullet, and
/// pulling it out by hand takes a few seconds of standing still, so a caster cannot shrug it off mid-fight.
/datum/embedding/bullet/iconoclast
	embed_chance = 100
	pain_mult = 1
	jostle_chance = 5
	jostle_pain_mult = 1
	rip_time = 5 SECONDS
	stealthy_embed = FALSE
	immune_traits = list()

/datum/embedding/bullet/iconoclast/roll_embed_chance(mob/living/carbon/victim, hit_zone, datum/thrownthing/throwingdatum)
	return TRUE

/// The iconoclast slug once it has lodged. While it is embedded, its victim has the iconoclast effect.
/obj/item/shrapnel/bullet/iconoclast
	name = "iconoclast slug"
	desc = "A 20mm slug etched all over with tiny grey runes. Holding it makes your fingertips feel dull."
	icon = RAILGUN_AMMO_ICON
	icon_state = "iconoclast_lodged"

/obj/item/shrapnel/bullet/iconoclast/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_ITEM_EMBEDDED, PROC_REF(on_embedded))
	RegisterSignal(src, COMSIG_ITEM_UNEMBEDDED, PROC_REF(on_unembedded))

/obj/item/shrapnel/bullet/iconoclast/proc/on_embedded(datum/source, mob/living/carbon/victim, obj/item/bodypart/limb)
	SIGNAL_HANDLER
	victim.apply_status_effect(/datum/status_effect/iconoclast, STATUS_EFFECT_PERMANENT)

/obj/item/shrapnel/bullet/iconoclast/proc/on_unembedded(datum/source, mob/living/carbon/victim, obj/item/bodypart/limb)
	SIGNAL_HANDLER
	if(QDELETED(victim) || iconoclast_lodged_in(victim, ignore = src))
		return
	victim.remove_status_effect(/datum/status_effect/iconoclast)

/// TRUE if an iconoclast slug other than ignore is lodged anywhere in the victim.
/proc/iconoclast_lodged_in(mob/living/victim, obj/item/ignore)
	if(!iscarbon(victim))
		return FALSE
	var/mob/living/carbon/carbon_victim = victim
	for(var/obj/item/bodypart/limb as anything in carbon_victim.bodyparts)
		for(var/obj/item/embedded as anything in limb.embedded_objects)
			if(embedded != ignore && istype(embedded, /obj/item/shrapnel/bullet/iconoclast))
				return TRUE
	return FALSE

/**
 * Full antimagic, from the iconoclast slug.
 *
 * The target cannot cast any spell that antimagic can touch: wizard spells, heretic spells (it also counts as the
 * mansus inhibition of Bubber's antimagic collar) and any other spell with antimagic flags. Spells cast at them
 * bounce off as if they held a null rod. It lasts while an iconoclast slug is lodged in them, or for a set time on
 * things it cannot lodge in. Cult blood magic and bloodsucker powers are not spells and ignore antimagic, so this
 * does not stop them yet.
 */
/datum/status_effect/iconoclast
	id = "iconoclast"
	status_type = STATUS_EFFECT_REFRESH
	duration = ICONOCLAST_LOOSE_DURATION
	alert_type = null

/datum/status_effect/iconoclast/on_creation(mob/living/new_owner, set_duration)
	if(!isnull(set_duration))
		duration = set_duration
	return ..()

/// A lodged slug makes it last until the slug comes out. A loose hit only ever lengthens a timed one.
/datum/status_effect/iconoclast/refresh(effect, set_duration)
	if(duration == STATUS_EFFECT_PERMANENT)
		return
	if(set_duration == STATUS_EFFECT_PERMANENT)
		duration = STATUS_EFFECT_PERMANENT
		return
	duration = max(duration, set_duration || initial(duration))

/datum/status_effect/iconoclast/on_apply()
	RegisterSignal(owner, COMSIG_MOB_RESTRICT_MAGIC, PROC_REF(block_casting))
	RegisterSignal(owner, COMSIG_MOB_BEFORE_SPELL_CAST, PROC_REF(block_spell))
	owner.add_traits(list(TRAIT_MANSUS_INHIBITION, TRAIT_ANTIMAGIC, TRAIT_HOLY), TRAIT_STATUS_EFFECT(id))
	to_chat(owner, span_userdanger("Something cold and grey settles over you. Your magic will not answer!"))
	owner.add_filter("iconoclast", 3, list("type" = "outline", "color" = "#9a9a9a", "size" = 1))
	return TRUE

/datum/status_effect/iconoclast/on_remove()
	UnregisterSignal(owner, list(COMSIG_MOB_RESTRICT_MAGIC, COMSIG_MOB_BEFORE_SPELL_CAST))
	owner.remove_traits(list(TRAIT_MANSUS_INHIBITION, TRAIT_ANTIMAGIC, TRAIT_HOLY), TRAIT_STATUS_EFFECT(id))
	owner.remove_filter("iconoclast")
	to_chat(owner, span_notice("The grey weight lifts. Your magic answers again."))

/datum/status_effect/iconoclast/get_examine_text(mob/examiner)
	return span_warning("[owner.p_They()] [owner.p_are()] wrapped in a dull grey haze.")

/datum/status_effect/iconoclast/proc/block_casting(mob/source, magic_flags)
	SIGNAL_HANDLER
	return COMPONENT_MAGIC_BLOCKED

/datum/status_effect/iconoclast/proc/block_spell(mob/source, datum/action/cooldown/spell/spell, atom/cast_on)
	SIGNAL_HANDLER
	if(spell.antimagic_flags == NONE && spell.school != SCHOOL_FORBIDDEN)
		return NONE // mime vows, innate abilities and the like are not magic
	owner.balloon_alert(owner, "magic suppressed!")
	return SPELL_CANCEL_CAST

#undef RAILGUN_BOLT_LIGHT
#undef RAILGUN_IMPACT_LIGHT
#undef ICONOCLAST_LOOSE_DURATION
#undef CALIBER_RAILGUN
#undef RAILGUN_AMMO_ICON
