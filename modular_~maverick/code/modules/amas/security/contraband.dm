/**
 * Contraband left lying around.
 *
 * An officer who spots contraband nobody is standing by picks it up and takes it to the evidence locker: anything the
 * game marks as contraband, emags, bombs, grenades, and any gun or weapon that needs a permit. A tank bomb gets its
 * trigger and tanks taken off first, so it cannot go off. Things where they belong are left alone: anything in security,
 * bombs and grenades in science, chem grenades and medical guns in medbay, mining tools in cargo and mining, guns in a
 * head's office, and the bar's shotgun in the bar. At red alert and up, contraband is ignored.
 */

/// Guns that cannot hurt anyone, so nobody takes them in
/datum/amas_globals/var/list/harmless_guns

/// Whether an item is where it belongs, like a bomb in science, so officers leave it alone
/proc/amas_belongs_here(obj/item/item, area/place)
	if(istype(place, /area/station/security))
		return TRUE
	if(istype(place, /area/station/science))
		return istype(item, /obj/item/transfer_valve) || istype(item, /obj/item/grenade)
	if(istype(place, /area/station/medical))
		return istype(item, /obj/item/grenade/chem_grenade) || istype(item, /obj/item/gun/syringe) || istype(item, /obj/item/gun/medbeam)
	if(istype(place, /area/station/cargo) || istype(place, /area/mine) || istype(place, /area/lavaland) || istype(place, /area/icemoon) || istype(place, /area/shuttle/mining))
		return is_type_in_typecache(item, GLOB.amas.tool_weapons)
	if(istype(place, /area/station/command/heads_quarters))
		return istype(item, /obj/item/gun)
	if(istype(place, /area/station/service/bar))
		return istype(item, /obj/item/gun/ballistic/shotgun/doublebarrel)
	return FALSE

/// Whether an item lying here is contraband an officer should take in
/proc/amas_is_loose_contraband(obj/item/item)
	if(!isturf(item.loc) || item.anchored || SSamas.is_turned_in(item))
		return FALSE
	if(amas_belongs_here(item, get_area(item)))
		return FALSE
	if(istype(item, /obj/item/grenade))
		var/obj/item/grenade/grenade = item
		return !grenade.active
	if(istype(item, /obj/item/transfer_valve))
		var/obj/item/transfer_valve/valve = item
		return !(valve.valve_open && valve.tank_one && valve.tank_two)
	if(HAS_TRAIT(item, TRAIT_CONTRABAND) || istype(item, /obj/item/card/emag))
		return TRUE
	if(istype(item, /obj/item/gun))
		return !is_type_in_typecache(item, GLOB.amas.harmless_guns)
	return !!(item.item_flags & NEEDS_PERMIT)

/// Takes the trigger and the tanks off a tank bomb so it cannot go off. Returns the trigger, if it had one.
/proc/amas_disarm_transfer_valve(obj/item/transfer_valve/valve)
	var/obj/item/assembly/trigger = valve.attached_device
	if(trigger)
		trigger.on_detach()
		valve.attached_device = null
	valve.split_gases()
	valve.valve_open = FALSE
	for(var/obj/item/tank/tank in list(valve.tank_one, valve.tank_two))
		tank.forceMove(valve.drop_location())
	valve.update_appearance()
	return trigger

/// Whether anyone alive stands close enough to an item for it to be theirs
/proc/amas_is_attended(obj/item/item)
	for(var/mob/living/person in range(AMAS_UNATTENDED_RANGE, item))
		if(person.stat != DEAD && !SSamas.brain_of(person))
			return TRUE
	return FALSE

/datum/amas_brain/security
	/// Contraband we picked up and still have to take to evidence, as weakrefs
	var/list/seized = list()

/// The contraband we carry for evidence, pruning anything we no longer have
/datum/amas_brain/security/proc/seized_items()
	var/list/items = list()
	for(var/datum/weakref/item_ref as anything in seized.Copy())
		var/obj/item/item = item_ref.resolve()
		if(QDELETED(item) || !(item in body.get_all_contents()))
			seized -= item_ref
			continue
		items += item
	return items

/// Picks an item up into a hand or the backpack. Returns TRUE if we have it.
/datum/amas_brain/security/proc/take_item(obj/item/item)
	if(body.put_in_hands(item))
		return TRUE
	var/mob/living/carbon/human/human_body = body
	return !!human_body.back?.atom_storage?.attempt_insert(item, body, override = TRUE)

/// The nearest evidence locker we can open on our level, or any other security locker if there is none
/datum/amas_brain/security/proc/find_evidence_locker()
	var/obj/structure/closet/secure_closet/best
	var/best_is_evidence = FALSE
	for(var/area/station/security/place in GLOB.areas)
		for(var/turf/spot as anything in place.get_turfs_by_zlevel(body.z))
			for(var/obj/structure/closet/secure_closet/locker in spot)
				if(locker.broken || istype(locker, /obj/structure/closet/secure_closet/brig) || (locker.locked && locker.id_card) || !is_reachable(locker))
					continue
				var/is_evidence = istype(locker, /obj/structure/closet/secure_closet/evidence)
				if(best_is_evidence && !is_evidence)
					continue
				if(isnull(best) || (is_evidence && !best_is_evidence) || get_dist(body, locker) < get_dist(body, best))
					best = locker
					best_is_evidence = is_evidence
	return best

/**
 * Picks up unattended contraband an officer can see, then takes it to the evidence locker.
 */
/datum/amas_task/seize_contraband
	name = "Taking contraband to evidence"
	continuous = TRUE
	/// Set once the contraband is in hand and we head for the locker
	var/carrying = FALSE

/datum/amas_task/seize_contraband/pick_target()
	var/datum/amas_brain/security/officer = brain
	if(officer.handing_off || amas_weapons_free())
		return FALSE
	// Evidence we carry from an arrest goes in, cyborg or not. Only a person goes picking up more.
	if(length(officer.seized_items()))
		target = officer.find_evidence_locker()
		carrying = TRUE
		return !isnull(target)
	if(!ishuman(officer.body) || isnull(officer.find_evidence_locker()))
		return FALSE
	var/closest_distance = INFINITY
	for(var/obj/item/item in view(AMAS_WITNESS_RANGE, officer.body))
		if(!amas_is_loose_contraband(item) || amas_is_attended(item) || !officer.is_reachable(item))
			continue
		var/distance = get_dist(officer.body, item)
		if(distance < closest_distance)
			closest_distance = distance
			target = item
	return !isnull(target)

/datum/amas_task/seize_contraband/still_needed()
	var/datum/amas_brain/security/officer = brain
	if(QDELETED(target) || amas_weapons_free())
		return FALSE
	if(carrying)
		return length(officer.seized_items())
	var/obj/item/item = target
	return amas_is_loose_contraband(item) && !amas_is_attended(item)

/datum/amas_task/seize_contraband/describe()
	if(carrying)
		return "taking contraband to evidence in [get_area_name(target, TRUE)]"
	return "picking up [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/seize_contraband/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	if(carrying)
		stow(worker)
		return
	var/obj/item/item = target
	var/list/to_take = list(item)
	if(istype(item, /obj/item/transfer_valve))
		var/obj/item/trigger = amas_disarm_transfer_valve(item)
		worker.visible_message(span_notice("[worker] takes the tanks and the trigger off [item]."))
		officer.log_activity("Disarmed [item] at [get_area_name(worker, TRUE)].")
		if(trigger)
			to_take += trigger
	for(var/obj/item/taking as anything in to_take)
		if(!officer.take_item(taking))
			if(taking == item)
				officer.give_up(item, hopeless = TRUE)
				return
			continue
		officer.seized += WEAKREF(taking)
	worker.visible_message(span_notice("[worker] picks up [item] and bags it as evidence."))
	officer.log_activity("Picked up [item] at [get_area_name(worker, TRUE)] for evidence.")
	var/obj/structure/closet/secure_closet/locker = officer.find_evidence_locker()
	if(isnull(locker))
		return
	target = locker
	carrying = TRUE

/// Puts what we carry in the locker and locks it again
/datum/amas_task/seize_contraband/proc/stow(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/obj/structure/closet/secure_closet/locker = target
	var/was_locked = locker.locked
	if(was_locked)
		locker.togglelock(worker, silent = TRUE)
		if(locker.locked)
			officer.give_up(locker, hopeless = TRUE)
			return
	if(!locker.opened && !locker.open(worker))
		officer.give_up(locker, hopeless = TRUE)
		return
	var/turf/spot = get_turf(locker)
	var/list/names = list()
	for(var/obj/item/item as anything in officer.seized_items())
		if(officer.hand_over(item, spot))
			names += "\a [item]"
	officer.seized.Cut()
	locker.close(worker)
	if(was_locked && !locker.opened)
		locker.togglelock(worker, silent = TRUE)
	if(length(names))
		officer.log_activity("Put [english_list(names)] in [locker] in [get_area_name(locker, TRUE)] as evidence.")

/datum/amas_globals/New()
	. = ..()
	harmless_guns = typecacheof(list(
	/obj/item/gun/ballistic/automatic/pistol/toy,
	/obj/item/gun/ballistic/automatic/toy,
	/obj/item/gun/ballistic/shotgun/toy,
	/obj/item/gun/energy/laser/bluetag,
	/obj/item/gun/energy/laser/redtag,
))
