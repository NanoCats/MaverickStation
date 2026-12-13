/// Every votable storyteller shows up in the vote whatever the population.
/// Admin-only storytellers stay out of it.
/datum/unit_test/storyteller_untether

/datum/unit_test/storyteller_untether/Run()
	var/list/tellers = SSgamemode.storytellers
	TEST_ASSERT(length(tellers), "No storytellers were built")
	var/datum/storyteller/gamer/gamer = tellers[/datum/storyteller/gamer]
	TEST_ASSERT_NOTNULL(gamer, "Gamer storyteller missing")
	gamer.population_min = 500
	gamer.population_max = 1
	// Clear last round's type so the no-repeat rule does not hide anyone here.
	var/old_last_type = SSpersistence.last_storyteller_type
	SSpersistence.last_storyteller_type = null
	var/list/choices = SSgamemode.storyteller_vote_choices()
	SSpersistence.last_storyteller_type = old_last_type
	for(var/storyteller_type in tellers)
		var/datum/storyteller/teller = tellers[storyteller_type]
		if(teller.votable)
			TEST_ASSERT(teller.name in choices, "[teller.name] was left out of the vote")
		else
			TEST_ASSERT(!(teller.name in choices), "Admin-only storyteller [teller.name] was offered in the vote")
