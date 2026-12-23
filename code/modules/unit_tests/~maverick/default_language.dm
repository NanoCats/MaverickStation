/// A robotic voicebox fitted before the language prefs are applied must not leave Encoded Audio Language as the spoken language.
/datum/unit_test/default_language_after_voicebox

/datum/unit_test/default_language_after_voicebox/Run()
	var/mob/living/carbon/human/consistent/talker = allocate(/mob/living/carbon/human/consistent)
	var/datum/language_holder/holder = talker.get_language_holder()
	holder.grant_language(/datum/language/machine, source = LANGUAGE_TONGUE)
	holder.selected_language = /datum/language/machine
	holder.grant_language(/datum/language/common)

	holder.drop_unchosen_selection(list(/datum/language/common = ALL))
	TEST_ASSERT_EQUAL(holder.selected_language, /datum/language/common, "Encoded Audio Language stayed selected after the prefs gave Galactic Common")

	holder.selected_language = /datum/language/machine
	holder.drop_unchosen_selection(list(/datum/language/common = ALL, /datum/language/machine = ALL))
	TEST_ASSERT_EQUAL(holder.selected_language, /datum/language/machine, "A language the player picked in their prefs was dropped")
