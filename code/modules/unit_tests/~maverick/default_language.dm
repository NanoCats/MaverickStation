/**
 * Aeri's spawn, step by step: a voicebox body with Common from prefs, the mind moving in from the lobby, then the prefs
 * applied. The mind move leaves only the voicebox language for a moment and the game picks it then. Applying the prefs
 * has to pick again from scratch, or Encoded Audio Language sticks.
 */
/datum/unit_test/default_language_after_voicebox

/datum/unit_test/default_language_after_voicebox/Run()
	var/mob/living/carbon/human/consistent/talker = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/tongue/robot/voicebox = new
	voicebox.Insert(talker, special = TRUE)
	var/list/pref_languages = list(/datum/language/nekomimetic = ALL, /datum/language/common = ALL, /datum/language/machine = ALL)
	// Prefs swap the species languages for the ones the player picked, all from the mind
	talker.get_language_holder().remove_languages_by_source(list(LANGUAGE_MIND, LANGUAGE_ATOM, LANGUAGE_SPECIES))
	for(var/language in pref_languages)
		talker.grant_language(language, ALL, LANGUAGE_MIND)
	var/mob/dead/new_player/lobby = allocate(/mob/dead/new_player)
	lobby.mind_initialize()
	lobby.mind.transfer_to(talker)
	TEST_ASSERT_EQUAL(talker.get_language_holder().selected_language, /datum/language/machine, "Setup check: the mind move no longer leaves only the voicebox language. This test may need a new way to reach the bug.")

	var/datum/client_interface/mock = new()
	var/datum/preferences/prefs = new(mock)
	prefs.languages = pref_languages
	var/datum/language_holder/holder = talker.get_language_holder()
	holder.adjust_languages_to_prefs(prefs)
	TEST_ASSERT_EQUAL(holder.get_selected_language(), /datum/language/common, "A character with a robotic voicebox spawned speaking Encoded Audio Language after the mind moved in from the lobby.")

	// A character who did not pick Common still gets their best pick
	holder.selected_language = /datum/language/machine
	holder.pick_from_prefs(list(/datum/language/nekomimetic = ALL, /datum/language/machine = ALL))
	TEST_ASSERT_NOTEQUAL(holder.selected_language, /datum/language/common, "A language the player did not pick in their prefs was selected.")

/// A voicebox augment plus a tongue quirk, the mix on Aeri's character, still spawns speaking Galactic Common
/datum/unit_test/spawn_language_voicebox_quirk

/datum/unit_test/spawn_language_voicebox_quirk/Run()
	var/mob/living/carbon/human/consistent/talker = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/tongue/robot/voicebox = new
	voicebox.Insert(talker, special = TRUE)
	talker.add_quirk(/datum/quirk/item_quirk/bovine)
	var/datum/language_holder/holder = talker.get_language_holder()
	TEST_ASSERT(holder.has_language(/datum/language/machine, SPOKEN_LANGUAGE), "The voicebox and the tongue quirk together lost Encoded Audio Language.")
	holder.selected_language = /datum/language/machine
	SEND_SIGNAL(talker, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	TEST_ASSERT_EQUAL(holder.get_selected_language(), /datum/language/common, "A character with a voicebox and a tongue quirk spawned speaking Encoded Audio Language.")
