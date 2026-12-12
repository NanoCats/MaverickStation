// Augments cost quirk points too. When a character's augments cost more than its quirks give back, the quirk check
// wipes the quirks, but the augments keep the balance below zero, so "Your quirks have been reset." came back on every
// load and every quirk click. Once the quirks are gone, drop the point-costing augments as well and say so, so the
// character ends up valid and the message stops.
/datum/preferences/validate_quirks()
	. = ..()
	if(!SSquirks.points_enabled || length(all_quirks) || GetQuirkBalance() >= 0)
		return
	var/list/dropped_augments = list()
	for(var/slot in augments)
		var/datum/augment_item/augment = GLOB.augment_items[augments[slot]]
		if(augment?.cost > 0)
			dropped_augments += augment.name
			augments -= slot
	if(length(dropped_augments))
		to_chat(parent, boxed_message(span_greentext("Your augments cost more quirk points than you have, so these were removed too: [english_list(dropped_augments)].")))
