/**
 * Trespass: someone in a room their ID could not have opened the doors to.
 *
 * Officers work out which rooms are restricted the way a person would: by walking. Once a round, everywhere a person
 * with no access at all could walk to from the hallways and maintenance is marked public. Any other room is restricted,
 * and someone whose ID opens none of the locked doors on its edges is trespassing. Nobody is checked at red alert and up.
 *
 * It escalates slowly. First an officer asks them to leave. Staying past that, or coming back soon after, earns a fine,
 * one star and a last chance. Staying past the last chance is refusing to leave, two stars, and the arrest starts.
 */

/datum/controller/subsystem/amas
	/// Each area's ways in, worked out the first time someone is checked there: TRUE for a public room, else a list of door weakrefs
	var/list/area_entry_cache = list()
	/// Areas someone with no access could walk into from the hallways, found once a round. Null until the walk is done.
	var/list/public_areas
	/// For each public area, where the walk first got in, for an admin asking why a room counts as public
	var/list/public_area_ways_in
	/// Whether the walk that finds the public areas has started
	var/public_walk_started = FALSE
	/// When someone was last told to leave a restricted room, by weakref. Coming back soon after means a fine on sight.
	var/list/trespass_warned = list()
	/// Shared between officers, including interrupted checks and bodies sharing a billing record.
	var/list/trespass_fined_until = list()
	/// Areas where nobody is ever checked for access, however their doors look. Not a global: the test build sits at the engine's limit on those.
	var/list/never_restricted_areas

/// Whether an area is one where nobody is ever checked for access
/datum/controller/subsystem/amas/proc/is_never_restricted(area/place)
	if(isnull(never_restricted_areas))
		never_restricted_areas = typecacheof(list(
			/area/station/maintenance,
			/area/station/hallway,
			/area/station/commons,
			/area/station/medical/treatment_center,
			/area/station/medical/medbay/lobby,
			/area/station/medical/patients_rooms,
			/area/station/security/prison,
			/area/shuttle,
			/area/space,
		))
	return is_type_in_typecache(place, never_restricted_areas)

/// Whether a directional blocker on this tile closes the edge facing dir: a window, a railing, a closed window door
/proc/amas_edge_closed_on(turf/spot, edge)
	for(var/obj/thing in spot)
		if(istype(thing, /obj/structure/window))
			var/obj/structure/window/pane = thing
			if(pane.fulltile || pane.dir == edge)
				return TRUE
		else if(istype(thing, /obj/structure/railing))
			if(thing.density && thing.dir == edge)
				return TRUE
	return FALSE

/**
 * How someone with no access fares stepping from one tile onto its neighbour, dir away.
 * Null when nobody walks across: a wall, a counter, a window or a closed shutter. TRUE when anyone can.
 * Otherwise the list of doors in the way that want access. An airlock counts on the tile being stepped onto,
 * since whoever stands on one has already got through it; a window door counts on whichever tile holds it.
 */
/proc/amas_edge(turf/from_turf, turf/to_turf, dir)
	if(isnull(to_turf) || isclosedturf(to_turf) || isspaceturf(to_turf))
		return null
	// A table is a counter: a window door in it is for passing things across, not a way in
	if((locate(/obj/structure/table) in from_turf) || (locate(/obj/structure/table) in to_turf))
		return null
	if(amas_edge_closed_on(from_turf, dir) || amas_edge_closed_on(to_turf, REVERSE_DIR(dir)))
		return null
	var/list/locked = list()
	for(var/obj/machinery/door/window/windoor in from_turf)
		if(windoor.dir == dir && windoor.requires_access())
			locked += windoor
	for(var/obj/thing in to_turf)
		if(istype(thing, /obj/machinery/door/firedoor))
			continue
		if(istype(thing, /obj/machinery/door/poddoor))
			if(thing.density)
				return null
			continue
		if(istype(thing, /obj/machinery/door))
			var/obj/machinery/door/door = thing
			if(istype(door, /obj/machinery/door/window) && door.dir != REVERSE_DIR(dir))
				continue
			// The side we come from opens for anyone on an exit-only door
			if(door.requires_access() && !(door.unres_sides & REVERSE_DIR(dir)))
				locked += door
			continue
		if(istype(thing, /obj/structure/plasticflaps))
			if(amas_flaps_stop_people(thing))
				return null
			continue
		if(thing.density && !(thing.flags_1 & ON_BORDER_1) && !amas_wall_mounted(thing))
			return null
	return length(locked) ? locked : TRUE

/**
 * Whether plastic flaps keep a standing person out. A MULEbot route's flaps do. A cold room's flaps let anyone walk
 * through. Snapshot 128: Delta's cold room hatch has cold room flaps in its doorway, and counting them as a wall left
 * crew who reached the cold room shut in, with the core opening the delivery window into the same room over and over.
 */
/proc/amas_flaps_stop_people(obj/structure/plasticflaps/flaps)
	return flaps.require_resting

/// Whether a door wants any access at all
/obj/machinery/door/proc/requires_access()
	return length(req_access) || length(req_one_access)

/// Whether someone with no access could be standing on a hallway or maintenance tile at all: not inside a locked
/// airlock, and not on the plastic flaps of a MULEbot route, which lead into rooms no person walks through
/proc/amas_can_stand_on(turf/spot)
	for(var/obj/thing in spot)
		if(istype(thing, /obj/structure/plasticflaps))
			if(amas_flaps_stop_people(thing))
				return FALSE
			continue
		if(istype(thing, /obj/machinery/door/poddoor))
			if(thing.density)
				return FALSE
			continue
		if(istype(thing, /obj/machinery/door))
			var/obj/machinery/door/door = thing
			if(!istype(door, /obj/machinery/door/window) && !istype(door, /obj/machinery/door/firedoor) && door.requires_access())
				return FALSE
			continue
		if(thing.density && !(thing.flags_1 & ON_BORDER_1) && !amas_wall_mounted(thing))
			return FALSE
	return TRUE

/// A closet hung on the wall, that anyone walks under
/proc/amas_wall_mounted(obj/thing)
	if(!istype(thing, /obj/structure/closet))
		return FALSE
	var/obj/structure/closet/box = thing
	return box.wall_mounted

/// Walks out from the hallways and maintenance through every way that wants no access, and marks each area it reaches public
/datum/controller/subsystem/amas/proc/find_public_areas()
	public_walk_started = TRUE
	var/list/reached = list()
	var/list/queue = list()
	for(var/area/place in GLOB.areas)
		if(!istype(place, /area/station/maintenance) && !istype(place, /area/station/hallway) && !istype(place, /area/station/commons))
			continue
		for(var/turf/spot as anything in place.get_turfs_from_all_zlevels())
			if(isclosedturf(spot) || !is_station_level(spot.z) || reached[spot])
				continue
			if(!amas_can_stand_on(spot))
				continue
			reached[spot] = TRUE
			queue += spot
	var/list/found = list()
	var/list/ways_in = list()
	var/index = 1
	while(index <= length(queue))
		var/turf/spot = queue[index]
		index++
		found[spot.loc] = TRUE
		for(var/dir in GLOB.cardinals)
			var/turf/next = get_step(spot, dir)
			if(isnull(next) || reached[next])
				continue
			if(amas_edge(spot, next, dir) != TRUE)
				continue
			reached[next] = TRUE
			queue += next
			if(next.loc != spot.loc && isnull(ways_in[next.loc]))
				ways_in[next.loc] = "from [get_area_name(spot, TRUE)] at [spot.x],[spot.y] going [dir2text(dir)]"
		if(index % 500 == 0)
			CHECK_TICK
	public_areas = found
	public_area_ways_in = ways_in
	area_entry_cache = list()

/**
 * The ways into an area: TRUE when anyone could walk in, otherwise every door on its edges that wants access.
 * An empty list means no locked door was found, which never counts as restricted. Until the round's walk is done,
 * every area reads as public.
 */
/proc/amas_area_entries(area/place)
	if(isnull(SSamas.public_areas))
		if(!SSamas.public_walk_started)
			INVOKE_ASYNC(SSamas, TYPE_PROC_REF(/datum/controller/subsystem/amas, find_public_areas))
		return TRUE
	if(SSamas.public_areas[place])
		return TRUE
	var/cached = SSamas.area_entry_cache[place]
	if(!isnull(cached))
		return cached
	var/list/doors = list()
	for(var/turf/inside as anything in place.get_turfs_from_all_zlevels())
		if(isclosedturf(inside))
			continue
		for(var/dir in GLOB.cardinals)
			var/turf/outside = get_step(inside, dir)
			if(isnull(outside) || outside.loc == place || isclosedturf(outside))
				continue
			// The way in: stepping from outside onto the room's edge
			var/edge = amas_edge(outside, inside, REVERSE_DIR(dir))
			if(isnull(edge))
				continue
			if(islist(edge))
				for(var/obj/machinery/door/door as anything in edge)
					doors |= WEAKREF(door)
			// An airlock mapped into the next room over still guards this one
			for(var/obj/machinery/door/airlock/airlock in outside)
				if(airlock.requires_access())
					doors |= WEAKREF(airlock)
	SSamas.area_entry_cache[place] = doors
	return doors

/// Whether someone stands in a room their ID could not have let them into, or on the shuttle's flight deck without command access
/proc/amas_is_trespassing(mob/living/person, continuing_fine = FALSE)
	if(!ishuman(person) || person.stat == DEAD)
		return FALSE
	var/datum/amas_flight_deck/deck = amas_flight_deck_under(person)
	var/list/entries
	if(isnull(deck))
		if(!is_station_level(person.z))
			return FALSE
		var/area/place = get_area(person)
		if(isnull(place) || SSamas.is_never_restricted(place))
			return FALSE
		entries = amas_area_entries(place)
		if(!islist(entries) || !length(entries))
			return FALSE
	if(iscarbon(person))
		var/mob/living/carbon/carbon_person = person
		if(carbon_person.handcuffed)
			return FALSE
	var/datum/record/crew/record = find_record(person.real_name)
	// Our own one-star citation sets Suspect. That is not evidence of a change of room.
	if(record && record.wanted_status != WANTED_NONE && !(continuing_fine && record.wanted_status == WANTED_SUSPECT))
		return FALSE
	// Just served their sentence and on the way out
	if(amas_has_release_pass(person))
		return FALSE
	var/obj/item/card/id/card = person.get_idcard(hand_first = TRUE)
	var/list/access = card?.GetAccess()
	if(deck)
		return !deck.allows(access)
	// Staff are at work anywhere in their own department, the way an officer let into the armory by the warden is.
	// An officer reads that off the ID, as a sechud shows it.
	if(amas_card_works_in(card, amas_area_department(get_area(person))))
		return FALSE
	for(var/datum/weakref/door_ref as anything in entries)
		var/obj/machinery/door/door = door_ref.resolve()
		// A door that is gone leaves a hole anyone could have walked through
		if(QDELETED(door) || door.check_access_list(access))
			return FALSE
	return TRUE

/// Whether an ID card belongs to someone in this department, going by the job printed on it
/proc/amas_card_works_in(obj/item/card/id/card, department)
	if(isnull(card) || isnull(department))
		return FALSE
	var/datum/job/job = amas_card_job(card)
	if(isnull(job))
		return FALSE
	for(var/datum/job_department/job_department as anything in job.departments_list)
		if(initial(job_department.department_name) == department)
			return TRUE
	return FALSE

/**
 * Asks someone to leave a room they have no access to, then fines them, then arrests them.
 */
/datum/amas_task/trespass_check
	name = "Checking access"
	continuous = TRUE
	/// The room they should not be in
	var/area/restricted_area
	/// When we last told them to leave, or null while we walk over
	var/told_at
	/// Whether they already got the fine, so the next step is the arrest
	var/fined = FALSE
	/// What we call the place when we tell them to leave: the room's name, or the flight deck
	var/place_name
	var/checking_deck = FALSE
	/// Only looks for people on the shuttle's flight deck, for an officer aboard the shuttle
	var/deck_only = FALSE

/datum/amas_task/trespass_check/Destroy()
	restricted_area = null
	return ..()

/datum/amas_task/trespass_check/pick_target()
	var/datum/amas_brain/security/officer = brain
	if(SSamas.wanted_frozen)
		return FALSE
	// At red alert anyone goes anywhere on the station. The flight deck stays locked.
	var/weapons_free = amas_weapons_free()
	if(weapons_free && isnull(amas_flight_deck(amas_evac_shuttle())))
		return FALSE
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, officer.body))
		if(person == officer.body || !amas_can_answer_warning(person) || !amas_is_lawful_subject(person) || SSamas.brain_of(person))
			continue
		if(SSamas.stars_on(person) >= 2 || amas_trespass_handled(person))
			continue
		// An officer does not order its own commander out of a room
		if(amas_security_command(person))
			continue
		var/on_deck = !isnull(amas_flight_deck_under(person))
		if((deck_only || weapons_free) && !on_deck)
			continue
		if(!amas_is_trespassing(person) || SSamas.trespass_fined_until[amas_trespass_account(person)] > world.time)
			continue
		target = person
		restricted_area = get_area(person)
		checking_deck = on_deck
		place_name = on_deck ? "the flight deck" : restricted_area.name
		return TRUE
	return FALSE

/**
 * Whether someone is above security in the chain of command, going by the ID they show, as a sechud reads it: the head of
 * security or the captain. Snapshot 128: an officer told Aeri, its own head of security, to leave Engineering.
 */
/proc/amas_security_command(mob/living/person)
	var/obj/item/card/id/card = person.get_idcard(hand_first = TRUE)
	var/list/access = card?.GetAccess()
	return (ACCESS_HOS in access) || (ACCESS_CAPTAIN in access)

/// Keep unconscious patients and abandoned bodies out of the billing system.
/proc/amas_can_answer_warning(mob/living/person)
	return !QDELETED(person) && person.stat == STABLE && !HAS_TRAIT(person, TRAIT_INCAPACITATED) && (person.client || person.mind?.current == person)

/proc/amas_trespass_account(mob/living/person)
	var/datum/record/crew/record = find_record(amas_seen_name(person))
	return record ? WEAKREF(record) : WEAKREF(person)

/// Whether another officer is already dealing with this trespasser
/proc/amas_trespass_handled(mob/living/person)
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/datum/amas_task/trespass_check/check = brain.current_task
		if(istype(check) && check.target == person)
			return TRUE
	return FALSE

/datum/amas_task/trespass_check/still_needed()
	var/mob/living/person = target
	if(!amas_can_answer_warning(person) || SSamas.stars_on(person) >= 2)
		return FALSE
	if(amas_weapons_free() && isnull(amas_flight_deck_under(person)))
		return FALSE
	var/datum/amas_brain/security/officer = brain
	if(checking_deck && !amas_flight_deck_under(person))
		if(told_at)
			left(person)
		return FALSE
	if(!checking_deck && get_area(person) != restricted_area)
		// Into the next room of the same department is not leaving. Round 70: walking from the cargo bay into a side
		// room still in cargo got a thank you for leaving.
		if(amas_is_trespassing(person, fined))
			restricted_area = get_area(person)
			place_name = restricted_area.name
		else
			if(told_at)
				left(person)
			return FALSE
	if(!amas_is_trespassing(person, fined))
		return FALSE
	// Out of sight, out of mind. Coming back soon after still earns the fine.
	if(!fined && SSamas.trespass_fined_until[amas_trespass_account(person)] > world.time)
		return FALSE
	if(told_at && !(person in view(AMAS_WITNESS_RANGE, officer.body)))
		officer.log_activity("Lost sight of [person] in [place_name].")
		return FALSE
	if(told_at && world.time - told_at >= AMAS_TRESPASS_LEAVE_TIME)
		if(fined)
			refuse(person)
			return FALSE
		fine(person)
	return TRUE

/datum/amas_task/trespass_check/do_job(mob/living/worker)
	if(told_at)
		return
	var/mob/living/person = target
	worker.face_atom(person)
	var/warned_at = SSamas.trespass_warned[WEAKREF(person)]
	if(warned_at && world.time - warned_at <= AMAS_TRESPASS_MEMORY)
		fine(person, repeat = TRUE)
		return
	told_at = world.time
	SSamas.trespass_warned[WEAKREF(person)] = world.time
	worker.say(capitalize(brain.amas_line("trespass_ask", list("%AREA%" = place_name))), forced = "AMAS security")
	brain.log_activity("Asked [person] to leave [place_name].")
	open_way_out(person)

/// Telling someone to leave carries across a room, and through a cockpit door we have no access to
/datum/amas_task/trespass_check/act_from_range(mob/living/worker)
	var/mob/living/person = target
	if(get_dist(worker, person) > AMAS_TRESPASS_ASK_RANGE || !(person in view(AMAS_TRESPASS_ASK_RANGE, worker)))
		return FALSE
	brain.stop_moving()
	worker.face_atom(person)
	do_job(worker)
	return TRUE

/// A fine and a star, and one last chance to leave
/datum/amas_task/trespass_check/proc/fine(mob/living/person, repeat = FALSE)
	var/datum/amas_brain/security/officer = brain
	var/mob/living/worker = officer.body
	if(fined || !amas_can_answer_warning(person) || get_area(person) != restricted_area || !amas_is_trespassing(person))
		return
	if(!SSamas.claim_trespass_fine(amas_trespass_account(person)))
		return
	told_at = world.time
	fined = TRUE
	SSamas.trespass_warned[WEAKREF(person)] = world.time
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(person)
	entry.add_charge("Trespassing", 1, worker.real_name, person)
	entry.seen(person)
	var/datum/crime/citation/citation = SSamas.issue_citation(person, "Trespassing in [place_name]", AMAS_TRESPASS_FINE, worker)
	var/fine_text = citation ? "That's a [AMAS_TRESPASS_FINE] credit fine. " : ""
	var/opener = repeat ? "I told you before, you can't be in here. " : "I asked you to leave. "
	worker.say("[opener][fine_text]Leave now, or you're under arrest.", forced = "AMAS security")
	officer.log_activity("Fined [person] for trespassing in [place_name][repeat ? " again" : ""].")
	open_way_out(person)

/// They walked out. A trespass with a star and nothing worse is settled by the fine.
/datum/amas_task/trespass_check/proc/left(mob/living/person)
	var/datum/amas_brain/security/officer = brain
	var/datum/amas_wanted/entry = SSamas.find_wanted(person)
	if(fined && entry && entry.stars <= 1)
		entry.clear("[entry.name] left [place_name] when told")
	officer.body.say(officer.amas_line("trespass_thanks"), forced = "AMAS security")
	officer.log_activity("[person] left [place_name].")

/datum/amas_task/trespass_check/proc/refuse(mob/living/person)
	var/datum/amas_brain/security/officer = brain
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(person)
	entry.add_charge("Refusing to leave a restricted area", 2, officer.body.real_name, person)
	entry.seen(person)
	officer.log_activity("[person] would not leave [place_name]. Arresting.")

/datum/amas_task/trespass_check/describe()
	return "asking [target] to leave [place_name]"

/// Reserve the billing record before updating either charges or citations.
/datum/controller/subsystem/amas/proc/claim_trespass_fine(datum/weakref/account)
	if(trespass_fined_until[account] > world.time)
		return FALSE
	for(var/datum/weakref/key as anything in trespass_fined_until.Copy())
		if(trespass_fined_until[key] <= world.time || !key.resolve())
			trespass_fined_until -= key
	trespass_fined_until[account] = world.time + AMAS_TRESPASS_MEMORY
	return TRUE

/**
 * Being told to leave is no use if the way out wants an ID they lack. Round 70: Aeri was told to leave and could not,
 * since neither the officer nor the core would open the door. The officer has the core open the nearest door out of
 * the room, the one closest to them, as a crew AI would for security. It opens nothing the core guards.
 */
/datum/amas_task/trespass_check/proc/open_way_out(mob/living/person)
	if(checking_deck || isnull(restricted_area))
		return
	var/list/entries = amas_area_entries(restricted_area)
	if(!islist(entries))
		return
	var/obj/item/card/id/card = person.get_idcard(hand_first = TRUE)
	var/list/access = card?.GetAccess()
	var/obj/machinery/door/best
	var/best_score = INFINITY
	for(var/datum/weakref/door_ref as anything in entries)
		var/obj/machinery/door/door = door_ref.resolve()
		if(QDELETED(door) || door.z != person.z || get_dist(door, person) > AMAS_WITNESS_RANGE || door.welded || !door.hasPower())
			continue
		// They can open this one themselves
		if(door.check_access_list(access))
			return
		if(amas_door_guards_room(door) || amas_door_holds_prisoners(door) || istype(door, /obj/machinery/door/window/brigdoor))
			continue
		var/obj/machinery/door/airlock/airlock = door
		if(istype(airlock) && (airlock.locked || airlock.seal || airlock.isElectrified()))
			continue
		var/turf/far_side = amas_far_side_of(door, person)
		if(!amas_door_leads_to_public(far_side))
			continue
		// A door out to a hallway beats one into maintenance, where nobody wants to be sent
		var/score = get_dist(door, person) + (istype(get_area(far_side), /area/station/maintenance) ? AMAS_TRESPASS_MAINT_EXIT : 0)
		if(isnull(best) || score < best_score)
			best = door
			best_score = score
	if(isnull(best) || !SSamas.core_online() || SSamas.player_ai_on_duty())
		return
	INVOKE_ASYNC(best, TYPE_PROC_REF(/obj/machinery/door, open))
	// Held open until they are through, so the way out does not shut in their face
	new /datum/amas_door_hold(best, person)
	// The door names the officer who asked, as it does for anyone the core opens a door for. Snapshot 128: the line named
	// the person being sent out, so it read as their own request.
	best.say("Opening for [brain.body.name].", forced = "AMAS trespass")
	brain.log_activity("Had the core open [best] so [person] could leave [restricted_area.name].")
	log_game("AMAS: [key_name(brain.body)] had the core open [best] at [AREACOORD(best)] for [key_name(person)] to leave by.")
