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
