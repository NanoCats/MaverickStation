// Items leadership asked for in the loadout.

/datum/loadout_item/uniform/miscellaneous/engineering_guard
	name = "Engineering Guard Uniform"
	item_path = /obj/item/clothing/under/rank/security/officer/blueshirt/skyrat/engineering_guard

/datum/loadout_item/uniform/miscellaneous/seifuku
	name = "Schoolgirl Uniform (Colorable)"
	item_path = /obj/item/clothing/under/costume/seifuku

/datum/loadout_item/glasses/nice_goggles
	name = "Surprisingly Nice Looking Goggles"
	item_path = /obj/item/clothing/glasses/nice_goggles

/datum/loadout_item/suit/brit
	name = "High Vis Armored Vest"
	item_path = /obj/item/clothing/suit/armor/vest/brit
	restricted_roles = list(ALL_JOBS_SEC)

/datum/loadout_item/suit/british_officer
	name = "British Officers Coat"
	item_path = /obj/item/clothing/suit/british_officer

/datum/loadout_item/gloves/peacekeeper
	name = "Peacekeeper Gloves"
	item_path = /obj/item/clothing/gloves/combat/peacekeeper

// The rest of the Armadyne set is already in the loadout upstream. Only the glasses were missing.
/datum/loadout_item/glasses/armadyne_hud
	name = "Armadyne HUD Glasses"
	item_path = /obj/item/clothing/glasses/hud/security/sunglasses/peacekeeper/armadyne
	restricted_roles = list(ALL_JOBS_SEC)

/datum/loadout_item/head/sol_police_helmet
	name = "Sol Police Helmet"
	item_path = /obj/item/clothing/head/helmet/sec/terra
	restricted_roles = list(ALL_JOBS_SEC)

// Upstream only offered the donator version. The skins come from its reskin component.
/datum/loadout_item/ears/kinky_headphones
	name = "Kinky Headphones"
	item_path = /obj/item/clothing/ears/kinky_headphones
	erp_item = TRUE
