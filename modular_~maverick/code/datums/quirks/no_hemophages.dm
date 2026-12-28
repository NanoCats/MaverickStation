/**
 * No hemophages on Maverick. Hemophages only exist as the Hemophagia quirk now, so hiding the quirk
 * takes them out of character creation. Saved characters that picked it lose it on load:
 * the savefile's quirk filter drops any quirk that isn't offered. Admins can still add it to a mob.
 */
/datum/quirk/hemophage
	hidden_quirk = TRUE
