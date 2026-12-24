// Loose ammunition boxes for the two revolver calibres that never had one.
//
// Upstream ships loose boxes for 9mm, .45 and 10mm. The .38 and the .32 have speed loaders only, which
// is fine when the only user is the detective, and not fine once the signature cases hand those
// revolvers out and are expected to pack a box alongside the spare loaders. Both boxes are plain loose
// ammunition: they top a speed loader up, they do not replace it.
//
// The sprites are hue rotations of the upstream .45 box, so the brass and the shading are upstream's.

/// A loose revolver box holds more than a .45 box, the rounds being smaller
#define REVOLVER_BOX_CAPACITY 24

/obj/item/ammo_box/c38
	name = "ammo box (.38)"
	icon = 'modular_~maverick/icons/obj/weapons/guns/ammo.dmi'
	icon_state = "38box"
	ammo_type = /obj/item/ammo_casing/c38
	caliber = CALIBER_38
	max_ammo = REVOLVER_BOX_CAPACITY

/obj/item/ammo_box/c38/c32
	name = "ammo box (.32)"
	icon_state = "32box"
	ammo_type = /obj/item/ammo_casing/c38/c32
	caliber = CALIBER_32

#undef REVOLVER_BOX_CAPACITY

// The workbench prices the actual casing, not the similarly named a357 variant.
/obj/item/ammo_casing/c357/phasic
	custom_materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT * 3,
		/datum/material/bluespace = SMALL_MATERIAL_AMOUNT,
		/datum/material/diamond = SMALL_MATERIAL_AMOUNT,
	)

/obj/item/ammo_casing/a223/phasic
	custom_materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2,
		/datum/material/bluespace = SMALL_MATERIAL_AMOUNT,
		/datum/material/diamond = SMALL_MATERIAL_AMOUNT,
	)

/obj/item/ammo_casing/junk/phasic
	custom_materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT * 2,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT,
		/datum/material/bluespace = SMALL_MATERIAL_AMOUNT,
		/datum/material/diamond = SMALL_MATERIAL_AMOUNT,
	)
