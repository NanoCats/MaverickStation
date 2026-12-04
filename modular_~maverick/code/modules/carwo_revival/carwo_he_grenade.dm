// The Kiboko had smoke, shrapnel, phosphor, tear gas and a practice round, but nothing that
// actually goes bang. This is the high explosive shell, modelled on the 40mm HE the pirates carry.
// Like every other .980 shell it detonates at the range the launcher is set to.

#define AMMO_MATS_GRENADE_HE list( \
	/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2, \
	/datum/material/titanium = SMALL_MATERIAL_AMOUNT * 2, \
	/datum/material/plasma = SMALL_MATERIAL_AMOUNT * 2, \
)

/obj/item/ammo_casing/c980grenade/explosive
	name = ".980 Tydhouer high explosive grenade"
	desc = "A .980 Tydhouer high explosive shell. Did you know this cartridge is explicitly banned in most sectors of space?"

	// Its own sprite: upstream's yellow 980_explosive belongs to the shrapnel shell
	icon = 'modular_~maverick/icons/obj/weapons/guns/ammo/carwo_he.dmi'
	icon_state = "980_he"

	projectile_type = /obj/projectile/bullet/c980grenade/explosive

	custom_materials = AMMO_MATS_GRENADE_HE
	advanced_print_req = TRUE

	harmful = TRUE

/obj/projectile/bullet/c980grenade/explosive
	name = ".980 Tydhouer high explosive grenade"
	damage = 50

	/// Devastation range. Kept negative so the shell never gibs or chews through hull plating.
	var/ex_dev_range = -1
	/// Heavy impact range. Also negative, this is a grenade and not a maxcap.
	var/ex_heavy_range = -1
	/// The actual blast radius players will feel.
	var/ex_light_range = 2
	/// Fire left behind by the blast.
	var/ex_flame_range = 1

/obj/projectile/bullet/c980grenade/explosive/fuse_activation(atom/target)
	playsound(src, 'modular_zubbers/sound/weapons/grenade_burst.ogg', 70, TRUE, 2)
	explosion(
		src,
		devastation_range = ex_dev_range,
		heavy_impact_range = ex_heavy_range,
		light_impact_range = ex_light_range,
		flame_range = ex_flame_range,
		flash_range = 1,
		// Matches the 40mm launcher. Firing a grenade launcher is what a grenade launcher is for, so
		// every shot raising an admin log buries the ones that actually want looking at.
		adminlog = FALSE,
		explosion_cause = src,
	)

/obj/item/ammo_box/c980grenade/explosive
	name = "ammo box (.980 Tydhouer high explosive)"
	desc = "A box of four .980 Tydhouer high explosive shells."

	icon_state = "980box_explosive"

	ammo_type = /obj/item/ammo_casing/c980grenade/explosive

#undef AMMO_MATS_GRENADE_HE
