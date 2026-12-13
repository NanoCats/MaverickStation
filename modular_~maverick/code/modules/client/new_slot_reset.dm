/// A brand new character slot starts from a random character, but the limb markings, augments and augment styles
/// were never cleared, so the new character copied them from whichever slot was open before. Clear them for a new slot.
/datum/preferences/load_character(slot = default_slot)
	. = ..()
	if(.)
		return
	slot = sanitize_integer(slot, 1, max_save_slots, initial(default_slot))
	if(!isnull(savefile.get_entry("character[slot]")))
		return // The slot has data that could not load. Not a new slot, leave it alone.
	augments = list()
	augment_limb_styles = list()
	body_markings = list()
