// Config entries for MaverickStation features. Values are set in config/maverick/maverick_config.txt.
//
// Add one entry per feature switch, with a doc comment, like this:
//
// /// Turns the example feature on
// /datum/config_entry/flag/maverick_example
//
// Then read it in code with CONFIG_GET(flag/maverick_example), and add a matching
// line to the config file. Start entry names with maverick_ so they never clash with upstream.

/// Turns game debugging on when someone connects from localhost with the localhost admin rank on, so runtimes show in the Debug Log chat tab
/datum/config_entry/flag/maverick_local_debug

/// Turns the old hexacrocin overdose bimbo trauma back on. Off by default, the overdose feeds the bimbo component instead.
/datum/config_entry/flag/maverick_legacy_bimbo_trauma

/// Brings back the upstream job restrictions: negative quirks, augments, missing hands, missing languages and species lists. Off by default, so every job is open to every character
/datum/config_entry/flag/maverick_job_restrictions

/// Smart Reactive: how much trouble the director aims for, on top of what the crew wants and can take. 1 is normal.
/datum/config_entry/number/maverick_director_intensity
	default = 1
	integer = FALSE
	min_val = 0

/// Smart Reactive: seconds between looks at the station
/datum/config_entry/number/maverick_director_assessment_seconds
	default = 60
	min_val = 10

/// Smart Reactive: minutes into the shift before the first threat. Roundstart antagonists are not held back by this.
/datum/config_entry/number/maverick_director_grace_minutes
	default = 10
	min_val = 0

/// Smart Reactive: minutes to wait after a medium sized threat before the next one. Big threats wait longer, small ones less.
/datum/config_entry/number/maverick_director_cooldown_minutes
	default = 6
	integer = FALSE
	min_val = 0

/// Smart Reactive: shortest and longest gap in minutes between harmless background events
/datum/config_entry/number/maverick_director_ambient_min_minutes
	default = 12
	min_val = 1

/datum/config_entry/number/maverick_director_ambient_max_minutes
	default = 20
	min_val = 1

/// Smart Reactive replaces the storytellers on Maverick. A server whose config leaves DEFAULT_STORYTELLER out still gets it, with no storyteller vote at roundstart.
/datum/config_entry/string/default_storyteller
	default = "/datum/storyteller/smart_reactive"
