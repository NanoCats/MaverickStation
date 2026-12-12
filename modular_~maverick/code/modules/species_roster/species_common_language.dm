/**
 * Species with always_customizable (Ash Walkers, primitive felinids, primal podpeople, lycans) only list
 * their own native languages in the language menu, so they could never learn Galactic Common.
 * Common is now on their list as a choice. They still do not get it by default.
 */
/datum/preference_middleware/languages/get_ui_data(mob/user)
	var/list/data = ..()
	var/datum/species/species_type = preferences.read_preference(/datum/preference/choiced/species)
	if(!initial(species_type.always_customizable))
		return data
	var/datum/language/common = GLOB.language_datum_instances[/datum/language/common]
	if(isnull(common))
		return data
	for(var/list/entry as anything in data["selected_languages"] + data["unselected_languages"])
		if(entry["name"] == common.name)
			return data
	data["unselected_languages"] += list(list(
		"description" = common.desc,
		"name" = common.name,
		"icon" = sanitize_css_class_name(common.name),
		"can_understand" = 0,
		"can_speak" = 0,
	))
	return data
