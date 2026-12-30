// Starting kit: every crew member's ID card starts inside their PDA, and the PDA is worn in the ID slot.
// This runs once the job outfit and loadout are on, so it works wherever the job put the PDA
// (belt, pocket or bag). Jobs without a PDA, like prisoners, keep the bare card.

/// Starts each crew member's ID card inside their PDA, worn in the ID slot. Off means the upstream kit.
/datum/config_entry/flag/maverick_id_in_pda
	default = TRUE

/datum/job/after_spawn(mob/living/spawned, client/player_client)
	. = ..()
	if(ishuman(spawned) && CONFIG_GET(flag/maverick_id_in_pda))
		maverick_tuck_id_in_pda(spawned)

/**
 * Moves the ID card from the ID slot into the person's PDA and wears the PDA in the ID slot.
 *
 * Does nothing if the ID slot does not hold a plain ID card (a wallet or a PDA is already there),
 * or if the person carries no PDA with a free card slot. If the PDA cannot be worn, the card goes back
 * in the ID slot, so nobody ends up without an ID.
 *
 * Returns TRUE if the card ended up in the PDA.
 */
/proc/maverick_tuck_id_in_pda(mob/living/carbon/human/crew, obj/item/modular_computer/pda/preferred)
	var/obj/item/card/id/card = crew.wear_id
	if(!istype(card))
		return FALSE
	var/obj/item/modular_computer/pda/pda = preferred || maverick_find_starting_pda(crew)
	if(isnull(pda) || pda.stored_id || istype(pda, /obj/item/modular_computer/pda/synth))
		return FALSE

	var/old_slot = crew.get_slot_by_item(pda)
	var/atom/old_loc = pda.loc
	if(old_slot)
		crew.temporarilyRemoveItemFromInventory(pda, force = TRUE)
	else
		pda.forceMove(crew) // out of the bag
	crew.temporarilyRemoveItemFromInventory(card, force = TRUE)

	// Quiet version of insert_id, so a whole arrivals shuttle doesn't click at once.
	card.forceMove(pda)
	pda.stored_id = card
	pda.update_appearance()
	SEND_SIGNAL(pda, COMSIG_MODULAR_COMPUTER_INSERTED_ID, card, null)

	if(!crew.equip_to_slot_if_possible(pda, ITEM_SLOT_ID, disable_warning = TRUE))
		// Never leave them without an ID.
		pda.stored_id = null
		pda.update_appearance()
		crew.equip_to_slot_if_possible(card, ITEM_SLOT_ID, disable_warning = TRUE)
		if(!old_slot)
			pda.forceMove(old_loc)
		else if(!crew.equip_to_slot_if_possible(pda, old_slot, disable_warning = TRUE) && !crew.put_in_hands(pda))
			pda.forceMove(crew.drop_location())
		return FALSE

	if(!pda.saved_identification)
		pda.imprint_id(crew.real_name, card.assignment)
	crew.update_ID_card()
	return TRUE

/// Finds the PDA a crew member started with: one in a slot first, then one in a bag, then one in a case at their feet. Skips synth brain PDAs.
/proc/maverick_find_starting_pda(mob/living/carbon/human/crew)
	var/list/candidates = list()
	for(var/obj/item/worn as anything in crew.get_equipped_items(INCLUDE_POCKETS | INCLUDE_HELD))
		candidates += worn
	for(var/obj/item/carried in crew.get_all_contents())
		if(!(carried in candidates))
			candidates += carried
	for(var/obj/item/modular_computer/pda/pda in candidates)
		if(istype(pda, /obj/item/modular_computer/pda/synth))
			continue
		if(!isnull(pda.stored_id))
			continue
		if(get(pda.loc, /mob) != crew)
			continue
		return pda
	// With full hands, a job gear case drops at the crew member's feet, and the PDA the loadout pushed out can be in it
	var/turf/feet = get_turf(crew)
	if(isnull(feet))
		return null
	for(var/obj/item/storage/briefcase/case in feet)
		for(var/obj/item/modular_computer/pda/pda in case.get_all_contents())
			if(istype(pda, /obj/item/modular_computer/pda/synth) || !isnull(pda.stored_id))
				continue
			return pda
	return null
