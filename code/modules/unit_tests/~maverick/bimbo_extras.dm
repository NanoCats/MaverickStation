/// Every bimbo gets the Makeover button, and it goes away with the component.
/datum/unit_test/bimbo_restyle_action

/datum/unit_test/bimbo_restyle_action/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 50)
	TEST_ASSERT(locate(/datum/action/cooldown/bimbo_restyle) in target.actions, "A bimbo has no Makeover button")
	qdel(bimbo)
	TEST_ASSERT(!(locate(/datum/action/cooldown/bimbo_restyle) in target.actions), "The Makeover button stayed after the component went")

/// The Bimbo PDA theme is pickable, and the hardcore onset glow turns off when it ends.
/datum/unit_test/bimbo_theme_and_glow

/datum/unit_test/bimbo_theme_and_glow/Run()
	TEST_ASSERT_EQUAL(GLOB.default_pda_themes[PDA_THEME_BIMBO_NAME], PDA_THEME_BIMBO, "The Bimbo theme is not in the default theme list")
	TEST_ASSERT_EQUAL(GLOB.pda_name_to_theme[PDA_THEME_BIMBO_NAME], PDA_THEME_BIMBO, "The Bimbo theme has no name lookup")

	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 50)
	bimbo.update_onset_glow(6)
	TEST_ASSERT_NOTNULL(target.get_filter("bimbo_onset_glow"), "The onset glow did not light")
	TEST_ASSERT(!QDELETED(bimbo.onset_light), "The onset glow cast no light")
	bimbo.stop_onset_glow()
	TEST_ASSERT_NULL(target.get_filter("bimbo_onset_glow"), "The onset glow stayed on")
	TEST_ASSERT_NULL(bimbo.onset_light, "The onset light stayed on")

/// A reality overwrite locks the owner's PDA to the Bimbo theme until the bimbo component goes
/datum/unit_test/bimbo_theme_lock

/datum/unit_test/bimbo_theme_lock/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/modular_computer/pda/pda = allocate(/obj/item/modular_computer/pda)
	pda.saved_identification = target.real_name
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 50)
	TEST_ASSERT(!pda.bimbo_theme_locked(), "The theme locked before any reality overwrite")
	bimbo.overwrites = 1
	TEST_ASSERT(pda.bimbo_theme_locked(), "A reality overwrite did not lock the theme")
	qdel(bimbo)
	TEST_ASSERT(!pda.bimbo_theme_locked(), "The theme stayed locked after the component went")
