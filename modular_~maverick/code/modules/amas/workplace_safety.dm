/**
 * Knowing when a job is not worth the risk.
 *
 * A person sent to mop a floor does not mop it while a carp circles them or the room is on fire. They leave it, find
 * something else to do or wait somewhere safe, and come back later to see if it has cleared. Units do the same.
 *
 * A unit only judges what it can see: once it gets within sight of its work, it looks the place over every couple of
 * seconds. A creature out for blood near the work, fire there, or air too hot to stand in makes the work unsafe. The
 * unit drops it, leaves that spot alone for AMAS_HAZARD_DEFER_TIME, says so out loud, and looks for other work. When the
 * wait is over, it may pick the work again and look again. Each time the same work turns it away, it waits longer, up
 * to AMAS_HAZARD_DEFER_MAX, so it does not keep walking back into something it cannot deal with.
 *
 * It says so once per hazard. The same carp or the same fire seen again keeps it quiet, and so does another unit nearby
 * that just said it about the same kind of trouble, so a hallway of units does not all say the same thing in turn.
 *
 * Running from a creature or a monster counts too: the work it was doing when it ran is left alone for a while, so it
 * does not walk straight back into the same trouble.
 *
 * Each kind of unit puts up with what its job is about. Security fights creatures. Miners already deal with fauna in
 * their own way. Cyborgs do not mind heat. Jobs that are about the danger itself, like running or fighting, are never
 * dropped for it.
 *
 * Medics put up with more when a life is at stake, going by the patient in front of them, not by their department:
 * a body that can still be brought back is worth working next to an idle creature, and someone dying in front of them
 * is worth working through fire and creatures alike. Routine work and bodies past saving get the ordinary caution.
 * They still keep themselves alive: a medic that is badly hurt, or that has been driven off the same patient twice
 * lately, goes back to ordinary caution for that patient.
 */
/datum/amas_brain
	/// AMAS_HAZARD_ flags for what this unit keeps working through
	var/hazard_tolerance = NONE
	/// When this unit last looked its work over
	var/hazard_checked_at = 0
	/// Until when the unit keeps away from a dangerous spot
	var/danger_until = 0
	/// The spot it keeps away from
	var/turf/danger_spot
	/// The room it keeps away from, for trouble that fills a room like fire
	var/area/danger_area
	/// Why, as one of the AMAS_REASON_ reasons
	var/danger_reason
	/// Why, in plain words
	var/danger_text
	/// When it may say aloud again that a place is too dangerous
	var/next_danger_say = 0
	/// The hazard it last saw at work, as a key, and when, so the same continuing hazard is only announced once
	var/last_hazard_key
	var/last_hazard_at = 0
	/// How often each piece of work drove it off lately, by ref: a list of the count and when it last happened
	var/list/driven_off = list()
	/// Set for medics, who take more risk for a patient whose life is at stake
	var/urgent_medic = FALSE

/datum/amas_brain/medical
	urgent_medic = TRUE

/datum/amas_brain/paramedic
	urgent_medic = TRUE

/datum/amas_brain/security
	hazard_tolerance = AMAS_HAZARD_CREATURES

/datum/amas_brain/patrol_unit
	hazard_tolerance = AMAS_HAZARD_CREATURES

/datum/amas_brain/mining
	hazard_tolerance = AMAS_HAZARD_CREATURES

/datum/amas_task
	/// Set for jobs that are about the danger itself, or that matter more than it: running, fighting, getting aboard the shuttle
	var/hazard_exempt = FALSE

/datum/amas_task/flee
	hazard_exempt = TRUE

/datum/amas_task/defend
	hazard_exempt = TRUE

/datum/amas_task/defend_self
	hazard_exempt = TRUE

/datum/amas_task/cull_wildlife
	hazard_exempt = TRUE

/datum/amas_task/board_evac
	hazard_exempt = TRUE

/datum/amas_task/exterminate
	hazard_exempt = TRUE

/datum/amas_task/hunt
	hazard_exempt = TRUE

/datum/amas_task/arrest
	hazard_exempt = TRUE

/datum/amas_task/recharge
	hazard_exempt = TRUE

/datum/amas_task/regear
	hazard_exempt = TRUE

/datum/amas_task/move_to
	hazard_exempt = TRUE

/// Whether this job is never dropped for danger
/datum/amas_task/proc/exempt_from_hazards()
	return hazard_exempt

/// Where the work is, for judging whether it is safe
/datum/amas_task/proc/hazard_spot()
	return target

/// The patient this job is for, if it is a medic's job for someone
/datum/amas_task/proc/hazard_patient()
	return null

/// How urgent this job's patient is, an AMAS_URGENCY_ define
/datum/amas_task/proc/patient_urgency()
	return amas_patient_urgency(hazard_patient())

/datum/amas_task/treat_patient/hazard_patient()
	return target

/datum/amas_task/recover_body/hazard_patient()
	return patient

// Answering a report of violence is security's job and is about the danger. A call for a medic is a medic's job like any other.
/datum/amas_task/respond/exempt_from_hazards()
	return kind != AMAS_INCIDENT_CALL_FOR_MEDIC

/datum/amas_task/respond/hazard_spot()
	return patient || target

/datum/amas_task/respond/hazard_patient()
	return patient

/datum/amas_task/respond/patient_urgency()
	// Somebody asked for a medic and nobody has seen how bad it is yet
	if(isnull(patient))
		return kind == AMAS_INCIDENT_CALL_FOR_MEDIC ? AMAS_URGENCY_REVIVABLE : AMAS_URGENCY_ROUTINE
	return ..()

/**
 * How much a patient's condition is worth risking: someone alive and in critical condition the most, a body that can
 * still be brought back less, anyone else and any machine (which waits for Robotics) nothing beyond the ordinary.
 */
/proc/amas_patient_urgency(mob/living/carbon/human/patient)
	if(!istype(patient) || QDELETED(patient) || amas_is_robotic(patient))
		return AMAS_URGENCY_ROUTINE
	if(patient.stat == DEAD)
		return amas_can_revive(patient) ? AMAS_URGENCY_REVIVABLE : AMAS_URGENCY_ROUTINE
	if(patient.stat >= SOFT_CRIT)
		return AMAS_URGENCY_CRITICAL
	return AMAS_URGENCY_ROUTINE

/// How urgent the medic's current job is, after looking after itself first
/datum/amas_brain/proc/medical_urgency()
	var/datum/amas_task/task = current_task
	if(!urgent_medic || isnull(task))
		return AMAS_URGENCY_ROUTINE
	var/urgency = task.patient_urgency()
	if(urgency == AMAS_URGENCY_ROUTINE)
		return urgency
	if(body.health < body.maxHealth * AMAS_MEDIC_SELF_HEALTH)
		return AMAS_URGENCY_ROUTINE
	var/atom/patient = task.hazard_patient()
	if(patient && driven_off_count(patient) >= AMAS_MEDIC_RISK_TRIES)
		return AMAS_URGENCY_ROUTINE
	return urgency

/// The hazards this unit works through right now: what its job always puts up with, and more for a life at stake
/datum/amas_brain/proc/current_hazard_tolerance()
	. = hazard_tolerance
	if(iscyborg(body) && istype(src, /datum/amas_brain/engineering) && !body.on_fire)
		. |= AMAS_HAZARD_FIRE
	switch(medical_urgency())
		if(AMAS_URGENCY_REVIVABLE)
			. |= AMAS_HAZARD_WILDLIFE
		if(AMAS_URGENCY_CRITICAL)
			. |= AMAS_HAZARD_WILDLIFE | AMAS_HAZARD_HOSTILES | AMAS_HAZARD_FIRE

/// How close dangerous wildlife may come before the unit gets away from it. A medic with someone dying in front of it stays until it is right there.
/datum/amas_brain/proc/danger_flee_range()
	if(istype(src, /datum/amas_brain/mining) || istype(src, /datum/amas_brain/security))
		return 2
	return medical_urgency() == AMAS_URGENCY_CRITICAL ? AMAS_URGENT_FLEE_RANGE : AMAS_DANGER_FLEE_RANGE

/// How many times a piece of work drove this unit off lately
/datum/amas_brain/proc/driven_off_count(atom/work)
	var/list/entry = driven_off[REF(work)]
	if(isnull(entry))
		return 0
	if(world.time > entry[2] + AMAS_HAZARD_MEMORY)
		driven_off -= REF(work)
		return 0
	return entry[1]

/// Notes that a piece of work drove this unit off, and returns how long to leave it: longer each time
/datum/amas_brain/proc/note_driven_off(atom/work)
	var/count = driven_off_count(work) + 1
	driven_off[REF(work)] = list(count, world.time)
	return min(AMAS_HAZARD_DEFER_TIME * (2 ** (count - 1)), AMAS_HAZARD_DEFER_MAX)

/**
 * Leaves a job for later because of danger: the work, and the patient if there is one, are left alone for a while,
 * longer each time. A call for a medic goes back on the medical board for whoever is free once the wait is over,
 * since nobody else knows about it.
 */
/datum/amas_brain/proc/set_work_aside(datum/amas_task/task)
	var/atom/work = task.hazard_patient() || task.target
	var/wait = work ? note_driven_off(work) : AMAS_HAZARD_DEFER_TIME
	for(var/atom/thing in list(task.target, task.hazard_patient()))
		skip_until[REF(thing)] = max(skip_until[REF(thing)], world.time + wait)
	var/datum/amas_task/respond/answering = task
	if(istype(answering) && answering.kind == AMAS_INCIDENT_CALL_FOR_MEDIC)
		GLOB.amas.medical_watch.requeue_call(get_turf(answering.hazard_spot()), answering.call_expires_at, world.time + wait)
	return wait

/**
 * Called each think with a current task. Returns TRUE if the unit left its work as too dangerous this tick.
 */
/datum/amas_brain/proc/check_workplace()
	AMAS_CREW_ONLY
	var/datum/amas_task/task = current_task
	if(isnull(task) || task.exempt_from_hazards() || task.ordered || working)
		return FALSE
	if(world.time < hazard_checked_at + AMAS_HAZARD_CHECK_TIME)
		return FALSE
	hazard_checked_at = world.time
	var/turf/work_spot = get_turf(task.hazard_spot())
	if(isnull(work_spot) || work_spot.z != body.z || get_dist(body, work_spot) > AMAS_HAZARD_SIGHT)
		return FALSE
	var/list/hazard = workplace_hazard(work_spot)
	if(isnull(hazard))
		return FALSE
	leave_unsafe_work(hazard[1], hazard[2], hazard[3], hazard[4], hazard[5], hazard[6])
	return TRUE

/**
 * What makes a spot unsafe to work at, as seen from where the body stands, or null if it looks safe. A list of the
 * reason, the words, the turf the trouble is at, a key that stays the same while it is the same trouble, what to
 * call it out loud, and the creature if it is one.
 */
/datum/amas_brain/proc/workplace_hazard(turf/work_spot)
	var/tolerance = current_hazard_tolerance()
	var/turf/here = get_turf(body)
	// The air the body stands in, which it can feel. Only automatons mind it, and nobody stands in it for anyone.
	if(!(tolerance & AMAS_HAZARD_HEAT) && !iscyborg(body))
		var/datum/gas_mixture/air = here?.return_air()
		if(air && air.temperature > AMAS_HAZARD_HEAT_LIMIT)
			return list(AMAS_REASON_HEAT, "The air at [get_area_name(here, TRUE)] is too hot to work in", here, "[AMAS_REASON_HEAT]:[REF(get_area(here))]", null, null)
	// A solar ejection about to burst near the work or near us: an EMP and a blast. Snapshot 189: units worked on beside
	// coronal mass ejections as if they were not there.
	var/obj/effect/cme/bubble = amas_cme_near(work_spot) || amas_cme_near(here)
	if(bubble)
		return list(AMAS_REASON_TOO_DANGEROUS, "A solar ejection near the work at [get_area_name(work_spot, TRUE)]", get_turf(bubble), "[AMAS_REASON_TOO_DANGEROUS]:[REF(bubble)]", "a solar ejection", null)
	// A supermatter crystal coming apart near the work: nobody but the engineers running it goes near.
	// Snapshot 189: roboticists went into a failing engine room to fetch downed units.
	if(!istype(current_task, /datum/amas_task/start_engine))
		var/obj/machinery/power/supermatter_crystal/crystal = amas_failing_crystal_near(work_spot)
		if(crystal)
			return list(AMAS_REASON_TOO_DANGEROUS, "The supermatter is failing near the work at [get_area_name(work_spot, TRUE)]", get_turf(crystal), "[AMAS_REASON_TOO_DANGEROUS]:[REF(crystal)]", "the supermatter", null)
	var/list/seen = view(AMAS_HAZARD_SIGHT, body)
	if(!(work_spot in seen) && get_dist(body, work_spot) > 1)
		return null
	if(!(tolerance & AMAS_HAZARD_FIRE))
		for(var/turf/near in RANGE_TURFS(1, work_spot))
			if(!(near in seen))
				continue
			if(locate(/obj/effect/hotspot) in near)
				return list(AMAS_REASON_FIRE, "Fire at [get_area_name(work_spot, TRUE)]", near, "[AMAS_REASON_FIRE]:[REF(get_area(near))]", null, null)
	if((tolerance & AMAS_HAZARD_CREATURES) == AMAS_HAZARD_CREATURES)
		return null
	// Work close enough to a nest sets it off. Security is told about it, and clears it.
	if(!(tolerance & AMAS_HAZARD_WILDLIFE))
		var/obj/structure/mob_spawner/nest = amas_nest_near(work_spot, seen)
		if(nest)
			SSamas.report_nest(src, nest)
			return list(AMAS_REASON_TOO_DANGEROUS, "A nest near the work at [get_area_name(work_spot, TRUE)]", get_turf(nest), "[AMAS_REASON_TOO_DANGEROUS]:[REF(nest)]", "a nest", null)
	for(var/mob/living/creature in seen)
		if(creature == body || get_dist(creature, work_spot) > AMAS_HAZARD_RADIUS)
			continue
		// A bee near the work gets swatted when it lands, the work goes on
		if(amas_is_swarm_pest(creature) && can_swat(creature))
			continue
		var/kind = amas_is_dangerous_wildlife(creature) ? AMAS_HAZARD_HOSTILES : (amas_is_workplace_hazard(creature) ? AMAS_HAZARD_WILDLIFE : NONE)
		if(kind && !(tolerance & kind))
			var/description = amas_hazard_description(creature)
			return list(AMAS_REASON_TOO_DANGEROUS, "[capitalize(description)] near the work at [get_area_name(work_spot, TRUE)]", get_turf(creature), "[AMAS_REASON_TOO_DANGEROUS]:[REF(creature)]", description, creature)
	return null

/**
 * Whether a creature makes work near it unsafe. Anything out for blood does, and so does wildlife that could do real
 * harm and is not a station animal, even if it has not gone for anyone yet. Nobody repairs a wall next to an idle carp.
 */
/proc/amas_is_workplace_hazard(mob/living/creature)
	if(QDELETED(creature) || creature.stat == DEAD)
		return FALSE
	if(amas_is_dangerous_wildlife(creature))
		return TRUE
	if(!amas_is_wildlife(creature) || amas_is_vermin(creature) || ismonkey(creature) || !isturf(creature.loc))
		return FALSE
	if(creature.has_faction(list(FACTION_NEUTRAL, FACTION_STATION)))
		return FALSE
	return creature.melee_damage_upper >= AMAS_HAZARD_MIN_BITE

/// Drops the current work as too dangerous and keeps away from the spot for a while
/datum/amas_brain/proc/leave_unsafe_work(reason, text, turf/trouble, hazard_key, what, mob/living/creature)
	var/datum/amas_task/task = current_task
	var/wait = set_work_aside(task)
	// The place counts as well as the job: other work in the same room waits too, longer each time the room turns us
	// away. Snapshot 189: a cyborg left a dangerous room, picked the next job in it, and walked back in, over and over.
	var/area/trouble_area = get_area(trouble)
	if(trouble_area)
		wait = max(wait, note_driven_off(trouble_area))
	note_danger(reason, text, trouble, wait)
	announce_hazard(reason, hazard_key, trouble, what)
	if(creature)
		SSamas.report_hazard(src, creature)
	log_activity("Too dangerous: [text]. Leaving [task.describe()] for [DisplayTimeText(wait)].")
	cancel_task(wait)
	// Standing in the trouble: get clear of it, home if home is clear of it too
	if(trouble && get_dist(body, trouble) <= AMAS_HAZARD_RADIUS && !QDELETED(home) && get_dist(home, trouble) > AMAS_HAZARD_RADIUS)
		head_to(home)

/// The line pool for each kind of hazard
/proc/amas_hazard_line_key(reason)
	switch(reason)
		if(AMAS_REASON_FIRE)
			return "unsafe_fire"
		if(AMAS_REASON_HEAT)
			return "unsafe_heat"
	return "unsafe_creature"

/**
 * Says out loud, to whoever is near, that the unit is leaving its work. Once per hazard: the same trouble seen again
 * keeps it quiet for AMAS_HAZARD_QUIET_TIME after it last saw it. It also keeps quiet when another unit nearby just
 * said it about the same kind of trouble. Returns TRUE if it spoke.
 */
/datum/amas_brain/proc/announce_hazard(reason, hazard_key, turf/trouble, what)
	var/same_hazard = hazard_key && hazard_key == last_hazard_key && world.time < last_hazard_at + AMAS_HAZARD_QUIET_TIME
	last_hazard_key = hazard_key
	last_hazard_at = world.time
	if(same_hazard || world.time < next_danger_say || body.stat != STABLE)
		return FALSE
	var/turf/where = trouble || get_turf(body)
	if(SSamas.hazard_just_called(where, reason))
		return FALSE
	next_danger_say = world.time + AMAS_HAZARD_SAY_COOLDOWN
	SSamas.note_hazard_call(where, reason)
	var/list/fill = list("%place%" = get_area_name(where, TRUE))
	if(what)
		fill["%what%"] = what
		fill["%What%"] = capitalize(what)
	body.say(amas_line(amas_hazard_line_key(reason), fill))
	return TRUE

/datum/controller/subsystem/amas
	/// Where units said lately that a place is too dangerous: lists of the turf, the reason and when
	var/list/hazard_calls = list()

/// Whether a unit near this spot just said the same kind of thing about it, so another unit can keep quiet
/datum/controller/subsystem/amas/proc/hazard_just_called(turf/where, reason)
	for(var/list/hazard_call as anything in hazard_calls.Copy())
		if(world.time > hazard_call[3] + AMAS_HAZARD_CHORUS_TIME)
			hazard_calls -= list(hazard_call)
			continue
		var/turf/there = hazard_call[1]
		if(hazard_call[2] == reason && there?.z == where.z && get_dist(there, where) <= AMAS_HAZARD_CHORUS_RANGE)
			return TRUE
	return FALSE

/datum/controller/subsystem/amas/proc/note_hazard_call(turf/where, reason)
	hazard_calls += list(list(where, reason, world.time))

/// Remembers a dangerous spot to keep away from
/datum/amas_brain/proc/note_danger(reason, text, turf/trouble, wait = AMAS_HAZARD_DEFER_TIME)
	danger_reason = reason
	danger_text = text
	danger_spot = trouble
	// Fire and heat fill a room, so the whole room is kept away from, not just the spot
	danger_area = (reason == AMAS_REASON_FIRE || reason == AMAS_REASON_HEAT) ? get_area(trouble) : null
	danger_until = world.time + wait

/// Whether a spot is near somewhere this unit is keeping away from right now
/datum/amas_brain/proc/in_danger_zone(atom/spot)
	// A creature reported near there and not yet dealt with keeps everyone who does not fight creatures away
	if(!(hazard_tolerance & AMAS_HAZARD_CREATURES) && SSamas.hazard_reported_near(spot))
		return TRUE
	if(world.time >= danger_until || isnull(danger_spot))
		return FALSE
	var/turf/there = get_turf(spot)
	if(danger_area && get_area(there) == danger_area)
		return TRUE
	return there?.z == danger_spot.z && get_dist(there, danger_spot) <= AMAS_HAZARD_RADIUS

// Running from trouble leaves the work behind for a while, so the unit does not walk straight back into it
/datum/amas_brain/give_task(datum/amas_task/task, ordered = FALSE)
	var/datum/amas_task/was_doing = current_task
	var/atom/work = was_doing?.target
	var/routine = was_doing && !was_doing.exempt_from_hazards() && !was_doing.ordered
	var/datum/amas_task/flee/flee = task
	var/mob/living/threat = istype(flee) ? flee.threat_ref?.resolve() : null
	// Noted before the old job is gone: what it was for, and how often it has been driven off it
	if(routine && threat && work)
		set_work_aside(was_doing)
	. = ..()
	if(!routine || isnull(threat))
		return
	note_danger(AMAS_REASON_TOO_DANGEROUS, "[capitalize(threat.name)] at [get_area_name(threat, TRUE)]", get_turf(threat))
	// Crew: the creature we ran from gets reported to security
	if(is_crew() && amas_is_wildlife(threat) && !(hazard_tolerance & AMAS_HAZARD_CREATURES))
		SSamas.report_hazard(src, threat)


/// A sighting identifies the species, not the private name of a monster.
/proc/amas_hazard_description(mob/living/creature)
	var/datum/amas_monster/monster = amas_monster_of(creature)
	return monster ? "\a [LOWER_TEXT(monster.name)]" : amas_spoken_name(creature)

/// A supermatter crystal close to this spot that is losing integrity, or null
/proc/amas_failing_crystal_near(turf/spot)
	for(var/obj/machinery/power/supermatter_crystal/crystal as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
		if(crystal.z != spot.z || get_dist(crystal, spot) > AMAS_FAILING_CRYSTAL_RANGE)
			continue
		if(crystal.get_integrity_percent() < AMAS_FAILING_CRYSTAL_INTEGRITY)
			return crystal
	return null

/datum/controller/subsystem/amas
	/// Solar ejections waiting to burst on the station
	var/list/obj/effect/cme/cme_bubbles = list()

/obj/effect/cme/Initialize(mapload)
	. = ..()
	SSamas.cme_bubbles += src

/obj/effect/cme/Destroy()
	SSamas.cme_bubbles -= src
	return ..()

/// A solar ejection whose heavy burst would reach this spot, or null
/proc/amas_cme_near(turf/spot)
	if(isnull(spot))
		return null
	for(var/obj/effect/cme/bubble as anything in SSamas.cme_bubbles)
		if(bubble.z == spot.z && get_dist(bubble, spot) <= bubble.cme_heavy_range_upper + 1)
			return bubble
	return null
