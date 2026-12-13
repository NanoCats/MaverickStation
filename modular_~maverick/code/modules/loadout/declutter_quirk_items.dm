// "Move job and quirk items to case": the pill bottles, masks, pins and other things quirks hand out
// at spawn go in the job gear case instead of onto you, so you pick up what you want instead of
// putting down what you don't. Items you need to see, and anything with a living pet inside, stay put.

/datum/quirk/item_quirk
	/// Set while the quirk is added if the player picked "Move job and quirk items to case".
	/// The roundstart body has no client yet when quirks go on, so the choice is read from the client being applied.
	var/maverick_declutter = FALSE

/datum/quirk/item_quirk/add_to_holder(mob/living/new_holder, quirk_transfer = FALSE, client/client_source, unique = TRUE, announce = TRUE)
	var/client/chooser = client_source || new_holder?.client
	maverick_declutter = !quirk_transfer && chooser?.prefs?.read_preference(/datum/preference/choiced/loadout_override_preference) == LOADOUT_OVERRIDE_DECLUTTER
	. = ..()
	maverick_declutter = FALSE

/datum/quirk/item_quirk/give_item_to_holder(obj/item/quirk_item, list/valid_slots, flavour_text = null, default_location = "at your feet", notify_player = FALSE)
	var/mob/living/carbon/human/human_holder = quirk_holder
	if(!istype(human_holder) || !maverick_declutter)
		return ..()
	if(item_giving_paused && !always_spawn_item)
		return ..()
	if(ispath(quirk_item))
		quirk_item = new quirk_item(get_turf(quirk_holder))
	if(!istype(quirk_item) || !maverick_declutters(quirk_item))
		return ..()
	var/obj/item/storage/briefcase/empty/job_gear/case = human_holder.get_job_gear_case()
	case.grow_to_fit(quirk_item)
	quirk_item.forceMove(case)
	if(notify_player)
		LAZYADD(where_items_spawned, span_boldnotice("You have \a [quirk_item] in your [case.name]. [flavour_text]"))

/// Whether a quirk item can go in the case. Vision aids and pets stay where the quirk puts them.
/datum/quirk/item_quirk/proc/maverick_declutters(obj/item/quirk_item)
	if(istype(src, /datum/quirk/item_quirk/nearsighted))
		return FALSE
	if(locate(/mob/living) in quirk_item.get_all_contents())
		return FALSE
	return TRUE

/// Our job gear case: the one we are holding or carrying, or a new one put in our hands.
/mob/living/carbon/human/proc/get_job_gear_case()
	for(var/obj/item/storage/briefcase/empty/job_gear/held in held_items)
		return held
	var/obj/item/storage/briefcase/empty/job_gear/carried = locate() in get_all_contents()
	if(carried)
		return carried
	var/turf/here = get_turf(src)
	if(here)
		for(var/obj/item/storage/briefcase/empty/job_gear/nearby in here)
			return nearby
	var/obj/item/storage/briefcase/empty/job_gear/case = new(null)
	pack_job_case_item(case)
	return case

/// Puts a new job gear case in our hands, on the floor if our hands are full, or in our bag before we land.
/mob/living/carbon/human/proc/pack_job_case_item(obj/item/storage/briefcase/empty/job_gear/case)
	if(put_in_hands(case))
		return
	if(isturf(loc))
		case.forceMove(loc)
		return
	var/obj/item/bag = get_item_by_slot(ITEM_SLOT_BACK)
	if(bag?.atom_storage)
		case.forceMove(bag)
		return
	case.forceMove(drop_location())

/// Raises the case's limits so [item] fits with everything already in it.
/obj/item/storage/briefcase/empty/job_gear/proc/grow_to_fit(obj/item/item)
	var/total_weight = item.w_class
	for(var/obj/item/inside in contents)
		total_weight += inside.w_class
	atom_storage.max_slots = max(atom_storage.max_slots, length(contents) + 1)
	atom_storage.max_total_storage = max(atom_storage.max_total_storage, total_weight)
	atom_storage.max_specific_storage = max(atom_storage.max_specific_storage, item.w_class)
