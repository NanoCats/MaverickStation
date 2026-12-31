/**
 * Every preset banner, in one place, so the words can be rewritten without hunting through the code.
 *
 * Each entry is an id and a list:
 * * "text" - the words. They scroll, with /// between repeats. $NAME is filled in where the code gives a name.
 * * "kind" - ALERT_BANNER_ASSAULT (yellow), ALERT_BANNER_ENDLESS (red), ALERT_BANNER_SURVIVED (green) or ALERT_BANNER_COUNTDOWN (blue)
 * * "icon" - the icon in the box, from alert_banner.dmi: warning, padlock, runner, radiation, biohazard, wizard, skull,
 *   eye, void, cog or check. Leave it out for the kind's own.
 * * "music" - the music that plays while it is up (see music.dm). Leave it out for none.
 * * "colours" - its own look, in place of the kind's: list("text" = ..., "bar" = ...), with "trim" for the brackets and
 *   the icon box if they should differ from the text. Six digit hex colours, like "#d8b8ff". Leave it out for the kind's.
 * * "priority" - which banner wins the screen, one of the ALERT_PRIORITY_ defines. Leave it out for the kind's.
 * * "pulse" - TRUE or FALSE for whether the bar's fill pulses red once a second. Leave it out for the kind's: only
 *   ALERT_BANNER_ENDLESS pulses.
 *
 * This is a proc, not a global list, because the build sits at the engine's limit on global variables.
 */
/proc/alert_banner_presets()
	var/static/list/presets = list(
		// Antagonists going loud
		"wizard" = list("text" = "WIZARD FEDERATION ASSAULT IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "wizard", "music" = "wizard", "colours" = list("text" = "#d8b8ff", "bar" = "#1c3a9c")),
		"changeling" = list("text" = "CHANGELING ASSAULT IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "biohazard", "music" = "changeling", "colours" = list("text" = "#f0d29a", "bar" = "#3a2a14")),
		"lone_op" = list("text" = "SYNDICATE ASSAULT IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "warning", "music" = "lone_op", "colours" = list("text" = "#ff3d3d", "bar" = "#161616")),
		"nightmare" = list("text" = "NIGHTMARE ATTACK IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "eye", "music" = "nightmare", "colours" = list("text" = "#e2e2ea", "bar" = "#0c0c12")),
		"voidwalker" = list("text" = "VOID BREACH IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "void", "music" = "voidwalker", "colours" = list("text" = "#bff6ff", "bar" = "#0a1230")),
		"fleshmind" = list("text" = "FLESHMIND OUTBREAK IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "cog", "music" = "fleshmind", "colours" = list("text" = "#ff6fd8", "bar" = "#2e0f2a")),
		"blob" = list("text" = "BLOB OUTBREAK IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT, "icon" = "biohazard", "music" = "blob", "colours" = list("text" = "#ff6a3d", "bar" = "#3a0f06")),
		"neutralized" = list("text" = "THREAT NEUTRALIZED", "kind" = ALERT_BANNER_SURVIVED, "icon" = "check"),
		// AMAS security
		"security_assault" = list("text" = "SECURITY ASSAULT IN PROGRESS", "kind" = ALERT_BANNER_ASSAULT),
		"target_lost" = list("text" = "TARGET LOST", "kind" = ALERT_BANNER_ASSAULT),
		"locked_on" = list("text" = "$NAME LOCKED ON", "kind" = ALERT_BANNER_ENDLESS),
		"all_clear" = list("text" = "ALL CLEAR", "kind" = ALERT_BANNER_SURVIVED, "icon" = "check"),
		// The nuke
		"nuke_armed" = list("text" = "NUCLEAR DEVICE ARMED", "kind" = ALERT_BANNER_COUNTDOWN, "icon" = "radiation"),
		"nuke_disarmed" = list("text" = "NUCLEAR DEVICE DISARMED", "kind" = ALERT_BANNER_SURVIVED, "icon" = "check"),
		// Station conditions: steady, silent, and under anything more pressing
		"power_failure" = list("text" = "STATION POWER FAILURE", "kind" = ALERT_BANNER_ASSAULT, "icon" = "warning", "priority" = ALERT_PRIORITY_CONDITION),
		"evac_eta" = list("text" = "EVACUATION SHUTTLE INBOUND", "kind" = ALERT_BANNER_COUNTDOWN, "icon" = "runner", "priority" = ALERT_PRIORITY_ROUTINE_DEADLINE),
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
	return show_alert_banner(id || preset, text, entry["kind"], entry["icon"], entry["music"], countdown, duration, entry["colours"], entry["pulse"], entry["priority"])

/**
 * Every preset station notice: the short panel that says something happened, then goes away by itself.
 *
 * Each entry is an id and a list:
 * * "title" - the heading, in capitals
 * * "detail" - one or two short lines under it. $NAME is filled in where the code gives a name.
 * * "icon" - the icon in the box, from alert_notice.dmi (the same icons as the banner)
 * * "colours" - list("edge" = ..., "text" = ...): the coloured edge and box, and the heading. Six digit hex colours.
 */
/proc/alert_notice_presets()
	var/static/list/presets = list(
		"supply_inbound" = list("title" = "SUPPLY SHUTTLE", "detail" = "Called by cargo. Arriving shortly.", "icon" = "runner", "colours" = list("edge" = "#ffcf4a", "text" = "#ffe9a8")),
	)
	return presets

/**
 * Puts up a station notice from the presets.
 *
 * * preset - the preset's id in alert_notice_presets()
 * * id - the notice's id, to change or clear it later. Defaults to the preset's id.
 * * name - fills in $NAME in the detail
 * * relevant - a callback that says whether the notice still holds, checked before it shows (see show_alert_notice())
 */
/proc/show_alert_notice_preset(preset, id, name, datum/callback/relevant)
	var/list/presets = alert_notice_presets()
	var/list/entry = presets[preset]
	if(isnull(entry))
		CRASH("Unknown alert notice preset: [preset]")
	var/detail = replacetext(entry["detail"], "$NAME", name || "")
	return show_alert_notice(id || preset, entry["title"], detail, entry["icon"], entry["colours"], relevant = relevant)
