/**
 * The spawn language is picked fresh from the character's language prefs, never kept from earlier in spawning.
 *
 * Root cause of Aeri spawning in Encoded Audio Language (found Dec 26 by loading her real character file in a test):
 * when the player's mind moves from the lobby into the new body, the body's mind languages (Common, Nekomimetic)
 * are swapped out for a moment. In that moment the only language left is Encoded Audio Language, which her robotic
 * voicebox grants as a tongue language, and the transfer re-picks the spoken language right then. Applying the prefs
 * afterwards gave Common back, but the prefs code keeps any selection that can still be spoken, so the voicebox
 * language stuck. Anyone with a tongue that grants a language hits this, not only Aeri.
 *
 * So once prefs are applied, the old selection is thrown away and the best language they picked in their prefs wins
 * (Galactic Common for nearly everyone, by priority).
 */
/datum/language_holder/adjust_languages_to_prefs(datum/preferences/preferences)
	. = ..()
	if(preferences)
		pick_from_prefs(preferences.languages)

/// Picks the spoken language anew from pref_languages, ignoring whatever was selected before. Returns the selected language.
/datum/language_holder/proc/pick_from_prefs(list/pref_languages)
	if(!length(pref_languages))
		return get_selected_language()
	selected_language = null
	var/best_priority
	for(var/language in pref_languages)
		if((language in blocked_speaking) || !can_speak_language(language))
			continue
		var/datum/language/candidate = language
		var/priority = initial(candidate.default_priority)
		if(isnull(best_priority) || priority > best_priority)
			selected_language = language
			best_priority = priority
	return selected_language || get_selected_language()

/**
 * The last word on what a character spawns speaking, once the job, prefs, augments and quirks are all in.
 *
 * A backstop for the fix above: augments and quirks run after the prefs step, and a tongue quirk (Bovine Traits)
 * swaps out the voicebox. Nobody means to spawn beeping, so at the end of setup, Encoded Audio Language gives way to
 * Galactic Common whenever the character can speak Common. A player can still pick it from the language menu.
 */
/mob/living/carbon/human/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED, PROC_REF(pick_spawn_language))

/mob/living/carbon/human/proc/pick_spawn_language(datum/source)
	SIGNAL_HANDLER
	UnregisterSignal(src, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	speak_common_not_machine()
	// Augments and quirks that finish a moment later get the same treatment
	addtimer(CALLBACK(src, PROC_REF(speak_common_not_machine)), 2 SECONDS)

/// Swaps Encoded Audio Language for Galactic Common as the spoken language, when Common can be spoken
/mob/living/carbon/human/proc/speak_common_not_machine()
	var/datum/language_holder/holder = get_language_holder()
	if(isnull(holder) || holder.get_selected_language() != /datum/language/machine)
		return
	if(!holder.can_speak_language(/datum/language/common) || (/datum/language/common in holder.blocked_speaking))
		return
	holder.selected_language = /datum/language/common
