/**
 * Pathfinding fixes AMAS found the hard way.
 *
 * Plastic flaps stop anyone standing up who is not tiny, a ventcrawler or a bot, but the pathfinder let every
 * other living mob plan a route through them. AMAS units then walked into the flaps forever. Paths now go around
 * flaps for the same mobs the flaps really stop. Bots, ventcrawlers, tiny mobs and PASSFLAPS movers still path through.
 */
/obj/structure/plasticflaps/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(require_resting && pass_info.is_living && !pass_info.is_bot && !(pass_info.pass_flags & PASSFLAPS) && !pass_info.can_ventcrawl && pass_info.mob_size != MOB_SIZE_TINY)
		return FALSE
	return ..()

/**
 * A welded airlock does not open for anyone, but the pathfinder let anyone with access plan a route through it.
 * Units then walked into the weld over and over in maintenance. Paths now go around welded airlocks.
 */
/obj/machinery/door/airlock/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(density && welded)
		return FALSE
	return ..()

/**
 * Getting past each other.
 *
 * The pathfinder ignores mobs, and the usual swap on bump fails often enough between units: one is pulling something,
 * one is mid job, or both step at once. A unit that has not moved for a few seconds while walking looks at the next
 * tile on its route. Another AMAS body there trades places with it, the way two crewmen squeeze past in a corridor.
 * Anyone else there, or a body, gets walked around: the unit plans a route that skips that tile. Only when there is
 * no other way does a crewmember get a polite word and a moment to move. Nothing there means the route itself is
 * bad, so the unit drops the path and plans a new one, and counts it as a failed try at that target.
 */
/datum/amas_brain
	/// The turf we were on when we last checked for being stuck
	var/turf/stuck_turf
	/// When we got to that turf
	var/stuck_since = 0
	/// How many times in a row we found ourselves stuck on the same turf
	var/stuck_count = 0
	/// When we may next ask a crewmember to let us past
	var/next_excuse_me_at = 0
	/// A tile someone is standing on, that our route goes around for a while
	var/turf/avoid_turf
	/// When we stop going around it
	var/avoid_until = 0
	/// A tile we found no way around, so whoever stands there gets asked to move instead
	var/turf/no_detour_turf

/// Called every tick we are walking somewhere. Returns TRUE if it did something about being stuck.
/datum/amas_brain/proc/check_stuck(atom/target)
	var/turf/here = get_turf(body)
	if(here != stuck_turf)
		stuck_turf = here
		stuck_since = world.time
		stuck_count = 0
		no_detour_turf = null
		return FALSE
	if(world.time - stuck_since < AMAS_STUCK_TIME || body.pulledby || body.buckled)
		return FALSE
	stuck_since = world.time
	stuck_count++
	var/turf/next = next_step_towards(target)
	if(isnull(next))
		return FALSE
	var/mob/living/blocker = locate(/mob/living) in next
	if(blocker && blocker != body)
		return get_past(blocker, next)
	// Nothing in the way, so the route is wrong: plan another, and count it against the target
	if(stuck_count >= 2)
		stop_moving()
		give_up(target)
		return TRUE
	return FALSE

/// The next turf on our route, or the turf towards the target if we have no route yet
/datum/amas_brain/proc/next_step_towards(atom/target)
	var/turf/here = get_turf(body)
	for(var/turf/step as anything in move_loop?.movement_path)
		if(step != here)
			return step
	if(isnull(target) || get_turf(target) == here)
		return null
	return get_step_towards(body, target)

/// Gets past someone standing in our way. Returns TRUE if we moved or asked.
/datum/amas_brain/proc/get_past(mob/living/blocker, turf/next)
	var/turf/here = get_turf(body)
	if(!here.Adjacent(next))
		return FALSE
	var/datum/amas_brain/other = SSamas.brain_of(blocker)
	if(other && !blocker.buckled && !blocker.has_buckled_mobs() && !blocker.pulledby && blocker.stat != DEAD)
		// Two units squeeze past each other. Whatever either was pulling comes along.
		var/atom/movable/our_load = body.pulling
		var/atom/movable/their_load = blocker.pulling
		blocker.forceMove(here)
		body.forceMove(next)
		if(our_load)
			body.start_pulling(our_load)
		if(their_load)
			blocker.start_pulling(their_load)
		log_activity("Squeezed past [blocker].")
		return TRUE
	// Find a way around them first, the way anyone would before asking
	if(next != no_detour_turf && (avoid_turf != next || world.time >= avoid_until))
		avoid_turf = next
		avoid_until = world.time + AMAS_AVOID_TIME
		stop_moving()
		log_activity("Going around [blocker].")
		return TRUE
	if(blocker.stat != STABLE || world.time < next_excuse_me_at)
		return FALSE
	next_excuse_me_at = world.time + 8 SECONDS
	body.face_atom(blocker)
	body.say(amas_line("excuse_me"), forced = "AMAS stuck")
	return TRUE

/// The tile our route steers around right now, or null
/datum/amas_brain/proc/current_avoid_turf()
	if(avoid_turf && world.time < avoid_until)
		return avoid_turf
	avoid_turf = null
	return null

/**
 * A route that steers around someone found no way through. Forget the detour and take the usual route,
 * so the next time we are stuck behind them we ask them to move.
 */
/datum/amas_brain/proc/detour_failed()
	if(isnull(current_avoid_turf()))
		return FALSE
	no_detour_turf = avoid_turf
	avoid_turf = null
	stop_moving()
	return TRUE
