/**
 * Fleshmind (wireweed) event settings for Maverick.
 *
 * The Fleshmind itself, its wireweed, structures, mobs and the Wirepriest role are Bubber's code
 * (modular_zubbers/code/game/gamemodes/fleshmind/), which came from Skyrat. The event is Bubber's too
 * (modular_zubbers/code/modules/events/major/fleshmind_event.dm). Maverick only moves its player minimum and its
 * earliest start into maverick_config.txt, so they can be tuned without a code change.
 *
 * The defaults match Bubber's values. Change them in config/maverick/maverick_config.txt.
 */

/// Fewest active players the Fleshmind (wireweed) event needs before it can roll. Bubber's value is 35.
/datum/config_entry/number/maverick_fleshmind_min_players
	default = 35
	integer = TRUE
	min_val = 0

/// Earliest point in the round, in minutes, the Fleshmind (wireweed) event can roll. Bubber's value is 60.
/datum/config_entry/number/maverick_fleshmind_earliest_minutes
	default = 60
	integer = TRUE
	min_val = 0

/datum/round_event_control/fleshmind/New()
	. = ..()
	apply_maverick_config()

/// Copies the Maverick config values onto this event
/datum/round_event_control/fleshmind/proc/apply_maverick_config()
	if(!config)
		return
	min_players = CONFIG_GET(number/maverick_fleshmind_min_players)
	earliest_start = CONFIG_GET(number/maverick_fleshmind_earliest_minutes) * (1 MINUTES)
