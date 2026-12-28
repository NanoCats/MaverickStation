#define TRAIT_GEAR_WEAR "Wear it"
#define TRAIT_GEAR_BAG "Put it in my bag"
#define TRAIT_GEAR_NONE "Don't give it to me"

/// What to do with cosmetic gear that station traits hand out at spawn: party hats, wallets and scryers.
/datum/preference/choiced/maverick_trait_gear
	category = PREFERENCE_CATEGORY_GAME_PREFERENCES
	savefile_key = "maverick_trait_gear"
	savefile_identifier = PREFERENCE_PLAYER

/datum/preference/choiced/maverick_trait_gear/init_possible_values()
	return list(TRAIT_GEAR_WEAR, TRAIT_GEAR_BAG, TRAIT_GEAR_NONE)

/datum/preference/choiced/maverick_trait_gear/create_default_value()
	return TRAIT_GEAR_WEAR

/datum/preference/choiced/maverick_trait_gear/apply_to_client(client/client, value)
	return

/// The trait gear choice of whoever plays this mob. Mobs without a player wear it.
/// At roundstart the mob has no client yet when the spawn signal fires, so pass the client the signal gives.
/proc/get_trait_gear_choice(mob/living/spawned, client/player_client)
	var/client/owner = player_client || spawned.client
	return owner?.prefs?.read_preference(/datum/preference/choiced/maverick_trait_gear) || TRAIT_GEAR_WEAR

/// Puts trait gear the player does not want worn into their bag. If the bag is full, the gear is deleted.
/proc/handle_unwanted_trait_gear(mob/living/spawned, obj/item/gear, choice)
	if(QDELETED(gear) || choice == TRAIT_GEAR_WEAR)
		return
	spawned.temporarilyRemoveItemFromInventory(gear, force = TRUE)
	if(choice == TRAIT_GEAR_NONE || !spawned.equip_to_storage(gear, ITEM_SLOT_BACK, indirect_action = TRUE))
		qdel(gear)

/// Birthdays hand out a hat, a toy and an invitation. A hat that can't go on your head (say, the Captain's cap is there) goes to the bag,
/// and a balloon or the invitation goes in your hands. With the pref off nothing is handed out, and with "bag" anything new on your head or in your hands goes to the bag.
/datum/station_trait/birthday/on_job_after_spawn(datum/source, datum/job/job, mob/living/spawned_mob, client/player_client)
	var/choice = get_trait_gear_choice(spawned_mob, player_client)
	if(choice == TRAIT_GEAR_WEAR)
		return ..()
	if(choice == TRAIT_GEAR_NONE)
		return
	var/obj/item/old_hat = spawned_mob.get_item_by_slot(ITEM_SLOT_HEAD)
	var/list/old_held = spawned_mob.held_items.Copy()
	. = ..()
	var/obj/item/new_hat = spawned_mob.get_item_by_slot(ITEM_SLOT_HEAD)
	if(new_hat != old_hat)
		handle_unwanted_trait_gear(spawned_mob, new_hat, choice)
	for(var/obj/item/held in spawned_mob.held_items)
		if(!(held in old_held))
			handle_unwanted_trait_gear(spawned_mob, held, choice)

/datum/station_trait/wallets/on_job_after_spawn(datum/source, datum/job/job, mob/living/living_mob, mob/M, joined_late)
	// The fourth signal argument is the player's client, despite the upstream name.
	var/choice = get_trait_gear_choice(living_mob, M)
	if(choice == TRAIT_GEAR_WEAR)
		return ..()
	if(choice == TRAIT_GEAR_BAG)
		var/obj/item/storage/wallet/wallet = new(living_mob)
		if(!living_mob.equip_to_storage(wallet, ITEM_SLOT_BACK, indirect_action = TRUE))
			qdel(wallet)

/// Scryers move your neck item to make room. With "bag" the scryer goes in the bag and the neck item stays put. With "none" no scryer spawns.
/datum/station_trait/scryers/on_job_after_spawn(datum/source, datum/job/job, mob/living/spawned, client/player_client)
	var/choice = get_trait_gear_choice(spawned, player_client)
	if(choice == TRAIT_GEAR_WEAR)
		return ..()
	if(choice == TRAIT_GEAR_NONE)
		return
	var/obj/item/clothing/neck/link_scryer/loaded/new_scryer = new(spawned)
	new_scryer.label = spawned.name
	new_scryer.update_name()
	if(!spawned.equip_to_storage(new_scryer, ITEM_SLOT_BACK, indirect_action = TRUE))
		qdel(new_scryer)

#undef TRAIT_GEAR_WEAR
#undef TRAIT_GEAR_BAG
#undef TRAIT_GEAR_NONE
