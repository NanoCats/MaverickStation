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

/// A quick way to answer "How much do you like fighting?" without digging through Game Preferences.
/// The lobby desktop's Fight Settings icon and the OOC verb both open it.
/client/proc/maverick_fight_menu()
	if(!prefs)
		return
	var/current = combat_appetite_answer()
	var/static/list/answers = list(COMBAT_PREF_DISLIKE, COMBAT_PREF_AVOID, COMBAT_PREF_NEUTRAL, COMBAT_PREF_ENGAGE, COMBAT_PREF_CRAVE)
	var/answer = tgui_input_list(src, "How much do you like fighting? The station's event director sends more trouble when the crew wants it, and less when nobody does. You can change this any time, also under Game Preferences > Gameplay.", "Fight Settings", answers, current)
	if(isnull(answer) || !(answer in answers) || !prefs)
		return
	prefs.write_preference(GLOB.preference_entries[/datum/preference/choiced/maverick_combat_appetite], answer)
	prefs.save_preferences()
	to_chat(src, span_notice("Fight preference set to: [answer]."))

GAME_VERB_DESC(/client, maverick_fight_settings, "Fight Settings", "Tell the event director how much you like fighting.", "OOC")
	maverick_fight_menu()
