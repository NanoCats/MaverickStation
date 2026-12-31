/// Admins can put up any banner: a preset, or their own words, kind, icon, music and countdown
ADMIN_VERB(alert_banner_show, R_ADMIN, "Show Alert Banner", "Put up a Payday style banner across everyone's screen: a preset, or your own words.", ADMIN_CATEGORY_EVENTS)
	var/custom = "Write my own"
	var/list/choices = list(custom) + alert_banner_presets()
	var/picked = tgui_input_list(user, "Which banner?", "Show Alert Banner", choices)
	if(isnull(picked))
		return
	var/id = "admin"
	if(picked != custom)
		var/list/presets = alert_banner_presets()
		var/list/preset = presets[picked]
		var/countdown
		if(preset["kind"] == ALERT_BANNER_COUNTDOWN)
			countdown = tgui_input_number(user, "Countdown, in seconds?", "Show Alert Banner", 90, 3600, 1)
			if(isnull(countdown))
				return
		show_alert_preset(picked, id, countdown = countdown ? countdown SECONDS : null)
		log_admin("[key_name(user)] put up the [picked] alert banner.")
		message_admins("[key_name_admin(user)] put up the [picked] alert banner.")
		BLACKBOX_LOG_ADMIN_VERB("Show Alert Banner")
		return
	var/text = tgui_input_text(user, "The words. Keep them short: they scroll.", "Show Alert Banner", max_length = 80)
	if(!text)
		return
	var/list/kinds = list(
		"Yellow: something is going on" = ALERT_BANNER_ASSAULT,
		"Red: no way back" = ALERT_BANNER_ENDLESS,
		"Green: it's over" = ALERT_BANNER_SURVIVED,
		"Blue: countdown" = ALERT_BANNER_COUNTDOWN,
	)
	var/kind_name = tgui_input_list(user, "Which kind?", "Show Alert Banner", kinds)
	if(isnull(kind_name))
		return
	var/kind = kinds[kind_name]
	var/list/icons = list("Kind's own") + alert_banner_icon_names()
	var/icon_name = tgui_input_list(user, "Which icon?", "Show Alert Banner", icons)
	if(isnull(icon_name))
		return
	var/list/tracks = list("None") + alert_music_names()
	var/music = tgui_input_list(user, "Which music?", "Show Alert Banner", tracks)
	if(isnull(music))
		return
	var/countdown
	if(kind == ALERT_BANNER_COUNTDOWN)
		countdown = tgui_input_number(user, "Countdown, in seconds?", "Show Alert Banner", 90, 3600, 1)
		if(isnull(countdown))
			return
	show_alert_banner(id, text, kind, icon_name == "Kind's own" ? null : icon_name, music == "None" ? null : music, countdown ? countdown SECONDS : null)
	log_admin("[key_name(user)] put up an alert banner: [text].")
	message_admins("[key_name_admin(user)] put up an alert banner: [html_encode(text)].")
	BLACKBOX_LOG_ADMIN_VERB("Show Alert Banner")

/// Admins can put up a station notice: a preset, or their own heading and lines
ADMIN_VERB(alert_notice_show, R_ADMIN, "Show Station Notice", "Put up a short station notice in the top right of everyone's screen, which closes by itself.", ADMIN_CATEGORY_EVENTS)
	var/custom = "Write my own"
	var/list/choices = list(custom) + alert_notice_presets()
	var/picked = tgui_input_list(user, "Which notice?", "Show Station Notice", choices)
	if(isnull(picked))
		return
	if(picked != custom)
		show_alert_notice_preset(picked, "admin_notice")
		log_admin("[key_name(user)] put up the [picked] station notice.")
		BLACKBOX_LOG_ADMIN_VERB("Show Station Notice")
		return
	var/title = tgui_input_text(user, "The heading. One short line.", "Show Station Notice", max_length = 24)
	if(!title)
		return
	var/detail = tgui_input_text(user, "One or two short lines under it.", "Show Station Notice", max_length = 48)
	if(isnull(detail))
		return
	var/list/icons = alert_banner_icon_names()
	var/icon_name = tgui_input_list(user, "Which icon?", "Show Station Notice", icons)
	if(isnull(icon_name))
		return
	show_alert_notice("admin_notice", title, detail, icon_name)
	log_admin("[key_name(user)] put up a station notice: [title] / [detail].")
	message_admins("[key_name_admin(user)] put up a station notice: [html_encode(title)].")
	BLACKBOX_LOG_ADMIN_VERB("Show Station Notice")

/// Takes down the banner an admin put up, or every banner
ADMIN_VERB(alert_banner_clear, R_ADMIN, "Clear Alert Banners", "Take down the banner you put up, or every banner and station notice.", ADMIN_CATEGORY_EVENTS)
	var/picked = tgui_input_list(user, "Clear which?", "Clear Alert Banners", list("The admin banner", "Every banner"))
	if(isnull(picked))
		return
	if(picked == "Every banner")
		for(var/id in SSamas.alert_banners.Copy())
			clear_alert_banner(id)
		for(var/id in SSamas.alert_notices.Copy())
			clear_alert_notice(id)
	else
		clear_alert_banner("admin")
	log_admin("[key_name(user)] cleared [picked == "Every banner" ? "every alert banner" : "the admin alert banner"].")
	BLACKBOX_LOG_ADMIN_VERB("Clear Alert Banners")

/// The icons a banner can show, as named in alert_banner.dmi
/proc/alert_banner_icon_names()
	return list("warning", "padlock", "runner", "radiation", "biohazard", "wizard", "skull", "eye", "void", "cog", "check")
