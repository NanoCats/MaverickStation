/**
 * Creature nests in maintenance, from the decay subsystem: sticky cobwebs that let out giant spiders, bloody bushes,
 * beehives. A nest lets out a creature whenever someone walks near it, and a new one each time one of its creatures
 * dies, so killing the creatures alone never ends it. Leadership wants these in the round, as things to fight.
 *
 * Crew keep their work away from a nest they see, and tell security once. Officers who see a nest, or hear of one with
 * nothing else to do, shoot it from range until it is gone. Shots do not set it off the way a blow does.
 */
/datum/controller/subsystem/amas
	/// Nests crew told security about, as weakrefs, until they are gone
	var/list/reported_nests = list()

/// A worker tells security about a nest at its work, once per nest
/datum/controller/subsystem/amas/proc/report_nest(datum/amas_brain/witness, obj/structure/mob_spawner/nest)
	var/datum/weakref/nest_ref = WEAKREF(nest)
	if(nest_ref in reported_nests)
		return FALSE
	reported_nests += nest_ref
	var/place = get_area_name(nest, TRUE)
	// A rat nest is the janitors' job (Aeri, Dec 31), so it goes out on the service channel
	if(amas_is_vermin_nest(nest))
		dispatch_radio(witness.body, witness.amas_line("rat_nest_report", list("%place%" = place)), RADIO_CHANNEL_SERVICE)
		witness.log_activity("Reported a rat nest in [place] to the janitors.")
		return TRUE
	dispatch_radio(witness.body, witness.amas_line("nest_report", list("%place%" = place)), RADIO_CHANNEL_SECURITY)
	witness.log_activity("Reported a nest in [place] to security.")
	log_game("AMAS: [witness.body.real_name] reported [nest] at [AREACOORD(nest)] to security.")
	return TRUE

/// Nests crew reported that are still there
/datum/controller/subsystem/amas/proc/open_nests()
	. = list()
	for(var/datum/weakref/nest_ref as anything in reported_nests.Copy())
		var/obj/structure/mob_spawner/nest = nest_ref.resolve()
		if(QDELETED(nest))
			reported_nests -= nest_ref
			continue
		. += nest

/// A nest by a piece of work, as one of the hazards that makes the work unsafe: the work is close enough to set it off
/proc/amas_nest_near(turf/work_spot, list/seen)
	for(var/obj/structure/mob_spawner/nest in seen)
		if(get_dist(nest, work_spot) <= nest.trigger_range)
			return nest
	return null

/// The nest an officer should clear next: one in sight first, else the closest one crew reported that we can reach
/datum/amas_brain/security/proc/nest_to_clear()
	for(var/obj/structure/mob_spawner/nest in view(AMAS_WITNESS_RANGE, body))
		if(skip_until[REF(nest)] <= world.time)
			return nest
	var/obj/structure/mob_spawner/best
	for(var/obj/structure/mob_spawner/nest as anything in SSamas.open_nests())
		// Reported rat nests are the janitors'
		if(amas_is_vermin_nest(nest) || nest.z != body.z || skip_until[REF(nest)] > world.time || !is_reachable(nest))
			continue
		if(isnull(best) || get_dist(body, nest) < get_dist(body, best))
			best = nest
	return best

/// Starts clearing a nest. Returns TRUE if we took it on.
/datum/amas_brain/security/proc/check_nests()
	if(current_task && !istype(current_task, /datum/amas_task/patrol))
		return FALSE
	var/obj/item/gun/gun = get_gun(TRUE)
	if(!gun?.can_shoot())
		return FALSE
	var/obj/structure/mob_spawner/nest = nest_to_clear()
	if(isnull(nest))
		return FALSE
	var/datum/amas_task/clear_nest/clear = new(src)
	clear.target = nest
	give_task(clear)
	log_activity("Going to clear [nest] in [get_area_name(nest, TRUE)].")
	return TRUE

/**
 * Shooting a nest until it is gone. From range where we have a clear shot, since a blow sets it off and a shot does not.
 */
/datum/amas_task/clear_nest
	name = "Clearing a nest"
	continuous = TRUE
	hazard_exempt = TRUE
	/// Shots spent on it so far
	var/shots = 0

/datum/amas_task/clear_nest/pick_target()
	return FALSE

/datum/amas_task/clear_nest/describe()
	return "clearing [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/clear_nest/still_needed()
	if(QDELETED(target))
		return FALSE
	if(shots >= AMAS_NEST_SHOT_BUDGET)
		brain.skip_until[REF(target)] = world.time + AMAS_CULL_GIVE_UP_TIME
		brain.log_activity("Spent [shots] shots on [target] and it is still there. Leaving it for [DisplayTimeText(AMAS_CULL_GIVE_UP_TIME)].")
		return FALSE
	return TRUE

/datum/amas_task/clear_nest/on_end(mob/living/worker)
	if(QDELETED(target) && !QDELETED(worker)) // a unit deleted mid-task says nothing
		brain.log_activity("Cleared the nest.")
		SSamas.dispatch_radio(worker, brain.amas_line("nest_cleared", list("%place%" = get_area_name(worker, TRUE))), RADIO_CHANNEL_SECURITY)

/datum/amas_task/clear_nest/act_from_range(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	// Anything out of the nest and after us comes first
	var/mob/living/menace = officer.closest_dangerous_wildlife(AMAS_SEC_CREATURE_CLOSE_RANGE, ignore_weak = TRUE, loose_counts = TRUE)
	if(menace)
		officer.check_wildlife(menace)
		return TRUE
	if(!(target in view(AMAS_WITNESS_RANGE, worker)) || !amas_clear_shot(worker, target))
		return FALSE
	var/obj/item/gun/gun = officer.get_gun(TRUE)
	if(!gun?.can_shoot())
		return FALSE
	officer.stop_moving()
	if(officer.shoot_with(gun, target, "(AMAS security, clearing a nest)"))
		shots++
	return TRUE

/datum/amas_task/clear_nest/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/obj/item/gun/gun = officer.get_gun(TRUE)
	if(officer.shoot_with(gun, target, "(AMAS security, clearing a nest)"))
		shots++
