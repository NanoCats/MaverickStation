// Quirk points on Maverick: the editor still keeps you from spending points you don't have, but a saved
// character that is already over budget (an "illegal" build) is never wiped or trimmed on load.
//
// Upstream wipes every quirk on load when the balance is below zero, and strips positive quirks to fit.
// Augments also cost points, so a character could lose all its quirks every time it loaded.
//
// Rule here: any edit that does not make the overspend worse is allowed. Adding a positive quirk or a costly
// augment while over budget is refused; removing one is always fine.

/// Quirk point balance for a given set of quirks and augments, worked out the same way as GetQuirkBalance().
/datum/preferences/proc/maverick_quirk_balance(list/quirk_names, list/augment_list)
	var/balance = SSquirks.default_quirk_points
	for(var/quirk_name in quirk_names)
		var/datum/quirk/quirk_type = SSquirks.quirks[quirk_name]
		if(quirk_type)
			balance -= initial(quirk_type.value)
	for(var/key in augment_list)
		var/datum/augment_item/augment = GLOB.augment_items[augment_list[key]]
		if(augment)
			balance -= augment.cost
	return balance

/// TRUE if moving from the current quirks and augments to these ones keeps within budget, or at least does not overspend more.
/datum/preferences/proc/maverick_budget_allows(list/new_quirks, list/new_augments)
	if(!SSquirks.points_enabled)
		return TRUE
	var/new_balance = maverick_quirk_balance(new_quirks, new_augments)
	if(new_balance >= 0)
		return TRUE
	return new_balance >= GetQuirkBalance()

/// Same as upstream, minus the wipe: only species-incompatible quirks are taken off.
/datum/preferences/validate_quirks()
	var/datum/species/species_type = read_preference(/datum/preference/choiced/species)
	var/list/quirks_removed
	for(var/quirk_name in all_quirks)
		var/quirk_path = SSquirks.quirks[quirk_name]
		var/datum/quirk/quirk_prototype = SSquirks.quirk_prototypes[quirk_path]
		if(quirk_prototype && !quirk_prototype.is_species_appropriate(species_type))
			all_quirks -= quirk_name
			LAZYADD(quirks_removed, quirk_name)
	if(LAZYLEN(quirks_removed))
		to_chat(parent, boxed_message(span_greentext("The following quirks are incompatible with your species:\n[quirks_removed.Join("\n")]")))

/// Blacklists and the positive quirk cap still apply. The point budget is handled by maverick_budget_allows() instead.
/datum/controller/subsystem/processing/quirks/filter_invalid_quirks(list/quirks, list/augments)
	var/old_points_enabled = points_enabled
	points_enabled = FALSE
	. = ..()
	points_enabled = old_points_enabled

/datum/preference_middleware/quirks/give_quirk(list/params, mob/user)
	var/list/new_quirks = preferences.all_quirks | params["quirk"]
	if(!preferences.maverick_budget_allows(new_quirks, preferences.augments))
		tainted = TRUE
		preferences.update_static_data(user, always_instant = TRUE)
		return TRUE
	return ..()

/datum/preference_middleware/quirks/remove_quirk(list/params, mob/user)
	var/list/new_quirks = preferences.all_quirks - params["quirk"]
	if(!preferences.maverick_budget_allows(new_quirks, preferences.augments))
		tainted = TRUE
		preferences.update_static_data(user, always_instant = TRUE)
		return TRUE
	return ..()

/// Species swaps no longer reset quirks, so drop that line from the warning.
/datum/preference_middleware/quirks/pre_set_preference(mob/user, preference, value)
	if(preference != "species")
		return
	var/list/incompatible_quirks
	var/selected_species_type = GLOB.species_list[value]
	for(var/quirk_name in preferences.all_quirks)
		var/quirk_path = SSquirks.quirks[quirk_name]
		var/datum/quirk/quirk_prototype = SSquirks.quirk_prototypes[quirk_path]
		if(quirk_prototype && !quirk_prototype.is_species_appropriate(selected_species_type))
			LAZYADD(incompatible_quirks, quirk_name)
	if(!LAZYLEN(incompatible_quirks))
		return
	var/message = "The following quirks are incompatible with your selected species and will be removed: [incompatible_quirks.Join(", ")]. Would you like to continue?"
	var/response = tgui_alert(user, message, "Quirks Incompatible", list("Yes", "No"))
	if(response != "Yes")
		return TRUE

/datum/preference_middleware/limbs_and_markings/set_limb_aug(list/params, mob/user)
	var/list/current_augments = preferences.augments
	var/list/old_augments = current_augments.Copy()
	. = ..()
	maverick_check_augment_budget(old_augments, user)

/datum/preference_middleware/limbs_and_markings/set_organ_aug(list/params, mob/user)
	var/list/current_augments = preferences.augments
	var/list/old_augments = current_augments.Copy()
	. = ..()
	maverick_check_augment_budget(old_augments, user)

/// Puts the old augments back if the new pick overspends quirk points, or overspends them more than before.
/datum/preference_middleware/limbs_and_markings/proc/maverick_check_augment_budget(list/old_augments, mob/user)
	if(!SSquirks.points_enabled)
		return
	var/new_balance = preferences.GetQuirkBalance()
	if(new_balance >= 0 || new_balance >= preferences.maverick_quirk_balance(preferences.all_quirks, old_augments))
		return
	preferences.augments = old_augments
	to_chat(user, span_warning("You don't have the quirk points for that augment."))
	preferences.update_static_data(user)
	preferences.character_preview_view?.update_body()
