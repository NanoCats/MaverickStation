// Operation Angle Grinder takes some species out of the build, but upstream config/game_options.txt
// still lists them under ROUNDSTART_RACES. Skip those IDs quietly, so boot does not log a config
// error for each one and the upstream config file can stay as it is.

/// Returns the species IDs that Operation Angle Grinder leaves out of the build
/proc/maverick_cut_species_ids()
	var/static/list/cut_ids
	if(cut_ids)
		return cut_ids
	cut_ids = list()
#ifdef MAVERICK_CUT_TESHARI
	cut_ids += SPECIES_TESHARI
#endif
#ifdef MAVERICK_CUT_VOX
	cut_ids += SPECIES_VOX
	cut_ids += SPECIES_VOX_PRIMALIS
#endif
#ifdef MAVERICK_CUT_CURSEKIN
	cut_ids += SPECIES_CURSEKIN
	cut_ids += SPECIES_LYCAN
#endif
#ifdef MAVERICK_CUT_SHADEKIN
	cut_ids += SPECIES_SHADEKIN
#endif
	return cut_ids

/datum/config_entry/keyed_list/roundstart_races/ValidateListEntry(key_name, key_value)
	if(key_name in maverick_cut_species_ids())
		return FALSE
	return ..()

/datum/config_entry/keyed_list/roundstart_no_hard_check/ValidateListEntry(key_name, key_value)
	if(key_name in maverick_cut_species_ids())
		return FALSE
	return ..()
