/// Checks that the starting ID card goes inside the PDA, and the PDA is worn in the ID slot.
/datum/unit_test/starting_id_in_pda

/datum/unit_test/starting_id_in_pda/Run()
	// PDA on the belt, the usual job kit.
	var/mob/living/carbon/human/consistent/belted = allocate(/mob/living/carbon/human/consistent)
	belted.equipOutfit(/datum/outfit/job/assistant/consistent)
	var/obj/item/card/id/belt_card = belted.wear_id
	TEST_ASSERT(istype(belt_card), "The assistant kit did not put an ID card in the ID slot.")
	TEST_ASSERT(maverick_tuck_id_in_pda(belted), "The ID card was not moved into the belt PDA.")
	check_tucked(belted, belt_card)
	TEST_ASSERT_NULL(belted.belt, "The PDA stayed on the belt after moving to the ID slot.")

	// PDA packed in the bag.
	var/mob/living/carbon/human/consistent/packed = allocate(/mob/living/carbon/human/consistent)
	packed.equipOutfit(/datum/outfit/job/assistant/consistent)
	var/obj/item/card/id/bag_card = packed.wear_id
	var/obj/item/modular_computer/pda/bag_pda = packed.belt
	TEST_ASSERT(istype(bag_pda), "The assistant kit did not put a PDA on the belt.")
	TEST_ASSERT(packed.back?.atom_storage, "The assistant kit has no bag.")
	packed.temporarilyRemoveItemFromInventory(bag_pda, force = TRUE)
	bag_pda.forceMove(packed.back)
	TEST_ASSERT(maverick_tuck_id_in_pda(packed), "The ID card was not moved into a PDA in the bag.")
	check_tucked(packed, bag_card)

	// Hands full at spawn: the job gear case, and the PDA in it, landed at their feet.
	var/mob/living/carbon/human/consistent/dropped = allocate(/mob/living/carbon/human/consistent)
	dropped.equipOutfit(/datum/outfit/job/assistant/consistent)
	var/obj/item/card/id/floor_card = dropped.wear_id
	var/obj/item/modular_computer/pda/floor_pda = dropped.belt
	var/obj/item/storage/briefcase/empty/case = allocate(/obj/item/storage/briefcase/empty, get_turf(dropped))
	dropped.temporarilyRemoveItemFromInventory(floor_pda, force = TRUE)
	floor_pda.forceMove(case)
	TEST_ASSERT(maverick_tuck_id_in_pda(dropped), "The ID card was not moved into a PDA in a case at their feet.")
	check_tucked(dropped, floor_card)
	TEST_ASSERT(!(floor_pda in case.contents), "The PDA stayed in the case at their feet.")

	// No PDA at all: the card stays where it is.
	var/mob/living/carbon/human/consistent/inmate = allocate(/mob/living/carbon/human/consistent)
	inmate.equipOutfit(/datum/outfit/job/prisoner)
	var/obj/item/card/id/inmate_card = inmate.wear_id
	TEST_ASSERT(!maverick_tuck_id_in_pda(inmate), "Someone without a PDA had their ID moved.")
	TEST_ASSERT_EQUAL(inmate.wear_id, inmate_card, "Someone without a PDA lost the card from their ID slot.")

	// Running it twice changes nothing.
	TEST_ASSERT(!maverick_tuck_id_in_pda(belted), "A PDA already in the ID slot was handled again.")

/datum/unit_test/starting_id_in_pda/proc/check_tucked(mob/living/carbon/human/crew, obj/item/card/id/card)
	var/obj/item/modular_computer/pda/worn_pda = crew.wear_id
	TEST_ASSERT(istype(worn_pda), "The ID slot does not hold a PDA.")
	TEST_ASSERT_EQUAL(worn_pda.stored_id, card, "The PDA in the ID slot does not hold the starting card.")
	TEST_ASSERT_EQUAL(crew.get_idcard(), card, "The starting card cannot be found through the worn PDA.")
	TEST_ASSERT_EQUAL(worn_pda.saved_identification, crew.real_name, "The PDA is not imprinted with the owner's name.")

/// The job device must be available before the case is handed out.
/datum/unit_test/starting_id_job_case/Run()
	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent)
	var/datum/outfit/job/assistant/consistent/kit = new
	var/datum/loadout_item/replacement
	for(var/path in GLOB.all_loadout_datums)
		replacement = GLOB.all_loadout_datums[path]
		if(istype(replacement) && replacement.item_path != kit.belt)
			break
	kit.backpack_contents = list(kit.belt, /obj/item/pen)
	kit.belt = null
	var/list/packed = kit.take_displaced_job_items(0, replacement)
	var/obj/item/modular_computer/pda/device = kit.displaced_job_pda
	TEST_ASSERT(istype(device), "The case did not reserve the belt PDA.")
	kit.equip(crew)
	crew.pack_job_case(packed)
	TEST_ASSERT_EQUAL(crew.wear_id, device, "The original job PDA was not worn.")
	TEST_ASSERT(device.stored_id && crew.get_idcard() == device.stored_id, "The job ID is missing.")
	TEST_ASSERT_EQUAL(device.saved_identification, crew.real_name, "The displaced PDA was not imprinted.")
	var/obj/item/storage/briefcase/empty/job_gear/gear = locate() in crew.held_items
	TEST_ASSERT(gear && (locate(/obj/item/pen) in gear), "The remaining job gear was lost.")
	TEST_ASSERT_NULL(locate(/obj/item/modular_computer/pda) in gear, "A second PDA went into the case.")
	qdel(kit)

/datum/unit_test/starting_id_ce_pocket/Run()
	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent)
	var/datum/outfit/job/ce/mod/kit = new
	kit.l_pocket = null
	kit.equip(crew)
	var/obj/item/modular_computer/pda/device = crew.wear_id
	TEST_ASSERT(istype(device, /obj/item/modular_computer/pda/crew/heads/ce), "The missing CE pocket PDA was not recovered.")
	TEST_ASSERT(device.stored_id && device.saved_identification == crew.real_name, "The CE PDA is missing its ID or owner.")
	qdel(kit)
