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
