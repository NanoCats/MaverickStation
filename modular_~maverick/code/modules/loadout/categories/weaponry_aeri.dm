// FLUX railguns. The XR-0 is Aeri's own and locked to her ckey; any protean can fire it once it is out.
// The Linear has no crew source yet, so its gunset is admin only, like the other test guns.

/datum/loadout_item/weaponry/railgun_prototype
	name = "FLUX XR-0"
	item_path = /obj/item/gun/railgun_prototype
	ckeywhitelist = list("cat348")

/datum/loadout_item/weaponry/railgun_gunset
	name = "FLUX Linear Gunset"
	item_path = /obj/item/storage/toolbox/guncase/railgun
	required_staff_tier = LOADOUT_STAFF_ADMIN
