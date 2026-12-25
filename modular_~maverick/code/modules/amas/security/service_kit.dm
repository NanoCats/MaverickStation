/**
 * A station officer's own kit.
 *
 * Maverick security is ballistic first: an officer carries a service pistol for lethal force and a hybrid taser for
 * everything less. The taser comes from the officer's primary security voucher, spent the way a crew officer spends it
 * at the security vendor, so nothing is handed out that a player officer could not get. Energy guns still turn up from
 * the armory racks when the alert calls for them.
 *
 * A dead officer keeps what it carried: the pistol with whatever was left in its magazine, its spare magazines and the
 * box of rounds.
 */
/datum/amas_brain/security
	/// The service pistol this officer was issued
	var/datum/weakref/sidearm_ref

/// Spends each security voucher we carry on a fixed set, the way a crew officer would at the vendor
/datum/amas_brain/security/proc/spend_vouchers()
	var/list/voucher_sets = AMAS_OFFICER_VOUCHER_SETS
	for(var/obj/item/security_voucher/voucher in body.get_all_contents())
		var/set_type = voucher_sets[voucher.type]
		if(isnull(set_type))
			continue
		var/datum/voucher_set/bought = new set_type
		for(var/item_type in bought.set_items)
			if(ispath(item_type, /obj/item/gun))
				give_gear(item_type)
			else
				stow_gear(new item_type(body))
		qdel(bought)
		log_activity("Spent a [voucher.name].")
		qdel(voucher)

/**
 * Packs the kit so the bag keeps room for a gun the officer picks up and puts away later.
 * The outfit's pocket cuffs and flash go, since the stocked belt carries both, and the pockets take the spare
 * magazines. The belt's flash moves to the bag so the belt can carry the box of rounds.
 */
/datum/amas_brain/security/proc/pack_service_kit()
	var/mob/living/carbon/human/officer = body
	var/obj/item/storage/belt = officer.belt
	if(!belt?.atom_storage)
		return
	for(var/obj/item/pocketed as anything in list(officer.l_store, officer.r_store))
		if(isnull(pocketed) || !(locate(pocketed.type) in belt))
			continue
		officer.temporarilyRemoveItemFromInventory(pocketed, force = TRUE)
		qdel(pocketed)
	var/obj/item/flash = locate(/obj/item/assembly/flash/handheld) in belt
	if(flash)
		officer.back?.atom_storage?.attempt_insert(flash, body, messages = FALSE)

/// Issues the service pistol, loaded and holstered, with its spare magazines in the pockets and a box of rounds on the belt
/datum/amas_brain/security/proc/issue_sidearm()
	if(own_sidearm())
		return
	var/mob/living/carbon/human/officer = body
	var/obj/item/gun/ballistic/sidearm = locate(AMAS_OFFICER_SIDEARM) in body.get_all_contents()
	if(isnull(sidearm))
		// The pistol takes the holster, where people can see it. A gun the outfit put there goes in the bag.
		var/obj/item/holstered = officer.s_store
		if(istype(holstered, /obj/item/gun))
			officer.back?.atom_storage?.attempt_insert(holstered, body, messages = FALSE)
		give_gear(AMAS_OFFICER_SIDEARM)
		sidearm = locate(AMAS_OFFICER_SIDEARM) in body.get_all_contents()
	if(isnull(sidearm))
		return
	sidearm_ref = WEAKREF(sidearm)
	for(var/i in 1 to AMAS_OFFICER_SPARE_MAGAZINES)
		var/obj/item/magazine = new AMAS_OFFICER_SIDEARM_MAGAZINE(body)
		if(!officer.equip_to_slot_if_possible(magazine, ITEM_SLOT_LPOCKET, disable_warning = TRUE) && !officer.equip_to_slot_if_possible(magazine, ITEM_SLOT_RPOCKET, disable_warning = TRUE))
			stow_gear(magazine)
	var/obj/item/rounds = new AMAS_OFFICER_AMMO_BOX(body)
	if(!officer.belt?.atom_storage?.attempt_insert(rounds, body, messages = FALSE))
		stow_gear(rounds)

/// The service pistol we carry, or null
/datum/amas_brain/security/proc/own_sidearm()
	var/obj/item/gun/ballistic/sidearm = sidearm_ref?.resolve()
	if(QDELETED(sidearm) || get(sidearm, /mob/living) != body)
		return null
	return sidearm

/// Our service pistol, loaded and in hand, or null if we carry none or it is dry
/datum/amas_brain/security/proc/ready_sidearm()
	var/obj/item/gun/ballistic/sidearm = own_sidearm()
	if(isnull(sidearm))
		return null
	reload(sidearm)
	if(!sidearm.can_shoot())
		return null
	if(!(sidearm in body.held_items) && (!free_a_hand() || !body.put_in_hands(sidearm)))
		return null
	return sidearm
