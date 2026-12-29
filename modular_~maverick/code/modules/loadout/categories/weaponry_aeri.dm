// FLUX railguns. The XR-0 is Aeri's own and locked to her ckey; any protean can fire it once it is out.
// The Linear sells from the cargo Armory tab; this gunset is admin only, for testing, like the other test guns.

/datum/loadout_item/weaponry/railgun_prototype
	name = "FLUX XR-0"
	item_path = /obj/item/gun/railgun_prototype
	// The gun is 48 pixels wide. The menu draws icons into a square box, so a square copy keeps it from looking squashed.
	ui_icon = 'modular_~maverick/icons/obj/weapons/guns/railgun_loadout.dmi'
	ui_icon_state = "railgun_prototype"
	ckeywhitelist = list("cat348")

/datum/loadout_item/weaponry/railgun_gunset
	name = "FLUX Linear Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/flux_linear
	required_staff_tier = LOADOUT_STAFF_ADMIN
