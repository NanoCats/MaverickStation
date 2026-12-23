/// A gun case keyed to its owner follows the owner's rename, the way their ID does. A clown gets their stage
/// name after the loadout has handed out the case, and used to be locked out of their own gunset.
/datum/unit_test/mob_rename_case_key

/datum/unit_test/mob_rename_case_key/Run()
	var/mob/living/carbon/human/consistent/owner = allocate(/mob/living/carbon/human/consistent)
	owner.fully_replace_character_name(owner.real_name, "Kat Blu")

	var/obj/item/card/id/advanced/id_card = allocate(/obj/item/card/id/advanced)
	id_card.registered_name = owner.real_name
	owner.put_in_hands(id_card)

	var/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/fuck_you_die/gunset = allocate(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/fuck_you_die)
	TEST_ASSERT(gunset.case_lock, "The unlabeled Renoster gunset has no lock to test.")
	gunset.keyed_to = owner.real_name
	owner.put_in_hands(gunset)
	TEST_ASSERT(gunset.can_unlock(id_card), "The owner cannot open a gunset keyed to them before any rename.")

	// What the clown job does in after_spawn, once the loadout has already stamped the case
	owner.fully_replace_character_name(owner.real_name, "Honkers")
	TEST_ASSERT_EQUAL(id_card.registered_name, "Honkers", "The ID did not follow the rename, so this test proves nothing.")
	TEST_ASSERT_EQUAL(gunset.keyed_to, "Honkers", "A keyed gunset kept its owner's old name after a rename.")
	TEST_ASSERT(gunset.can_unlock(id_card), "The owner was locked out of their own gunset after a rename.")
	TEST_ASSERT(gunset.item_interaction(owner, id_card) == ITEM_INTERACT_SUCCESS, "Swiping the owner's ID on their gunset did not work the lock.")
	TEST_ASSERT(!gunset.case_sealed, "The gunset is still sealed after its owner swiped their ID.")

	// A case keyed to somebody else, such as one security has confiscated, keeps its own owner
	var/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/fuck_you_die/confiscated = allocate(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/renoster/fuck_you_die)
	confiscated.keyed_to = "Someone Else"
	owner.dropItemToGround(id_card)
	owner.put_in_hands(confiscated)
	owner.fully_replace_character_name(owner.real_name, "Bingo")
	TEST_ASSERT_EQUAL(confiscated.keyed_to, "Someone Else", "A rename re-keyed a case that belonged to someone else.")
