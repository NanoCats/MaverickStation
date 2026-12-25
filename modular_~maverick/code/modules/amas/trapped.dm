/**
 * Trapped: a unit shut in a room it cannot walk out of with its own ID. The usual way in is a roboticist who followed a
 * security cyborg into a security post and was left behind when the door shut.
 *
 * Repeated route failures already make a unit wait and try again later. Before it waits, it now looks at whether it can
 * still walk out to a hallway at all. If it cannot, it is trapped, not just unlucky with a route. It says so on the radio
 * once, so a player can let it out, and asks the AMAS core to open the door it is stuck behind, the way a person asks the
 * AI. The core lets out anyone who is not wanted by security and not held in a cell. Once the door opens, the unit forgets
 * its failed routes and walks out.
 */

/datum/amas_brain
	/// When we found ourselves shut in, or 0
	var/trapped_since = 0
	/// Whether we already said on the radio that we are shut in, this time
	var/trapped_called = FALSE

/// Whether a door lets this person through right now: it opens for their ID, and it is not bolted or welded shut
/proc/amas_door_lets_through(obj/machinery/door/door, mob/living/walker)
	if(!door.density)
		return TRUE
	if(door.welded)
		return FALSE
	var/obj/machinery/door/airlock/airlock = door
	if(istype(airlock) && airlock.locked)
		return FALSE
	return door.allowed(walker)

/// Doors on a step from one tile to the next that are shut to someone: bolted or welded, or wanting access they lack
/proc/amas_doors_shut_to(turf/from_turf, turf/to_turf, dir, mob/living/walker)
	var/list/shut = list()
	var/edge = amas_edge(from_turf, to_turf, dir)
	if(islist(edge))
		for(var/obj/machinery/door/door as anything in edge)
			if(!amas_door_lets_through(door, walker))
				shut |= door
	for(var/obj/machinery/door/airlock/airlock in to_turf)
		if(airlock.density && (airlock.locked || airlock.welded))
			shut |= airlock
	return shut

/**
 * Whether someone is shut in: null when they can walk out to a public area, or the space they are in is too big to
 * call a trap. Otherwise the list of doors shut to them on the way out, which can be empty in a room with no door.
 */
/proc/amas_trapped_exits(mob/living/walker)
	var/turf/start = get_turf(walker)
	if(isnull(start) || isnull(SSamas.public_areas) || SSamas.public_areas[start.loc])
		return null
	var/list/seen = list()
	seen[start] = TRUE
	var/list/queue = list(start)
	var/list/exits = list()
	var/index = 1
	while(index <= length(queue))
		if(index > AMAS_TRAPPED_SEARCH_TILES)
			return null
		var/turf/spot = queue[index]
		index++
		if(SSamas.public_areas[spot.loc])
			return null
		for(var/dir in GLOB.cardinals)
			var/turf/next = get_step(spot, dir)
			if(isnull(next) || seen[next] || next.z != start.z)
				continue
			if(isnull(amas_edge(spot, next, dir)))
				continue
			var/list/shut = amas_doors_shut_to(spot, next, dir, walker)
			if(length(shut))
				exits |= shut
				continue
			seen[next] = TRUE
			queue += next
	return exits

/**
 * Called when a unit is about to wait out its route failures. Returns TRUE if it was shut in and did something about it,
 * in which case it waits a short while instead.
 */
/datum/amas_brain/proc/check_trapped()
	var/list/exits = amas_trapped_exits(body)
	if(isnull(exits))
		trapped_since = 0
		trapped_called = FALSE
		return FALSE
	var/area/place = get_area(body)
	if(!trapped_since)
		trapped_since = world.time
		log_activity("Shut in [place ? place.name : "here"] with no way out.")
		amas_note("TRAPPED [amas_note_who(body)] at [amas_note_where(body)], [length(exits)] doors shut")
	set_doing("Shut in [place ? place.name : "here"], asking to be let out")
	if(!trapped_called)
		trapped_called = TRUE
		var/obj/machinery/door/door = get_closest_atom(/obj/machinery/door, exits, body)
		SSamas.dispatch_radio(body, "[body.name] here, I'm shut in [place ? place.name : "a room"][door ? " behind [door]" : ""]. Could someone let me out?", null)
	SSamas.let_out(src, exits)
	return TRUE

/**
 * The AMAS core opens a door for a unit shut in behind it, as a crew AI would for a person. It only ever opens a plain
 * shut door, so it never undoes containment or a lockdown:
 * - not while a player AI is aboard to make the call;
 * - not for anyone wanted by security, cuffed, or strapped down;
 * - not out of the permanent brig, a holding cell, an interrogation room or an execution chamber;
 * - not a brig cell door, a bolted or welded door, or one whose AI control is cut;
 * - not a door into the armory, the AI upload, the vault or any other room the core guards;
 * - not a door with vacuum on the far side.
 */
/datum/controller/subsystem/amas/proc/let_out(datum/amas_brain/brain, list/exits, recheck = FALSE, route_request = FALSE)
	var/mob/living/unit = brain.body
	if(!core_online() || player_ai_on_duty() || stars_on(unit) > 0)
		return FALSE
	var/mob/living/carbon/held = unit
	if(unit.buckled || (istype(held) && held.handcuffed))
		return FALSE
	if(is_type_in_list(get_area(unit), list(/area/station/security/prison, /area/station/security/holding_cell, /area/station/security/interrogation, /area/station/security/execution)))
		return FALSE
	var/obj/machinery/door/best
	for(var/obj/machinery/door/door as anything in exits)
		if(QDELETED(door) || door.welded || !door.hasPower() || door.z != unit.z)
			continue
		if(istype(door, /obj/machinery/door/window/brigdoor))
			continue
		var/obj/machinery/door/airlock/airlock = door
		if(istype(airlock) && (airlock.locked || airlock.seal || airlock.isElectrified() || airlock.aiControlDisabled != AI_WIRE_NORMAL))
			continue
		if(amas_door_guards_room(door))
			continue
		var/turf/far_side = get_step(door, get_dir(unit, door))
		if(istype(door, /obj/machinery/door/window))
			far_side = get_turf(unit) == get_turf(door) ? get_step(door, door.dir) : get_turf(door)
		if(isnull(far_side) || !amas_breach_opens_nothing(far_side))
			continue
		if(isnull(best) || get_dist(unit, door) < get_dist(unit, best))
			best = door
	if(isnull(best))
		return FALSE
	if(recheck)
		return TRUE
	addtimer(CALLBACK(src, PROC_REF(open_for_trapped), WEAKREF(best), WEAKREF(brain), route_request), rand(1 SECONDS, 3 SECONDS))
	return TRUE

/datum/controller/subsystem/amas/proc/open_for_trapped(datum/weakref/door_ref, datum/weakref/brain_ref, route_request = FALSE)
	var/obj/machinery/door/door = door_ref?.resolve()
	var/datum/amas_brain/brain = brain_ref?.resolve()
	if(QDELETED(door) || QDELETED(brain) || QDELETED(brain.body) || !door.density)
		return
	if(!brain.can_work() || !let_out(brain, list(door), recheck = TRUE))
		return
	if(route_request && (brain.waiting_door?.resolve() != door || !brain.waiting_target?.resolve() || !door.amas_route_assistance(brain.body)))
		return
	var/obj/machinery/door/window/window = door
	if(istype(window))
		INVOKE_ASYNC(window, TYPE_PROC_REF(/obj/machinery/door/window, open_and_close))
	else
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, open))
	playsound(door, 'sound/machines/ping.ogg', 50, FALSE, SILENCED_SOUND_EXTRARANGE, ignore_walls = FALSE)
	door.say("Opening for [brain.body.name].", forced = "AMAS let out")
	log_game("AMAS: the core opened [door] at [AREACOORD(door)] for [key_name(brain.body)], [route_request ? "route request" : "trapped"].")
	brain.log_activity("The AI core opened [door] for me.")
	if(route_request)
		return // check_route_door clears only the affected destination once the door opens.
	// Forget the failed routes, which all ran into that door, and walk out
	brain.unreachable.Cut()
	brain.skip_until.Cut()
	brain.give_ups_in_a_row = 0
	brain.stranded_until = 0
	brain.trapped_since = 0
	brain.trapped_called = FALSE

/// Whether a door keeps a room the core never opens up, whoever is asking: the armory, the AI upload, the vault and the like
/proc/amas_door_guards_room(obj/machinery/door/door)
	var/list/guarded = list(ACCESS_ARMORY, ACCESS_AI_UPLOAD, ACCESS_VAULT, ACCESS_CAPTAIN, ACCESS_HOS, ACCESS_WEAPONS)
	return length((door.req_access || list()) & guarded) || length((door.req_one_access || list()) & guarded)
