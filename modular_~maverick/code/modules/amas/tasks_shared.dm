// Tasks any AMAS body can use, whatever its job.

/// Whether an AMAS body should look after this area: station rooms, but not maintenance, the solars or the AI's rooms.
/proc/amas_is_kept_area(area/checked)
	if(!istype(checked, /area/station))
		return FALSE
	if(istype(checked, /area/station/maintenance) || istype(checked, /area/station/solars) || istype(checked, /area/station/ai))
		return FALSE
	return TRUE

/**
 * Wanders to a random spot in the halls or common rooms.
 *
 * Put it last in a brain's task list: when there is nothing else to do, the body walks around like crew between jobs,
 * which also brings it close to work it can only spot nearby, like a fresh mess.
 */
/datum/amas_task/patrol

/datum/amas_task/patrol/pick_target()
	var/static/list/patrol_area_types
	if(isnull(patrol_area_types))
		patrol_area_types = list()
		for(var/area_type in GLOB.the_station_areas)
			if(ispath(area_type, /area/station/hallway) || ispath(area_type, /area/station/commons))
				patrol_area_types += area_type
	if(!length(patrol_area_types))
		return FALSE
	var/turf/spot = get_safe_random_station_turf(patrol_area_types)
	if(isnull(spot) || spot.z != brain.body.z || !brain.is_reachable(spot))
		return FALSE
	target = spot
	return TRUE

/datum/amas_task/patrol/still_needed()
	return !QDELETED(target) && !brain.body.Adjacent(target)
