// Bot target search: one reachability map per search instead of one pathfind per candidate.
//
// The upstream search tried candidates in view order and ran a separate pathfind for each,
// with a 10 step limit. Two things went wrong with that:
// - A target four tiles away around a counter needs more than 10 steps, so it was written off
//   as unreachable and ignored for 45 seconds.
// - A locked room full of broken floor cost one failed pathfind per tile, every few seconds.
//
// Now the search builds a single shortest-path map from the bot, sized to the search radius,
// and checks every candidate against it, nearest first. Search radius, what counts as a target,
// access and movement all stay as they were. Only the bot search behaviour uses this, which today
// means the repairbot.

/// The most steps a search will accept for a path. Scales with the search radius so targets
/// around obstacles still count, but never beyond what the bot's movement can follow.
/datum/bt_node/ai_behavior/bot_search/proc/maverick_path_budget(datum/ai_controller/controller)
	var/budget = max(pathing_distance, radius * MAVERICK_BOT_PATH_PER_TILE)
	var/datum/ai_movement/jps/movement = controller.ai_movement
	if(istype(movement))
		// The map counts a diagonal as one step, but bots walk cardinal only, so leave headroom.
		budget = min(budget, round(movement.maximum_length * 0.7))
	return max(budget, pathing_distance)

/// TRUE if the bot can get onto the target, or within minimum_distance of it, according to reach_map.
/datum/bt_node/ai_behavior/bot_search/proc/maverick_can_reach(datum/path_map/reach_map, turf/pawn_turf, atom/target)
	var/turf/target_turf = get_turf(target)
	if(isnull(target_turf))
		return FALSE
	if(target_turf == pawn_turf)
		return TRUE
	var/list/reachable = reach_map.next_closest
	if(reachable[target_turf])
		return TRUE
	if(!minimum_distance)
		return FALSE
	// Same rule as the old pathfind: any reachable tile within minimum_distance counts,
	// unless it only touches the target diagonally past two blocked corners.
	for(var/turf/near_turf as anything in RANGE_TURFS(minimum_distance, target_turf))
		if(!reachable[near_turf])
			continue
		if(diagonally_blocked(near_turf, target_turf))
			continue
		return TRUE
	return FALSE

/datum/bt_node/ai_behavior/bot_search/perform_async(datum/ai_controller/basic_controller/bot/controller)
	var/mob/living/living_pawn = controller.pawn
	var/turf/pawn_turf = get_turf(living_pawn)

	// Nearest first, so the bot takes the closest job it can actually reach.
	var/list/by_distance = list()
	for(var/atom/candidate as anything in candidate_stash)
		if(QDELETED(candidate))
			continue
		by_distance[candidate] = get_dist(pawn_turf, candidate)
	sortTim(by_distance, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)

	var/datum/path_map/reach_map = get_sssp(living_pawn, maverick_path_budget(controller), controller.get_access(), !HAS_TRAIT(living_pawn, TRAIT_SPACEWALK))
	if(!async_still_valid())
		return
	if(isnull(reach_map))
		// The map could not be built. Ignore nothing, try again next search.
		finish_async(AI_BEHAVIOR_FAILED)
		return

	var/atom/found
	var/unreachable_count = 0
	for(var/atom/candidate as anything in by_distance)
		if(QDELETED(candidate))
			continue
		if(maverick_can_reach(reach_map, pawn_turf, candidate))
			found = candidate
			break
		unreachable_count++
		// The map is the real answer for every tile behind the same blocked door, so one
		// search settles them all. They stay ignored for the usual cooldown.
		if(!bypass_add_blacklist)
			controller.add_to_blacklist(candidate)

	var/mob/living/basic/bot/bot_pawn = living_pawn
	if(found)
		controller.set_blackboard_key(target_key, found)
		if(istype(bot_pawn))
			bot_pawn.maverick_set_status("Heading to [found]")
	else
		EVLOG_TEXT(controller, EVLOG_CATEGORY_AI_BEHAVIORS, "[living_pawn] bot_search ([type]): no reachable target found")
		if(istype(bot_pawn) && unreachable_count)
			bot_pawn.maverick_set_status("No path to [unreachable_count] nearby job\s")
	finish_async(found ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)
