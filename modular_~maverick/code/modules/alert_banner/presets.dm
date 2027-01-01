/**
 * Every preset banner, in one place, so the words can be rewritten without hunting through the code.
 *
 * Each entry is an id and a list:
 * * "text" - the words. They scroll, with /// between repeats. $NAME is filled in where the code gives a name.
 * * "kind" - ALERT_BANNER_ASSAULT (yellow), ALERT_BANNER_ENDLESS (red), ALERT_BANNER_SURVIVED (green) or ALERT_BANNER_COUNTDOWN (blue)
 * * "icon" - the icon in the box, from alert_banner.dmi: warning, padlock, runner, radiation, biohazard, wizard, skull,
 *   eye, void, cog or check. Leave it out for the kind's own.
 * * "music" - the music that plays while it is up (see music.dm). Leave it out for none.
 *
 * This is a proc, not a global list, because the build sits at the engine's limit on global variables.
 */
/proc/alert_banner_presets()
	var/static/list/presets = list(
		// Antagonists going loud
		"wizard" = list("text" = "WIZARD FEDERATION ASSAULT IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "wizard", "music" = "wizard"),
		"changeling" = list("text" = "CHANGELING ASSAULT IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "skull", "music" = "changeling"),
		"lone_op" = list("text" = "SYNDICATE ASSAULT IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "warning", "music" = "lone_op"),
		"nightmare" = list("text" = "NIGHTMARE ATTACK IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "eye", "music" = "nightmare"),
		"voidwalker" = list("text" = "VOID BREACH IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "void", "music" = "voidwalker"),
		"fleshmind" = list("text" = "FLESHMIND OUTBREAK IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "cog", "music" = "fleshmind"),
		"blob" = list("text" = "BLOB OUTBREAK IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "biohazard", "music" = "blob"),
		"neutralized" = list("text" = "THREAT NEUTRALIZED", "kind" = ALERT_BANNER_SURVIVED, "icon" = "check"),
		// AMAS security
		"security_assault" = list("text" = "SECURITY ASSAULT IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT),
		"target_lost" = list("text" = "TARGET LOST", "kind" = ALERT_BANNER_ASSAULT),
		"locked_on" = list("text" = "$NAME LOCKED ON", "kind" = ALERT_BANNER_ENDLESS),
		"all_clear" = list("text" = "ALL CLEAR", "kind" = ALERT_BANNER_SURVIVED, "icon" = "check"),
		// The nuke
		"nuke_armed" = list("text" = "NUCLEAR DEVICE ARMED", "kind" = ALERT_BANNER_COUNTDOWN, "icon" = "radiation"),
		"nuke_disarmed" = list("text" = "NUCLEAR DEVICE DISARMED", "kind" = ALERT_BANNER_SURVIVED, "icon" = "check"),
	)
	return presets

/**
 * Puts up a banner from the presets.
 *
 * * preset - the preset's id in alert_banner_presets()
 * * id - the banner's id, to change or clear it later. Defaults to the preset's id.
 * * name - fills in $NAME in the words
 * * countdown, duration - as show_alert_banner()
 */
/proc/show_alert_preset(preset, id, name, countdown, duration)
	var/list/presets = alert_banner_presets()
	var/list/entry = presets[preset]
	if(isnull(entry))
		CRASH("Unknown alert banner preset: [preset]")
	var/text = replacetext(entry["text"], "$NAME", name || "TARGET")
	return show_alert_banner(id || preset, text, entry["kind"], entry["icon"], entry["music"], countdown, duration)
