/// TRUE if no opaque turf (walls, closed opaque doors and the like) stands between source and target.
/// Unlike view() from a mob, this ignores the mob's sight flags, so mobs seen through walls do not count.
/proc/maverick_has_sightline(atom/source, atom/target)
	var/turf/source_turf = get_turf(source)
	var/turf/target_turf = get_turf(target)
	if(!source_turf || !target_turf || source_turf.z != target_turf.z)
		return FALSE
	if(source_turf == target_turf)
		return TRUE
	for(var/turf/between as anything in get_line(source_turf, target_turf))
		if(between == source_turf || between == target_turf)
			continue
		if(IS_OPAQUE_TURF(between))
			return FALSE
	return TRUE
