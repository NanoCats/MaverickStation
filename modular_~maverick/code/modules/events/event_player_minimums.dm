/**
 * No player minimums on random events.
 *
 * Every random event (TG's, Skyrat's, Bubber's and Maverick's) has a `min_players` value, written for crews of real
 * people. On Maverick one player with a station of AMAS units never reached most of them. With this switch on, every
 * event's minimum is 0, so the storyteller can pick anything for any crew size.
 *
 * This touches `/datum/round_event_control/min_players` only. Event weights, earliest starts, the per-track minimums
 * in config/bubbers/storyteller.txt (already 0) and the security-based antagonist cap are unchanged.
 */

/// Sets every random event's player minimum to 0
/datum/config_entry/flag/maverick_no_event_player_minimums
	default = TRUE

/datum/round_event_control/New()
	. = ..()
	maverick_clear_player_minimum()

/// Sets this event's player minimum to 0 when MAVERICK_NO_EVENT_PLAYER_MINIMUMS is on
/datum/round_event_control/proc/maverick_clear_player_minimum()
	if(config && CONFIG_GET(flag/maverick_no_event_player_minimums))
		min_players = 0

// The storyteller's events.json loader can set min_players after New(), so clear it again once that has run.
/datum/controller/subsystem/gamemode/load_event_config_vars()
	. = ..()
	for(var/datum/round_event_control/event as anything in control)
		event.maverick_clear_player_minimum()
