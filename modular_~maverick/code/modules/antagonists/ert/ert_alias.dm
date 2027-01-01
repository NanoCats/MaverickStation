/*
 * ERT aliases for every player on a response team (Aeri, Jan 1): Bubber uses the "ERT Operative Alias" preference only
 * for teams sent through the admin ERT menu, which sets each member's random_names. AMAS response teams and aid
 * requests add the antagonist datum directly, so players on them got a random name instead of their alias.
 * A player now keeps their alias unless the team asked for random names. An ERT datum added with no player falls
 * back to a random name, so it never comes out as "[role] " with no alias.
 * 911 teams keep their random names.
 */
/datum/antagonist/ert
	random_names = FALSE

/datum/antagonist/ert/request_911
	random_names = TRUE

/datum/antagonist/ert/on_gain()
	if(!random_names && isnull(owner.current?.client?.prefs))
		random_names = TRUE
	return ..()
