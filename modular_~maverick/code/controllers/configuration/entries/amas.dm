/// Turns off AMAS entirely. No watchdogs run and no automatons are dispatched.
/datum/config_entry/flag/maverick_amas_disabled
	default = FALSE

/// How many seconds AMAS officers keep working once player security is on duty, before they hand over and go off duty
/datum/config_entry/number/maverick_amas_security_handoff_seconds
	default = 60
	min_val = 0

/// Records how people and AMAS units fight to a round log, to tune the AMAS skill range. For test builds.
/datum/config_entry/flag/maverick_amas_combat_telemetry
	default = FALSE

/// Decibels added to (or taken off, when negative) the low tier of the wanted music, to level a server's own tracks
/datum/config_entry/number/maverick_amas_wanted_music_trim_low
	default = 0
	integer = FALSE
	min_val = -30
	max_val = 12

/// Decibels added to (or taken off, when negative) the mid tier of the wanted music, to level a server's own tracks
/datum/config_entry/number/maverick_amas_wanted_music_trim_mid
	default = 0
	integer = FALSE
	min_val = -30
	max_val = 12

/// Decibels added to (or taken off, when negative) the high tier of the wanted music, to level a server's own tracks
/datum/config_entry/number/maverick_amas_wanted_music_trim_high
	default = 0
	integer = FALSE
	min_val = -30
	max_val = 12

/// Decibels added to (or taken off, when negative) the lockon tier of the wanted music, to level a server's own tracks
/datum/config_entry/number/maverick_amas_wanted_music_trim_lockon
	default = 0
	integer = FALSE
	min_val = -30
	max_val = 12

/// How many murder charges mark someone irredeemable: left dead by AMAS medics for the rest of the round. 0 means murders alone never do.
/datum/config_entry/number/maverick_amas_irredeemable_kills
	default = 3
	min_val = 0

/// Records how players deal with AMAS units, and what the units decide, to amas_interactions.log in the round's log folder. For test builds.
/datum/config_entry/flag/maverick_amas_interaction_telemetry
	default = FALSE
