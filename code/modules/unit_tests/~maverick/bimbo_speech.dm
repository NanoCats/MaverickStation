/// The bimbo accent should sound ditzy, not broken: one opener at most, important words intact.
/datum/unit_test/bimbo_speech

/datum/unit_test/bimbo_speech/Run()
	var/mob/living/carbon/human/consistent/speaker = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = speaker.AddComponent(/datum/component/bimbo, BIMBO_MAX_INTENSITY)
	var/list/stacked_openers = list("Um, hey", "Like, hey", "Omg, hey", "Okay so, hey")
	for(var/i in 1 to 50)
		var/result = bimbo.bimbofy_message("Hey so I got shot with a firearm and I feel weird, medical.", BIMBO_MAX_INTENSITY)
		TEST_ASSERT(findtext(result, "medical"), "A kept word was lost: [result]")
		for(var/opener in stacked_openers)
			TEST_ASSERT(!findtext(result, opener), "Stacked an opener onto a line that already had one: [result]")
		TEST_ASSERT(length(splittext(result, "like,")) <= 3, "Too many likes: [result]")
	var/list/stacked_on_interjection = list("Um, god", "Like, god", "Omg, god", "Okay so, god")
	for(var/i in 1 to 50)
		var/result = bimbo.bimbofy_message("God that's so hot.", BIMBO_MAX_INTENSITY)
		for(var/opener in stacked_on_interjection)
			TEST_ASSERT(!findtext(result, opener), "Put an opener in front of an interjection: [result]")

	// Force accent substitutions so the word tests cannot pass by chance.
	TEST_ASSERT_EQUAL(bimbo.bimbofy_word("YES!", 200, 10, null), "TOTALLY!", "Lost all-caps emphasis")
	TEST_ASSERT_EQUAL(bimbo.bimbofy_word("Yes!", 200, 10, null), "Totally!", "Lost sentence case")
	TEST_ASSERT_EQUAL(bimbo.bimbofy_word("yes!", 200, 10, null), "totally!", "Lost lowercase")
	TEST_ASSERT_EQUAL(bimbo.bimbofy_word("(NO)", 200, 10, null), "(NO WAY)", "Lost multiword emphasis")
	for(var/i in 1 to 50)
		var/shout = bimbo.bimbofy_message("BUT YES THANKS FOR STOPPING BY!", BIMBO_MAX_INTENSITY)
		TEST_ASSERT_EQUAL(shout, uppertext(shout), "Accent broke a shouted line: [shout]")
		var/mixed = bimbo.bimbofy_message("AI please say YES!", BIMBO_MAX_INTENSITY)
		TEST_ASSERT(findtextEx(mixed, "AI ") && (findtextEx(mixed, "YES!") || findtextEx(mixed, "TOTALLY!")), "Lost mixed-case emphasis: [mixed]")
