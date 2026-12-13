/**
 * Trespass: someone in a room their ID could not have opened the doors to.
 *
 * Officers work out which rooms are restricted the way a person would: by the doors into them. A room is restricted
 * when every way in is a door that wants access. Someone whose ID opens none of those doors is trespassing. Maintenance,
 * hallways and rooms with any open way in never count, and nobody is checked at red alert and up.
 *
 * It escalates slowly. First an officer asks them to leave. Staying past that, or coming back soon after, earns a fine,
 * one star and a last chance. Staying past the last chance is refusing to leave, two stars, and the arrest starts.
 */

/datum/controller/subsystem/amas
	/// Each area's ways in, worked out the first time someone is checked there: TRUE for a public room, else a list of door weakrefs
	var/list/area_entry_cache = list()
	/// When someone was last told to leave a restricted room, by weakref. Coming back soon after means a fine on sight.
	var/list/trespass_warned = list()
	/// Areas where nobody is ever checked for access, however their doors look. Not a global: the test build sits at the engine's limit on those.
	var/list/never_restricted_areas

/// Whether an area is one where nobody is ever checked for access
/datum/controller/subsystem/amas/proc/is_never_restricted(area/place)
	if(isnull(never_restricted_areas))
		never_restricted_areas = typecacheof(list(
			/area/station/maintenance,
			/area/station/hallway,
			/area/station/commons,
			/area/station/security/prison,
			/area/shuttle,
			/area/space,
		))
	return is_type_in_typecache(place, never_restricted_areas)

/// Every door on these two neighbouring tiles that stands between them, the second one dir from the first
/proc/amas_doors_between(turf/from_turf, turf/to_turf, dir)
	. = list()
	for(var/obj/machinery/door/door in from_turf)
		if(istype(door, /obj/machinery/door/airlock) || (istype(door, /obj/machinery/door/window) && door.dir == dir))
			. += door
	for(var/obj/machinery/door/door in to_turf)
		if(istype(door, /obj/machinery/door/airlock) || (istype(door, /obj/machinery/door/window) && door.dir == REVERSE_DIR(dir)))
			. += door

/// Whether a counter stands between two neighbouring tiles: a table on either one. A window door in a counter is for passing things, not a way in.
/proc/amas_counter_between(turf/from_turf, turf/to_turf)
	return (locate(/obj/structure/table) in from_turf) || (locate(/obj/structure/table) in to_turf)

/// Whether something other than a door keeps people from walking between two neighbouring tiles
/proc/amas_border_blocked(turf/from_turf, turf/to_turf, dir)
	for(var/turf/spot as anything in list(from_turf, to_turf))
		var/edge = spot == from_turf ? dir : REVERSE_DIR(dir)
		for(var/obj/thing in spot)
			if(istype(thing, /obj/machinery/door/firedoor))
				continue
			if(istype(thing, /obj/structure/plasticflaps) || istype(thing, /obj/machinery/door/poddoor))
				return TRUE
			if(istype(thing, /obj/structure/window))
				var/obj/structure/window/pane = thing
				if(pane.fulltile || pane.dir == edge)
					return TRUE
				continue
			if(thing.density && !istype(thing, /obj/machinery/door))
				return TRUE
	return FALSE

/**
 * The ways into an area: TRUE when anyone can walk in, otherwise every door into it that wants access.
 * An empty list means no way in was found at all, which never counts as restricted.
 */
/proc/amas_area_entries(area/place)
	var/cached = SSamas.area_entry_cache[place]
	if(!isnull(cached))
		return cached
	var/list/doors = list()
	. = doors
	for(var/turf/inside as anything in place.get_turfs_from_all_zlevels())
		if(isclosedturf(inside))
			continue
		for(var/dir in GLOB.cardinals)
			var/turf/outside = get_step(inside, dir)
			if(isnull(outside) || isclosedturf(outside) || outside.loc == place)
				continue
			if(amas_counter_between(inside, outside))
				continue
			var/list/between = amas_doors_between(inside, outside, dir)
			if(!length(between))
				if(amas_border_blocked(inside, outside, dir))
					continue
				. = TRUE
				break
			// One locked door in the way is enough to keep people out, wherever the others stand
			var/list/locked = list()
			for(var/obj/machinery/door/door as anything in between)
				if(!length(door.req_access) && !length(door.req_one_access))
					continue
				if(door.unres_sides & dir)
					continue
				locked += door
			if(!length(locked))
				. = TRUE
				break
			for(var/obj/machinery/door/door as anything in locked)
				doors |= WEAKREF(door)
		if(. == TRUE)
			break
	SSamas.area_entry_cache[place] = .

/// Whether someone stands in a room their ID could not have let them into
/proc/amas_is_trespassing(mob/living/person)
	if(!ishuman(person) || person.stat == DEAD || !is_station_level(person.z))
		return FALSE
	var/area/place = get_area(person)
	if(isnull(place) || SSamas.is_never_restricted(place))
		return FALSE
	var/list/entries = amas_area_entries(place)
	if(!islist(entries) || !length(entries))
		return FALSE
	if(iscarbon(person))
		var/mob/living/carbon/carbon_person = person
		if(carbon_person.handcuffed)
			return FALSE
	var/datum/record/crew/record = find_record(person.real_name)
	if(record && record.wanted_status != WANTED_NONE)
		return FALSE
	var/obj/item/card/id/card = person.get_idcard(hand_first = TRUE)
	var/list/access = card?.GetAccess()
	for(var/datum/weakref/door_ref as anything in entries)
		var/obj/machinery/door/door = door_ref.resolve()
		// A door that is gone leaves a hole anyone could have walked through
		if(QDELETED(door) || door.check_access_list(access))
			return FALSE
	return TRUE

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

/datum/amas_task/trespass_check/Destroy()
	restricted_area = null
	return ..()

/datum/amas_task/trespass_check/pick_target()
	var/datum/amas_brain/security/officer = brain
	if(SSamas.wanted_frozen || amas_weapons_free())
		return FALSE
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, officer.body))
		if(person == officer.body || !amas_is_lawful_subject(person) || SSamas.brain_of(person))
			continue
		if(SSamas.stars_on(person) >= 2 || amas_trespass_handled(person))
			continue
		if(!amas_is_trespassing(person))
			continue
		target = person
		restricted_area = get_area(person)
		return TRUE
	return FALSE

/// Whether another officer is already dealing with this trespasser
/proc/amas_trespass_handled(mob/living/person)
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/datum/amas_task/trespass_check/check = brain.current_task
		if(istype(check) && check.target == person)
			return TRUE
	return FALSE

/datum/amas_task/trespass_check/still_needed()
	var/mob/living/person = target
	if(QDELETED(person) || person.stat == DEAD || SSamas.stars_on(person) >= 2 || amas_weapons_free())
		return FALSE
	var/datum/amas_brain/security/officer = brain
	if(!amas_is_trespassing(person) || get_area(person) != restricted_area)
		if(told_at)
			left(person)
		return FALSE
	// Out of sight, out of mind. Coming back soon after still earns the fine.
	if(told_at && !(person in view(AMAS_WITNESS_RANGE, officer.body)))
		officer.log_activity("Lost sight of [person] in [restricted_area.name].")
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
	worker.say(pick(
		"You're not cleared for [restricted_area.name]. Please leave.",
		"This is a restricted area. Your ID doesn't open these doors. Out you go, please.",
		"Excuse me, you don't have access here. Please step out.",
	), forced = "AMAS security")
	brain.log_activity("Asked [person] to leave [restricted_area.name].")

/// A fine and a star, and one last chance to leave
/datum/amas_task/trespass_check/proc/fine(mob/living/person, repeat = FALSE)
	var/datum/amas_brain/security/officer = brain
	var/mob/living/worker = officer.body
	told_at = world.time
	fined = TRUE
	SSamas.trespass_warned[WEAKREF(person)] = world.time
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(person)
	entry.add_charge("Trespassing", 1, worker.real_name)
	entry.seen(person)
	var/datum/crime/citation/citation = SSamas.issue_citation(person, "Trespassing in [restricted_area.name]", AMAS_TRESPASS_FINE, worker)
	var/fine_text = citation ? "That's a [AMAS_TRESPASS_FINE] credit fine. " : ""
	var/opener = repeat ? "I told you before, you can't be in here. " : "I asked you to leave. "
	worker.say("[opener][fine_text]Leave now, or you're under arrest.", forced = "AMAS security")
	officer.log_activity("Fined [person] for trespassing in [restricted_area.name][repeat ? " again" : ""].")

/// They walked out. A trespass with a star and nothing worse is settled by the fine.
/datum/amas_task/trespass_check/proc/left(mob/living/person)
	var/datum/amas_brain/security/officer = brain
	var/datum/amas_wanted/entry = SSamas.find_wanted(person)
	if(entry && entry.stars <= 1)
		entry.clear("[entry.name] left [restricted_area.name] when told")
	officer.body.say(pick("Thank you.", "Appreciated. Stay out, please.", "Thanks. Have a good shift."), forced = "AMAS security")
	officer.log_activity("[person] left [restricted_area.name].")

/datum/amas_task/trespass_check/proc/refuse(mob/living/person)
	var/datum/amas_brain/security/officer = brain
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(person)
	entry.add_charge("Refusing to leave a restricted area", 2, officer.body.real_name)
	entry.seen(person)
	officer.log_activity("[person] would not leave [restricted_area.name]. Arresting.")

/datum/amas_task/trespass_check/describe()
	return "asking [target] to leave [restricted_area?.name]"
