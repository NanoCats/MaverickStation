/**
 * A monster the game runs by itself when no ghost takes the role: the AI side of an antagonist creature.
 *
 * It plans every tick from what it sees, with no behavior tree, so a subtype only writes think(). The base gives it a
 * walk that follows the monster's own rules for what it can pass (a voidwalker walks through windows), one step at a time
 * at a set pace, and drags whatever it pulls along with it.
 *
 * It keeps running far from any player, since a monster lurking out in space should still be hunting when someone
 * finally walks by. A player taking the body over switches it off, as with any basic mob.
 */
/datum/ai_controller/basic_controller/wild_monster
	behavior_tree_json = null
	ai_traits = DEFAULT_AI_FLAGS | RUN_WHILE_UNWATCHED | ALWAYS_HIGH_PRIORITY
	/// Turfs still to walk, next one first
	var/list/path = list()
	/// Where the path leads
	var/datum/weakref/path_goal_ref
	/// Whether the path ends next to the goal instead of on it
	var/path_adjacent = FALSE
	/// When we may take the next step
	var/next_step = 0
	/// Time between steps. About a person's walking pace, so nobody gets outrun by something they never saw coming.
	var/step_delay = 2.5
	/// Steps that failed in a row. A few and we plan the path again.
	var/failed_steps = 0
	/// Creatures we gave up on, by weakref, with the world.time we may try them again
	var/list/given_up = list()

/datum/ai_controller/basic_controller/wild_monster/SelectBehaviors(seconds_per_tick)
	cancelled_during_tick = FALSE
	var/mob/living/monster = pawn
	if(QDELETED(monster) || monster.stat != STABLE)
		return
	think()
	if(length(path) && world.time >= next_step)
		take_step()

/// What the monster does this tick. Subtypes fill this in.
/datum/ai_controller/basic_controller/wild_monster/proc/think()
	return

/// Whether the monster can step from one turf onto the next
/datum/ai_controller/basic_controller/wild_monster/proc/can_pass(turf/from, turf/into)
	if(isclosedturf(into))
		return FALSE
	var/towards = get_dir(from, into)
	for(var/obj/thing in from)
		if(thing.density && (thing.flags_1 & ON_BORDER_1) && thing.dir == towards && !thing.CanPass(pawn, towards))
			return FALSE
	var/back = REVERSE_DIR(towards)
	for(var/obj/thing in into)
		if(thing.density && !thing.CanPass(pawn, back))
			return FALSE
	// A grille with live power under it shocks whatever goes through. Snapshot 81: the voidwalker kept slipping into
	// electrified windows.
	if(amas_live_grille(into))
		return FALSE
	return TRUE

/// Whether a turf has a grille with a live power cable under it, which shocks anyone who passes
/proc/amas_live_grille(turf/spot)
	var/obj/structure/grille/grille = locate() in spot
	if(isnull(grille) || !grille.anchored || grille.broken || spot.overfloor_placed)
		return FALSE
	var/obj/structure/cable/cable = spot.get_cable_node()
	return cable?.powernet?.avail > 0

/**
 * Walks the turfs the monster can pass, nearest first, from a start turf, and returns the first that the check accepts,
 * or null. With path_to set it returns the path to that turf instead, start left out.
 */
/datum/ai_controller/basic_controller/wild_monster/proc/search(turf/start, datum/callback/is_goal, max_dist = 20, path_to = FALSE)
	if(isnull(start))
		return null
	var/list/came_from = list()
	came_from[start] = start
	var/list/queue = list(start)
	var/index = 1
	while(index <= length(queue) && index <= AMAS_WILD_SEARCH_LIMIT)
		var/turf/here = queue[index++]
		if(is_goal.Invoke(here))
			if(!path_to)
				return here
			var/list/route = list()
			while(here != start)
				route.Insert(1, here)
				here = came_from[here]
			return route
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(here, direction)
			if(isnull(next) || came_from[next] || get_dist(start, next) > max_dist || !can_pass(here, next))
				continue
			came_from[next] = here
			queue += next
	return null

/datum/ai_controller/basic_controller/wild_monster/proc/is_turf(turf/wanted, turf/spot)
	return spot == wanted

/datum/ai_controller/basic_controller/wild_monster/proc/is_beside(turf/wanted, turf/spot)
	return get_dist(spot, wanted) == 1 && (get_dir(spot, wanted) in GLOB.cardinals)

/**
 * Heads for something, on it or next to it. Keeps the path we have if it still leads there.
 * Returns TRUE if we are there already or have a way there.
 */
/datum/ai_controller/basic_controller/wild_monster/proc/go_to(atom/goal, adjacent = FALSE, max_dist = 20)
	var/turf/here = get_turf(pawn)
	var/turf/goal_turf = get_turf(goal)
	if(isnull(goal_turf) || goal_turf.z != here.z)
		return FALSE
	if(adjacent ? is_beside(goal_turf, here) : here == goal_turf)
		stop_walking()
		return TRUE
	if(length(path) && path_goal_ref?.resolve() == goal && path_adjacent == adjacent)
		var/turf/last = path[length(path)]
		if(adjacent ? is_beside(goal_turf, last) : last == goal_turf)
			return TRUE
	var/list/route = find_route(here, goal_turf, adjacent, max_dist)
	if(!length(route))
		stop_walking()
		return FALSE
	path = route
	path_goal_ref = WEAKREF(goal)
	path_adjacent = adjacent
	failed_steps = 0
	return TRUE

/**
 * The shortest path from one turf to another, or to beside it, as a list of turfs with the start left out. Null if
 * there is none within max_dist or the search runs past AMAS_WILD_SEARCH_LIMIT turfs.
 *
 * An A* search that heads straight for the goal. The plain search() spreads out evenly, which out in open space used up
 * its turf budget before it got anywhere: round two of snapshot 128 had the voidwalker drifting a few tiles at a time
 * and barely hunting, because every trip to someone across the station came back with no path.
 */
/datum/ai_controller/basic_controller/wild_monster/proc/find_route(turf/start, turf/goal, adjacent = FALSE, max_dist = 20)
	if(isnull(start) || isnull(goal) || start.z != goal.z)
		return null
	var/list/came_from = list()
	var/list/cost = list()
	came_from[start] = start
	cost[start] = 0
	var/list/buckets = list()
	var/first = route_estimate(start, goal, adjacent)
	while(length(buckets) <= first)
		buckets += list(list())
	buckets[first + 1] += start
	var/bucket_index = first + 1
	var/expanded = 0
	while(bucket_index <= length(buckets))
		var/list/bucket = buckets[bucket_index]
		if(!length(bucket))
			bucket_index++
			continue
		// Last in, first out among equals: keeps going the way it was going, a straight line in open space
		var/turf/here = bucket[length(bucket)]
		bucket.Cut(length(bucket))
		// Reached again later at a lower cost: this entry is stale
		if(cost[here] + route_estimate(here, goal, adjacent) + 1 != bucket_index)
			continue
		if(adjacent ? is_beside(goal, here) : here == goal)
			var/list/route = list()
			while(here != start)
				route.Insert(1, here)
				here = came_from[here]
			return route
		if(++expanded > AMAS_WILD_SEARCH_LIMIT)
			return null
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(here, direction)
			if(isnull(next) || get_dist(start, next) > max_dist)
				continue
			var/next_cost = cost[here] + 1
			if(!isnull(cost[next]) && cost[next] <= next_cost)
				continue
			if(!can_pass(here, next))
				continue
			cost[next] = next_cost
			came_from[next] = here
			var/total = next_cost + route_estimate(next, goal, adjacent)
			while(length(buckets) <= total)
				buckets += list(list())
			buckets[total + 1] += next
	return null

/// How many steps at least from a turf to the goal, or to beside it, moving one tile at a time
/datum/ai_controller/basic_controller/wild_monster/proc/route_estimate(turf/from, turf/goal, adjacent)
	var/steps = abs(from.x - goal.x) + abs(from.y - goal.y)
	return adjacent ? max(steps - 1, 0) : steps

/datum/ai_controller/basic_controller/wild_monster/proc/stop_walking()
	path.Cut()
	path_goal_ref = null

/datum/ai_controller/basic_controller/wild_monster/proc/take_step()
	var/mob/living/monster = pawn
	next_step = world.time + step_delay
	var/turf/next = path[1]
	var/turf/here = get_turf(monster)
	if(get_dist(here, next) != 1)
		stop_walking()
		return
	if(monster.Move(next, get_dir(here, next)) && get_turf(monster) == next)
		path.Cut(1, 2)
		failed_steps = 0
		return
	if(++failed_steps >= 3)
		stop_walking()

/// Leaves a creature alone for a while
/datum/ai_controller/basic_controller/wild_monster/proc/give_up_on(mob/living/creature, time = 30 SECONDS)
	given_up[WEAKREF(creature)] = world.time + time

/datum/ai_controller/basic_controller/wild_monster/proc/gave_up_on(mob/living/creature)
	var/datum/weakref/creature_ref = WEAKREF(creature)
	if(world.time < given_up[creature_ref])
		return TRUE
	given_up -= creature_ref
	return FALSE

/// A swing at something next to us, the way a player clicks on it
/datum/ai_controller/basic_controller/wild_monster/proc/swing_at(atom/target)
	return ai_interact(target, TRUE, list(LEFT_CLICK = "1"))
