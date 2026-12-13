// Maverick runs with anywhere from one player to a hundred, so the storyteller vote
// does not care how many people are online. Every votable storyteller is offered at
// any population. Admin-only storytellers (votable = FALSE) stay admin-only, and the
// rule against repeating last round's storyteller type still applies.

/datum/controller/subsystem/gamemode/storyteller_vote_choices()
	for(var/storyteller_type in storytellers)
		var/datum/storyteller/teller = storytellers[storyteller_type]
		teller.population_min = null
		teller.population_max = null
	return ..()
