/// The bimbo accent should sound ditzy, not broken: one opener at most, facts intact.
/datum/unit_test/bimbo_speech

/datum/unit_test/bimbo_speech/Run()
	var/mob/living/carbon/human/consistent/speaker = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = speaker.AddComponent(/datum/component/bimbo, BIMBO_MAX_INTENSITY)

	// Openers never stack onto a line that already has one
	var/list/stacked_on_interjection = list("Um, god", "Like, god", "Omg, god", "Okay so, god", "Ooh, god", "Yay, god")
	for(var/i in 1 to 50)
		var/result = bimbo.bimbofy_message("God that's so hot.", BIMBO_MAX_INTENSITY)
		for(var/opener in stacked_on_interjection)
			TEST_ASSERT(!findtext(result, opener), "Put an opener in front of an interjection: [result]")

	// Capitals survive the accent: shouted lines, emphasized swaps and acronyms
	TEST_ASSERT_EQUAL(bimbo.bimbofy_word("YES!", 200, 10, null, TRUE), "TOTALLY!", "Lost all-caps emphasis")
	TEST_ASSERT_EQUAL(bimbo.bimbofy_word("Yes!", 200, 10, null, TRUE), "Totally!", "Lost sentence case")
	TEST_ASSERT_EQUAL(bimbo.bimbofy_word("yes!", 200, 10, null, FALSE), "totally!", "Lost lowercase")
	for(var/i in 1 to 50)
		var/shout = bimbo.bimbofy_message("BUT YES THANKS FOR STOPPING BY!", BIMBO_MAX_INTENSITY)
		TEST_ASSERT_EQUAL(shout, uppertext(shout), "Accent broke a shouted line: [shout]")
		var/mixed = bimbo.bimbofy_message("AI please say YES!", BIMBO_MAX_INTENSITY)
		TEST_ASSERT(findtextEx(mixed, "AI ") && (findtextEx(mixed, "YES!") || findtextEx(mixed, "TOTALLY!")), "Lost mixed-case emphasis: [mixed]")

	// Facts stay: names, numbers, negation and the thing being talked about
	for(var/i in 1 to 50)
		var/result = bimbo.bimbofy_message("The engine is at 4500 kelvin and Maya says do not touch the canister.", BIMBO_MAX_INTENSITY)
		TEST_ASSERT(findtext(result, "4500"), "A number was lost: [result]")
		TEST_ASSERT(findtext(result, "Maya"), "A name was lost: [result]")
		TEST_ASSERT(findtext(result, "don't") || findtext(result, "do not"), "The negation was lost: [result]")
		TEST_ASSERT(findtext(result, "engine") && findtext(result, "canister"), "A noun was lost: [result]")
		TEST_ASSERT(length(splittext(result, "like,")) <= 2, "More than one like: [result]")

	// Emergencies keep every word and never turn into a question
	for(var/i in 1 to 50)
		var/result = bimbo.bimbofy_message("Help, there is a breach in medbay!", BIMBO_MAX_INTENSITY)
		TEST_ASSERT(findtext(result, "there's a breach in medbay!"), "An emergency line was changed: [result]")
		TEST_ASSERT(copytext_char(result, -1) != "?", "An emergency line became a question: [result]")

	// A bare no stays a no
	for(var/i in 1 to 30)
		var/result = LOWER_TEXT(bimbo.bimbofy_message("No.", BIMBO_MAX_INTENSITY))
		TEST_ASSERT(findtext(result, "no"), "A no stopped being a no: [result]")

	// Two lines in a row never get the same added opener
	var/list/all_openers = list("Um,", "Like,", "Okay so,", "Sooo,", "Okay, like,")
	var/last_opener
	for(var/i in 1 to 60)
		var/result = bimbo.bimbofy_message("The cargo shuttle is late again.", BIMBO_MAX_INTENSITY)
		var/this_opener
		for(var/opener in all_openers)
			if(findtext(result, opener) == 1)
				this_opener = opener
		if(this_opener)
			TEST_ASSERT(this_opener != last_opener, "The same opener twice in a row: [this_opener]")
		last_opener = this_opener

	// The lowest tier only contracts
	var/mild = bimbo.bimbofy_message("I am not going to the bar.", 10)
	TEST_ASSERT_EQUAL(mild, "I'm not going to the bar.", "A light bimbo changed more than contractions")

/// A voluntary Bimbo's gift box holds condoms and a vibrator, and nobody without toy prefs gets one.
/datum/unit_test/bimbo_starter_kit

/datum/unit_test/bimbo_starter_kit/Run()
	TEST_ASSERT(!bimbo_kit_allowed(null), "A player with no client got the LustWish kit")
	var/obj/item/storage/box/bimbo_starter_kit/kit = allocate(/obj/item/storage/box/bimbo_starter_kit)
	TEST_ASSERT_EQUAL(length(kit.contents), 5, "The kit does not hold five things")
	TEST_ASSERT(locate(/obj/item/condom_pack) in kit, "The kit has no condoms")
	TEST_ASSERT(locate(/obj/item/clothing/sextoy/vibrator) in kit, "The kit has no vibrator")

/// Direction, boundaries and an ordinary exclamation should survive even at full intensity.
/datum/unit_test/bimbo_speech_context

/datum/unit_test/bimbo_speech_context/Run()
	var/mob/living/carbon/human/consistent/speaker = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = speaker.AddComponent(/datum/component/bimbo, BIMBO_MAX_INTENSITY)
	TEST_ASSERT_EQUAL(bimbo_casual_phrasing("I'm going to Engineering."), "I'm going to Engineering.", "Unexpected speech transformation")
	TEST_ASSERT_EQUAL(bimbo_casual_phrasing("I'm going to fix it."), "I'm gonna fix it.", "Unexpected speech transformation")
	TEST_ASSERT_EQUAL(bimbo_casual_phrasing("We got to the bar."), "We got to the bar.", "Unexpected speech transformation")
	TEST_ASSERT_EQUAL(bimbo.get_bimbo_mood("Put it down!"), BIMBO_MOOD_NEUTRAL, "Unexpected speech transformation")
	TEST_ASSERT_EQUAL(bimbo.bimbofy_message("I am here.", 0), "I am here.", "Unexpected speech transformation")
	for(var/line in list("No.", "Stop!", "Don't touch me.", "Leave me alone!"))
		TEST_ASSERT_EQUAL(bimbo.bimbofy_message(line, BIMBO_MAX_INTENSITY), line, "Unexpected speech transformation")
	for(var/i in 1 to 40)
		var/result = bimbo.bimbofy_message("APC 47 is, like, totally fine.", BIMBO_MAX_INTENSITY)
		TEST_ASSERT(findtextEx(result, "APC 47"), "Equipment code changed: [result]")
		TEST_ASSERT_EQUAL(length(splittext(LOWER_TEXT(result), "like,")), 2, "Unexpected speech transformation")

/datum/unit_test/bimbo_vocabulary

/datum/unit_test/bimbo_vocabulary/Run()
	TEST_ASSERT_EQUAL(bimbo_vanity_phrasing("I like my outfit."), "I like my whole look.", "Vanity context ignored")
	TEST_ASSERT_EQUAL(bimbo_vanity_phrasing("Check my implants for damage."), "Check my implants for damage.", "Clinical statement changed")
	TEST_ASSERT_EQUAL(bimbo_vanity_phrasing("A body in the morgue."), "A body in the morgue.", "Changed an unrelated word")
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/effect = user.AddComponent(/datum/component/bimbo, 100)
	TEST_ASSERT_EQUAL(effect.bimbofy_message("47.12", 100), "47.12", "Changed a numerical message")
	TEST_ASSERT_EQUAL(effect.bimbofy_message("No, I mean it.", 100), "No, I mean it.", "Weakened a refusal")
