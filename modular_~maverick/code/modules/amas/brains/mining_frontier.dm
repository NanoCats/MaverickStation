/**
 * The mining frontier: the rock a miner can actually reach from the lavaland outpost, shared by every miner on that level.
 *
 * A miner in Aeri's recordings walks out of the outpost and digs the closest face it can stand at, then the next, and works
 * its way out from there. This keeps that picture. It spreads out from the outpost dock over floor a miner can walk
 * (doors count, lava and chasms do not) and notes every rock next to that floor, with the floor tile to stand on to drill it
 * and how many steps it is from the dock. A rock that only borders a sealed cave pocket never makes the list, so a miner
 * never picks rock it has no way to stand next to.
 *
 * Drilling a rock turns it into floor, so the frontier grows from that tile into whatever it opened up, and the next
 * closest rock is a step further out. Nearby rock is used up first and the miners work outward on their own.
 * The spread stops a set number of steps from the dock, so a miner is never further from the ride home than that.
 */
/datum/amas_mining_frontier
	/// The level this frontier is on
	var/z_level
	/// The outpost dock tile it spreads from
	var/turf/origin
	/// Floor a miner can reach from the dock: turf to steps from the dock
	var/list/turf/reach = list()
	/// Rock next to reached floor: rock turf to the floor tile a miner stands on to drill it
	var/list/turf/rocks = list()
	/// Rock turf to steps from the dock, counting the step onto the rock
	var/list/turf/rock_steps = list()
	/// When the frontier was last worked out from scratch
	var/built_at = 0
	/// Set when the spread stopped at the step limit somewhere, so there is more rock out past it
	var/capped = FALSE
	/// Only widen an exhausted search. Periodic refreshes keep the extra range.
	var/step_limit = AMAS_MINER_FRONTIER_STEPS
	var/tile_limit = AMAS_MINER_FRONTIER_TILES
	/// Floor that could have led further when the last pass ran out of budget.
	var/list/turf/boundary = list()
	/// Rocks drilled through the frontier, for the panel
	var/dug = 0

/datum/amas_mining_frontier/New(turf/dock_turf)
	origin = dock_turf
	z_level = dock_turf.z
	rebuild()

/datum/amas_mining_frontier/Destroy()
	origin = null
	reach = null
	boundary = null
	rocks = null
	rock_steps = null
	return ..()

/// Works the frontier out again from the dock. Done once, then every AMAS_MINER_FRONTIER_REFRESH, to catch anything a player dug or built.
/datum/amas_mining_frontier/proc/rebuild()
	reach = list()
	rocks = list()
	rock_steps = list()
	capped = FALSE
	boundary = list()
	built_at = world.time
	if(isnull(origin))
		return
	reach[origin] = 0
	spread(list(origin))

/// Whether a miner can walk across a tile: open, safe, and nothing solid on it but a door, which miners have access to
/proc/amas_miner_can_walk(turf/spot)
	if(!isopenturf(spot) || spot.density || !amas_turf_is_safe(spot, null))
		return FALSE
	// Ruins hold their own monsters and loot, which is no miner's business
	if(istype(spot.loc, /area/ruin))
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(thing.density && !ismob(thing) && !istype(thing, /obj/machinery/door))
			return FALSE
	return TRUE

/// Whether a rock is worth drilling: plain rock or ore, never gibtonite or rock too hard for a drill
/proc/amas_miner_can_drill(turf/closed/mineral/rock)
	return istype(rock) && !istype(rock, /turf/closed/mineral/gibtonite) && !istype(rock, /turf/closed/mineral/strong)

/// Spreads out from these reached tiles, noting the rock along the edge. Stops at the step and tile limits.
/datum/amas_mining_frontier/proc/spread(list/turf/start)
	var/list/queue = start.Copy()
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index]
		index++
		var/steps = reach[current] + 1
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || !isnull(reach[next]))
				continue
			if(ismineralturf(next))
				if(amas_miner_can_drill(next) && (isnull(rock_steps[next]) || rock_steps[next] > steps))
					rocks[next] = current
					rock_steps[next] = steps
				continue
			if(steps > step_limit || length(reach) >= tile_limit)
				capped = TRUE
				boundary[current] = TRUE
				continue
			if(!amas_miner_can_walk(next))
				continue
			reach[next] = steps
			queue += next

/**
 * Called once a rock is gone, drilled by us or anyone else: the tile joins the reached floor and the frontier spreads
 * from it into whatever it opened up.
 */
/datum/amas_mining_frontier/proc/opened(turf/spot)
	var/steps = rock_steps[spot]
	rocks -= spot
	rock_steps -= spot
	if(isnull(steps) || !isnull(reach[spot]) || !amas_miner_can_walk(spot))
		return
	reach[spot] = steps
	spread(list(spot))

/**
 * The best rock for this miner to drill next, as list(rock, the tile to stand on), or null when there is none in reach.
 * Closest to the dock wins, so nearby rock goes first and the miners work outward, with ore showing worth a few steps more.
 * Being close to where the miner already stands counts a little too, so it keeps working its own face. Rock near another
 * miner is left to them, and anything this miner gave up on is skipped. Rock that turned out to be gone is opened up.
 */
/datum/amas_mining_frontier/proc/pick_for(datum/amas_brain/brain, list/turf/others)
	if(world.time > built_at + AMAS_MINER_FRONTIER_REFRESH)
		rebuild()
	var/mob/living/body = brain.body
	var/list/shortfall = amas_silo_shortfall()
	for(var/attempt in 1 to 5)
		var/list/turf/gone = list()
		var/turf/closed/mineral/best
		var/best_score = INFINITY
		for(var/turf/rock as anything in rocks)
			if(!ismineralturf(rock))
				gone += rock
				continue
			var/score = rock_steps[rock] * 2 + get_dist(body, rock)
			var/turf/closed/mineral/mineral = rock
			// Ore the silo is short of draws a miner more than ore it has plenty of
			if(mineral.mineral_type && mineral.mineral_amt > 0)
				score -= AMAS_MINER_ORE_PREFERENCE * (1 + 2 * (shortfall[amas_ore_material(mineral.mineral_type)] || 0))
			if(score >= best_score)
				continue
			// Keep the shared rock intact. Only the miner who withdrew needs to avoid this patch.
			if(world.time < brain.danger_until && (brain.in_danger_zone(rock) || brain.in_danger_zone(rocks[rock])))
				continue
			if(brain.skip_until[REF(rock)] > world.time)
				continue
			var/crowded = FALSE
			for(var/turf/other_spot as anything in others)
				if(get_dist(other_spot, rock) <= AMAS_MINER_SPACING)
					crowded = TRUE
					break
			if(crowded)
				continue
			best = rock
			best_score = score
		for(var/turf/rock as anything in gone)
			opened(rock)
		if(isnull(best))
			if(length(gone))
				continue
			// Some rock may still exist, but only beside the other miner or inside a danger zone.
			if(widen_search())
				continue
			return null
		var/turf/stand = rocks[best]
		// The floor beside it may have changed since it was noted: lava flowed in, something was built on it
		if(amas_miner_can_walk(stand) && amas_turf_is_safe(stand, body))
			return list(best, stand)
		rocks -= best
		rock_steps -= best
	return null

/// Spread only from the previous boundary, including tiles cut short by the tile budget.
/datum/amas_mining_frontier/proc/widen_search()
	if(!capped || !length(boundary) || step_limit >= AMAS_MINER_FRONTIER_STEPS * 2 || !length(reach))
		return FALSE
	var/list/turf/edge = list()
	for(var/turf/floor as anything in boundary)
		if(amas_miner_can_walk(floor))
			edge += floor
	boundary = list()
	step_limit += 15
	tile_limit += 3000
	capped = FALSE
	spread(edge)
	return TRUE

/// The frontier on this level, made the first time it is asked for. Null when the level has no outpost dock.
/datum/controller/subsystem/amas/proc/mining_frontier(z_level, turf/dock_turf)
	var/datum/amas_mining_frontier/frontier = mining_frontiers["[z_level]"]
	if(frontier && frontier.origin == dock_turf)
		return frontier
	if(frontier)
		qdel(frontier)
	if(isnull(dock_turf) || dock_turf.z != z_level)
		return null
	frontier = new(dock_turf)
	mining_frontiers["[z_level]"] = frontier
	return frontier

/datum/controller/subsystem/amas
	/// The mining frontier on each lavaland level, by z as text
	var/list/mining_frontiers = list()
