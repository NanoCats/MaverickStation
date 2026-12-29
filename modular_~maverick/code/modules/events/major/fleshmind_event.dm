/**
 * Fleshmind (wireweed) event settings for Maverick.
 *
 * The Fleshmind itself, its wireweed, structures, mobs and the Wirepriest role are Bubber's code
 * (modular_zubbers/code/game/gamemodes/fleshmind/), which came from Skyrat. The event is Bubber's too
 * (modular_zubbers/code/modules/events/major/fleshmind_event.dm). Maverick only moves its earliest start into
 * maverick_config.txt. Its player minimum goes with every other event's (see event_player_minimums.dm).
 */

/// Earliest point in the round, in minutes, the Fleshmind (wireweed) event can roll. Bubber's value is 60.
/datum/config_entry/number/maverick_fleshmind_earliest_minutes
	default = 45
	integer = TRUE
	min_val = 0

/datum/round_event_control/fleshmind/New()
	. = ..()
	if(config)
		earliest_start = CONFIG_GET(number/maverick_fleshmind_earliest_minutes) * (1 MINUTES)
