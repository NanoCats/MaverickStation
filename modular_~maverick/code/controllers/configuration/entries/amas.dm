/// Turns off AMAS entirely. No watchdogs run and no automatons are dispatched.
/datum/config_entry/flag/maverick_amas_disabled
	default = FALSE

/// How many seconds AMAS officers keep working once player security is on duty, before they hand over and go off duty
/datum/config_entry/number/maverick_amas_security_handoff_seconds
	default = 60
	min_val = 0
