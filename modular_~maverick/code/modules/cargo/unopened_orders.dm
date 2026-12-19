/// Trait source for an order nobody has opened yet
#define UNOPENED_ORDER_TRAIT "unopened_order"

/**
 * An order bought with an account, a crate locked to its buyer or an order lockbox, cannot go back out on the cargo
 * shuttle until its buyer has opened it. Until then it is someone's property in transit, and selling it, by mistake or
 * otherwise, would sell their things. Once the buyer, or for a department's order anyone from that department, opens
 * it, it is just a crate or a box again.
 */
/datum/component/locked_to_account/RegisterWithParent()
	. = ..()
	ADD_TRAIT(parent, TRAIT_BANNED_FROM_CARGO_SHUTTLE, UNOPENED_ORDER_TRAIT)
	RegisterSignal(parent, COMSIG_CLOSET_POST_OPEN, PROC_REF(on_opened_by))

/datum/component/locked_to_account/UnregisterFromParent()
	. = ..()
	UnregisterSignal(parent, COMSIG_CLOSET_POST_OPEN)
	REMOVE_TRAIT(parent, TRAIT_BANNED_FROM_CARGO_SHUTTLE, UNOPENED_ORDER_TRAIT)

/// The buyer opened it: it can be sold again
/datum/component/locked_to_account/proc/on_opened_by(obj/structure/closet/source, mob/living/user, force)
	SIGNAL_HANDLER
	if(user && account_matches(user, source))
		REMOVE_TRAIT(parent, TRAIT_BANNED_FROM_CARGO_SHUTTLE, UNOPENED_ORDER_TRAIT)

/obj/item/storage/lockbox/order/Initialize(mapload, datum/bank_account/_buyer_account)
	. = ..()
	ADD_TRAIT(src, TRAIT_BANNED_FROM_CARGO_SHUTTLE, UNOPENED_ORDER_TRAIT)

/// Unlocked with the buyer's card, the order is theirs and opened
/obj/item/storage/lockbox/order/toggle_locked(mob/living/user)
	. = ..()
	if(!atom_storage.locked)
		REMOVE_TRAIT(src, TRAIT_BANNED_FROM_CARGO_SHUTTLE, UNOPENED_ORDER_TRAIT)

/obj/item/storage/lockbox/order/examine(mob/user)
	. = ..()
	if(HAS_TRAIT_FROM(src, TRAIT_BANNED_FROM_CARGO_SHUTTLE, UNOPENED_ORDER_TRAIT))
		. += span_warning("It cannot be sold until its buyer opens it.")

/datum/component/locked_to_account/on_examine(obj/structure/closet/source, mob/user, list/examine_list)
	. = ..()
	if(HAS_TRAIT_FROM(parent, TRAIT_BANNED_FROM_CARGO_SHUTTLE, UNOPENED_ORDER_TRAIT))
		examine_list += span_warning("This crate cannot be sold until its buyer opens it.")

#undef UNOPENED_ORDER_TRAIT
