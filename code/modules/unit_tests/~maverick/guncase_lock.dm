/// An emag breaks a gunset's lock, and the case reports its wear and the broken lock on examine
/datum/unit_test/guncase_lock

/datum/unit_test/guncase_lock/Run()
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/card/emag/emag = allocate(/obj/item/card/emag)
	var/obj/item/storage/toolbox/guncase/skyrat/szot_case/gunset = allocate(/obj/item/storage/toolbox/guncase/skyrat/szot_case)
	TEST_ASSERT(gunset.case_lock, "The Szot gunset has no lock to test.")
	TEST_ASSERT(gunset.case_sealed, "A fresh gunset starts unlocked.")

	gunset.take_damage(gunset.max_integrity * 0.5, BRUTE, MELEE)
	TEST_ASSERT(gunset.case_sealed, "Half the lock strength in damage popped the lock.")
	TEST_ASSERT(examine_has(gunset, user, "slightly damaged"), "A half beaten gunset does not say it is damaged.")

	TEST_ASSERT(gunset.emag_act(user, emag), "Emagging a locked gunset did nothing.")
	TEST_ASSERT(gunset.case_lock_broken, "Emagging a gunset did not break its lock.")
	TEST_ASSERT(!gunset.case_sealed, "An emagged gunset is still sealed.")
	TEST_ASSERT(examine_has(gunset, user, "lock appears to be broken"), "An emagged gunset does not say its lock is broken.")
	TEST_ASSERT(!gunset.emag_act(user, emag), "Emagging an already broken lock reported success.")

/datum/unit_test/guncase_lock/proc/examine_has(atom/thing, mob/user, text)
	for(var/line in thing.examine(user))
		if(findtext("[line]", text))
			return TRUE
	return FALSE
