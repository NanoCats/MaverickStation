/**
 * Obstructions: what a unit does when something stands between it and its job.
 *
 * When the route to a job fails, the unit looks for the way it would have taken if loose junk were not in it: crates,
 * closets, tables, racks, barricades and the like. If that way exists, the first blocked tile on it is the obstruction,
 * and the unit deals with it the way its job lets it:
 * - anyone drags something loose out of the way;
 * - engineers take anchored furniture and barricades apart with their tools;
 * - security, when it is cleared to, blows a simple barricade with a breaching charge.
 * What a unit cannot clear itself it asks engineering to clear, once, and it does not try the same blockage again until
 * something about it changes. Walls, windows, machines and doors are never treated as obstructions: those are the
 * station, not something in the way, and doors already have their own handling.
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
	/// When we started on it, so a blockage we cannot get at is dropped in time
	var/obstruction_started = 0
	/// When the work we started on it is done
	var/obstruction_work_until = 0
	/// Blockages we already failed on, keyed by what was there, with when we may try them again
	var/list/obstruction_failed = list()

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

/// What a blockage looks like, so the same one is not tried twice and a changed one is tried again
/proc/amas_obstruction_signature(turf/spot)
	var/list/parts = list(REF(spot))
	for(var/atom/movable/thing as anything in amas_obstructions_on(spot))
		parts += REF(thing)
	return jointext(parts, ";")

/**
 * The first blocked tile on the way from one tile to another, if a way exists once junk is taken out of it.
 * Clear tiles cost one step and blocked ones several, so the way goes round a blockage when it reasonably can.
 * Null when the way is clear, which means something else stopped us, or when there is no way at all.
 */
/proc/amas_find_obstruction(mob/living/walker, turf/from, turf/destination, max_steps = AMAS_OBSTRUCTION_SEARCH)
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
					if(length(amas_obstructions_on(step_back)))
						blocked = step_back
					step_back = came_from[step_back]
				return blocked
			if(++looked > AMAS_OBSTRUCTION_SEARCH * AMAS_OBSTRUCTION_SEARCH)
				return null
			for(var/direction in GLOB.cardinals)
				var/turf/next = get_step(current, direction)
				if(isnull(next) || isclosedturf(next) || isspaceturf(next) || get_dist(next, destination) > max_steps)
					continue
				var/step_cost = 1
				if(next.is_blocked_turf(exclude_mobs = TRUE))
					var/list/doors = list()
					for(var/obj/machinery/door/door in next)
						doors += door
						if(door.welded || door.locked || !door.allowed(walker))
							step_cost = 0
					if(!step_cost)
						continue
					if(next.is_blocked_turf(exclude_mobs = TRUE, ignore_atoms = doors))
						if(!length(amas_obstructions_on(next)))
							continue
						step_cost = AMAS_OBSTRUCTION_COST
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
	if(obstruction || isnull(target) || isnull(get_turf(target)))
		return FALSE
	var/turf/blocked = amas_find_obstruction(body, get_turf(body), get_turf(target))
	if(isnull(blocked))
		return FALSE
	var/signature = amas_obstruction_signature(blocked)
	if(world.time < obstruction_failed[signature])
		return FALSE
	obstruction = blocked
	obstruction_for = WEAKREF(target)
	obstruction_started = world.time
	obstruction_work_until = 0
	stop_moving()
	var/atom/movable/first = amas_obstructions_on(blocked)[1]
	set_doing("Clearing [first] out of the way at [get_area_name(blocked, TRUE)]")
	log_activity("Found [first] in the way at [get_area_name(blocked, TRUE)].")
	return TRUE

/// One tick of dealing with an obstruction. Returns TRUE while we are on it, so no other job is tried.
/datum/amas_brain/proc/work_obstruction()
	if(isnull(obstruction))
		return FALSE
	var/list/blockers = amas_obstructions_on(obstruction)
	if(!length(blockers))
		obstruction_cleared()
		return FALSE
	if(world.time > obstruction_started + AMAS_OBSTRUCTION_TIMEOUT)
		drop_obstruction("could not get to it")
		return FALSE
	if(!body.Adjacent(obstruction))
		head_to(obstruction)
		return TRUE
	stop_moving()
	if(obstruction_work_until)
		if(world.time < obstruction_work_until)
			return TRUE
		obstruction_work_until = 0
		finish_obstruction_work(blockers[1])
		return TRUE
	var/atom/movable/blocker = blockers[1]
	if((obstruction_skills & AMAS_CLEAR_SHOVE) && !blocker.anchored && shove_aside(blocker))
		return TRUE
	if((obstruction_skills & AMAS_CLEAR_DECONSTRUCT) && start_taking_apart(blocker))
		return TRUE
	if((obstruction_skills & AMAS_CLEAR_BREACH) && plant_breaching_charge(blocker))
		return TRUE
	ask_for_clearing(blocker)
	drop_obstruction("asked engineering to clear it")
	return FALSE

/// Drags something loose onto a free tile beside it, out of the line we are walking
/datum/amas_brain/proc/shove_aside(atom/movable/blocker)
	var/turf/here = get_turf(body)
	var/turf/beyond = get_step(obstruction, get_dir(here, obstruction))
	for(var/turf/spot as anything in shuffle(RANGE_TURFS(1, obstruction)))
		if(spot == obstruction || spot == here || spot == beyond || !isopenturf(spot) || isspaceturf(spot) || spot.is_blocked_turf())
			continue
		if(!blocker.Move(spot, get_dir(obstruction, spot)))
			continue
		body.visible_message(span_notice("[body] drags [blocker] out of the way."))
		log_activity("Dragged [blocker] out of the way at [get_area_name(spot, TRUE)].")
		return TRUE
	return FALSE

/// Starts taking something apart with tools, the way an engineer clears a table or a barricade
/datum/amas_brain/proc/start_taking_apart(atom/movable/blocker)
	if(!isstructure(blocker) || istype(blocker, /obj/structure/closet))
		return FALSE
	hold_tool(istype(blocker, /obj/structure/barricade) || istype(blocker, /obj/structure/girder) ? /obj/item/weldingtool : /obj/item/wrench)
	body.visible_message(span_notice("[body] starts taking [blocker] apart."))
	playsound(blocker, 'sound/items/tools/ratchet.ogg', 50, TRUE)
	obstruction_work_until = world.time + AMAS_OBSTRUCTION_WORK_TIME
	return TRUE

/// Finishes the work started on a blocker
/datum/amas_brain/proc/finish_obstruction_work(atom/movable/blocker)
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
 * Security's last resort for a barricaded way: a breaching charge. Only when cleared to, which means the station is
 * at red alert or higher or we are after someone with three stars or more, and only where the blast cannot open the
 * station to space or catch a bystander.
 */
/datum/amas_brain/proc/plant_breaching_charge(atom/movable/blocker)
	var/obj/item/breaching_charge/charge = locate() in body.get_all_contents()
	if(isnull(charge) || !breach_authorized() || !amas_safe_to_breach(obstruction, body))
		return FALSE
	charge.plant(obstruction, body)
	log_activity("Planted a breaching charge on [blocker] at [get_area_name(obstruction, TRUE)].")
	obstruction_work_until = world.time + charge.fuse + 1 SECONDS
	// Stand back from the blast
	var/turf/back = get_step_away(body, obstruction)
	if(back)
		body.Move(back, get_dir(body, back))
	return TRUE

/datum/amas_brain/proc/breach_authorized()
	if(SSsecurity_level.get_current_level_as_number() >= SEC_LEVEL_RED)
		return TRUE
	var/mob/living/quarry = obstruction_for?.resolve()
	return istype(quarry) && SSamas.stars_on(quarry) >= AMAS_BREACH_STARS

/// Whether a blast on a tile would hurt nobody and open nothing to space
/proc/amas_safe_to_breach(turf/spot, mob/living/planter)
	for(var/turf/near as anything in RANGE_TURFS(1, spot))
		if(isspaceturf(near) || istype(get_area(near), /area/space))
			return FALSE
		for(var/mob/living/person in near)
			if(person != planter && person.stat != DEAD)
				return FALSE
	return TRUE

/// Asks engineering over the radio to clear what we cannot, once per blockage
/datum/amas_brain/proc/ask_for_clearing(atom/movable/blocker)
	var/asked_at = SSamas.obstruction_requests[obstruction]
	if(asked_at && world.time < asked_at + AMAS_OBSTRUCTION_RETRY)
		return
	SSamas.obstruction_requests[obstruction] = world.time
	SSamas.dispatch_radio(body, "[blocker] blocking the way at [get_area_name(obstruction, TRUE)]. Requesting engineering to clear it.", RADIO_CHANNEL_ENGINEERING)
	log_activity("Asked engineering to clear [blocker] at [get_area_name(obstruction, TRUE)].")

/datum/amas_brain/proc/obstruction_cleared()
	var/atom/heading_for = obstruction_for?.resolve()
	log_activity("The way through [get_area_name(obstruction, TRUE)] is clear.")
	SSamas.obstruction_requests -= obstruction
	obstruction = null
	obstruction_for = null
	obstruction_work_until = 0
	// The way changed: forget the failures that came from it and plan a new route
	if(heading_for)
		unreachable -= REF(heading_for)
	stop_moving()

/datum/amas_brain/proc/drop_obstruction(reason)
	obstruction_failed[amas_obstruction_signature(obstruction)] = world.time + AMAS_OBSTRUCTION_RETRY
	log_activity("Left the blockage at [get_area_name(obstruction, TRUE)]: [reason].")
	var/atom/heading_for = obstruction_for?.resolve()
	obstruction = null
	obstruction_for = null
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
 * A breaching charge: a small shaped charge that takes apart loose barricades, tables, crates and the like on one tile
 * and leaves walls, windows, machines and people alone. Security carries a few.
 */
/obj/item/breaching_charge
	name = "breaching charge"
	desc = "A small shaped charge for clearing barricades. It breaks up furniture and junk on one spot and little else."
	icon = 'icons/obj/weapons/grenade.dmi'
	icon_state = "plastic-explosive0"
	inhand_icon_state = "plastic-explosive"
	lefthand_file = 'icons/mob/inhands/weapons/bombs_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/bombs_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL
	/// How long from planting to the blast
	var/fuse = 5 SECONDS

/obj/item/breaching_charge/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	var/turf/spot = get_turf(interacting_with)
	if(isnull(spot) || !user.Adjacent(spot) || !length(amas_obstructions_on(spot)))
		return NONE
	plant(spot, user)
	return ITEM_INTERACT_SUCCESS

/// Sets the charge down on a tile and lights the fuse
/obj/item/breaching_charge/proc/plant(turf/spot, mob/living/user)
	if(user)
		user.temporarilyRemoveItemFromInventory(src)
		user.visible_message(span_warning("[user] plants [src] at [spot]!"))
		log_bomber(user, "planted", src, "at [AREACOORD(spot)]")
	forceMove(spot)
	anchored = TRUE
	icon_state = "plastic-explosive2"
	playsound(src, 'sound/items/weapons/armbomb.ogg', 50, TRUE)
	addtimer(CALLBACK(src, PROC_REF(detonate)), fuse)

/obj/item/breaching_charge/proc/detonate()
	var/turf/spot = get_turf(src)
	if(spot)
		playsound(spot, 'sound/effects/explosion/explosion1.ogg', 60, TRUE)
		new /obj/effect/temp_visual/explosion/fast(spot)
		for(var/atom/movable/thing as anything in amas_obstructions_on(spot))
			if(isobj(thing))
				var/obj/blasted = thing
				blasted.deconstruct(FALSE)
		for(var/mob/living/person in range(1, spot))
			person.soundbang_act(1, 0, 1, 0)
	qdel(src)
