/**
 * Getting dressed again. A unit that had its clothes and gear taken off while it could not stop it, like a unit on the
 * operating table, remembers what came off and where it went. Once nobody is working on it any more (it is up on its
 * feet, off the table, and no surgery is open on it) it picks its things back up, puts them on, and goes back to work.
 * Only things left on the floor nearby count. Whatever someone walked off with stays gone.
 */
/datum/amas_brain
	/// What was taken off us, as weakrefs to the slot each was worn in
	var/list/stripped_gear = list()
	/// When something was last taken off us, so we wait for the job to be over before dressing
	var/last_stripped_at = 0

/// Notes an item someone is taking off us, to put it back on later. Called from the strip signal, so it must not sleep.
/datum/amas_brain/proc/remember_stripped(obj/item/item)
	if(!ishuman(body) || isnull(item) || (item.item_flags & ABSTRACT))
		return
	var/slot = body.get_slot_by_item(item)
	if(!slot || (slot & ITEM_SLOT_HANDS))
		return
	stripped_gear[WEAKREF(item)] = slot
	last_stripped_at = world.time

/// Whether anyone is still working on us: lying down, strapped to something, or with surgery open
/datum/amas_brain/proc/being_worked_on()
	if(body.body_position == LYING_DOWN || body.buckled || body.incapacitated)
		return TRUE
	var/mob/living/carbon/patient = body
	if(istype(patient))
		for(var/obj/item/bodypart/limb as anything in patient.bodyparts)
			if(limb.surgery_state & ~SURGERY_PLASTIC_APPLIED)
				return TRUE
	return istype(current_task, /datum/amas_task/seek_repair) || istype(current_task, /datum/amas_task/report_for_repairs)

/// The next taken item lying close enough to fetch, forgetting the ones that are gone, worn again or out of reach
/datum/amas_brain/proc/next_stripped_item()
	for(var/datum/weakref/item_ref as anything in stripped_gear)
		var/obj/item/item = item_ref.resolve()
		if(QDELETED(item) || item.loc == body || !isturf(item.loc) || item.z != body.z || get_dist(body, item) > AMAS_REGEAR_RANGE || !is_reachable(get_turf(item)))
			stripped_gear -= item_ref
			continue
		return item
	return null

/// Once the job on us is done, sends us to pick our things back up, one piece a task. Returns TRUE while we are on it.
/datum/amas_brain/proc/check_regear()
	if(istype(current_task, /datum/amas_task/regear))
		return TRUE
	if(current_task && !istype(current_task, /datum/amas_task/patrol))
		return FALSE
	if(!length(stripped_gear) || current_task?.ordered || world.time < last_stripped_at + AMAS_REGEAR_DELAY || being_worked_on())
		return FALSE
	var/obj/item/item = next_stripped_item()
	if(isnull(item))
		return FALSE
	var/datum/amas_task/regear/regear = new(src)
	regear.target = item
	log_activity("Getting my things back on.")
	give_task(regear)
	return TRUE

/// Picks a piece of our own kit up off the floor and puts it back on
/datum/amas_task/regear
	name = "Getting dressed"

/datum/amas_task/regear/pick_target()
	return FALSE

/datum/amas_task/regear/still_needed()
	var/obj/item/item = target
	return !QDELETED(item) && isturf(item.loc) && get_dist(brain.body, item) <= AMAS_REGEAR_RANGE + 2

/datum/amas_task/regear/do_job(mob/living/worker)
	var/obj/item/item = target
	var/datum/weakref/item_ref = WEAKREF(item)
	var/slot = brain.stripped_gear[item_ref]
	brain.stripped_gear -= item_ref
	if(!brain.free_a_hand() || !worker.put_in_hands(item))
		return
	var/mob/living/carbon/human/person = worker
	if(slot && istype(person) && person.equip_to_slot_if_possible(item, slot, disable_warning = TRUE))
		brain.log_activity("Put [item] back on.")
	else if(istype(person) && person.back?.atom_storage?.attempt_insert(item, person, messages = FALSE))
		brain.log_activity("Packed [item] away.")
	else
		brain.log_activity("Picked [item] back up.")

/datum/amas_task/regear/describe()
	return "picking [target] back up"
