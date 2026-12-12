/**
 * Contraband left lying around.
 *
 * An officer who spots contraband nobody is standing by picks it up and takes it to the evidence locker. That is
 * anything the game marks as contraband (black market goods, contraband from vendors and crates), emags, tank bombs,
 * and weapons that need a permit left in a hallway, maintenance or a public room. Things in security are the warden's.
 * At red alert and up, contraband is ignored.
 */

/// Public places where a weapon lying around counts as unattended contraband
GLOBAL_LIST_INIT(amas_public_areas, typecacheof(list(
	/area/station/hallway,
	/area/station/maintenance,
	/area/station/commons,
)))

/// Whether an item lying here is contraband an officer should take in
/proc/amas_is_loose_contraband(obj/item/item)
	if(!isturf(item.loc) || item.anchored)
		return FALSE
	var/area/place = get_area(item)
	if(istype(place, /area/station/security) || SSamas.is_turned_in(item))
		return FALSE
	if(HAS_TRAIT(item, TRAIT_CONTRABAND) || istype(item, /obj/item/card/emag) || istype(item, /obj/item/transfer_valve))
		return TRUE
	return (item.item_flags & NEEDS_PERMIT) && is_type_in_typecache(place, GLOB.amas_public_areas)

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
	if(!ishuman(officer.body) || officer.handing_off || amas_weapons_free())
		return FALSE
	if(length(officer.seized_items()))
		target = officer.find_evidence_locker()
		carrying = TRUE
		return !isnull(target)
	if(isnull(officer.find_evidence_locker()))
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
	var/mob/living/carbon/human/officer_body = worker
	if(!worker.put_in_hands(item) && !officer_body.back?.atom_storage?.attempt_insert(item, worker, override = TRUE))
		officer.give_up(item, hopeless = TRUE)
		return
	officer.seized += WEAKREF(item)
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
