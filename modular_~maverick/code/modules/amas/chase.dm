/**
 * Keeping up with someone on the move.
 *
 * The pathfinder plans a route to where a person stands when it is asked, and the walk follows that route to its end.
 * A person who runs keeps moving, so a unit after them walked to where they had been and only planned again once it got
 * there. A lone operative chasing the captain fell further behind with every turn the captain took.
 *
 * Now a unit watches whoever it is going after. When they step off the end of its route, it plans again once its
 * reflexes catch up, the same reaction time it takes to act on someone it has just noticed. A quick unit stays on their
 * heels; a slow one loses a step at each corner, as a person would. Someone who steps out of arm's reach of a unit
 * standing next to them is followed the same way.
 *
 * This is a body skill, shared by the crew and NPC antagonists alike.
 */
/datum/amas_brain
	/// The person we are going after, by weakref, whose steps we watch
	var/datum/weakref/quarry_ref
	/// Whether they last stepped out of arm's reach while we stood next to them
	var/quarry_slipped = FALSE
	/// A fresh plan, due once our reflexes catch up with where they went
	var/keep_up_timer

/datum/amas_brain/Destroy()
	drop_quarry()
	return ..()

/// Starts watching someone we are going after. Their steps tell us when our route goes stale.
/datum/amas_brain/proc/watch_quarry(mob/living/quarry)
	if(!isliving(quarry) || quarry == body)
		return
	var/mob/living/old_quarry = quarry_ref?.resolve()
	if(old_quarry == quarry)
		return
	drop_quarry()
	quarry_ref = WEAKREF(quarry)
	RegisterSignal(quarry, COMSIG_MOVABLE_MOVED, PROC_REF(on_quarry_moved))

/// Stops watching whoever we were going after
/datum/amas_brain/proc/drop_quarry()
	var/mob/living/old_quarry = quarry_ref?.resolve()
	if(old_quarry)
		UnregisterSignal(old_quarry, COMSIG_MOVABLE_MOVED)
	quarry_ref = null
	quarry_slipped = FALSE
	deltimer(keep_up_timer)
	keep_up_timer = null

/datum/amas_brain/proc/on_quarry_moved(mob/living/source, atom/old_loc)
	SIGNAL_HANDLER
	if(QDELETED(body) || current_task?.target != source)
		drop_quarry()
		return
	if(get_dist(body, old_loc) <= 1 && !body.Adjacent(source))
		quarry_slipped = TRUE
	if(keep_up_timer || on_track(source))
		return
	keep_up_timer = addtimer(CALLBACK(src, PROC_REF(keep_up)), max(reaction_time(), 1), TIMER_STOPPABLE)

/**
 * Whether we are still headed for them: our route ends next to where they stand, or a fresh one is being planned. Standing
 * still is on track too, unless they just slipped out of arm's reach: a unit that stopped to shoot meant to stop.
 */
/datum/amas_brain/proc/on_track(mob/living/quarry)
	if(body.Adjacent(quarry))
		return TRUE
	if(move_loop && path_for == quarry)
		if(move_loop.is_pathing)
			return TRUE
		var/list/route = move_loop.movement_path
		var/turf/route_end = length(route) ? route[length(route)] : null
		return route_end && get_dist(route_end, quarry) <= 1
	return !quarry_slipped

/// Our reflexes caught up with where they went: plan again, or start after them if they slipped away from us
/datum/amas_brain/proc/keep_up()
	keep_up_timer = null
	var/mob/living/quarry = quarry_ref?.resolve()
	if(QDELETED(quarry) || QDELETED(body) || current_task?.target != quarry)
		drop_quarry()
		return
	if(working || is_paused() || !can_work() || on_track(quarry))
		return
	quarry_slipped = FALSE
	if(move_loop && path_for == quarry)
		// Keep walking the old route while the new one is planned: it points the right way for now
		COOLDOWN_RESET(move_loop, repath_cooldown)
		INVOKE_ASYNC(move_loop, TYPE_PROC_REF(/datum/move_loop/has_target/jps, recalculate_path))
		return
	head_to(quarry)
