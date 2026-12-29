/// Revival fatigue stacks multiply the stasis length and wear off with time alive.
/datum/unit_test/changeling_revival_fatigue

/datum/unit_test/changeling_revival_fatigue/Run()
	var/mob/living/carbon/human/consistent/ling_body = allocate(/mob/living/carbon/human/consistent)
	ling_body.mind_initialize()
	var/datum/antagonist/changeling/ling = ling_body.mind.add_antag_datum(/datum/antagonist/changeling)

	TEST_ASSERT_EQUAL(ling.chem_recharge_rate, LING_CHEM_RECHARGE_RATE, "Changeling chemical regeneration was not raised")
	TEST_ASSERT_EQUAL(ling.revival_fatigue_multiplier(), 1, "A fresh changeling has revival fatigue")

	ling.add_revival_fatigue()
	ling.add_revival_fatigue()
	TEST_ASSERT_EQUAL(ling.revival_fatigue_stacks, 2, "Two revives did not give two fatigue stacks")
	TEST_ASSERT_EQUAL(ling.revival_fatigue_multiplier(), LING_REVIVAL_FATIGUE_MULTIPLIER * LING_REVIVAL_FATIGUE_MULTIPLIER, "Fatigue multiplier did not stack")

	// Time dead or in stasis does not count toward decay
	ling.process_attrition(LING_REVIVAL_FATIGUE_DECAY_SECONDS, FALSE)
	TEST_ASSERT_EQUAL(ling.revival_fatigue_stacks, 2, "Fatigue decayed while the changeling was dead")

	ling.process_attrition(LING_REVIVAL_FATIGUE_DECAY_SECONDS - 1, TRUE)
	TEST_ASSERT_EQUAL(ling.revival_fatigue_stacks, 2, "Fatigue decayed early")
	ling.process_attrition(1, TRUE)
	TEST_ASSERT_EQUAL(ling.revival_fatigue_stacks, 1, "Fatigue did not decay after enough time alive")
	ling.process_attrition(LING_REVIVAL_FATIGUE_DECAY_SECONDS * 3, TRUE)
	TEST_ASSERT_EQUAL(ling.revival_fatigue_stacks, 0, "Fatigue went below zero or did not finish decaying")

/// The organic capacitor charges while alive, empties on death, and gates the shrieks.
/datum/unit_test/changeling_organic_capacitor

/datum/unit_test/changeling_organic_capacitor/Run()
	var/mob/living/carbon/human/consistent/ling_body = allocate(/mob/living/carbon/human/consistent)
	ling_body.mind_initialize()
	var/datum/antagonist/changeling/ling = ling_body.mind.add_antag_datum(/datum/antagonist/changeling)
	ling.adjust_chemicals(INFINITY)

	ling.drain_organic_capacitor()
	ling.process_attrition(LING_CAPACITOR_CHARGE_SECONDS / 2, TRUE)
	TEST_ASSERT(!ling.organic_capacitor_full(), "Capacitor was full halfway through charging")
	ling.process_attrition(LING_CAPACITOR_CHARGE_SECONDS, TRUE)
	TEST_ASSERT(ling.organic_capacitor_full(), "Capacitor did not fill")
	TEST_ASSERT_EQUAL(ling.organic_capacitor, LING_CAPACITOR_CHARGE_SECONDS, "Capacitor overcharged")
	ling.process_attrition(1, FALSE)
	TEST_ASSERT_EQUAL(ling.organic_capacitor, 0, "Capacitor did not drain on death")

	TEST_ASSERT(ling.give_power(/datum/action/changeling/resonant_shriek), "Could not give the resonant shriek")
	TEST_ASSERT(ling_body.has_status_effect(/datum/status_effect/changeling_emp_shield), "Owning a shriek did not grant EMP protection")
	var/datum/action/changeling/resonant_shriek/shriek = ling.purchased_powers[/datum/action/changeling/resonant_shriek]

	TEST_ASSERT(!shriek.try_to_sting(ling_body), "Shriek went off with an empty capacitor")
	ling.process_attrition(LING_CAPACITOR_CHARGE_SECONDS, TRUE)
	TEST_ASSERT(shriek.try_to_sting(ling_body), "Shriek was refused with a full capacitor")
	TEST_ASSERT_EQUAL(ling.organic_capacitor, 0, "Shriek did not empty the capacitor")

	ling.remove_changeling_powers()
	TEST_ASSERT(!ling_body.has_status_effect(/datum/status_effect/changeling_emp_shield), "EMP protection stayed after losing the shriek")

/// Adrenal Surge cuts brute and burn damage only.
/datum/unit_test/changeling_adrenal_surge

/datum/unit_test/changeling_adrenal_surge/Run()
	var/mob/living/carbon/human/consistent/ling_body = allocate(/mob/living/carbon/human/consistent)
	ling_body.apply_status_effect(/datum/status_effect/changeling_adrenal_surge)
	TEST_ASSERT_EQUAL(ling_body.get_incoming_damage_modifier(10, BRUTE), LING_ADRENAL_SURGE_DAMAGE_MOD, "Adrenal Surge did not reduce brute damage")
	TEST_ASSERT_EQUAL(ling_body.get_incoming_damage_modifier(10, BURN), LING_ADRENAL_SURGE_DAMAGE_MOD, "Adrenal Surge did not reduce burn damage")
	TEST_ASSERT_EQUAL(ling_body.get_incoming_damage_modifier(10, TOX), 1, "Adrenal Surge reduced toxin damage")
