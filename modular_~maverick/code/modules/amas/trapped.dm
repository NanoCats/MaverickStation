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
	/// When a give-up may next make us look at whether we are shut in
	var/next_trapped_look = 0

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
 * Whether a door holds someone in a cell: a cell or holding windoor, or a secure windoor a cell timer works. A secure
 * windoor across a brig infirmary's desk is none of these. Snapshot 81: the core would not open the Security Infirmary's
 * windoor on Delta, so a roboticist stayed shut in there for 15 minutes.
 */
/proc/amas_is_cell_door(obj/machinery/door/door)
	if(!istype(door, /obj/machinery/door/window/brigdoor))
		return FALSE
	var/obj/machinery/door/window/brigdoor/secure = door
	return istype(secure, /obj/machinery/door/window/brigdoor/security/cell) || istype(secure, /obj/machinery/door/window/brigdoor/security/holding) || !isnull(secure.id)

/**
 * Whether someone is shut in: null when they can walk out to a public area, or the space they are in is too big to
 * call a trap. Otherwise the list of doors shut to them on the way out, which can be empty in a room with no door.
 */
/proc/amas_trapped_exits(mob/living/walker, turf/start_from)
	var/turf/start = start_from || get_turf(walker)
	if(isnull(SSamas.public_areas))
		// The map of public areas is only drawn once something asks. Snapshot 81: nothing had asked yet, so no unit
		// could ever find itself shut in. Start it now; the next look has it.
		amas_area_entries(get_area(start))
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

/// Why a door is shut to someone, in a word or two, for the logs
/proc/amas_door_shut_reason(obj/machinery/door/door)
	var/obj/machinery/door/airlock/airlock = door
	if(door.welded)
		return "welded"
	if(istype(airlock) && airlock.locked)
		return "bolted"
	if(!door.hasPower())
		return "no power"
	return "no access"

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
		// Which doors and why, so a round's logs show what shut the unit in. Snapshot 128 had crew shut in the Kitchen and
		// its cold room nine times, though both let anyone out at roundstart, and the logs could not say what changed.
		var/list/reasons = list()
		for(var/obj/machinery/door/door as anything in exits)
			reasons += "[door.name] ([amas_door_shut_reason(door)])"
		amas_note("TRAPPED [amas_note_who(body)] at [amas_note_where(body)], [length(exits)] doors shut: [jointext(reasons, ", ")]")
	// Anyone who can get themselves out does that first, before anyone is asked for help
	if(get_out_own_way(exits))
		return TRUE
	set_doing("Shut in [place ? place.name : "here"], asking to be let out")
	if(!trapped_called)
		trapped_called = TRUE
		var/obj/machinery/door/door = get_closest_atom(/obj/machinery/door, exits, body)
		ask_to_be_let_out(place, door)
	SSamas.let_out(src, exits)
	return TRUE

/// Gets out of being shut in without asking anyone, like a wizard's Knock. Returns TRUE if it is getting out. The crew asks.
/datum/amas_brain/proc/get_out_own_way(list/exits)
	return FALSE

/// Who we ask to let us out. The crew asks on the common channel, and the AMAS core may open the door.
/datum/amas_brain/proc/ask_to_be_let_out(area/place, obj/machinery/door/door)
	SSamas.dispatch_radio(body, "[body.name] here, I'm shut in [place ? place.name : "a room"][door ? " behind [door]" : ""]. Could someone let me out?", null)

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
	// The station's AI core opens doors for its own crew, never for an NPC antagonist
	if(!brain.is_crew())
		return FALSE
	var/mob/living/unit = brain.body
	if(!core_online() || player_ai_on_duty() || stars_on(unit) > 0)
		return FALSE
	var/mob/living/carbon/held = unit
	if(unit.buckled || (istype(held) && held.handcuffed))
		return FALSE
	if(is_type_in_list(get_area(unit), list(/area/station/security/prison, /area/station/security/holding_cell, /area/station/security/interrogation, /area/station/security/execution)))
		return FALSE
	var/obj/machinery/door/best
	var/best_leads_out = FALSE
	for(var/obj/machinery/door/door as anything in exits)
		if(QDELETED(door) || door.welded || !door.hasPower() || door.z != unit.z)
			continue
		if(amas_is_cell_door(door))
			continue
		var/obj/machinery/door/airlock/airlock = door
		if(istype(airlock) && (airlock.locked || airlock.seal || airlock.isElectrified() || airlock.aiControlDisabled != AI_WIRE_NORMAL))
			continue
		if(amas_door_guards_room(door))
			continue
		var/turf/far_side = amas_far_side_of(door, unit)
		if(isnull(far_side) || !amas_breach_opens_nothing(far_side))
			continue
		// A door out to the hallways beats a nearer one deeper into the department. Round 70: the core kept opening
		// the cargo office's door into the cargo bay for a janitor, who was just as shut in on the far side.
		var/leads_out = amas_door_leads_to_public(far_side)
		if(isnull(best) || (leads_out && !best_leads_out) || (leads_out == best_leads_out && get_dist(unit, door) < get_dist(unit, best)))
			best = door
			best_leads_out = leads_out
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
	// Held open until the unit is through. Snapshot 93: in an engineering emergency the airlock shut again while the unit
	// still waited on a route through it, and it had to ask all over again.
	INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, open))
	new /datum/amas_door_hold(door, brain.body)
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
	brain.tube_trips_tried.Cut()
	// Through the door before anything else. Round 70: a janitor let out took a job back inside the room the moment the
	// door opened, and was shut in again when it closed, 52 times.
	var/turf/far_side = amas_far_side_of(door, brain.body)
	if(far_side)
		brain.give_task(new /datum/amas_task/walk_out(brain, door, far_side))

/// Whether a door keeps a room the core never opens up, whoever is asking: the armory, the AI upload, the vault and the like
/proc/amas_door_guards_room(obj/machinery/door/door)
	var/list/guarded = list(ACCESS_ARMORY, ACCESS_AI_UPLOAD, ACCESS_VAULT, ACCESS_CAPTAIN, ACCESS_HOS, ACCESS_WEAPONS)
	return length((door.req_access || list()) & guarded) || length((door.req_one_access || list()) & guarded)

/// The tile past a door, seen from someone on this side of it
/proc/amas_far_side_of(obj/machinery/door/door, mob/living/walker)
	if(istype(door, /obj/machinery/door/window))
		return get_turf(walker) == get_turf(door) ? get_step(door, door.dir) : get_turf(door)
	// An airlock joins the two open tiles on either side of it. The far side is the one further from us.
	var/turf/here = get_turf(walker)
	for(var/list/axis as anything in list(list(NORTH, SOUTH), list(EAST, WEST)))
		var/turf/one = get_step(door, axis[1])
		var/turf/other = get_step(door, axis[2])
		if(!isopenturf(one) || !isopenturf(other))
			continue
		return get_dist(here, one) > get_dist(here, other) ? one : other
	return get_step(door, get_dir(walker, door))

/// Whether the tile past a door is a hallway, maintenance or any room anyone may walk into
/proc/amas_door_leads_to_public(turf/far_side)
	var/area/place = get_area(far_side)
	return !isnull(place) && (SSamas.public_areas?[place] || SSamas.is_never_restricted(place)) ? TRUE : FALSE

/**
 * Walks through a door the core just opened for us, out to the tile past it, before taking any work. If the door
 * swings shut first, the core opens it again, as an AI watching the camera would.
 */
/datum/amas_task/walk_out
	name = "Walking out"
	continuous = TRUE
	var/datum/weakref/door_ref
	/// When we stop trying, door or no door
	var/expires_at
	/// When we may ask for the door again
	var/next_reopen = 0

/datum/amas_task/walk_out/New(datum/amas_brain/new_brain, obj/machinery/door/door, turf/far_side)
	. = ..()
	door_ref = WEAKREF(door)
	target = far_side
	expires_at = world.time + AMAS_WALK_OUT_TIME

/datum/amas_task/walk_out/still_needed()
	if(QDELETED(target) || world.time > expires_at)
		return FALSE
	if(get_turf(brain.body) == target)
		brain.log_activity("Walked out to [get_area_name(target, TRUE)].")
		return FALSE
	var/obj/machinery/door/door = door_ref?.resolve()
	if(door?.density && world.time >= next_reopen && get_dist(brain.body, door) <= 2)
		next_reopen = world.time + 3 SECONDS
		if(!SSamas.let_out(brain, list(door), recheck = TRUE))
			return FALSE
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, open))
	return TRUE

/datum/amas_task/walk_out/do_job(mob/living/worker)
	var/obj/machinery/door/door = door_ref?.resolve()
	// Still on this side of a door that is shut: wait for it to open
	if(door?.density && get_turf(worker) != get_turf(door))
		return
	worker.Move(target, get_dir(worker, target))

/datum/amas_task/walk_out/describe()
	var/obj/machinery/door/door = door_ref?.resolve()
	return "walking out through [door || "the door"]"

/**
 * A door the core opened for a unit, held open until the unit has gone through it or the hold runs out. Airlocks would
 * shut on their own timer, and a unit waiting on a new route through the door could miss it.
 */
/datum/amas_door_hold
	var/datum/weakref/door_ref
	var/datum/weakref/unit_ref
	/// When the hold gives up
	var/expires_at
	/// Whether the unit has stood in the doorway yet
	var/went_through = FALSE

/datum/amas_door_hold/New(obj/machinery/door/door, mob/living/unit)
	door_ref = WEAKREF(door)
	unit_ref = WEAKREF(unit)
	expires_at = world.time + AMAS_DOOR_HOLD_TIME
	addtimer(CALLBACK(src, PROC_REF(check)), 1 SECONDS)

/datum/amas_door_hold/proc/check()
	var/obj/machinery/door/door = door_ref?.resolve()
	var/mob/living/unit = unit_ref?.resolve()
	if(QDELETED(door))
		qdel(src)
		return
	if(!QDELETED(unit) && get_turf(unit) == get_turf(door))
		went_through = TRUE
	var/done = QDELETED(unit) || unit.stat == DEAD || unit.z != door.z || world.time > expires_at || (went_through && get_turf(unit) != get_turf(door)) || (!went_through && get_dist(unit, door) > 2)
	if(done)
		let_go(door)
		qdel(src)
		return
	if(door.density && !door.operating)
		// Shut by someone else, or by a fire alarm: the unit asks again if it still needs it
		qdel(src)
		return
	if(door.autoclose)
		door.autoclose_in(AMAS_DOOR_HOLD_CHECK + 2 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(check)), AMAS_DOOR_HOLD_CHECK)

/// The door goes back to closing the way it normally would
/datum/amas_door_hold/proc/let_go(obj/machinery/door/door)
	if(door.density || door.operating)
		return
	if(istype(door, /obj/machinery/door/window))
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, close))
	else if(door.autoclose)
		door.autoclose_in(2 SECONDS)
