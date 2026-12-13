/**
 * Walking someone out of the brig once their sentence is served, the way a warden would.
 *
 * Serving a sentence gives a release pass: while it lasts, the freed prisoner is not trespassing anywhere in the
 * security department, so nobody books them on the way out. A security unit comes to the cell, takes them by the arm
 * and walks them to the nearest public hallway, then lets them go. The pass ends once they reach a public area,
 * or after AMAS_RELEASE_PASS_TIME if they wander off on their own.
 */

/// How long a freed prisoner may be in the security department without a trespass check
#define AMAS_RELEASE_PASS_TIME (4 MINUTES)
/// How far we search for a way out of the brig, in steps
#define AMAS_RELEASE_SEARCH_STEPS 1200
/// How far past the edge of the security department we walk them before letting go
#define AMAS_RELEASE_WALK_PAST 2

/datum/controller/subsystem/amas
	/// Freed prisoners, keyed by weakref, with the world.time their release pass ends
	var/list/release_passes = list()

/// Gives a freed prisoner their pass out, and asks security to walk them out
/datum/controller/subsystem/amas/proc/grant_release(mob/living/person)
	if(QDELETED(person))
		return
	release_passes[WEAKREF(person)] = world.time + AMAS_RELEASE_PASS_TIME
	log_game("AMAS: [key_name(person)] served their sentence and is waiting to be walked out of the brig.")

/// Whether someone is out on a release pass right now. The pass is spent once they reach a public area.
/proc/amas_has_release_pass(mob/living/person)
	var/datum/weakref/person_ref = WEAKREF(person)
	var/until = SSamas.release_passes[person_ref]
	if(!until)
		return FALSE
	if(until <= world.time || QDELETED(person) || person.stat == DEAD)
		SSamas.release_passes -= person_ref
		return FALSE
	var/area/place = get_area(person)
	if(isnull(SSamas.public_areas) || SSamas.public_areas[place])
		SSamas.release_passes -= person_ref
		return FALSE
	return TRUE

/**
 * The nearest turf in a public area, a few steps past the doorway, walking through doors as security can.
 * Returns null when the brig has no way out.
 */
/proc/amas_way_out(turf/start)
	if(isnull(start) || isnull(SSamas.public_areas))
		return null
	var/list/steps_from = list()
	steps_from[start] = 0
	var/list/queue = list(start)
	var/index = 1
	var/turf/first_public
	while(index <= length(queue) && index <= AMAS_RELEASE_SEARCH_STEPS)
		var/turf/spot = queue[index]
		index++
		if(SSamas.public_areas[spot.loc])
			if(isnull(first_public))
				first_public = spot
			// A step or two into the hallway, so the person ends up outside and not in the doorway
			if(steps_from[spot] - steps_from[first_public] >= AMAS_RELEASE_WALK_PAST)
				return spot
		for(var/dir in GLOB.cardinals)
			var/turf/next = get_step(spot, dir)
			if(isnull(next) || !isnull(steps_from[next]) || next.z != start.z)
				continue
			if(isnull(amas_edge(spot, next, dir)))
				continue
			steps_from[next] = steps_from[spot] + 1
			queue += next
	return first_public

/// Walks a freed prisoner out of the brig
/datum/amas_task/release_escort
	name = "Walking a prisoner out"
	continuous = TRUE
	/// The freed prisoner
	var/mob/living/carbon/human/prisoner
	/// Where we let them go, once we have them by the arm
	var/turf/exit

/datum/amas_task/release_escort/Destroy()
	prisoner = null
	exit = null
	return ..()

/datum/amas_task/release_escort/get_candidates()
	var/list/candidates = list()
	for(var/datum/weakref/person_ref as anything in SSamas.release_passes)
		var/mob/living/person = person_ref.resolve()
		if(person)
			candidates += person
	return candidates

/datum/amas_task/release_escort/needs_job(mob/living/carbon/human/person)
	if(!ishuman(person) || person.stat != STABLE || person.handcuffed || person.buckled)
		return FALSE
	if(!amas_has_release_pass(person))
		return FALSE
	// Someone already has them, or they are wanted again
	if(person.pulledby && person.pulledby != brain.body)
		return FALSE
	return !SSamas.stars_on(person)

/datum/amas_task/release_escort/pick_target()
	. = ..()
	if(.)
		prisoner = target

/datum/amas_task/release_escort/still_needed()
	if(QDELETED(prisoner) || !needs_job(prisoner))
		if(prisoner && brain.body.pulling == prisoner)
			brain.body.stop_pulling()
		return FALSE
	return !QDELETED(target)

/datum/amas_task/release_escort/do_job(mob/living/worker)
	if(isnull(exit))
		take_arm(worker)
		return
	if(worker.pulling != prisoner)
		// They pulled free. Go and get them again.
		exit = null
		target = prisoner
		return
	let_go(worker)

/// We are next to them: tell them they are free and take them by the arm
/datum/amas_task/release_escort/proc/take_arm(mob/living/worker)
	exit = amas_way_out(get_turf(prisoner))
	if(isnull(exit))
		brain.log_activity("Found no way out of the brig for [prisoner].")
		SSamas.release_passes -= WEAKREF(prisoner)
		target = null
		return
	worker.face_atom(prisoner)
	worker.say("[first_name(prisoner.real_name)], your time's up. Come with me and I'll walk you out.", forced = "AMAS security")
	worker.start_pulling(prisoner, state = GRAB_PASSIVE)
	if(worker.pulling != prisoner)
		brain.log_activity("Could not take [prisoner] by the arm.")
		exit = null
		target = null
		return
	target = exit
	brain.log_activity("Walking [prisoner] out of the brig to [get_area_name(exit, TRUE)].")
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/datum/amas_task/release_escort/proc/let_go(mob/living/worker)
	worker.stop_pulling()
	worker.say("You're free to go. Stay out of trouble.", forced = "AMAS security")
	brain.log_activity("Let [prisoner] go in [get_area_name(prisoner, TRUE)].")
	SSamas.release_passes -= WEAKREF(prisoner)
	target = null

/datum/amas_task/release_escort/on_end(mob/living/worker)
	if(prisoner && worker.pulling == prisoner)
		worker.stop_pulling()

/datum/amas_task/release_escort/describe()
	if(exit)
		return "walking [prisoner] out of the brig"
	return "fetching [prisoner] from [get_area_name(prisoner, TRUE)] to walk them out"

#undef AMAS_RELEASE_PASS_TIME
#undef AMAS_RELEASE_SEARCH_STEPS
#undef AMAS_RELEASE_WALK_PAST
