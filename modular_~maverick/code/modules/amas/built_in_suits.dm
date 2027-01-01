/// Source for the traits that hold a built-in MODsuit on its automaton
#define AMAS_BUILT_IN_SUIT_TRAIT "amas_built_in_suit"

/**
 * Some automatons are built with their MODsuit as part of the frame: the paramedic and the atmospheric technician.
 * The suit goes on in place of the backpack, sealed and running, with the theme's own modules for the job. It cannot
 * be taken off or stripped, so it is never a free suit for whoever finds the body, and it falls apart if it ever comes
 * off some other way, like the body being torn apart. Whatever was in the backpack goes into the suit's storage.
 */
/proc/amas_give_built_in_suit(mob/living/carbon/human/automaton, suit_type)
	if(!istype(automaton) || istype(automaton.back, /obj/item/mod/control))
		return automaton?.back
	var/obj/item/mod/control/suit = new suit_type(automaton.drop_location())
	// The suit runs off the automaton's own power, not a cell anyone could take out of it
	if(suit.core)
		qdel(suit.core)
	var/obj/item/mod/core/infinite/amas_frame/frame_core = new(suit)
	frame_core.install(suit)
	// The backpack's things go along into the suit
	var/obj/item/old_back = automaton.back
	var/list/carried = list()
	if(old_back)
		for(var/obj/item/thing in old_back.contents)
			carried += thing
		automaton.temporarilyRemoveItemFromInventory(old_back, force = TRUE)
	// What hangs off the suit slot, like an officer's flashlight, would fall to the floor with the suit it hangs on
	var/obj/item/hung = automaton.s_store
	if(hung)
		automaton.temporarilyRemoveItemFromInventory(hung, force = TRUE)
		carried += hung
	// Whatever the suit's parts replace comes off first, so they can deploy
	for(var/obj/item/part as anything in suit.get_parts())
		var/obj/item/worn = automaton.get_item_by_slot(part.slot_flags)
		if(worn)
			automaton.temporarilyRemoveItemFromInventory(worn, force = TRUE)
			qdel(worn)
	if(!automaton.equip_to_slot_if_possible(suit, ITEM_SLOT_BACK, disable_warning = TRUE))
		qdel(suit)
		if(old_back)
			automaton.equip_to_slot_if_possible(old_back, ITEM_SLOT_BACK, disable_warning = TRUE)
		return null
	suit.quick_activation()
	for(var/obj/item/thing as anything in carried)
		if(!suit.atom_storage?.attempt_insert(thing, automaton, messages = FALSE) && !automaton.put_in_hands(thing))
			thing.forceMove(automaton.drop_location())
	qdel(old_back)
	ADD_TRAIT(suit, TRAIT_NODROP, AMAS_BUILT_IN_SUIT_TRAIT)
	for(var/obj/item/part as anything in suit.get_parts())
		ADD_TRAIT(part, TRAIT_NODROP, AMAS_BUILT_IN_SUIT_TRAIT)
	suit.name = "built-in [suit.name]"
	suit.desc += " This one is part of an AMAS automaton's frame, and comes apart if it is ever taken off."
	return suit

/// A built-in suit that came off its automaton falls apart rather than lie about for anyone to take
/obj/item/mod/control/dropped(mob/user, silent)
	. = ..()
	if(QDELETED(src) || !HAS_TRAIT_FROM(src, TRAIT_NODROP, AMAS_BUILT_IN_SUIT_TRAIT))
		return
	visible_message(span_warning("[src] comes apart, its seals and frame useless off the automaton it was built into."))
	QDEL_IN(src, 0)

/**
 * The core of a built-in suit: the automaton's own power plant. It never runs down, and it is no use to anyone
 * outside the frame, so it falls apart if it is ever taken out.
 */
/obj/item/mod/core/infinite/amas_frame
	name = "automaton frame tap"
	desc = "A power tap that feeds a MODsuit from the automaton it is built into. It is worthless on its own."

/obj/item/mod/core/infinite/amas_frame/get_chargebar_string()
	return "Frame power"

/obj/item/mod/core/infinite/amas_frame/uninstall()
	. = ..()
	if(!QDELING(src))
		QDEL_IN(src, 0)

/datum/amas_brain
	/// A MODsuit built into the automaton's frame, put on when the brain takes the body. Null for none.
	var/obj/item/mod/control/built_in_suit

/// The automaton paramedic has a medical suit built in, sealed against whatever it walks into to fetch a body
/datum/amas_brain/paramedic
	built_in_suit = /obj/item/mod/control/pre_equipped/medical

/// Security's medic keeps its own gear
/datum/amas_brain/paramedic/brig_physician
	built_in_suit = null

/// Whether a MODsuit is built into an automaton
/proc/amas_is_built_in_suit(obj/item/thing)
	return istype(thing, /obj/item/mod/control) && HAS_TRAIT_FROM(thing, TRAIT_NODROP, AMAS_BUILT_IN_SUIT_TRAIT)

#undef AMAS_BUILT_IN_SUIT_TRAIT
