/**
 * Species with always_customizable (Ash Walkers, primitive felinids, primal podpeople) only list
 * their own native languages in the language menu, so they could never learn Galactic Common.
 * Common is now on their list as a choice. They still do not get it by default.
 *
 * The base menu skips Common for these species even once it is picked, so it would look like it never
 * got added. Show it as selected when the character has it.
 */
/datum/preference_middleware/languages/get_ui_data(mob/user)
	var/list/data = ..()
	var/datum/species/species_type = preferences.read_preference(/datum/preference/choiced/species)
	if(!initial(species_type.always_customizable))
		return data
	var/datum/language/common = GLOB.language_datum_instances[/datum/language/common]
	if(isnull(common))
		return data
	var/list/selected = data["selected_languages"]
	var/list/unselected = data["unselected_languages"]
	for(var/list/entry as anything in selected)
		if(entry["name"] == common.name)
			return data
	for(var/list/entry as anything in unselected)
		if(entry["name"] == common.name)
			unselected -= list(entry)
			break
	var/list/pref_languages = preferences.languages
	var/flags = pref_languages ? pref_languages[/datum/language/common] : 0
	var/list/common_entry = list(
		"description" = common.desc,
		"name" = common.name,
		"icon" = sanitize_css_class_name(common.name),
		"can_understand" = flags ? (flags & UNDERSTOOD_LANGUAGE) : 0,
		"can_speak" = flags ? (flags & SPOKEN_LANGUAGE) : 0,
	)
	if(flags)
		selected += list(common_entry)
	else
		unselected += list(common_entry)
	return data
