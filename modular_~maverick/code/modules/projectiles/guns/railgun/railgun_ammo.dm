// Railgun slugs, shared by the standard railgun and the prototype.
//
// Every slug is hitscan with a teal trail. The standard railgun only ever fires the lethal slug.
// The exotic slugs are formed by the prototype's targeting computer and nothing else makes them.

/// Teal from the rail lights, used for tracers and muzzle flash.
#define RAILGUN_TEAL "#3ff5dc"
/// Caliber string for railgun slugs. Nothing else accepts it.
#define CALIBER_RAILGUN "railgun_slug"
/// Icon file for the magazine, the loose slug and the slug box.
#define RAILGUN_AMMO_ICON 'modular_~maverick/icons/obj/weapons/guns/railgun_ammo.dmi'

/obj/item/ammo_casing/railgun_slug
	name = "railgun slug"
	desc = "A slug of dense alloy, shaped to ride the rails of a railgun."
	icon = RAILGUN_AMMO_ICON
	icon_state = "railgun_slug"
	caliber = CALIBER_RAILGUN
	projectile_type = /obj/projectile/bullet/railgun
	muzzle_flash_color = RAILGUN_TEAL
	firing_effect_type = /obj/effect/temp_visual/dir_setting/firing_effect/blue
	/// If TRUE the slug is the whole round and nothing is left to eject. The prototype's fused cartridge turns this off.
	var/caseless = TRUE

/obj/item/ammo_casing/railgun_slug/Initialize(mapload)
	. = ..()
	if(caseless)
		AddElement(/datum/element/caseless)

/obj/item/ammo_box/magazine/railgun
	name = "railgun magazine"
	desc = "A short magazine that holds one railgun slug. Railguns are reloaded one magazine per shot."
	icon = RAILGUN_AMMO_ICON
	icon_state = "railgun_mag"
	w_class = WEIGHT_CLASS_TINY
	ammo_type = /obj/item/ammo_casing/railgun_slug
	caliber = CALIBER_RAILGUN
	max_ammo = 1

/obj/item/ammo_box/magazine/railgun/empty
	start_empty = TRUE

/obj/item/ammo_box/railgun
	name = "ammo box (railgun slugs)"
	desc = "A small box of railgun slugs."
	icon = RAILGUN_AMMO_ICON
	icon_state = "railgun_slug_box"
	w_class = WEIGHT_CLASS_SMALL
	ammo_type = /obj/item/ammo_casing/railgun_slug
	caliber = CALIBER_RAILGUN
	max_ammo = 6

// Projectiles

/// The lethal slug. A dense tungsten slug that bursts on impact: it wounds, and it can take off a limb
/// that is already badly hurt, but it cannot kill a healthy person in one hit.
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
	tracer_type = /obj/effect/projectile/tracer/laser/blue
	muzzle_type = /obj/effect/projectile/muzzle/laser/blue
	impact_type = /obj/effect/projectile/impact/laser/blue
	impact_effect_type = null
	hitscan_light_intensity = 3
	hitscan_light_color_override = RAILGUN_TEAL
	muzzle_flash_color_override = RAILGUN_TEAL
	impact_light_color_override = RAILGUN_TEAL
	/// Short name for the slug, used in "A [slug_name] slug materializes in the barrel."
	var/slug_name = "tungsten"
	/// If TRUE, the slug bursts on impact with a small flash and bang. Purely the look and sound:
	/// the burst's harm is already in the slug's wound and dismemberment numbers.
	var/burst_on_hit = TRUE

/obj/projectile/bullet/railgun/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..()
	if(!burst_on_hit)
		return
	var/turf/hit_turf = get_turf(target)
	if(!hit_turf)
		return
	new /obj/effect/temp_visual/explosion/fast(hit_turf)
	playsound(hit_turf, 'sound/effects/explosion/explosion2.ogg', 40, TRUE, -2)

/// Prototype only. A plain solid slug for basic mobs and other creatures that have no limbs to wound and no
/// armour worth the name: all of its weight goes into damage.
/obj/projectile/bullet/railgun/solid
	name = "solid slug"
	damage = 65
	armour_penetration = 10
	wound_bonus = CANT_WOUND
	exposed_wound_bonus = 0
	dismemberment = 0
	slug_name = "solid"
	burst_on_hit = FALSE

/// Prototype only. Bursts into fragments in soft tissue. Brutal on anyone without armour, poor against it
/// (armour counts double, like a hollow point).
/obj/projectile/bullet/railgun/expanding
	name = "expanding slug"
	damage = 70
	armour_penetration = 0
	weak_against_armour = TRUE
	wound_bonus = 25
	exposed_wound_bonus = 25
	dismemberment = 35
	slug_name = "expanding"

/// Prototype only. An iridium alloy penetrator for armoured crew, silicons and exosuits.
/obj/projectile/bullet/railgun/iridium
	name = "iridium alloy slug"
	damage = 50
	armour_penetration = 70
	wound_bonus = 0
	exposed_wound_bonus = 0
	dismemberment = 0
	demolition_mod = 3
	slug_name = "iridium alloy"
	burst_on_hit = FALSE

/// Prototype only. A blunt breaching slug for doors, windows, machines and structures. Weak against people.
/obj/projectile/bullet/railgun/demolition
	name = "demolition slug"
	damage = 15
	armour_penetration = 0
	wound_bonus = 0
	exposed_wound_bonus = 0
	dismemberment = 0
	demolition_mod = 200 // 3000 damage to objects: one shot opens an airlock
	hitsound = 'sound/items/weapons/sonic_jackhammer.ogg'
	slug_name = "demolition"

/// Prototype only, and kept rare: the targeting computer only forms one for a cyborg or for something with
/// a real weakness to EMP (the fleshmind's wireweed, its machines and its mobs), and then not again for a
/// while (see the prototype). A light EMP on the target alone, with no spread.
/obj/projectile/bullet/railgun/disruptor
	name = "disruptor slug"
	damage = 20
	armour_penetration = 30
	wound_bonus = 0
	exposed_wound_bonus = 0
	dismemberment = 0
	slug_name = "disruptor"
	burst_on_hit = FALSE

/obj/projectile/bullet/railgun/disruptor/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..()
	if(QDELETED(target))
		return
	// The pulse is the slug's own charge dumping into what it hit. It does not spread to anyone nearby.
	log_combat(firer, target, "hit with an EMP", src)
	target.emp_act(EMP_LIGHT)

/// Prototype only. An explosive slug for vehicles, walls and very large creatures. The blast spares no one.
/obj/projectile/bullet/railgun/impact
	name = "impact slug"
	damage = 50
	armour_penetration = 30
	dismemberment = 30
	demolition_mod = 4
	slug_name = "impact"
	burst_on_hit = FALSE

/obj/projectile/bullet/railgun/impact/on_hit(atom/target, blocked = 0, pierce_hit)
	. = ..()
	explosion(target, devastation_range = -1, heavy_impact_range = -1, light_impact_range = 1, flame_range = 0, flash_range = 1, adminlog = FALSE, explosion_cause = src)

#undef RAILGUN_TEAL
#undef CALIBER_RAILGUN
#undef RAILGUN_AMMO_ICON
