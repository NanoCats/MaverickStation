/**
 * Booking a prisoner, the way a good officer does it.
 *
 * Contraband and anything dangerous goes to the evidence locker and stays there. Everything else the prisoner carries
 * (bag, belt, pockets, ID, headset, coat, hat, gloves) goes into a brig locker, which unlocks when the sentence is served.
 * They keep their jumpsuit, shoes, glasses, mask and anything they need to breathe. Someone going to the permanent brig
 * also hands over their jumpsuit and shoes, and changes into prison orange.
 */

/// Things that never go back to a prisoner, whoever they are
/datum/amas_globals/var/list/contraband_types

/// How far from the cell AMAS looks for an evidence locker
#define AMAS_BRIG_SEARCH_RANGE 25

/datum/amas_wanted
	/// The brig locker holding the prisoner's belongings, unlocked when they are released
	var/datum/weakref/belongings_locker_ref
	/// What they dropped while security was after them, as weakrefs, for whichever officer cuffs them to pick up
	var/list/dropped_evidence = list()

/// Whether an item is contraband or dangerous enough to keep from a prisoner for good
/proc/amas_is_contraband(obj/item/item, mob/living/owner)
	if(HAS_TRAIT(item, TRAIT_CONTRABAND) || is_type_in_typecache(item, GLOB.amas.contraband_types))
		return TRUE
	if(item.force >= AMAS_SEVERE_FORCE || (item.get_sharpness() && item.force >= 10))
		return TRUE
	return amas_is_illegal_weapon(item, owner)

/// What gets taken off a prisoner at booking: everything but the clothes on their back and what keeps them breathing.
/// With prison_clothes, the jumpsuit and shoes go too. They come off last, once the pockets and ID are empty.
/proc/amas_booking_items(mob/living/carbon/human/prisoner, prison_clothes = FALSE)
	var/list/taken = list()
	for(var/obj/item/held in prisoner.held_items)
		taken += held
	for(var/obj/item/worn in list(prisoner.back, prisoner.belt, prisoner.s_store, prisoner.l_store, prisoner.r_store, prisoner.wear_id, prisoner.ears, prisoner.wear_suit, prisoner.gloves, prisoner.head))
		taken += worn
	if(prison_clothes)
		for(var/obj/item/worn in list(prisoner.w_uniform, prisoner.shoes))
			if(!istype(worn, /obj/item/clothing/under/plasmaman))
				taken += worn
	// Security's own HUD glasses do not go into a cell on a prisoner's face. Round 70: Aeri kept her stolen sechuds in perma.
	if(istype(prisoner.glasses, /obj/item/clothing/glasses/hud/security))
		taken += prisoner.glasses
	// Plasmamen keep their helmet, nobody loses the tank they breathe from, and a protean is its suit, so it keeps that.
	// Anything stuck to them, like a cursed item or a body part, stays too.
	for(var/obj/item/kept in taken.Copy())
		if(kept == prisoner.internal || istype(kept, /obj/item/clothing/head/helmet/space/plasmaman) || amas_is_part_of(kept, prisoner))
			taken -= kept
	return taken

/// Whether an item is part of someone and cannot come off them: a protean's suit, or anything that will not be dropped
/proc/amas_is_part_of(obj/item/item, mob/living/carbon/human/wearer)
	if(HAS_TRAIT(item, TRAIT_NODROP))
		return TRUE
	if(!isprotean(wearer))
		return FALSE
	var/datum/species/protean/species = wearer.dna?.species
	return istype(item, /obj/item/mod/control/pre_equipped/protean) || (istype(species) && item == species.species_modsuit)

/// The closest evidence locker to a spot in the brig, or failing that any other locker in a security room
/proc/amas_evidence_locker(turf/near)
	var/obj/structure/closet/best
	for(var/obj/structure/closet/secure_closet/evidence/locker in range(AMAS_BRIG_SEARCH_RANGE, near))
		if(isnull(best) || get_dist(near, locker) < get_dist(near, best))
			best = locker
	if(best)
		return best
	for(var/obj/structure/closet/secure_closet/locker in range(AMAS_BRIG_SEARCH_RANGE, near))
		if(istype(locker, /obj/structure/closet/secure_closet/brig) || !istype(get_area(locker), /area/station/security))
			continue
		if(isnull(best) || get_dist(near, locker) < get_dist(near, best))
			best = locker
	return best

/// A brig locker for a prisoner's things: the cell timer's own locker, else an empty one nearby
/proc/amas_belongings_locker(obj/machinery/status_display/door_timer/timer, turf/near)
	if(timer)
		for(var/datum/weakref/closet_ref as anything in timer.closets)
			var/obj/structure/closet/secure_closet/brig/linked = closet_ref.resolve()
			if(linked && !linked.broken)
				return linked
	var/obj/structure/closet/secure_closet/brig/best
	for(var/obj/structure/closet/secure_closet/brig/locker in range(10, near))
		if(locker.broken || length(locker.contents))
			continue
		if(isnull(best) || get_dist(near, locker) < get_dist(near, best))
			best = locker
	return best

/**
 * Takes everything off a prisoner that should not go into the cell with them, and stores it.
 * Returns a short line for the radio, like "2 items to evidence, 6 to a brig locker".
 */
/proc/amas_book_prisoner(mob/living/carbon/human/prisoner, obj/machinery/status_display/door_timer/timer, turf/cell_turf, datum/amas_wanted/entry, prison_clothes = FALSE)
	if(!istype(prisoner))
		return null
	var/turf/here = get_turf(prisoner)
	var/obj/structure/closet/evidence = amas_evidence_locker(here)
	var/obj/structure/closet/locker = amas_belongings_locker(timer, cell_turf || here)
	for(var/obj/structure/closet/storage as anything in list(evidence, locker))
		if(storage?.opened)
			storage.close()
	var/to_evidence = 0
	var/to_locker = 0
	for(var/obj/item/item as anything in amas_booking_items(prisoner, prison_clothes))
		if(!prisoner.temporarilyRemoveItemFromInventory(item, force = TRUE))
			continue
		// Search bags and pockets for anything dangerous hidden inside
		for(var/obj/item/hidden in item.get_all_contents() - item)
			if(amas_is_contraband(hidden, prisoner))
				hidden.forceMove(evidence || here)
				to_evidence++
		if(amas_is_contraband(item, prisoner))
			item.forceMove(evidence || here)
			to_evidence++
		else
			item.forceMove(locker || evidence || here)
			to_locker++
	// A protean keeps its suit, but not the weapons stashed in it
	if(isprotean(prisoner))
		for(var/obj/item/kept as anything in list(prisoner.back))
			if(isnull(kept) || !amas_is_part_of(kept, prisoner))
				continue
			for(var/obj/item/hidden in kept.get_all_contents() - kept)
				if(istype(hidden, /obj/item/mod) || hidden.loc == prisoner || !amas_is_contraband(hidden, prisoner))
					continue
				hidden.forceMove(evidence || here)
				to_evidence++
	if(prison_clothes)
		amas_dress_prisoner(prisoner)
		amas_issue_prisoner_id(prisoner)
	if(locker && to_locker)
		var/obj/structure/closet/secure_closet/brig/brig_locker = locker
		brig_locker.locked = TRUE
		brig_locker.update_appearance()
		if(entry)
			entry.belongings_locker_ref = WEAKREF(brig_locker)
	log_game("AMAS: booked [key_name(prisoner)]: [to_evidence] items to [evidence ? AREACOORD(evidence) : "the floor"], [to_locker] to [locker ? AREACOORD(locker) : "evidence"].")
	var/list/parts = list()
	if(to_evidence)
		parts += "[to_evidence] [to_evidence == 1 ? "item" : "items"] to evidence"
	if(to_locker)
		parts += "[to_locker] to [locker ? "a brig locker" : "evidence"]"
	return length(parts) ? english_list(parts) : null

/// Puts a prisoner into prison orange wherever their own clothes came off
/proc/amas_dress_prisoner(mob/living/carbon/human/prisoner)
	if(isnull(prisoner.w_uniform))
		prisoner.equip_to_slot_or_del(new /obj/item/clothing/under/rank/prisoner(prisoner), ITEM_SLOT_ICLOTHING)
	if(isnull(prisoner.shoes))
		prisoner.equip_to_slot_or_del(new /obj/item/clothing/shoes/sneakers/orange(prisoner), ITEM_SLOT_FEET)

/// Gives someone going to the permanent brig a prisoner ID in their own name, the way the prison's own inmates start
/proc/amas_issue_prisoner_id(mob/living/carbon/human/prisoner)
	if(prisoner.wear_id)
		return
	var/obj/item/card/id/advanced/prisoner/card = new(prisoner)
	card.registered_name = prisoner.real_name
	card.update_label()
	if(!prisoner.equip_to_slot_if_possible(card, ITEM_SLOT_ID, disable_warning = TRUE))
		qdel(card)

/// The sentence is over: the prisoner can collect their things
/datum/amas_wanted/proc/release_belongings()
	var/obj/structure/closet/secure_closet/brig/locker = belongings_locker_ref?.resolve()
	belongings_locker_ref = null
	if(locker && !locker.broken)
		locker.locked = FALSE
		locker.update_appearance()

#undef AMAS_BRIG_SEARCH_RANGE

/datum/amas_globals/New()
	. = ..()
	contraband_types = typecacheof(list(
	/obj/item/gun,
	/obj/item/melee,
	/obj/item/grenade,
	/obj/item/transfer_valve,
	/obj/item/card/emag,
	/obj/item/kinetic_crusher,
))
