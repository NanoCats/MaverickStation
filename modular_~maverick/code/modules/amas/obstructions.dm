/**
 * Obstructions: what a unit does when something stands between it and its job.
 *
 * When the route to a job fails, the unit looks for the way it would have taken if loose junk were not in it: crates,
 * closets, tables, racks, barricades and the like. If that way exists, the first blocked tile on it is the obstruction,
 * and the unit deals with it the way its job lets it:
 * - anyone drags something loose out of the way, and climbs over a table or a rack, the way a person would;
 * - engineers take anchored furniture and barricades apart with their tools;
 * - security, when it is cleared to, blows a simple barricade with a breaching charge. Chasing a suspect with
 *   enough stars, security also blows a hole through a plain wall, window or grille when there is no other way in.
 * What a unit cannot clear itself it asks engineering to clear, once, and it does not try the same blockage again until
 * something about it changes. Walls, windows, machines and doors are not obstructions: those are the station, not
 * something in the way, and doors already have their own handling. Only security's breaching charge goes through
 * walls and windows, and only plain ones with air on both sides.
 *
 * Each brain says what it may do with obstruction_skills, so a new job adds a flag here rather than new code.
 */

/datum/amas_brain
	/// What this unit may do about things in its way: AMAS_CLEAR_ flags
	var/obstruction_skills = AMAS_CLEAR_SHOVE
	/// The blocked tile we are dealing with, if any
	var/turf/obstruction
	/// What we were heading for when we found it
	var/datum/weakref/obstruction_for
	/// The tile we came at it from, where we stand to blow a wall or window
	var/turf/obstruction_from
	/// When we started on it, so a blockage we cannot get at is dropped in time
	var/obstruction_started = 0
	/// When the work we started on it is done
	var/obstruction_work_until = 0
	/// Blockages we already failed on, keyed by what was there, with when we may try them again
	var/list/obstruction_failed = list()
	/// The tile we are climbing onto, while the climb takes its time
	var/turf/climbing_onto
	/// The last breaching charge we planted, while it counts down
	var/datum/weakref/planted_charge

/datum/amas_brain/engineering
	obstruction_skills = AMAS_CLEAR_SHOVE | AMAS_CLEAR_DECONSTRUCT

/datum/amas_brain/security
	obstruction_skills = AMAS_CLEAR_SHOVE | AMAS_CLEAR_BREACH

/datum/controller/subsystem/amas
	/// Blocked tiles units asked engineering to clear, with when they asked
	var/list/turf/obstruction_requests = list()

/// Whether something sitting on a tile is junk in the way that someone could move or take apart, rather than part of the station
/proc/amas_is_obstruction(atom/movable/thing)
	if(!thing.density || ismob(thing) || (thing.flags_1 & ON_BORDER_1))
		return FALSE
	if(istype(thing, /obj/machinery/door) || istype(thing, /obj/structure/window) || istype(thing, /obj/structure/grille))
		return FALSE
	if(istype(thing, /obj/machinery))
		return !thing.anchored
	if(!isstructure(thing))
		return !thing.anchored
	if(!thing.anchored)
		return TRUE
	return istype(thing, /obj/structure/table) || istype(thing, /obj/structure/rack) || istype(thing, /obj/structure/barricade) \
		|| istype(thing, /obj/structure/girder) || istype(thing, /obj/structure/closet) || istype(thing, /obj/structure/chair)

/// The things in the way on a tile, or an empty list if the tile is blocked by something that is not an obstruction
/proc/amas_obstructions_on(turf/spot)
	var/list/found = list()
	if(isnull(spot) || isclosedturf(spot) || isspaceturf(spot))
		return found
	for(var/atom/movable/thing as anything in spot)
		if(!thing.density || ismob(thing) || (thing.flags_1 & ON_BORDER_1))
			continue
		if(istype(thing, /obj/machinery/door))
			continue
		if(!amas_is_obstruction(thing))
			return list()
		found += thing
	return found

/// A wall a breaching charge can knock through: a plain one, not reinforced, not a shuttle's, not indestructible
/proc/amas_breachable_wall(turf/spot)
	if(!istype(spot, /turf/closed/wall) || (spot.resistance_flags & INDESTRUCTIBLE))
		return FALSE
	if(istype(spot, /turf/closed/wall/r_wall) || istype(spot, /turf/closed/wall/mineral/titanium) || istype(spot, /turf/closed/wall/mineral/plastitanium))
		return FALSE
	return !istype(get_area(spot), /area/shuttle)

/// A window or grille a breaching charge can knock through: plain glass, filling the whole tile, or a grille
/proc/amas_breachable_pane(atom/movable/thing)
	if(istype(thing, /obj/structure/grille))
		return !(thing.resistance_flags & INDESTRUCTIBLE)
	var/obj/structure/window/window = thing
	return istype(window) && window.fulltile && !window.reinf && !(window.resistance_flags & INDESTRUCTIBLE)

/**
 * What a breaching charge would break on a tile: a plain wall, or plain windows, grilles and junk.
 * An empty list if there is nothing there, or something it cannot break holds the tile.
 */
/proc/amas_breach_targets(turf/spot)
	var/list/found = list()
	if(isnull(spot) || isspaceturf(spot))
		return found
	if(isclosedturf(spot))
		if(amas_breachable_wall(spot))
			found += spot
		return found
	for(var/atom/movable/thing as anything in spot)
		if(!thing.density || ismob(thing) || (thing.flags_1 & ON_BORDER_1))
			continue
		if(!amas_breachable_pane(thing) && !amas_is_obstruction(thing))
			return list()
		found += thing
	return found

/// What blocks a tile that we could deal with: junk anyone can move, or with a breaching charge, a plain wall or window
/proc/amas_blockers_on(turf/spot, can_breach = FALSE)
	var/list/found = amas_obstructions_on(spot)
	if(!length(found) && can_breach)
		found = amas_breach_targets(spot)
	return found

/**
 * Whether blowing a hole at a tile lets out no air: no space, nothing near vacuum, around it.
 * The breaching charge's own interlock checks the same thing, so nobody opens the station to space with one.
 */
/proc/amas_breach_opens_nothing(turf/spot)
	if(isnull(spot))
		return FALSE
	for(var/turf/near as anything in RANGE_TURFS(1, spot))
		if(isspaceturf(near) || istype(get_area(near), /area/space))
			return FALSE
		if(!isopenturf(near))
			continue
		var/datum/gas_mixture/air = near.return_air()
		if(isnull(air) || air.return_pressure() < HAZARD_LOW_PRESSURE)
			return FALSE
	return TRUE

/// What a blockage looks like, so the same one is not tried twice and a changed one is tried again
/proc/amas_obstruction_signature(turf/spot)
	var/list/parts = list(REF(spot))
	for(var/atom/thing as anything in amas_blockers_on(spot, can_breach = TRUE))
		parts += REF(thing)
	return jointext(parts, ";")

/**
 * The first blocked tile on the way from one tile to another, if a way exists once junk is taken out of it.
 * Clear tiles cost one step and blocked ones several, so the way goes round a blockage when it reasonably can.
 * With can_breach, a plain wall or window with air on both sides can be on the way too, at a much higher cost.
 * Null when the way is clear, which means something else stopped us, or when there is no way at all.
 * When approach is given, the tile we come at the blockage from is added to it.
 */
/proc/amas_find_obstruction(mob/living/walker, turf/from, turf/destination, max_steps = AMAS_OBSTRUCTION_SEARCH, can_breach = FALSE, list/approach)
	if(isnull(from) || isnull(destination) || from.z != destination.z || get_dist(from, destination) > max_steps)
		return null
	var/list/came_from = list()
	var/list/cost = list()
	var/list/buckets = list(list(from))
	came_from[from] = from
	cost[from] = 0
	var/bucket_index = 1
	var/looked = 0
	while(bucket_index <= length(buckets))
		for(var/turf/current as anything in buckets[bucket_index])
			if(cost[current] != bucket_index - 1)
				continue
			if(get_dist(current, destination) <= 1)
				var/turf/blocked
				var/turf/step_back = current
				while(step_back != from)
					if(length(amas_blockers_on(step_back, can_breach)))
						blocked = step_back
					step_back = came_from[step_back]
				if(blocked && approach)
					approach += came_from[blocked]
				return blocked
			if(++looked > AMAS_OBSTRUCTION_SEARCH * AMAS_OBSTRUCTION_SEARCH)
				return null
			for(var/direction in GLOB.cardinals)
				var/turf/next = get_step(current, direction)
				if(isnull(next) || isspaceturf(next) || get_dist(next, destination) > max_steps)
					continue
				var/step_cost = 1
				if(isclosedturf(next))
					if(!can_breach || !amas_breachable_wall(next) || !amas_breach_opens_nothing(next))
						continue
					step_cost = AMAS_BREACH_COST
				else if(next.is_blocked_turf(exclude_mobs = TRUE))
					var/list/doors = list()
					for(var/obj/machinery/door/door in next)
						doors += door
						if(door.welded || door.locked || !door.allowed(walker))
							step_cost = 0
						// A dark airlock opens only for a unit that can pry it, and a shut firelock only for one that
						// works them. Snapshot 189: a janitor behind dead doors blamed a wardrobe on the far side.
						else if(door.density && istype(door, /obj/machinery/door/airlock) && !door.hasPower() && !amas_may_pry(door, walker))
							step_cost = 0
						else if(door.density && istype(door, /obj/machinery/door/firedoor) && !amas_opens_firelocks(walker))
							step_cost = 0
					if(!step_cost)
						continue
					if(next.is_blocked_turf(exclude_mobs = TRUE, ignore_atoms = doors))
						if(length(amas_obstructions_on(next)))
							step_cost = AMAS_OBSTRUCTION_COST
						else if(can_breach && length(amas_breach_targets(next)) && amas_breach_opens_nothing(next))
							step_cost = AMAS_BREACH_COST
						else
							continue
				var/new_cost = cost[current] + step_cost
				if(!isnull(cost[next]) && cost[next] <= new_cost)
					continue
				came_from[next] = current
				cost[next] = new_cost
				while(length(buckets) <= new_cost)
					buckets += list(list())
				buckets[new_cost + 1] += next
		bucket_index++
	return null

/// Called when a route to the target fails. Takes on the blockage in the way if there is one we have not failed on. Returns TRUE if it did.
/datum/amas_brain/proc/notice_obstruction(atom/target)
	// An optional field survey never needs furniture or barricades dismantled.
	if(routine_route() || obstruction || isnull(target) || isnull(get_turf(target)))
		return FALSE
	var/list/approach = list()
	var/turf/blocked = amas_find_obstruction(body, get_turf(body), get_turf(target), can_breach = may_breach_walls_for(target), approach = approach)
	if(isnull(blocked))
		return FALSE
	var/signature = amas_obstruction_signature(blocked)
	if(world.time < obstruction_failed[signature])
		return FALSE
	obstruction = blocked
	obstruction_for = WEAKREF(target)
	obstruction_from = length(approach) ? approach[1] : null
	obstruction_started = world.time
	obstruction_work_until = 0
	stop_moving()
	var/atom/first = amas_blockers_on(blocked, can_breach = TRUE)[1]
	set_doing("Clearing [first] out of the way at [get_area_name(blocked, TRUE)]")
	log_activity("Found [first] in the way at [get_area_name(blocked, TRUE)].")
	return TRUE

/// Whether we may go through a wall or window to reach this target: only security, with a charge, after a suspect with enough stars
/datum/amas_brain/proc/may_breach_walls_for(atom/target)
	if(!(obstruction_skills & AMAS_CLEAR_BREACH) || !isliving(target) || SSamas.stars_on(target) < AMAS_BREACH_STARS)
		return FALSE
	return !isnull(locate(/obj/item/breaching_charge) in body.get_all_contents())

/// What blocks the tile we are dealing with
/datum/amas_brain/proc/obstruction_blockers()
	return amas_blockers_on(obstruction, can_breach = (obstruction_skills & AMAS_CLEAR_BREACH))

/// Whether we stand where we can work on the blockage: a wall or window from the side we came at it, junk from any side
/datum/amas_brain/proc/at_obstruction(list/blockers)
	var/atom/first = blockers[1]
	if(obstruction_from && (isturf(first) || amas_breachable_pane(first)))
		return get_turf(body) == obstruction_from
	return body.Adjacent(obstruction)

/// One tick of dealing with an obstruction. Returns TRUE while we are on it, so no other job is tried.
/datum/amas_brain/proc/work_obstruction()
	if(isnull(obstruction))
		return FALSE
	// The shuttle is waiting: clearing the way for an everyday job can wait. Something in the way aboard still gets moved.
	if(evac_shuttle() && !istype(current_task, /datum/amas_task/board_evac) && !istype(current_task, /datum/amas_task/gather_for_evac))
		drop_obstruction("the evacuation shuttle is waiting")
		return FALSE
	var/list/blockers = obstruction_blockers()
	if(!length(blockers))
		obstruction_cleared()
		return FALSE
	if(world.time > obstruction_started + AMAS_OBSTRUCTION_TIMEOUT)
		drop_obstruction("could not get to it")
		return FALSE
	if(obstruction_work_until)
		if(world.time < obstruction_work_until)
			return TRUE
		obstruction_work_until = 0
		if(climbing_onto)
			finish_climbing()
		else
			finish_obstruction_work(blockers[1])
		return TRUE
	if(fetch_barricade_bar(blockers[1]))
		return TRUE
	if(!at_obstruction(blockers))
		var/turf/approach = obstruction_from || obstruction
		if(!is_reachable(approach))
			drop_obstruction("the approach is unreachable")
			return FALSE
		head_to(approach)
		return TRUE
	stop_moving()
	var/atom/movable/blocker = blockers[1]
	// Walls and windows only ever come down with a charge
	var/station_part = isturf(blocker) || amas_breachable_pane(blocker)
	if(!station_part && (obstruction_skills & AMAS_CLEAR_SHOVE) && !blocker.anchored && shove_aside(blocker))
		return TRUE
	// Climbing over a table costs a couple of seconds and breaks nothing, so it comes before tools and charges
	if(!station_part && start_climbing(blockers))
		return TRUE
	if(!station_part && (obstruction_skills & AMAS_CLEAR_DECONSTRUCT) && start_taking_apart(blocker))
		return TRUE
	if((obstruction_skills & AMAS_CLEAR_BREACH) && plant_breaching_charge(blocker))
		return TRUE
	if(!station_part && break_through(blocker))
		return TRUE
	if(clear_barricade(blocker))
		return TRUE
	ask_for_clearing(blocker)
	drop_obstruction("asked engineering to clear it")
	return FALSE

/// Breaks something in the way by force. Returns TRUE while at it. The crew asks engineering instead.
/datum/amas_brain/proc/break_through(atom/movable/blocker)
	return FALSE

/datum/amas_brain
	/// Things we dragged out of the way lately, by REF, with when we may drag them again
	var/list/recent_shoves = list()

/**
 * Drags something loose onto a free tile beside it, out of the line we are walking. Something dragged a moment ago and
 * in the way again is left for another way round: in Aeri's Jan 1 round an engineer dragged a reflector back and forth
 * in the supermatter room for minutes.
 */
/datum/amas_brain/proc/shove_aside(atom/movable/blocker)
	var/shove_key = REF(blocker)
	if(recent_shoves[shove_key] > world.time)
		return FALSE
	var/turf/here = get_turf(body)
	var/turf/beyond = get_step(obstruction, get_dir(here, obstruction))
	for(var/turf/spot as anything in shuffle(RANGE_TURFS(1, obstruction)))
		if(spot == obstruction || spot == here || spot == beyond || !isopenturf(spot) || isspaceturf(spot) || spot.is_blocked_turf())
			continue
		if(!blocker.Move(spot, get_dir(obstruction, spot)))
			continue
		body.visible_message(span_notice("[body] drags [blocker] out of the way."))
		log_activity("Dragged [blocker] out of the way at [get_area_name(spot, TRUE)].")
		recent_shoves[shove_key] = world.time + AMAS_SHOVE_AGAIN
		return TRUE
	// Packed in with no free tile to drag it to, like a gas storage room full of canisters: squeeze past it, trading
	// places, while nobody sees. Snapshot 191: a janitor cyborg sat shut in among canisters for ten minutes asking
	// engineering to move them.
	if(isopenturf(here) && !amas_is_observed(body) && !amas_is_observed(blocker))
		var/turf/blocked = get_turf(blocker)
		blocker.forceMove(here)
		body.forceMove(blocked)
		log_activity("Squeezed past [blocker] at [get_area_name(blocked, TRUE)].")
		return TRUE
	return FALSE

/// Starts climbing onto a tile whose blockers can all be climbed, like a table or a rack. Not while dragging something, which would stay behind.
/datum/amas_brain/proc/start_climbing(list/blockers)
	if(body.pulling || !isliving(body))
		return FALSE
	for(var/atom/movable/blocker as anything in blockers)
		if(!HAS_TRAIT(blocker, TRAIT_CLIMBABLE) || (blocker.flags_1 & ON_BORDER_1))
			return FALSE
	if(!climb_leads_somewhere(obstruction))
		return FALSE
	body.visible_message(span_notice("[body] starts climbing onto [blockers[1]]."))
	climbing_onto = obstruction
	obstruction_work_until = world.time + AMAS_CLIMB_TIME
	return TRUE

/**
 * Whether getting up onto a tile gets us anywhere: from up there we can reach what we were heading for, or step down
 * onto a free floor tile other than the one we climbed from. Round two of snapshot 128: the changeling climbed a kitchen
 * counter, called the way clear, and still could not reach the botanist behind it.
 */
/datum/amas_brain/proc/climb_leads_somewhere(turf/onto)
	if(isnull(onto))
		return FALSE
	var/atom/heading_for = obstruction_for?.resolve()
	if(heading_for && get_dist(onto, heading_for) <= 1 && onto.Adjacent(heading_for))
		return TRUE
	var/turf/here = get_turf(body)
	for(var/direction in GLOB.cardinals)
		var/turf/down = get_step(onto, direction)
		if(isnull(down) || down == here || !isopenturf(down) || isspaceturf(down) || down.is_blocked_turf(exclude_mobs = TRUE))
			continue
		if(onto.Adjacent(down))
			return TRUE
	return FALSE

/// Finishes a climb: steps onto the tile over what is on it, the way the climbable element does it for a person
/datum/amas_brain/proc/finish_climbing()
	var/turf/onto = climbing_onto
	climbing_onto = null
	if(isnull(onto) || !body.Adjacent(onto))
		return
	var/list/climbed = list()
	for(var/atom/movable/blocker in onto)
		if(blocker.density && HAS_TRAIT(blocker, TRAIT_CLIMBABLE))
			blocker.set_density(FALSE)
			climbed += blocker
	var/moved = body.Move(onto, get_dir(body, onto))
	for(var/atom/movable/blocker as anything in climbed)
		if(!QDELETED(blocker))
			blocker.set_density(TRUE)
	if(!moved || get_turf(body) != onto)
		return
	var/atom/first = length(climbed) ? climbed[1] : onto
	body.visible_message(span_notice("[body] climbs onto [first]."))
	log_activity("Climbed over [first] at [get_area_name(onto, TRUE)].")
	obstruction_cleared()

/// Starts taking something apart with tools, the way an engineer clears a table or a barricade
/datum/amas_brain/proc/start_taking_apart(atom/movable/blocker)
	if(!isstructure(blocker) || istype(blocker, /obj/structure/closet))
		return FALSE
	hold_tool(istype(blocker, /obj/structure/barricade) || istype(blocker, /obj/structure/girder) ? /obj/item/weldingtool : /obj/item/wrench)
	body.visible_message(span_notice("[body] starts taking [blocker] apart."))
	playsound(blocker, 'sound/items/tools/ratchet.ogg', 50, TRUE)
	obstruction_work_until = world.time + AMAS_OBSTRUCTION_WORK_TIME
	return TRUE

/**
 * Planks nailed over the way, which anyone can clear. Snapshot 197: units were stopped by wooden barricades. Aeri:
 * "even basic units could pick up a crowbar or smack it with whatever's to hand." With a crowbar the planks come off;
 * without one the unit beats on them with what it holds, or its fists, until they give.
 */
/datum/amas_brain/proc/clear_barricade(atom/movable/blocker)
	var/obj/structure/barricade/wooden/planks = blocker
	if(!istype(planks))
		return FALSE
	var/obj/item/bar = find_pry_tool()
	if(bar)
		var/mob/living/silicon/robot/unit = body
		if(istype(unit))
			amas_hold_module(unit, bar)
		else if(!(bar in body.held_items) && free_a_hand())
			body.put_in_hands(bar)
		body.visible_message(span_notice("[body] starts prying the planks off [planks]."))
		playsound(planks, 'sound/items/tools/crowbar.ogg', 50, TRUE)
		prying_planks = TRUE
		obstruction_work_until = world.time + AMAS_BARRICADE_PRY_TIME
		return TRUE
	var/obj/item/weapon = iscyborg(body) ? null : best_melee_weapon()
	if(weapon && !(weapon in body.held_items) && (!free_a_hand() || !body.put_in_hands(weapon)))
		weapon = null
	body.face_atom(planks)
	body.do_attack_animation(planks)
	playsound(planks, 'sound/effects/bang.ogg', 40, TRUE)
	var/damage = max(weapon?.force || 0, AMAS_BARRICADE_FIST_DAMAGE)
	body.visible_message(span_warning("[body] [weapon ? "hits [planks] with [weapon]" : "bashes at [planks]"]."))
	planks.take_damage(damage, BRUTE, MELEE)
	bashing_planks = TRUE
	obstruction_work_until = world.time + AMAS_BARRICADE_SWING_TIME
	if(QDELETED(planks))
		log_activity("Broke through [planks] at [get_area_name(obstruction, TRUE)].")
	return TRUE

/// A crowbar lying loose within a short walk, for a barricade in our way
/datum/amas_brain/proc/find_loose_crowbar()
	var/obj/item/best
	var/best_distance = INFINITY
	for(var/obj/item/tool in range(AMAS_BARRICADE_TOOL_RANGE, body))
		if(tool.tool_behaviour != TOOL_CROWBAR || !isturf(tool.loc) || tool.anchored)
			continue
		var/distance = get_dist(body, tool)
		if(distance < best_distance && is_reachable(get_turf(tool)))
			best_distance = distance
			best = tool
	return best

/**
 * Walks over to a crowbar lying close by and picks it up, for planks in our way. Returns TRUE while on the way.
 * Aeri: "even basic units could pick up a crowbar". Only a short walk: nobody crosses the station for one.
 */
/datum/amas_brain/proc/fetch_barricade_bar(atom/movable/blocker)
	if(!istype(blocker, /obj/structure/barricade/wooden) || iscyborg(body) || find_pry_tool())
		fetching_bar = null
		return FALSE
	var/obj/item/bar = fetching_bar?.resolve()
	if(isnull(bar))
		if(fetching_bar_tried)
			return FALSE
		fetching_bar_tried = TRUE
		bar = find_loose_crowbar()
		if(isnull(bar))
			return FALSE
		fetching_bar = WEAKREF(bar)
		log_activity("Going for [bar] to get the planks off [blocker].")
	if(!isturf(bar.loc) || get_dist(body, bar) > AMAS_BARRICADE_TOOL_RANGE + 2)
		fetching_bar = null
		return FALSE
	if(!body.Adjacent(bar))
		head_to(get_turf(bar))
		return TRUE
	stop_moving()
	fetching_bar = null
	if(free_a_hand() && body.put_in_hands(bar))
		log_activity("Picked up [bar].")
		pry_tool_checked_at = -INFINITY
	return FALSE

/datum/amas_brain
	/// A loose crowbar we are walking over to, for a barricade in our way
	var/datum/weakref/fetching_bar
	/// Whether we already looked for a loose crowbar for the obstruction in hand
	var/fetching_bar_tried = FALSE
	/// Whether the work under way on a blocker is prying planks off a barricade
	var/prying_planks = FALSE
	/// Whether we are between swings at a barricade, which needs no finishing
	var/bashing_planks = FALSE

/// Finishes the work started on a blocker
/datum/amas_brain/proc/finish_obstruction_work(atom/movable/blocker)
	if(bashing_planks)
		bashing_planks = FALSE
		return
	if(prying_planks)
		prying_planks = FALSE
		var/obj/structure/barricade/wooden/planks = blocker
		if(istype(planks) && !QDELETED(planks) && body.Adjacent(planks))
			body.visible_message(span_notice("[body] pries the planks off [planks]."))
			log_activity("Pried the planks off [planks] at [get_area_name(planks, TRUE)].")
			new /obj/item/stack/sheet/mineral/wood(get_turf(planks), planks.drop_amount)
			qdel(planks)
		return
	// A breaching charge does its own work: nothing to finish by hand
	if(!(obstruction_skills & AMAS_CLEAR_DECONSTRUCT) || isturf(blocker))
		return
	if(QDELETED(blocker) || !body.Adjacent(blocker))
		return
	var/obj/structure/thing = blocker
	if(!istype(thing))
		return
	body.visible_message(span_notice("[body] takes [thing] apart."))
	log_activity("Took [thing] apart to get past at [get_area_name(thing, TRUE)].")
	log_game("AMAS: [body.real_name] took [thing] apart to clear a way at [AREACOORD(thing)].")
	thing.deconstruct(TRUE)

/**
 * Security's last resort for a barricaded way: a breaching charge. Only when cleared to, which means we are after
 * someone wanted (see breach_authorized()), only once nothing cheaper got us past, and only where the blast cannot open the
 * station to space or catch a bystander. A wall or window comes down only for a suspect with the stars, never just
 * for the alert level: see may_breach_walls_for(). The suspect may stand by the wall and catch the bang.
 */
/datum/amas_brain/proc/plant_breaching_charge(atom/movable/blocker)
	var/obj/item/breaching_charge/charge = locate() in body.get_all_contents()
	var/mob/living/quarry = obstruction_for?.resolve()
	if(isnull(charge) || !charge.allowed(body) || !breach_authorized() || !amas_safe_to_breach(obstruction, body, quarry))
		return FALSE
	var/station_part = isturf(blocker) || amas_breachable_pane(blocker)
	if(station_part && !may_breach_walls_for(quarry))
		return FALSE
	if(!charge.plant(blocker, body, 5 SECONDS))
		return FALSE
	planted_charge = WEAKREF(charge)
	log_activity("Planted a breaching charge on [blocker] at [get_area_name(obstruction, TRUE)].")
	if(station_part)
		log_game("AMAS: [body.real_name] breached [blocker] at [AREACOORD(obstruction)] to reach [key_name(quarry)].")
	obstruction_work_until = world.time + charge.fuse + 1 SECONDS
	// Stand back from the blast
	var/turf/back = get_step_away(body, obstruction)
	if(back)
		body.Move(back, get_dir(body, back))
	return TRUE

/**
 * Whether we may blow something in the way. Only on a live response: the way has to lead to a person we are after.
 * Three stars clears it at any alert. At red alert or higher, any wanted person does. Walking a beat, heading for a
 * job or hauling someone to the brig never does, however high the alert.
 */
/datum/amas_brain/proc/breach_authorized()
	var/mob/living/quarry = obstruction_for?.resolve()
	if(!istype(quarry) || quarry == body)
		return FALSE
	var/stars = SSamas.stars_on(quarry)
	if(stars >= AMAS_BREACH_STARS)
		return TRUE
	return stars > 0 && SSsecurity_level.get_current_level_as_number() >= SEC_LEVEL_RED

/// Whether a blast on a tile would hurt no bystander and let out no air. The one we are after does not count as a bystander.
/proc/amas_safe_to_breach(turf/spot, mob/living/planter, mob/living/quarry)
	if(!amas_breach_opens_nothing(spot))
		return FALSE
	for(var/turf/near as anything in RANGE_TURFS(1, spot))
		for(var/mob/living/person in near)
			if(person != planter && person != quarry && person.stat != DEAD)
				return FALSE
	return TRUE

/// Asks engineering over the radio to clear what we cannot, once per blockage. An NPC antagonist has nobody to ask.
/datum/amas_brain/proc/ask_for_clearing(atom/movable/blocker)
	if(!is_crew())
		return
	var/when = SSamas.obstruction_requests[obstruction]
	if(when && world.time < when + AMAS_OBSTRUCTION_RETRY)
		return
	SSamas.obstruction_requests[obstruction] = world.time
	SSamas.dispatch_radio(body, "[blocker] blocking the way at [amas_spoken_place(obstruction)]. Requesting engineering to clear it.", RADIO_CHANNEL_ENGINEERING)
	log_activity("Asked engineering to clear [blocker] at [get_area_name(obstruction, TRUE)].")

/datum/amas_brain/proc/obstruction_cleared()
	var/atom/heading_for = obstruction_for?.resolve()
	log_activity("The way through [get_area_name(obstruction, TRUE)] is clear.")
	SSamas.obstruction_requests -= obstruction
	obstruction = null
	fetching_bar = null
	fetching_bar_tried = FALSE
	prying_planks = FALSE
	bashing_planks = FALSE
	obstruction_for = null
	obstruction_from = null
	obstruction_work_until = 0
	climbing_onto = null
	// The way changed: forget the failures that came from it and plan a new route
	if(heading_for)
		unreachable -= REF(heading_for)
	stop_moving()

/datum/amas_brain/proc/drop_obstruction(reason)
	climbing_onto = null
	obstruction_failed[amas_obstruction_signature(obstruction)] = world.time + AMAS_OBSTRUCTION_RETRY
	log_activity("Left the blockage at [get_area_name(obstruction, TRUE)]: [reason].")
	var/atom/heading_for = obstruction_for?.resolve()
	obstruction = null
	fetching_bar = null
	fetching_bar_tried = FALSE
	prying_planks = FALSE
	bashing_planks = FALSE
	obstruction_for = null
	obstruction_from = null
	obstruction_work_until = 0
	stop_moving()
	if(heading_for)
		give_up(heading_for)

/// Engineering clears what other units asked it to
/datum/amas_task/clear_obstruction
	name = "Clearing a blocked way"
	work_time = AMAS_OBSTRUCTION_WORK_TIME

/datum/amas_task/clear_obstruction/get_candidates()
	return SSamas.obstruction_requests

/datum/amas_task/clear_obstruction/needs_job(turf/spot)
	if(!length(amas_obstructions_on(spot)))
		SSamas.obstruction_requests -= spot
		return FALSE
	return TRUE

/datum/amas_task/clear_obstruction/describe()
	return "clearing a blocked way in [get_area_name(target, TRUE)]"

/datum/amas_task/clear_obstruction/start_job(mob/living/worker)
	var/list/blockers = amas_obstructions_on(target)
	if(length(blockers))
		worker.visible_message(span_notice("[worker] starts clearing [blockers[1]] out of the way."))

/datum/amas_task/clear_obstruction/do_job(mob/living/worker)
	var/turf/spot = target
	for(var/atom/movable/blocker as anything in amas_obstructions_on(spot))
		if(isstructure(blocker) && !istype(blocker, /obj/structure/closet))
			var/obj/structure/thing = blocker
			thing.deconstruct(TRUE)
			continue
		for(var/turf/aside as anything in RANGE_TURFS(1, spot))
			if(aside != spot && isopenturf(aside) && !isspaceturf(aside) && !aside.is_blocked_turf() && blocker.Move(aside, get_dir(spot, aside)))
				break
	if(!length(amas_obstructions_on(spot)))
		SSamas.obstruction_requests -= spot
		brain.log_activity("Cleared the blocked way in [get_area_name(spot, TRUE)].")
		log_game("AMAS: [worker.real_name] cleared a blocked way at [AREACOORD(spot)].")

/**
 * The S-4 breaching charge: Nanotrasen's answer to C-4, and built on the same idea.
 *
 * It handles like C-4. Use it in hand to set the timer, hold it to what you want gone for three seconds, and it sticks
 * there and counts down. It goes on whatever C-4 would: walls, reinforced ones included, doors, windows, machines,
 * floors, items and people. The blast hits what it is stuck to as hard as C-4 does (a person only takes the bang, as
 * with C-4), and goes off wherever that thing is by then. The bang around it is smaller than C-4's.
 *
 * What it adds is the corporate liability: only a security ID arms it, its interlock will not arm where the hole would
 * let air out, and it reports every arming on the security channel, naming the ID that armed it. It always clears a
 * plain wall, a plain window, a grille or a barricade outright, so AMAS officers can count on it. AMAS officers keep
 * their own, stricter rules on where they plant it: see plant_breaching_charge().
 */
/obj/item/breaching_charge
	name = "S-4 charge"
	desc = "A safety-orange charge colloquially dubbed \"Sec-Four\" by Nanotrasen security personnel and designed with minimum corporate liability in mind. A little bulkier and weaker than its illicit counterparts, it requires security access to arm. All usage is logged by Nanotrasen."
	icon = 'modular_~maverick/icons/obj/weapons/breaching_charge.dmi'
	icon_state = "charge"
	inhand_icon_state = "breaching_charge"
	lefthand_file = 'modular_~maverick/icons/mob/inhands/weapons/breaching_charge_lefthand.dmi'
	righthand_file = 'modular_~maverick/icons/mob/inhands/weapons/breaching_charge_righthand.dmi'
	w_class = WEIGHT_CLASS_NORMAL
	// Clicking something with it plants it or says why not, it never just thumps the wall
	item_flags = NOBLUDGEON
	req_access = list(ACCESS_SECURITY)
	custom_materials = list(/datum/material/plasma = SHEET_MATERIAL_AMOUNT, /datum/material/titanium = HALF_SHEET_MATERIAL_AMOUNT)
	verb_say = "beeps"
	verb_ask = "beeps"
	verb_exclaim = "beeps"
	verb_yell = "beeps"
	/// How long from planting to the blast. Set in hand, like C-4.
	var/fuse = 10 SECONDS
	/// The shortest and longest timer a person can set. C-4's shortest is 10 seconds too.
	var/minimum_fuse = 10 SECONDS
	var/maximum_fuse = 60 SECONDS
	/// How long a person holds it to the target to plant it, as for C-4
	var/plant_time = 3 SECONDS
	/// The bang around the target: devastation, heavy, light. C-4's is 0, 0, 3.
	var/list/boom_sizes = list(0, 0, 1)
	/// What it is stuck to
	var/atom/target
	/// The tile it was stuck on, so it still goes off there if the target is gone first
	var/turf/breach_spot
	/// How it shows on what it is stuck to
	var/mutable_appearance/planted_overlay
	/// Its own radio, so the arming report goes out from the charge
	var/obj/item/radio/amas_security/radio
	/// Set once planted, so it cannot be planted twice
	var/armed = FALSE
	/// The countdown, once planted
	var/detonate_timer

/obj/item/breaching_charge/Initialize(mapload)
	. = ..()
	planted_overlay = mutable_appearance(icon, "charge_planted", HIGH_OBJ_LAYER)

/obj/item/breaching_charge/examine(mob/user)
	. = ..()
	. += span_notice("Its timer is set to [round(fuse / (1 SECONDS))] seconds. Use it in hand to change it.")
	. += span_notice("A conspicuous sticker depicts a table contained within a not allowed symbol.")
	. += span_notice("You know what they say. If there's a sign, there's a story.")

/obj/item/breaching_charge/Destroy()
	unstick()
	deltimer(detonate_timer)
	breach_spot = null
	QDEL_NULL(radio)
	return ..()

/obj/item/breaching_charge/attack_self(mob/user)
	var/new_time = tgui_input_number(user, "Set the timer, in seconds", "S-4 Timer", round(fuse / (1 SECONDS)), round(maximum_fuse / (1 SECONDS)), round(minimum_fuse / (1 SECONDS)))
	if(!new_time || QDELETED(user) || QDELETED(src) || armed || !user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return
	fuse = clamp(new_time SECONDS, minimum_fuse, maximum_fuse)
	to_chat(user, span_notice("Timer set for [round(fuse / (1 SECONDS))] seconds."))

/// Tells the person why the charge will not go on, in chat and over the charge
/obj/item/breaching_charge/proc/refuse(mob/user, alert, text)
	balloon_alert(user, alert)
	to_chat(user, span_warning(text))
	playsound(src, 'sound/machines/buzz/buzz-sigh.ogg', 30, TRUE)

/**
 * Why the charge would not go on a thing, as a short alert and a line of chat, or null if it would.
 * The person's access is checked apart from this, so it is not repeated here.
 */
/obj/item/breaching_charge/proc/why_not(atom/thing, mob/living/user)
	if(thing == src || isarea(thing))
		return list("nothing to stick to!", "[src] needs something to stick to.")
	if(thing != user && isliving(thing) && user && HAS_TRAIT(user, TRAIT_PACIFISM))
		return list("you don't want to!", "You don't want to harm other living beings!")
	if(thing.resistance_flags & INDESTRUCTIBLE)
		return list("won't scratch that!", "[src] would not even scratch [thing].")
	if(!amas_s4_spot_safe(get_turf(thing)))
		return list("vacuum behind it!", "[src]'s interlock refuses: the hole would let air out.")
	return null

/// The interlock: whether a blast at a tile would let out no air, on this deck or through the floor to the one below
/proc/amas_s4_spot_safe(turf/spot)
	if(!amas_breach_opens_nothing(spot))
		return FALSE
	var/turf/below = GET_TURF_BELOW(spot)
	if(below && isopenturf(spot) && (isspaceturf(below) || istype(get_area(below), /area/space)))
		return FALSE
	return TRUE

/// The ID that armed the charge: the first card the person holds or wears that opens it on its own, worn first
/obj/item/breaching_charge/proc/authorizing_card(mob/living/user)
	var/list/cards = list()
	var/mob/living/carbon/human/person = user
	if(istype(person) && person.wear_id)
		cards += person.wear_id.GetID()
	for(var/obj/item/held in user.held_items)
		cards += held.GetID()
	for(var/obj/item/card/id/card in cards)
		if(check_access(card))
			return card
	return null

/obj/item/breaching_charge/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(armed || isdead(interacting_with))
		return NONE
	var/turf/spot = get_turf(interacting_with)
	if(isnull(spot) || !user.Adjacent(interacting_with))
		return NONE
	// The same check C-4 makes on its own timer prompt
	if(!user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return ITEM_INTERACT_BLOCKING
	// The access check comes first, so anyone without it hears why whatever they point it at
	if(!allowed(user))
		refuse(user, "needs security access!", "[src] flashes red: SECURITY ACCESS REQUIRED. It will not arm without a security ID.")
		return ITEM_INTERACT_BLOCKING
	var/list/refusal = why_not(interacting_with, user)
	if(refusal)
		refuse(user, refusal[1], refusal[2])
		return ITEM_INTERACT_BLOCKING
	to_chat(user, span_notice("You start planting [src]. The timer is set to [round(fuse / (1 SECONDS))] seconds..."))
	if(!do_after(user, plant_time, target = interacting_with))
		return ITEM_INTERACT_BLOCKING
	// Things may have changed while it was held there
	if(armed || QDELETED(interacting_with) || !allowed(user))
		balloon_alert(user, "can't plant it now!")
		return ITEM_INTERACT_BLOCKING
	refusal = why_not(interacting_with, user)
	if(refusal)
		refuse(user, refusal[1], refusal[2])
		return ITEM_INTERACT_BLOCKING
	if(!plant(interacting_with, user))
		return ITEM_INTERACT_BLOCKING
	to_chat(user, span_notice("You plant [src]. Timer counting down from [round(fuse / (1 SECONDS))]."))
	return ITEM_INTERACT_SUCCESS

/**
 * Sticks the charge to a thing and lights the fuse, the way C-4 does: the charge leaves the hand and shows on the
 * target. Fuse_time overrides the timer, as for AMAS officers, who plant it in one go and stand back.
 */
/obj/item/breaching_charge/proc/plant(atom/bomb_target, mob/living/user, fuse_time)
	if(armed || QDELETED(bomb_target))
		return FALSE
	if(fuse_time)
		fuse = fuse_time
	// The report goes out while the charge is still in hand, so it has somewhere to send from
	if(user)
		report_arming(user, bomb_target)
		user.temporarilyRemoveItemFromInventory(src, force = TRUE)
		user.visible_message(span_warning("[user] plants [src] on [bomb_target]!"), span_notice("You plant [src] on [bomb_target]."))
		log_bomber(user, "planted", src, "on [bomb_target] at [AREACOORD(bomb_target)] with a [round(fuse / (1 SECONDS))] second fuse")
		notify_ghosts(
			"[user.real_name] has planted \a [src] on [bomb_target] with a [round(fuse / (1 SECONDS))] second fuse!",
			source = bomb_target,
			header = "Breaching Charge Planted",
			notify_flags = NOTIFY_CATEGORY_NOFLASH,
		)
	armed = TRUE
	target = bomb_target
	breach_spot = get_turf(bomb_target)
	RegisterSignal(target, COMSIG_QDELETING, PROC_REF(target_gone))
	RegisterSignal(target, COMSIG_ATOM_EXAMINE, PROC_REF(target_examined))
	moveToNullspace()
	if(isliving(target))
		planted_overlay.layer = FLOAT_LAYER
	else if(isopenturf(target))
		planted_overlay.layer = ABOVE_OPEN_TURF_LAYER
	else
		planted_overlay.layer = HIGH_OBJ_LAYER
	// As with C-4, a thrown thing with a charge on it does not fly so well
	if(isitem(target))
		var/obj/item/thrown_weapon = target
		thrown_weapon.throw_speed = max(1, thrown_weapon.throw_speed - 3)
		thrown_weapon.throw_range = max(1, thrown_weapon.throw_range - 3)
	target.add_overlay(planted_overlay)
	playsound(breach_spot, 'sound/items/weapons/armbomb.ogg', 50, TRUE)
	detonate_timer = addtimer(CALLBACK(src, PROC_REF(detonate)), fuse, TIMER_STOPPABLE)
	return TRUE

/// What it was stuck to went away first: the charge goes off where that thing last was
/obj/item/breaching_charge/proc/target_gone(datum/source)
	SIGNAL_HANDLER
	breach_spot = get_turf(source) || breach_spot
	unstick()

/// Anyone looking at what it is stuck to sees it, and how long is left
/obj/item/breaching_charge/proc/target_examined(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	var/seconds_left = max(0, round(timeleft(detonate_timer) / (1 SECONDS)))
	examine_list += span_warning("\A [src] is stuck to it, counting down: [seconds_left] seconds left.")

/obj/item/breaching_charge/proc/unstick()
	if(isnull(target))
		return
	UnregisterSignal(target, list(COMSIG_QDELETING, COMSIG_ATOM_EXAMINE))
	target.cut_overlay(planted_overlay)
	target = null

/// Logs the arming with Nanotrasen: the charge beeps on the security channel what it is on, who armed it and when it goes
/obj/item/breaching_charge/proc/report_arming(mob/living/user, atom/on)
	// Named by the ID that actually armed it. A cyborg or anything else with access of its own is named itself.
	var/obj/item/card/id/card = authorizing_card(user)
	var/who = card?.registered_name || user.name
	if(QDELETED(radio))
		radio = new(src)
	radio.talk_into(src, "Charge planted on \the [on] by [who] in [amas_spoken_place(on)]. Detonation in [round(fuse / (1 SECONDS))] seconds. Please stand clear.", RADIO_CHANNEL_SECURITY)

/**
 * The blast. What it is stuck to takes the heavy hit C-4 gives its target, then a small bang goes off around it.
 * A plain wall, plain window, grille or barricade on that tile always comes down. If the air around it went bad since it
 * was planted, the interlock holds it to the bang alone.
 */
/obj/item/breaching_charge/proc/detonate()
	if(QDELETED(src))
		return
	// Wherever the thing it is stuck to is now, not where it was planted
	var/turf/spot = get_turf(target) || breach_spot || get_turf(src)
	var/atom/stuck_to = target
	unstick()
	if(spot)
		if(amas_s4_spot_safe(spot))
			for(var/atom/thing as anything in amas_breach_targets(spot))
				if(thing == stuck_to)
					stuck_to = null
				if(iswallturf(thing))
					var/turf/closed/wall/wall = thing
					wall.dismantle_wall(devastated = TRUE)
				else if(isobj(thing))
					var/obj/blasted = thing
					blasted.deconstruct(FALSE)
			if(!QDELETED(stuck_to) && !ismob(stuck_to))
				EX_ACT(stuck_to, EXPLODE_HEAVY, stuck_to)
		explosion(spot, devastation_range = boom_sizes[1], heavy_impact_range = boom_sizes[2], light_impact_range = boom_sizes[3], explosion_cause = src)
	qdel(src)

/datum/design/breaching_charge
	name = "S-4 Charge"
	desc = "A safety-orange breaching charge that handles like C-4. Only a security ID arms it."
	build_type = PROTOLATHE
	materials = list(/datum/material/plasma = SHEET_MATERIAL_AMOUNT, /datum/material/titanium = HALF_SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/breaching_charge
	category = list(
		RND_CATEGORY_WEAPONS + RND_SUBCATEGORY_WEAPONS_MELEE
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

/datum/techweb_node/riot_supression/New()
	unlocked_designs += /datum/design/breaching_charge
	return ..()

/// A satchel of S-4 charges, as cargo sells it
/obj/item/storage/backpack/satchel/eng/breaching_charges
	name = "S-4 satchel"
	desc = "A safety-orange satchel packed with S-4 charges. A form on the flap reminds you that all usage is logged by Nanotrasen."

// Ten charges, like the Syndicate's bag of C-4. The S-4 is bulkier, so this satchel holds more than most.
/obj/item/storage/backpack/satchel/eng/breaching_charges/Initialize(mapload)
	. = ..()
	atom_storage.max_total_storage = max(atom_storage.max_total_storage, WEIGHT_CLASS_NORMAL * 10)

/obj/item/storage/backpack/satchel/eng/breaching_charges/PopulateContents()
	for(var/i in 1 to 10)
		new /obj/item/breaching_charge(src)

// Priced like the Syndicate's bag of ten C-4: 5 telecrystals, where 3 telecrystals buy a briefcase of 5000 credits
/datum/supply_pack/security/armory/breaching_charges
	name = "S-4 Charge Satchel"
	desc = "Contains a satchel of ten S-4 charges for breaching walls, doors, windows and barricades. Each needs security access to arm."
	cost = CARGO_CRATE_VALUE * 42
	contains = list(/obj/item/storage/backpack/satchel/eng/breaching_charges)
	crate_name = "S-4 charge crate"
