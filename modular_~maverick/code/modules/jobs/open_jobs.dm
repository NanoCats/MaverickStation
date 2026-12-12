/*
 * Every job is open to every character unless MAVERICK_JOB_RESTRICTIONS is on.
 * That covers negative quirks, augments, missing hands, missing languages and species lists.
 * A species that cannot be played at all is still refused. The flavor text requirement is separate and unchanged.
 */

/datum/job/has_banned_quirk(datum/preferences/pref)
	if(!CONFIG_GET(flag/maverick_job_restrictions))
		return FALSE
	return ..()

/datum/job/has_banned_species(datum/preferences/pref)
	if(!CONFIG_GET(flag/maverick_job_restrictions))
		var/datum/species/selected_species = pref.read_preference(/datum/preference/choiced/species)
		return !(initial(selected_species.id) in get_selectable_species())
	return ..()

/datum/job/has_banned_augment(datum/preferences/pref)
	if(!CONFIG_GET(flag/maverick_job_restrictions))
		return FALSE
	return ..()

/datum/job/has_enough_hands(datum/preferences/pref)
	if(!CONFIG_GET(flag/maverick_job_restrictions))
		return TRUE
	return ..()

/datum/job/has_required_languages(datum/preferences/pref)
	if(!CONFIG_GET(flag/maverick_job_restrictions))
		return TRUE
	return ..()
