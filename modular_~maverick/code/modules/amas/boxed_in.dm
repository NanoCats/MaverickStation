/**
 * Work on a tile nobody can stand next to. Aeri, snapshot 189: "AMAS units do not currently know how to access certain
 * tiles if they have no accessible tiles adjacent to them, they may need to learn to temporarily relocate machinery,
 * dismantle walls (or maybe cheat if nobody is watching)."
 *
 * Loose junk beside the work is already dragged aside (obstructions.dm). What is left is work walled in by anchored
 * machines, walls and windows, like a tile behind a row of consoles. A unit that cannot reach such work walks to the
 * closest floor it can reach, within a few tiles, and does the job from there, but only while nobody can see it or the
 * work, the same cheat units use to arrive and leave unseen. While someone is watching, it waits.
 */
/datum/amas_brain
	/// The boxed-in work we are reaching over to, as a weakref
	var/datum/weakref/boxed_target
	/// The floor we work it from
	var/turf/boxed_stand

/// Whether every tile around this one is closed off: walls, or something dense that is part of the station
/proc/amas_boxed_in(turf/spot)
	if(isnull(spot))
		return FALSE
	for(var/direction in GLOB.cardinals)
		var/turf/side = get_step(spot, direction)
		if(isopenturf(side) && !side.is_blocked_turf(exclude_mobs = TRUE))
			return FALSE
	return TRUE

/// Plans to work a boxed-in target from the nearest floor we can reach. Returns TRUE if we have a plan.
/datum/amas_brain/proc/plan_boxed_in(atom/target)
	var/turf/work_turf = get_turf(target)
	if(isnull(work_turf) || work_turf.z != body.z || !amas_boxed_in(work_turf))
		return FALSE
	if(boxed_target?.resolve() == target && boxed_stand)
		// Already planned and we still could not reach the stand: give up on it as usual
		boxed_target = null
		boxed_stand = null
		return FALSE
	var/turf/best
	var/best_distance = INFINITY
	for(var/turf/open/spot in RANGE_TURFS(AMAS_BOXED_REACH, work_turf))
		if(spot == work_turf || spot.is_blocked_turf(exclude_mobs = TRUE) || unreachable[REF(spot)] >= AMAS_MAX_PATH_FAILURES)
			continue
		var/distance = get_dist(spot, work_turf)
		if(distance < best_distance)
			best_distance = distance
			best = spot
	if(isnull(best))
		return FALSE
	boxed_target = WEAKREF(target)
	boxed_stand = best
	log_activity("[target] is boxed in on every side. Working it from [get_area_name(best, TRUE)] instead.")
	return TRUE

/// Whether we may work this boxed-in target from where we stand: at our planned floor, with nobody watching
/datum/amas_brain/proc/reach_boxed_in(atom/target)
	if(isnull(boxed_stand) || boxed_target?.resolve() != target)
		return FALSE
	if(get_turf(body) != boxed_stand)
		return FALSE
	if(amas_is_observed(body) || amas_is_observed(target))
		stop_moving()
		set_doing("Waiting for a moment unobserved to reach [target]")
		return FALSE
	return TRUE
