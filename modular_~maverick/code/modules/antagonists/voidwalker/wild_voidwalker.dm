/**
 * A voidwalker the game runs by itself, for when no ghost takes the role.
 *
 * It hunts the way a player voidwalker is meant to:
 * - It lurks in space along the hull, see-through, and picks someone alone near a window. Crew and AMAS automatons are
 *   both fair game.
 * - Where nobody stands near a window, it turns a stretch of hull next to someone into glass, while it still can.
 * - It rushes them through the glass. Someone with a gun out gets stared down with Unsettle first.
 * - Its usual blows choke. Someone who doesn't breathe, like a synth, gets its other blow instead.
 * - Once they are down it drags them out through a window into space, where it can take them.
 * - Badly hurt, it drops what it is doing and flies off away from the station, out of sight, until it has healed.
 *   Once it is out in space with nobody in sight it holds still and heals there. A route that keeps bringing it back
 *   to the same tiles, or a spot where it is not healing, gets dropped for another (snapshot 145: it flew in and out
 *   of space on a loop). With no way out to space, it fights whoever is closest instead of waiting to die.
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
	/// A stretch of hull near our prey that we mean to turn into glass
	var/turf/closed/wall/breach_wall
	/// Turning a wall into glass right now
	var/converting = FALSE
	/// Out in the dark away from the station, where we heal after a fight
	var/turf/retreat_goal
	/// Whether this retreat was already written to the log, where it went or that it had nowhere to go
	var/retreat_logged = FALSE
	/// The last few tiles we stood on while retreating, oldest first, to catch a route that goes round in circles
	var/list/turf/retreat_trail = list()
	/// Hideouts whose route went round in circles this retreat, so we do not pick them again
	var/list/turf/bad_hideouts = list()
	/// The quiet spot in space where we hold still to heal, or null
	var/turf/heal_spot
	/// Our health when we last saw it go up while holding still, and when that was
	var/heal_check_health = 0
	var/heal_check_time = 0

/datum/ai_controller/basic_controller/wild_monster/voidwalker/think()
	var/mob/living/basic/voidwalker/walker = pawn
	if(walker.kidnapping || converting)
		stop_walking()
		return
	if(walker.health < walker.maxHealth * AMAS_VOIDWALKER_RETREAT_HEALTH)
		retreating = TRUE
	if(retreating)
		if(walker.health >= walker.maxHealth * AMAS_VOIDWALKER_HEALED_HEALTH)
			end_retreat()
		else
			drop_prey()
			step_delay = AMAS_VOIDWALKER_FLEE_STEP
			if(escape())
				return
			// Nowhere to run, like the armory an admin dropped it in during round two of snapshot 128: it stood there
			// and died. Cornered, it turns on whoever is closest.
			var/mob/living/carbon/human/cornered_by = closest_threat()
			if(!retreat_logged)
				retreat_logged = TRUE
				log_game("Wild voidwalker [key_name(walker)] is hurt with no way out to space at [AREACOORD(walker)][cornered_by ? ", fighting [key_name(cornered_by)]" : ""].")
			if(cornered_by)
				step_delay = AMAS_VOIDWALKER_HUNT_STEP
				close_in(cornered_by)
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
		step_delay = AMAS_VOIDWALKER_PROWL_STEP
		prowl()
		return
	step_delay = AMAS_VOIDWALKER_HUNT_STEP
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
 * Picks someone to take. It sees people through walls, as a player voidwalker does. Someone right by a window counts
 * for the most, someone it would have to turn a wall into glass to reach for less, someone with company for less again,
 * and someone holding a gun for less still.
 */
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/pick_prey()
	var/mob/living/carbon/human/best
	var/turf/closed/wall/best_wall
	var/best_score = INFINITY
	var/can_breach = can_breach()
	for(var/mob/living/carbon/human/person in range(AMAS_VOIDWALKER_HUNT_RANGE, pawn))
		if(!is_prey(person))
			continue
		var/turf/closed/wall/wall
		var/exit_dist
		var/turf/exit = space_near(get_turf(person), AMAS_VOIDWALKER_EXIT_RANGE)
		if(exit)
			exit_dist = get_dist(person, exit)
		else if(can_breach)
			wall = hull_wall_near(person)
			if(isnull(wall))
				continue
			exit_dist = get_dist(person, wall) + AMAS_VOIDWALKER_BREACH_COST
		else
			continue
		var/score = get_dist(pawn, person) + exit_dist * 4
		for(var/mob/living/carbon/human/other in view(4, person))
			if(other != person && other.stat == STABLE)
				score += 6
		if(amas_has_gun_out(person))
			score += 8
		if(score < best_score)
			best_score = score
			best = person
			best_wall = wall
	breach_wall = best_wall
	return best

/// Whether we can turn a wall into glass now
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/can_breach()
	var/mob/living/basic/voidwalker/walker = pawn
	return walker.can_do_abductions && walker.conversions_remaining > 0 && COOLDOWN_FINISHED(walker, wall_conversion)

/// A wall on the hull close to someone, with space right outside it for us to work from, or null
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/hull_wall_near(mob/living/person)
	var/turf/closed/wall/best
	var/best_dist = INFINITY
	for(var/turf/closed/wall/wall in RANGE_TURFS(AMAS_VOIDWALKER_BREACH_RANGE, person))
		var/mob/living/basic/voidwalker/walker = pawn
		if(!isnull(outside_of(wall)) && walker.check_wall_validity(wall) && get_dist(person, wall) < best_dist)
			best_dist = get_dist(person, wall)
			best = wall
	return best

/// The space turf just outside a hull wall, or null if the wall is inside the station
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/outside_of(turf/closed/wall/wall)
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(wall, direction)
		if(next && is_space(next))
			return next
	return null

/// Turns a stretch of hull into glass, the way a player voidwalker does with a right click
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/convert_wall(turf/closed/wall/wall)
	var/mob/living/basic/voidwalker/walker = pawn
	converting = TRUE
	walker.try_convert_wall(wall)
	converting = FALSE
	breach_wall = null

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

/// Healed: forget everything about this retreat
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/end_retreat()
	retreating = FALSE
	retreat_goal = null
	retreat_logged = FALSE
	retreat_trail.Cut()
	bad_hideouts.Cut()
	heal_spot = null

/**
 * Gets away to heal: out into space, then off into the dark well away from the station and from where the fight was,
 * instead of waiting just outside the window it left through. Once nobody can see it, it holds still where it is and
 * heals. Returns FALSE when there is no way out to space from here.
 */
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/escape()
	var/mob/living/basic/voidwalker/walker = pawn
	var/turf/here = get_turf(pawn)
	// Holding still to heal: stay put while the healing goes on and nobody turns up
	if(heal_spot)
		if(here == heal_spot && safe_to_heal(here) && healing_progress(walker))
			stop_walking()
			return TRUE
		log_game("Wild voidwalker [key_name(pawn)] left its healing spot at [AREACOORD(heal_spot)][here == heal_spot && safe_to_heal(here) ? ", where it was not healing" : ""].")
		heal_spot = null
		retreat_goal = null
	if(safe_to_heal(here) && (here == retreat_goal || clear_of_station(here)))
		hold_to_heal(here, walker)
		return TRUE
	if(note_retreat_step(here))
		// Round in circles: give up on this hideout. In space we are out of reach already, so hold still here.
		if(retreat_goal)
			bad_hideouts |= retreat_goal
		log_game("Wild voidwalker [key_name(pawn)] gave up a retreat route that went round in circles at [AREACOORD(here)].")
		retreat_goal = null
		retreat_trail.Cut()
		if(is_space(here))
			hold_to_heal(here, walker)
			return TRUE
	if(!is_space(here))
		// Mid route through a window or over a catwalk: keep going to the hideout instead of starting over from here
		if(retreat_goal && go_to(retreat_goal, max_dist = AMAS_VOIDWALKER_HIDE_RANGE))
			return TRUE
		retreat_goal = null
		return head_to_space()
	if(isnull(retreat_goal))
		retreat_goal = search(here, CALLBACK(src, PROC_REF(is_hideout), here, AMAS_VOIDWALKER_HIDE_CLEARANCE), AMAS_VOIDWALKER_HIDE_RANGE)
		if(isnull(retreat_goal)) // Space crowded with station: settle for somewhere just out of reach
			retreat_goal = search(here, CALLBACK(src, PROC_REF(is_hideout), here, 1), AMAS_VOIDWALKER_HIDE_RANGE)
		if(retreat_goal && !retreat_logged)
			retreat_logged = TRUE
			log_game("Wild voidwalker [key_name(pawn)] is retreating from [AREACOORD(here)] to [AREACOORD(retreat_goal)] to heal.")
	if(retreat_goal && here != retreat_goal && !go_to(retreat_goal, max_dist = AMAS_VOIDWALKER_HIDE_RANGE))
		retreat_goal = null
	// Out in space we are out of reach already, with a hiding spot or not
	return TRUE

/// Stops here to heal, and starts watching whether the healing goes anywhere
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/hold_to_heal(turf/here, mob/living/basic/voidwalker/walker)
	stop_walking()
	heal_spot = here
	heal_check_health = walker.health
	heal_check_time = world.time
	retreat_trail.Cut()
	log_game("Wild voidwalker [key_name(pawn)] is holding still to heal at [AREACOORD(here)].")

/// Whether nobody on their feet can see this spot
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/safe_to_heal(turf/spot)
	return is_space(spot) && isnull(closest_threat())

/// Whether our health went up lately. Being shot through a window stops the healing, and then we should move.
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/healing_progress(mob/living/basic/voidwalker/walker)
	if(walker.health > heal_check_health)
		heal_check_health = walker.health
		heal_check_time = world.time
		return TRUE
	heal_check_health = min(heal_check_health, walker.health)
	return world.time - heal_check_time < AMAS_VOIDWALKER_HEAL_STALL

/// Whether nothing but space lies a few tiles all round, to keep a healing spot off the hull
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/clear_of_station(turf/from)
	for(var/turf/near as anything in RANGE_TURFS(AMAS_VOIDWALKER_HEAL_CLEARANCE, from))
		if(!isspaceturf(near))
			return FALSE
	return TRUE

/**
 * Notes a tile we stood on while retreating. Returns TRUE when the route keeps bringing us back to the same tiles.
 */
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/note_retreat_step(turf/here)
	if(length(retreat_trail) && retreat_trail[length(retreat_trail)] == here)
		return FALSE // Still on the same tile, between steps
	retreat_trail += here
	if(length(retreat_trail) > AMAS_VOIDWALKER_TRAIL_LENGTH)
		retreat_trail.Cut(1, 2)
	var/visits = 0
	for(var/turf/seen as anything in retreat_trail)
		if(seen == here)
			visits++
	return visits >= AMAS_VOIDWALKER_LOOP_VISITS

/// The closest person on their feet who can see us, for a cornered voidwalker to fight
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/closest_threat()
	var/mob/living/carbon/human/closest
	for(var/mob/living/carbon/human/person in view(AMAS_VOIDWALKER_EXIT_RANGE, pawn))
		if(person.stat != STABLE || person.has_trauma_type(/datum/brain_trauma/voided))
			continue
		if(isnull(closest) || get_dist(pawn, person) < get_dist(pawn, closest))
			closest = person
	return closest

/// Somewhere in space far enough from where we started fleeing, with nothing but space for a few tiles all round
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/is_hideout(turf/fled_from, clearance, turf/spot)
	if(!is_space(spot) || get_dist(fled_from, spot) < AMAS_VOIDWALKER_HIDE_DIST || (spot in bad_hideouts))
		return FALSE
	for(var/turf/near as anything in RANGE_TURFS(clearance, spot))
		if(!isspaceturf(near))
			return FALSE
	return TRUE

/// With nobody to take, drifts along the hull outside the station, out of sight
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/prowl()
	var/turf/here = get_turf(pawn)
	if(!is_space(here))
		head_to_space()
		return
	if(length(path) || world.time < next_prowl)
		return
	next_prowl = world.time + rand(10 SECONDS, 25 SECONDS)
	// It sees people through walls, so it goes looking for them instead of waiting for someone to come by. Snapshot 81:
	// the voidwalker drifted where it was and only went for people who came close.
	var/turf/hunting_ground = hunting_ground(here)
	if(hunting_ground && go_to(hunting_ground, max_dist = AMAS_VOIDWALKER_HIDE_RANGE * 2))
		return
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

/**
 * Space along the hull near the closest people on this level who are out of reach for now, or null. The first of the
 * few closest with a window or a hull wall we could get at them through. Round two of snapshot 128: it only looked at
 * the one closest person, and when they had no window near, it went nowhere.
 */
/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/hunting_ground(turf/here)
	var/list/by_distance = list()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person.z != here.z || person.stat == DEAD || !isturf(person.loc) || gave_up_on(person) || person.has_trauma_type(/datum/brain_trauma/voided))
			continue
		var/dist = get_dist(here, person)
		if(dist <= AMAS_VOIDWALKER_HUNT_RANGE / 2)
			continue
		by_distance[person] = dist
	sortTim(by_distance, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)
	var/can_breach = can_breach()
	var/tried = 0
	for(var/mob/living/carbon/human/person as anything in by_distance)
		if(++tried > AMAS_VOIDWALKER_GROUND_TRIES)
			break
		var/turf/ground = space_near(get_turf(person), AMAS_VOIDWALKER_HUNT_RANGE)
		if(isnull(ground) && can_breach)
			var/turf/closed/wall/wall = hull_wall_near(person)
			ground = wall ? outside_of(wall) : null
		if(ground)
			return ground
	return null

/datum/ai_controller/basic_controller/wild_monster/voidwalker/proc/hunt(mob/living/carbon/human/prey)
	var/mob/living/basic/voidwalker/walker = pawn
	if(!IS_UNCONSCIOUS_OR_CRIT(prey))
		// Nobody by a window: make one in the hull next to them first
		if(breach_wall)
			if(!isclosedturf(breach_wall) || !can_breach() || isnull(outside_of(breach_wall)))
				breach_wall = null
			else if(isnull(space_near(get_turf(prey), AMAS_VOIDWALKER_EXIT_RANGE)))
				if(is_beside(breach_wall, get_turf(walker)))
					stop_walking()
					INVOKE_ASYNC(src, PROC_REF(convert_wall), breach_wall)
				else if(!go_to(breach_wall, adjacent = TRUE, max_dist = AMAS_VOIDWALKER_HUNT_RANGE * 2))
					breach_wall = null
				return
			else
				breach_wall = null
		// Someone with a gun out gets stared down from out of reach first. Anyone else, we just rush.
		if(amas_has_gun_out(prey) && !walker.Adjacent(prey) && walker.unsettle?.IsAvailable() && get_dist(walker, prey) <= walker.unsettle.cast_range && (walker in view(prey)))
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

/// Our usual blows choke, which does nothing to someone who doesn't breathe. Hit them the other way, as a player would.
/datum/ai_controller/basic_controller/wild_monster/voidwalker/swing_at(atom/target)
	if(isliving(target) && !amas_can_be_choked(target))
		return ai_interact(target, TRUE, list(RIGHT_CLICK = "1"))
	return ..()

/// Whether choking damage can knock someone out
/proc/amas_can_be_choked(mob/living/target)
	return !HAS_TRAIT(target, TRAIT_NOBREATH) && GET_PHYSIOLOGY(target, OXY) > 0
