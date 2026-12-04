// Test weapons for the weaponry section. Admin only, so they are hidden from ordinary players the
// same way ckey locked items are. These exist so leadership can spawn in holding the thing being
// tested instead of hunting one down mid round.
//
// They come as gunsets rather than bare guns, because a weapon with nothing to feed it tests nothing.

// A gunset is too big for a bag, so it goes in a hand.
/datum/loadout_item/weaponry/insert_path_into_outfit(datum/outfit/outfit, mob/living/carbon/human/equipper, visuals_only = FALSE, loadout_placement_preference)
	if(visuals_only)
		return ..()
	if(isnull(outfit.r_hand))
		outfit.r_hand = item_path
		return
	if(isnull(outfit.l_hand))
		outfit.l_hand = item_path
		return
	return ..()

/datum/loadout_item/weaponry/carwo
	abstract_type = /datum/loadout_item/weaponry/carwo
	required_staff_tier = LOADOUT_STAFF_ADMIN

/datum/loadout_item/weaponry/carwo/infanterie
	name = "Carwo-Cawil Battle Rifle Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/infanterie

/datum/loadout_item/weaponry/carwo/elite
	name = "Cawil Marksman Rifle Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/elite

/datum/loadout_item/weaponry/carwo/outomaties
	name = "Qarad Light Machinegun Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/outomaties

/datum/loadout_item/weaponry/carwo/renoster
	name = "Renoster Shotgun Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster

/datum/loadout_item/weaponry/carwo/renoster/fuck_you_die
	name = "Unlabeled Renoster Shotgun Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/fuck_you_die

/datum/loadout_item/weaponry/carwo/sindano
	name = "Sindano Submachine Gun Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/sindano/loaded

/datum/loadout_item/weaponry/carwo/kiboko
	name = "Kiboko Grenade Launcher Gunset"
	item_path = /obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/kiboko
