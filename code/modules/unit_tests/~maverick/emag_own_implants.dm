/// Using an emag in hand unlocks the user's own arm implants, and a doorjack does not.
/datum/unit_test/emag_own_implants

/datum/unit_test/emag_own_implants/Run()
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/cyberimp/arm/toolkit/toolset/toolset = allocate(/obj/item/organ/cyberimp/arm/toolkit/toolset)
	TEST_ASSERT(toolset.Insert(user, special = TRUE), "Toolset implant did not insert.")

	var/obj/item/card/emag/doorjack/doorjack = allocate(/obj/item/card/emag/doorjack)
	doorjack.attack_self(user)
	TEST_ASSERT_EQUAL(count_knives(toolset), 0, "A doorjack unlocked the toolset knife.")

	var/obj/item/card/emag/emag = allocate(/obj/item/card/emag)
	emag.attack_self(user)
	TEST_ASSERT_EQUAL(count_knives(toolset), 1, "Using an emag in hand did not unlock the toolset knife.")

	emag.attack_self(user)
	TEST_ASSERT_EQUAL(count_knives(toolset), 1, "Using the emag again added a second knife.")

/datum/unit_test/emag_own_implants/proc/count_knives(obj/item/organ/cyberimp/arm/toolkit/toolset)
	. = 0
	for(var/datum/weakref/item_ref in toolset.items_list)
		if(istype(item_ref.resolve(), /obj/item/knife/combat/cyborg))
			.++
