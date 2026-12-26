/**
 * A robotic voicebox teaches Encoded Audio Language. If it goes in before the character's
 * language prefs are applied, EAL can end up as the spoken language at spawn, and it stays
 * selected because the prefs code keeps any selection that can still be spoken.
 * After prefs are applied, a selection the player did not pick in their prefs is dropped,
 * so the usual default (Galactic Common, or the best language they did pick) wins.
 */
/datum/language_holder/adjust_languages_to_prefs(datum/preferences/preferences)
	. = ..()
	if(preferences)
		drop_unchosen_selection(preferences.languages)

/// Re-picks the spoken language if the current one is not in pref_languages. Returns the selected language.
/datum/language_holder/proc/drop_unchosen_selection(list/pref_languages)
	if(!length(pref_languages) || !selected_language || (selected_language in pref_languages))
		return selected_language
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
 * Aeri's character kept spawning in Encoded Audio Language (snapshot 74, and earlier rounds), even with the prefs fix
 * above. A robotic voicebox teaches that language, and a tongue quirk swaps the tongue and teaches it again, and each
 * step that briefly leaves the spoken language unspeakable lets the game pick a new one. The prefs check runs before
 * the augments and quirks are done, so it could not catch what they changed. Nobody means to spawn beeping, so at the
 * end of setup, Encoded Audio Language gives way to Galactic Common whenever the character can speak Common.
 * A player can still pick it from the language menu in the round.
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
