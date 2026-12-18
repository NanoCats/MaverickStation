/**
 * Knowing when a job is not worth the risk.
 *
 * A person sent to mop a floor does not mop it while a carp circles them or the room is on fire. They leave it, find
 * something else to do or wait somewhere safe, and come back later to see if it has cleared. Units do the same.
 *
 * A unit only judges what it can see: once it gets within sight of its work, it looks the place over every couple of
 * seconds. A creature out for blood near the work, fire there, or air too hot to stand in makes the work unsafe. The
 * unit drops it, leaves that spot alone for AMAS_HAZARD_DEFER_TIME, says once that it is too dangerous, and looks for
 * other work. When the wait is over, it may pick the work again and look again.
 *
 * Running from a creature or a monster counts too: the work it was doing when it ran is left alone for a while, so it
 * does not walk straight back into the same trouble.
 *
 * Each kind of unit puts up with what its job is about. Security fights creatures. Miners already deal with fauna in
 * their own way. Cyborgs do not mind heat. Jobs that are about the danger itself, like running or fighting, are never
 * dropped for it.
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
	/// Why, as one of the AMAS_REASON_ reasons
	var/danger_reason
	/// Why, in plain words
	var/danger_text
	/// When it may say aloud again that a place is too dangerous
	var/next_danger_say = 0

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

/datum/amas_task/respond
	hazard_exempt = TRUE

/datum/amas_task/recharge
	hazard_exempt = TRUE

/datum/amas_task/regear
	hazard_exempt = TRUE

/datum/amas_task/move_to
	hazard_exempt = TRUE

/**
 * Called each think with a current task. Returns TRUE if the unit left its work as too dangerous this tick.
 */
/datum/amas_brain/proc/check_workplace()
	var/datum/amas_task/task = current_task
	if(isnull(task) || task.hazard_exempt || task.ordered || working)
		return FALSE
	if(world.time < hazard_checked_at + AMAS_HAZARD_CHECK_TIME)
		return FALSE
	hazard_checked_at = world.time
	var/turf/work_spot = get_turf(task.target)
	if(isnull(work_spot) || work_spot.z != body.z || get_dist(body, work_spot) > AMAS_HAZARD_SIGHT)
		return FALSE
	var/list/hazard = workplace_hazard(work_spot)
	if(isnull(hazard))
		return FALSE
	leave_unsafe_work(hazard[1], hazard[2], hazard[3])
	return TRUE

/**
 * What makes a spot unsafe to work at, as seen from where the body stands: a list of the reason, the words and the
 * turf the trouble is at, or null if it looks safe.
 */
/datum/amas_brain/proc/workplace_hazard(turf/work_spot)
	var/turf/here = get_turf(body)
	// The air the body stands in, which it can feel. Only automatons mind it.
	if(!(hazard_tolerance & AMAS_HAZARD_HEAT) && !iscyborg(body))
		var/datum/gas_mixture/air = here?.return_air()
		if(air && air.temperature > AMAS_HAZARD_HEAT_LIMIT)
			return list(AMAS_REASON_HEAT, "The air at [get_area_name(here, TRUE)] is too hot to work in", here)
	var/list/seen = view(AMAS_HAZARD_SIGHT, body)
	if(!(work_spot in seen) && get_dist(body, work_spot) > 1)
		return null
	if(!(hazard_tolerance & AMAS_HAZARD_FIRE))
		for(var/turf/near in RANGE_TURFS(1, work_spot))
			if(!(near in seen))
				continue
			if(locate(/obj/effect/hotspot) in near)
				return list(AMAS_REASON_FIRE, "Fire at [get_area_name(work_spot, TRUE)]", near)
	if(!(hazard_tolerance & AMAS_HAZARD_CREATURES))
		for(var/mob/living/creature in seen)
			if(creature == body || get_dist(creature, work_spot) > AMAS_HAZARD_RADIUS)
				continue
			if(amas_is_workplace_hazard(creature))
				return list(AMAS_REASON_TOO_DANGEROUS, "[capitalize(creature.name)] near the work at [get_area_name(work_spot, TRUE)]", get_turf(creature))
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
/datum/amas_brain/proc/leave_unsafe_work(reason, text, turf/trouble)
	var/datum/amas_task/task = current_task
	note_danger(reason, text, trouble)
	if(world.time >= next_danger_say && body.stat == STABLE)
		next_danger_say = world.time + AMAS_HAZARD_SAY_COOLDOWN
		body.say("Too dangerous to work here. Standing by.")
	log_activity("Too dangerous: [text]. Leaving [task.describe()] for [DisplayTimeText(AMAS_HAZARD_DEFER_TIME)].")
	var/atom/work = task.target
	if(work)
		skip_until[REF(work)] = max(skip_until[REF(work)], world.time + AMAS_HAZARD_DEFER_TIME)
	cancel_task(AMAS_HAZARD_DEFER_TIME)
	// Standing in the trouble: get clear of it, home if home is clear of it too
	if(trouble && get_dist(body, trouble) <= AMAS_HAZARD_RADIUS && !QDELETED(home) && get_dist(home, trouble) > AMAS_HAZARD_RADIUS)
		head_to(home)

/// Remembers a dangerous spot to keep away from
/datum/amas_brain/proc/note_danger(reason, text, turf/trouble)
	danger_reason = reason
	danger_text = text
	danger_spot = trouble
	danger_until = world.time + AMAS_HAZARD_DEFER_TIME

/// Whether a spot is near somewhere this unit is keeping away from right now
/datum/amas_brain/proc/in_danger_zone(atom/spot)
	if(world.time >= danger_until || isnull(danger_spot))
		return FALSE
	var/turf/there = get_turf(spot)
	return there?.z == danger_spot.z && get_dist(there, danger_spot) <= AMAS_HAZARD_RADIUS

// Running from trouble leaves the work behind for a while, so the unit does not walk straight back into it
/datum/amas_brain/give_task(datum/amas_task/task, ordered = FALSE)
	var/datum/amas_task/was_doing = current_task
	var/atom/work = was_doing?.target
	var/routine = was_doing && !was_doing.hazard_exempt && !was_doing.ordered
	. = ..()
	var/datum/amas_task/flee/flee = task
	if(!routine || !istype(flee))
		return
	var/mob/living/threat = flee.threat_ref?.resolve()
	if(isnull(threat))
		return
	note_danger(AMAS_REASON_TOO_DANGEROUS, "[capitalize(threat.name)] at [get_area_name(threat, TRUE)]", get_turf(threat))
	if(work)
		skip_until[REF(work)] = max(skip_until[REF(work)], world.time + AMAS_HAZARD_DEFER_TIME)

