/// How much a player likes fighting. Smart Reactive reads it to decide how much trouble the station gets.
/datum/preference/choiced/maverick_combat_appetite
	category = PREFERENCE_CATEGORY_GAME_PREFERENCES
	savefile_key = "maverick_combat_appetite"
	savefile_identifier = PREFERENCE_PLAYER

/datum/preference/choiced/maverick_combat_appetite/init_possible_values()
	return list(COMBAT_PREF_DISLIKE, COMBAT_PREF_AVOID, COMBAT_PREF_NEUTRAL, COMBAT_PREF_ENGAGE, COMBAT_PREF_CRAVE)

/datum/preference/choiced/maverick_combat_appetite/create_default_value()
	return COMBAT_PREF_NEUTRAL

/datum/preference/choiced/maverick_combat_appetite/apply_to_client(client/client, value)
	return

/// This player's answer to "How much do you like fighting?". Neutral for anyone who never answered.
/client/proc/combat_appetite_answer()
	var/answer = prefs?.read_preference(/datum/preference/choiced/maverick_combat_appetite)
	var/static/list/appetites = COMBAT_PREF_APPETITES
	if(isnull(appetites[answer]))
		return COMBAT_PREF_NEUTRAL
	return answer

/// How much chaos this player's answer asks for. Neutral is 1.
/client/proc/combat_appetite()
	var/static/list/appetites = COMBAT_PREF_APPETITES
	return appetites[combat_appetite_answer()]
