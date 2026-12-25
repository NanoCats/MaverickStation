// "Move job to case": you wear your loadout, and the job items it pushed out go in a case in your hand.
// The other choices delete those job items, stuff them in the bag (where they can fall out of a full one),
// or do the reverse and put the loadout in a case.

/datum/preference/choiced/loadout_override_preference/init_possible_values()
	. = ..()
	. += LOADOUT_OVERRIDE_JOB_CASE
	. += LOADOUT_OVERRIDE_DECLUTTER

/obj/item/storage/briefcase/empty/job_gear
	name = "job gear case"
	desc = "A plain case holding the work gear you swapped out for your own clothes."

/**
 * Takes out the job items a loadout item just pushed into this outfit's backpack list, and returns their paths.
 *
 * * backpack_length - how long the backpack list was before the loadout item went in. Anything after that is new.
 * * item - the loadout item that went in. Its own path stays in the bag list, since it is not a job item.
 * * preference_source - the preferences being equipped, for quirk checks.
 */
/datum/outfit/proc/take_displaced_job_items(backpack_length, datum/loadout_item/item, datum/preferences/preference_source)
	. = list()
	if(length(backpack_contents) <= backpack_length)
		return
	var/list/added = backpack_contents.Copy(backpack_length + 1)
	backpack_contents.Cut(backpack_length + 1)
	// Seamless Heels take care of your job shoes themselves, so they don't go in the case.
	var/drop_shoes = istype(item, /datum/loadout_item/shoes) && (/datum/quirk/equipping/seamless_clothes::name in preference_source?.all_quirks)
	for(var/path in added)
		var/number = added[path]
		if(!isnum(number))
			number = 1
		if(path == item.item_path || !ispath(path, /obj/item))
			for(var/i in 1 to number)
				backpack_contents += path
			continue
		// The case is created after post_equip. Reserve the job PDA for imprinting first.
		if(istype(src, /datum/outfit/job) && ispath(path, /obj/item/modular_computer/pda) && !ispath(path, /obj/item/modular_computer/pda/synth))
			var/datum/outfit/job/job_outfit = src
			if(job_outfit.pda_slot && !job_outfit.displaced_job_pda)
				job_outfit.displaced_job_pda = new path(null)
				if(!CONFIG_GET(flag/maverick_id_in_pda))
					. += job_outfit.displaced_job_pda
				number--
		if(drop_shoes && ispath(path, /obj/item/clothing/shoes))
			continue
		for(var/i in 1 to number)
			. += path

/**
 * Puts the given item paths in a job gear case and hands it to us.
 * The case grows to fit everything. If our hands are full it goes on the floor, or into the bag if we aren't on a turf yet.
 */
/mob/living/carbon/human/proc/pack_job_case(list/item_paths)
	if(!length(item_paths))
		return
	var/obj/item/storage/briefcase/empty/job_gear/case = new(null)
	var/total_weight = 0
	var/largest = WEIGHT_CLASS_TINY
	for(var/obj/item/item_type as anything in item_paths)
		var/size = initial(item_type.w_class)
		total_weight += size
		largest = max(largest, size)
	case.atom_storage.max_slots = max(case.atom_storage.max_slots, length(item_paths))
	case.atom_storage.max_total_storage = max(case.atom_storage.max_total_storage, total_weight)
	case.atom_storage.max_specific_storage = max(case.atom_storage.max_specific_storage, largest)
	for(var/item_type in item_paths)
		if(ispath(item_type))
			new item_type(case)
		else
			var/obj/item/device = item_type
			device.forceMove(case)
	if(put_in_hands(case))
		return
	if(isturf(loc))
		case.forceMove(loc)
		return
	if(equip_to_storage(case, ITEM_SLOT_BACK, indirect_action = TRUE))
		return
	var/obj/item/bag = get_item_by_slot(ITEM_SLOT_BACK)
	if(bag?.atom_storage)
		case.forceMove(bag)
		return
	case.forceMove(drop_location())

/// Upstream deletes the job uniform when a loadout uniform replaces it. With "Move job to case", keep it for the case.
/datum/loadout_item/uniform/insert_path_into_outfit(datum/outfit/outfit, mob/living/carbon/human/equipper, visuals_only, loadout_placement_preference)
	if(LOADOUT_USES_JOB_CASE(loadout_placement_preference) && outfit.uniform && !equipper?.dna?.species?.outfit_important_for_life)
		LAZYADD(outfit.backpack_contents, outfit.uniform)
	return ..()
