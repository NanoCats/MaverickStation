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
	if(!slot)
		return
	// A held tool is ours too: we pick it up and pack it, with no slot to put it back in
	stripped_gear[WEAKREF(item)] = (slot & ITEM_SLOT_HANDS) ? 0 : slot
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
		// Gone, back on us, or taken by someone else: forget it
		if(QDELETED(item) || item.loc == body || ismob(item.loc) || !isturf(item.loc))
			stripped_gear -= item_ref
			continue
		// Set down on a table still counts. Only out of reach for now: we keep it in mind for later.
		// Snapshot 191: units stopped caring about their things the moment those were off them.
		var/turf/spot = get_turf(item)
		if(spot.z != body.z || get_dist(body, spot) > AMAS_REGEAR_RANGE || !is_reachable(spot))
			continue
		return item
	return null

/// Once the job on us is done, sends us to pick our things back up, one piece a task. Returns TRUE while we are on it.
/datum/amas_brain/proc/check_regear(urgent = FALSE)
	if(istype(current_task, /datum/amas_task/regear))
		return !urgent
	// Ahead of other work for anything taken off us that lies close by, never in place of a fight or an order.
	// Snapshot 189: repaired units got up and went straight back to work, leaving their kit on the floor in Robotics.
	if(urgent)
		if(!length(stripped_gear) || current_task?.ordered || amas_is_combat_task(current_task) || closest_hostile())
			return FALSE
	else if(current_task && !istype(current_task, /datum/amas_task/patrol))
		return FALSE
	if(current_task?.ordered || world.time < last_stripped_at + AMAS_REGEAR_DELAY || being_worked_on())
		return FALSE
	if(!length(stripped_gear))
		return check_redress()
	var/obj/item/item = next_stripped_item()
	if(isnull(item))
		return check_redress()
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

/**
 * New clothes when the old ones are gone for good: stolen, burned off, or left somewhere we cannot get back to. Snapshot 93:
 * units stripped by thieves or fire walked around naked for the rest of the round. A unit missing the jumpsuit or shoes its
 * job comes with takes a fresh set from the nearest wardrobe vendor that has some, the way crew restock at a drobe.
 */
/datum/amas_brain
	/// When we may next look for clothes after finding nowhere to get them
	var/next_redress_at = 0

/// The slots our job dresses us in that are empty now, as a list of slot = the item type the job's outfit puts there
/datum/amas_brain/proc/missing_clothes()
	. = list()
	var/mob/living/carbon/human/person = body
	if(!istype(person) || isnull(job?.outfit))
		return
	var/datum/outfit/outfit = job.outfit
	// A slot our MODsuit has a part for is the suit's, even with the part pulled in. Soak 13: atmos techs, whose built-in
	// suit replaced their shoes, went for new shoes the first time the boots retracted.
	var/suit_slots = NONE
	var/obj/item/mod/control/suit = person.back
	if(istype(suit))
		for(var/obj/item/part as anything in suit.get_parts())
			suit_slots |= part.slot_flags
	var/uniform = initial(outfit.uniform)
	if(uniform && isnull(person.w_uniform) && !(suit_slots & ITEM_SLOT_ICLOTHING))
		.["[ITEM_SLOT_ICLOTHING]"] = uniform
	var/shoes = initial(outfit.shoes)
	if(shoes && isnull(person.shoes) && person.num_legs >= 2 && !(suit_slots & ITEM_SLOT_FEET))
		.["[ITEM_SLOT_FEET]"] = shoes

/// Sends us to a wardrobe vendor when our clothes are gone. Returns TRUE if it gave us the task.
/datum/amas_brain/proc/check_redress()
	if(world.time < next_redress_at || istype(current_task, /datum/amas_task/redress) || !can_work())
		return FALSE
	var/list/missing = missing_clothes()
	if(!length(missing))
		return FALSE
	var/obj/machinery/vending/vendor = find_clothes_vendor(missing)
	if(isnull(vendor))
		next_redress_at = world.time + AMAS_REDRESS_RETRY
		return FALSE
	var/datum/amas_task/redress/redress = new(src)
	redress.target = vendor
	log_activity("Lost my clothes. Getting a fresh set from [vendor].")
	give_task(redress)
	return TRUE

/// The closest working wardrobe vendor on our level we can walk to that stocks something for one of the missing slots
/datum/amas_brain/proc/find_clothes_vendor(list/missing)
	var/list/candidates = list()
	for(var/obj/machinery/vending/vendor as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/vending))
		if(vendor.z != body.z || !vendor.is_operational || !is_type_in_list(vendor, GLOB.amas.clothes_vendors))
			continue
		for(var/slot in missing)
			if(amas_vendor_clothes(vendor, text2num(slot), missing[slot]))
				candidates[vendor] = get_dist(body, vendor)
				break
	sortTim(candidates, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)
	var/tries = 0
	for(var/obj/machinery/vending/vendor as anything in candidates)
		if(++tries > 5)
			break
		if(is_reachable(vendor))
			return vendor
	return null

/// The vending machines that sell clothes
/datum/amas_globals/var/list/clothes_vendors = list(/obj/machinery/vending/wardrobe, /obj/machinery/vending/clothing, /obj/machinery/vending/autodrobe)

/// A vendor's stock record for a slot: the exact item the job wears if it has it, or else anything worn there
/proc/amas_vendor_clothes(obj/machinery/vending/vendor, slot, preferred_type)
	var/datum/data/vending_product/exact = amas_vendor_stock(vendor, preferred_type)
	if(exact)
		return exact
	var/base_type = slot == ITEM_SLOT_ICLOTHING ? /obj/item/clothing/under : /obj/item/clothing/shoes
	for(var/datum/data/vending_product/record as anything in vendor.product_records)
		if(record.amount > 0 && ispath(record.product_path, base_type))
			var/obj/item/clothing/worn = record.product_path
			if(initial(worn.slot_flags) & slot)
				return record
	return null

/// Walks to a wardrobe vendor and puts on a fresh jumpsuit and shoes from its stock
/datum/amas_task/redress
	name = "Getting new clothes"

/datum/amas_task/redress/pick_target()
	return FALSE

/datum/amas_task/redress/still_needed()
	var/obj/machinery/vending/vendor = target
	return !QDELETED(vendor) && vendor.is_operational && length(brain.missing_clothes())

/datum/amas_task/redress/do_job(mob/living/worker)
	var/obj/machinery/vending/vendor = target
	var/mob/living/carbon/human/person = worker
	var/list/missing = brain.missing_clothes()
	var/dressed = 0
	for(var/slot_text in missing)
		var/slot = text2num(slot_text)
		var/datum/data/vending_product/record = amas_vendor_clothes(vendor, slot, missing[slot_text])
		if(isnull(record))
			continue
		record.amount--
		var/obj/item/clothing/fresh = new record.product_path(get_turf(vendor))
		playsound(vendor, 'sound/machines/machine_vend.ogg', 50, TRUE)
		if(person.equip_to_slot_if_possible(fresh, slot, disable_warning = TRUE))
			dressed++
			log_game("AMAS: [worker.real_name] took [fresh] from [vendor] at [AREACOORD(vendor)] to replace lost clothes.")
	if(dressed)
		worker.visible_message(span_notice("[worker] gets a fresh set of clothes out of [vendor] and puts them on."))
		brain.log_activity("Put on new clothes from [vendor].")
	if(length(brain.missing_clothes()))
		// Nothing here fits whatever is still missing: do not come straight back
		brain.next_redress_at = world.time + AMAS_REDRESS_RETRY
	target = null

/datum/amas_task/redress/describe()
	return "getting new clothes from [target]"

/datum/amas_task/redress/brief()
	return "Getting new clothes"
