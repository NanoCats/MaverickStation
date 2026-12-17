/**
 * A voidwalker the game runs by itself, for when no ghost takes the role.
 *
 * It hunts the way a player voidwalker is meant to:
 * - It lurks in space along the hull, see-through, and picks someone alone near a window. Crew and AMAS automatons are
 *   both fair game.
 * - It stares them down from out of reach with Unsettle, then comes through the glass and beats them down.
 * - Once they are down it drags them out through a window into space, where it can take them.
 * - Badly hurt, it drops what it is doing and goes back to space to heal.
 */
/mob/living/basic/voidwalker/wild
	ai_controller = /datum/ai_controller/basic_controller/wild_monster/voidwalker

/datum/ai_controller/basic_controller/wild_monster/voidwalker
	/// Who we are after
	var/datum/weakref/prey_ref
	/// When we started on them, to give up on a hunt that goes nowhere
	var/hunting_since = 0
	/// When we next look around for someone to take
	var/next_prey_scan = 0
	/// Hurt and heading back to space to heal
	var/retreating = FALSE
	/// When we next drift somewhere new along the hull
	var/next_prowl = 0

/datum/ai_controller/basic_controller/wild_monster/voidwalker/think()
	var/mob/living/basic/voidwalker/walker = pawn
	if(walker.kidnapping)
		stop_walking()
		return
	if(walker.health < walker.maxHealth * AMAS_VOIDWALKER_RETREAT_HEALTH)
		retreating = TRUE
	if(retreating)
		if(walker.health >= walker.maxHealth * AMAS_VOIDWALKER_HEALED_HEALTH)
			retreating = FALSE
		else
			drop_prey()
			if(!walker.can_regen())
				head_to_space()
			return
	var/mob/living/carbon/human/prey = prey_ref?.resolve()
	if(!is_prey(prey) || world.time - hunting_since > AMAS_VOIDWALKER_HUNT_TIME)
		if(prey)
			give_up_on(prey)
		drop_prey()
		prey = null
	if(isnull(prey) && world.time >= next_prey_scan)
		next_prey_scan = world.time + AMAS_VOIDWALKER_SCAN_INTERVAL
		prey = pick_prey()
		if(prey)
			prey_ref = WEAKREF(prey)
			hunting_since = world.time
	if(isnull(prey))
		prowl()
		return
	hunt(prey)

/// Whether someone is still worth hunting
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/is_prey(mob/living/carbon/human/person)
	if(!istype(person) || QDELETED(person) || person.stat == DEAD || !isturf(person.loc) || person.z != pawn.z)
		return FALSE
	if(get_dist(pawn, person) > AMAS_VOIDWALKER_HUNT_RANGE || person.has_trauma_type(/datum/brain_trauma/voided))
		return FALSE
	if(person.pulledby && person.pulledby != pawn)
		return FALSE
	return !gave_up_on(person)

/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/is_space(turf/spot)
	var/mob/living/basic/voidwalker/walker = pawn
	return istype(spot, walker.home_turf)

/// Whether we can take someone where they lie: out in space, or on a puddle of the void
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/can_take_on(turf/spot)
	var/mob/living/basic/voidwalker/walker = pawn
	return is_space(spot) || !isnull(locate(walker.kidnapping_decal) in spot)

/// The closest space we can get to from a turf, through windows and all, or null
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/space_near(turf/from, max_dist)
	return search(from, CALLBACK(src, PROC_REF(is_space)), max_dist)

/**
 * Picks someone to take. It sees people through walls, as a player voidwalker does. Someone close to space counts for
 * more, someone with company for less, and someone holding a gun for less again.
 */
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/pick_prey()
	var/mob/living/carbon/human/best
	var/best_score = INFINITY
	for(var/mob/living/carbon/human/person in range(AMAS_VOIDWALKER_HUNT_RANGE, pawn))
		if(!is_prey(person))
			continue
		var/turf/exit = space_near(get_turf(person), AMAS_VOIDWALKER_EXIT_RANGE)
		if(isnull(exit))
			continue
		var/score = get_dist(pawn, person) + get_dist(person, exit) * 2
		for(var/mob/living/carbon/human/other in view(4, person))
			if(other != person && other.stat == STABLE)
				score += 6
		if(amas_has_gun_out(person))
			score += 8
		if(score < best_score)
			best_score = score
			best = person
	return best

/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/drop_prey()
	var/mob/living/basic/voidwalker/walker = pawn
	if(walker.pulling)
		walker.stop_pulling()
	prey_ref = null
	stop_walking()

/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/head_to_space()
	var/turf/here = get_turf(pawn)
	if(is_space(here))
		stop_walking()
		return TRUE
	var/turf/exit = space_near(here, AMAS_VOIDWALKER_HUNT_RANGE)
	return exit && go_to(exit)

/// With nobody to take, drifts along the hull outside the station, out of sight
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/prowl()
	var/turf/here = get_turf(pawn)
	if(!is_space(here))
		head_to_space()
		return
	if(length(path) || world.time < next_prowl)
		return
	next_prowl = world.time + rand(10 SECONDS, 25 SECONDS)
	var/list/spots = list()
	for(var/turf/spot as anything in RANGE_TURFS(6, here))
		if(spot == here || !is_space(spot))
			continue
		for(var/turf/near as anything in RANGE_TURFS(2, spot))
			if(!isspaceturf(near))
				spots += spot
				break
	if(length(spots))
		go_to(pick(spots), max_dist = 8)

/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/hunt(mob/living/carbon/human/prey)
	var/mob/living/basic/voidwalker/walker = pawn
	if(!IS_UNCONSCIOUS_OR_CRIT(prey))
		// Stare them down from out of reach first, then close in
		if(!walker.Adjacent(prey) && walker.unsettle?.IsAvailable() && get_dist(walker, prey) <= walker.unsettle.cast_range && (walker in view(prey)))
			stop_walking()
			INVOKE_ASYNC(walker.unsettle, TYPE_PROC_REF(/datum/action, Trigger), null, NONE, prey)
			return
		close_in(prey)
		return
	var/turf/prey_turf = get_turf(prey)
	if(can_take_on(prey_turf))
		if(walker.pulling)
			walker.stop_pulling()
		close_in(prey)
		return
	// Down, but not where we can take them: drag them out to space
	if(walker.pulling != prey)
		if(walker.Adjacent(prey))
			stop_walking()
			INVOKE_ASYNC(walker, TYPE_PROC_REF(/atom/movable, start_pulling), prey)
		else if(!go_to(prey, adjacent = TRUE))
			give_up_on(prey)
			drop_prey()
		return
	var/turf/here = get_turf(walker)
	if(is_space(here))
		// Out ourselves, with them still inside: one more step pulls them through
		var/turf/further = space_near_away_from(here, prey_turf)
		if(further)
			go_to(further)
		return
	if(!head_to_space())
		give_up_on(prey)
		drop_prey()

/// A space turf next to ours, further from a turf, for the step that pulls someone out after us
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/space_near_away_from(turf/here, turf/away_from)
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(here, direction)
		if(next && is_space(next) && get_dist(next, away_from) > get_dist(here, away_from) && can_pass(here, next))
			return next
	return null

/// Gets next to them and swings
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/close_in(mob/living/carbon/human/prey)
	var/mob/living/basic/voidwalker/walker = pawn
	if(walker.Adjacent(prey))
		stop_walking()
		swing_at(prey)
		return
	if(!go_to(prey, adjacent = TRUE))
		give_up_on(prey)
		drop_prey()
