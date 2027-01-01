/*
 * Response teams carry a PDA (Aeri, Jan 1). TG's ERT outfits give none. The card starts inside it, worn in the ID
 * slot, like the crew's starting kit (starting_id_in_pda.dm). With that kit turned off, the PDA goes in a free slot.
 * MaxTac tucks its card into its own police PDA, so it sets no PDA here.
 */
/datum/outfit/centcom/ert
	/// The PDA the team member carries, or null for none
	var/ert_pda = /obj/item/modular_computer/pda/crew/heads

/datum/outfit/centcom/ert/maxtac
	ert_pda = null

/datum/outfit/centcom/ert/post_equip(mob/living/carbon/human/H, visuals_only = FALSE)
	. = ..()
	if(visuals_only || isnull(ert_pda) || !ishuman(H))
		return
	var/obj/item/modular_computer/pda/pda = new ert_pda(H)
	pda.name = "response team PDA"
	var/obj/item/card/id/card = H.wear_id
	pda.imprint_id(H.real_name, istype(card) ? card.assignment : "Emergency Response Team")
	if(CONFIG_GET(flag/maverick_id_in_pda) && maverick_tuck_id_in_pda(H, pda))
		return
	if(!H.equip_to_storage(pda, ITEM_SLOT_BACK, indirect_action = TRUE) && !pda.equip_to_best_slot(H))
		pda.forceMove(get_turf(H))
