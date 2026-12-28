// Aeri's signature railgun. Locked to her ckey; any protean can fire it once it is out in the world.
// It makes its own slugs, so it needs no ammo box or magazines.
/datum/loadout_item/weaponry/aeri_railgun
	name = "Aeri's Railgun"
	item_path = /obj/item/gun/aeri_railgun
	ckeywhitelist = list("cat348")
	// Admin only while it is in development, like every other test gun in this category.
	required_staff_tier = LOADOUT_STAFF_ADMIN
