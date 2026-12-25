/**
 * Standby: what keeps a big AMAS crew cheap to run.
 *
 * A body with no real work and nobody near enough to see it stops patrolling and stands at its post,
 * like a bartender with the drinks set out and nobody at the bar. On standby it skips the danger and
 * crime scans, and only looks for real work every few seconds. Each tick it still does one cheap check
 * for players and ghosts nearby, so it is up and about by the time anyone walks in.
 *
 * Anything that needs it wakes it at once: an order or dispatch, being hit, shot, stripped or examined.
 */

/// Whether a player or a ghost is close enough to see this body
/datum/amas_brain/proc/someone_near()
	for(var/mob/watcher as anything in SSspatial_grid.orthogonal_range_search(body, SPATIAL_GRID_CONTENTS_TYPE_CLIENTS, AMAS_DOZE_RANGE))
		if(watcher != body)
			return TRUE
	return FALSE

/// Whether we have work that keeps us awake whoever is around
/datum/amas_brain/proc/has_real_work()
	if(emag_master_ref || leaving || tube_trip || directive_order)
		return TRUE
	// Boarding the emergency shuttle
	if(evac_shuttle())
		return TRUE
	if(isnull(current_task))
		return FALSE
	return current_task.ordered || !istype(current_task, /datum/amas_task/patrol)

/**
 * Called every tick before the danger scans. Returns TRUE while we are on standby, which ends the tick.
 * Settles into standby once we have been alone with nothing real to do for a while.
 */
/datum/amas_brain/proc/check_doze()
	if(!can_doze || has_real_work() || someone_near())
		alone_since = 0
		if(dozing)
			wake_up()
		return FALSE
	if(!dozing)
		if(!alone_since)
			alone_since = world.time
		if(world.time - alone_since < AMAS_DOZE_AFTER)
			return FALSE
		start_dozing()
	if(world.time < next_doze_search)
		return TRUE
	next_doze_search = world.time + doze_search_time
	// A cyborg low on charge still goes for a charger
	check_urgent()
	if(has_real_work())
		wake_up()
		return FALSE
	var/datum/amas_task/work = find_task(/datum/amas_task/patrol)
	if(isnull(work))
		return TRUE
	wake_up()
	end_task()
	current_task = work
	reported_idle = FALSE
	set_doing("[capitalize(work.describe())] ([get_reason()])")
	return FALSE

/// Settles into standby where we stand, or at our post if we are out of our department
/datum/amas_brain/proc/start_dozing()
	dozing = TRUE
	next_doze_search = world.time + doze_search_time
	end_task()
	// Nobody is around to hear the "returning to standby" line
	reported_idle = TRUE
	log_activity("Nobody nearby. Standing by.")
	if(length(work_site_roots) && !in_work_site())
		var/turf/post = get_safe_random_station_turf(get_patrol_area_types())
		if(post && post.z == body.z && is_reachable(post))
			head_to(post)
	else if(!iscyborg(body) && !QDELETED(home) && get_turf(body) != get_turf(home) && !in_work_site())
		head_to(home)
	set_doing("On standby, nobody nearby")

/// Whether we stand somewhere our job belongs, so standing by here looks right
/datum/amas_brain/proc/in_work_site()
	if(!length(work_site_roots))
		return FALSE
	var/area/here = get_area(body)
	for(var/root in work_site_roots)
		if(istype(here, root))
			return TRUE
	return FALSE

/// Ends standby, so the next tick runs in full. Safe to call from signal handlers.
/datum/amas_brain/proc/wake_up()
	if(!dozing)
		return
	dozing = FALSE
	// Stay up a while before standing by again, so a passing ghost does not flicker us
	alone_since = world.time
	next_better_task_check = 0
	log_activity("Woke from standby.")

/// Totals up how much the brains cost since the last fire
/datum/controller/subsystem/amas/proc/sum_brain_load()
	think_ms_per_second = think_ms / max(wait / (1 SECONDS), 1)
	think_ms = 0
	dozing_ticks = 0
	dozing_count = 0
	for(var/datum/amas_brain/brain as anything in all_brains())
		if(brain.dozing)
			dozing_count++
	count_path_stats()
	note_snapshot()

// Dispatchers and strike teams never stand by, and calls for security and medical cannot wait long
/datum/amas_brain/security
	doze_search_time = AMAS_DOZE_SEARCH_TIME_FAST

/datum/amas_brain/security/warden
	can_doze = FALSE

/datum/amas_brain/security/enforcer
	can_doze = FALSE

/datum/amas_brain/security/reinforcement
	can_doze = FALSE

/datum/amas_brain/medical
	doze_search_time = AMAS_DOZE_SEARCH_TIME_FAST

/datum/amas_brain/paramedic
	doze_search_time = AMAS_DOZE_SEARCH_TIME_FAST

// A janitor's rounds are its work: it keeps walking the station room by room, finding and cleaning messes, until
// there is nothing left to find. It never stands by, whoever is around.
/datum/amas_brain/janitor
	can_doze = FALSE
