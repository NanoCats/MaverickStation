/**
 * Station notices: a short panel in the top right that says something happened, then closes by itself.
 *
 * A notice is a bold heading, a thin line, and one or two short lines under it, on a dark see-through panel with a
 * coloured edge and an icon box to the right. It stays still long enough to read and closes by itself. It never plays
 * music and never flashes.
 *
 * Notices take turns, one at a time, in the order they came. A notice that waits longer than ALERT_NOTICE_HOLD_TIME is
 * no longer news and is dropped, and one whose source says it no longer holds is dropped too (a supply shuttle that
 * already docked is never announced as inbound). Showing a notice again under the same id changes it in place.
 *
 * While a banner is up, a notice shows under it, so an urgent countdown stays in view. Clearing a notice never touches
 * a banner, and clearing a banner never touches a notice.
 *
 * show_alert_notice() puts one up with any words. show_alert_notice_preset() puts up one from presets.dm.
 * clear_alert_notice() takes one down.
 */

/datum/alert_notice
	/// Who put it up, so they can change it or take it down
	var/id
	var/title
	var/detail
	/// The icon in the box, from alert_notice.dmi
	var/icon_name = "warning"
	/// list("edge" = ..., "text" = ...)
	var/list/colours
	/// How long it stays on screen once it shows
	var/duration
	/// The world.time after which it is no longer worth showing
	var/hold_until = 0
	/// Called before it shows, and while it shows: a FALSE answer drops it. Null for always.
	var/datum/callback/relevant

/datum/alert_notice/proc/get_edge()
	return colours?["edge"] || alert_banner_kind_colours(ALERT_BANNER_COUNTDOWN)[1]

/datum/alert_notice/proc/get_text_colour()
	return colours?["text"] || "#ffffff"

/// Whether it is still worth showing
/datum/alert_notice/proc/still_holds()
	if(hold_until && world.time > hold_until)
		return FALSE
	if(relevant && !relevant.Invoke())
		return FALSE
	return TRUE

/**
 * Puts up a station notice, or changes the one under this id in place.
 *
 * * id - who it belongs to, to change or clear it later
 * * title - the heading. Short: it fits on one line.
 * * detail - one or two short lines under the heading, about 40 letters in all
 * * icon_name - the icon in the box
 * * colours - list("edge" = ..., "text" = ...), or null for blue and white
 * * duration - how long it stays on screen, or null for long enough to read
 * * hold - how long it may wait its turn, or null for ALERT_NOTICE_HOLD_TIME
 * * relevant - a callback that answers whether it still holds. It is asked before it shows and while it shows.
 */
/proc/show_alert_notice(id, title, detail, icon_name = "warning", list/colours, duration, hold, datum/callback/relevant)
	return SSamas.show_alert_notice(id, title, detail, icon_name, colours, duration, hold, relevant)

/// Takes a notice down by its id, waiting or on screen
/proc/clear_alert_notice(id)
	SSamas.clear_alert_notice(id)

/datum/controller/subsystem/amas
	/// Notices waiting their turn, oldest first, and the one on screen, by id
	var/list/alert_notices = list()
	/// The notice panel
	var/datum/alert_notice_display/alert_notice_display

/datum/controller/subsystem/amas/proc/show_alert_notice(id, title, detail, icon_name = "warning", list/colours, duration, hold, datum/callback/relevant)
	if(!id || !title)
		CRASH("An alert notice needs an id and a title.")
	var/datum/alert_notice/notice = alert_notices[id]
	if(isnull(notice))
		notice = new
		notice.id = id
		alert_notices[id] = notice
	notice.title = uppertext(title)
	notice.detail = detail
	notice.icon_name = icon_name || "warning"
	notice.colours = colours
	notice.duration = duration || max(ALERT_NOTICE_MIN_TIME, ALERT_NOTICE_MIN_TIME * 0.6 + length("[title][detail]") * ALERT_NOTICE_TIME_PER_LETTER)
	notice.hold_until = world.time + (hold || ALERT_NOTICE_HOLD_TIME)
	notice.relevant = relevant
	if(isnull(alert_notice_display))
		alert_notice_display = new
	alert_notice_display.notice_changed(notice)
	return notice

/datum/controller/subsystem/amas/proc/clear_alert_notice(id)
	var/datum/alert_notice/notice = alert_notices[id]
	if(isnull(notice))
		return
	alert_notices -= id
	alert_notice_display?.notice_cleared(notice)

/// The next notice worth showing, oldest first. Drops the ones that no longer hold.
/datum/controller/subsystem/amas/proc/next_alert_notice()
	RETURN_TYPE(/datum/alert_notice)
	for(var/id in alert_notices.Copy())
		var/datum/alert_notice/notice = alert_notices[id]
		if(notice.still_holds())
			return notice
		alert_notices -= id
	return null

/**
 * The notice panel's screen objects, shared by every screen, and the timing that shows notices one at a time.
 */
/datum/alert_notice_display
	/// The notice on screen
	var/datum/alert_notice/current
	/// "closed", "open" or "closing"
	var/state = "closed"
	var/atom/movable/screen/alert_notice/panel/panel
	var/atom/movable/screen/alert_notice/box/box
	var/atom/movable/screen/alert_notice/heading/heading
	var/atom/movable/screen/alert_notice/heading/detail/detail_text
	/// When the notice on screen has been up long enough
	var/close_timer
	/// The timer for the end of a fade
	var/step_timer

/datum/alert_notice_display/New()
	. = ..()
	panel = new
	box = new
	heading = new
	detail_text = new

/datum/alert_notice_display/Destroy()
	hide_from_everyone()
	QDEL_NULL(panel)
	QDEL_NULL(box)
	QDEL_NULL(heading)
	QDEL_NULL(detail_text)
	return ..()

/datum/alert_notice_display/proc/parts()
	return list(panel, box, heading, detail_text)

/datum/alert_notice_display/proc/show_to(client/viewer)
	if(state != "closed" && viewer)
		viewer.screen |= parts()

/datum/alert_notice_display/proc/hide_from_everyone()
	var/list/all_parts = parts()
	for(var/client/viewer as anything in GLOB.clients)
		viewer.screen -= all_parts

/// Puts the panel under the banner while one is up, or where the banner would be when none is
/datum/alert_notice_display/proc/reposition()
	var/below = SSamas.alert_display && SSamas.alert_display.state != "closed"
	var/where = below ? ALERT_NOTICE_SCREEN_LOC_BELOW : ALERT_NOTICE_SCREEN_LOC_TOP
	for(var/atom/movable/screen/part as anything in parts())
		part.screen_loc = where

/// A notice was put up or changed
/datum/alert_notice_display/proc/notice_changed(datum/alert_notice/notice)
	if(notice == current && state == "open")
		fill(notice)
		return
	if(state == "closed")
		show_next()

/// A notice was taken down
/datum/alert_notice_display/proc/notice_cleared(datum/alert_notice/notice)
	if(notice == current)
		close()

/datum/alert_notice_display/proc/show_next()
	var/datum/alert_notice/notice = SSamas.next_alert_notice()
	if(isnull(notice))
		state = "closed"
		current = null
		hide_from_everyone()
		return
	current = notice
	state = "open"
	fill(notice)
	reposition()
	for(var/atom/movable/screen/part as anything in parts())
		part.alpha = 0
		animate(part, alpha = 255, time = ALERT_NOTICE_FADE_TIME)
	var/list/all_parts = parts()
	for(var/client/viewer as anything in GLOB.clients)
		viewer.screen |= all_parts
	deltimer(close_timer)
	close_timer = addtimer(CALLBACK(src, PROC_REF(time_up)), notice.duration, TIMER_STOPPABLE)

/datum/alert_notice_display/proc/fill(datum/alert_notice/notice)
	panel.paint(notice.get_edge())
	box.paint(notice.get_edge(), notice.icon_name)
	heading.set_words(notice.title, notice.get_text_colour(), bold = TRUE)
	detail_text.set_words(notice.detail, "#e8e8e8")

/// The notice on screen has been up long enough: it is done, and the next one may show
/datum/alert_notice_display/proc/time_up()
	close_timer = null
	if(current)
		SSamas.alert_notices -= current.id
	close()

/datum/alert_notice_display/proc/close()
	if(state != "open")
		return
	state = "closing"
	deltimer(close_timer)
	close_timer = null
	for(var/atom/movable/screen/part as anything in parts())
		animate(part, alpha = 0, time = ALERT_NOTICE_FADE_TIME)
	deltimer(step_timer)
	step_timer = addtimer(CALLBACK(src, PROC_REF(closed)), ALERT_NOTICE_FADE_TIME, TIMER_STOPPABLE)

/datum/alert_notice_display/proc/closed()
	step_timer = null
	state = "closed"
	current = null
	hide_from_everyone()
	show_next()

/// The parts of the notice panel, all drawn on the same canvas so they share one screen_loc
/atom/movable/screen/alert_notice
	name = "notice"
	icon = 'modular_~maverick/icons/hud/alert_notice.dmi'
	icon_state = ""
	screen_loc = ALERT_NOTICE_SCREEN_LOC_TOP
	plane = ABOVE_HUD_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = APPEARANCE_UI

/// The dark panel, its coloured edge and the thin line under the heading
/atom/movable/screen/alert_notice/panel
	icon_state = "panel_fill"
	color = "#101418e6"
	layer = 1

/atom/movable/screen/alert_notice/panel/proc/paint(edge)
	cut_overlays()
	var/mutable_appearance/edge_strip = mutable_appearance(icon, "panel_edge", appearance_flags = RESET_COLOR)
	edge_strip.color = edge
	add_overlay(edge_strip)
	var/mutable_appearance/divider = mutable_appearance(icon, "panel_divider", appearance_flags = RESET_COLOR)
	divider.color = edge
	divider.alpha = 160
	add_overlay(divider)

/atom/movable/screen/alert_notice/box
	icon_state = "box"
	layer = 1.2

/atom/movable/screen/alert_notice/box/proc/paint(edge, icon_name)
	color = edge
	cut_overlays()
	if(!icon_exists(icon, "icon_[icon_name]"))
		icon_name = "warning"
	add_overlay(mutable_appearance(icon, "icon_[icon_name]", appearance_flags = RESET_COLOR))

/// The heading, one line in bold
/atom/movable/screen/alert_notice/heading
	layer = 1.3
	maptext_x = 6
	maptext_y = ALERT_NOTICE_ICON_HEIGHT - ALERT_NOTICE_PANEL_TOP - 13
	maptext_width = ALERT_BANNER_BAR_WIDTH - 10
	maptext_height = 12

/atom/movable/screen/alert_notice/heading/proc/set_words(words, colour, bold = FALSE)
	if(!words)
		maptext = null
		return
	var/shown = html_encode(words)
	maptext = "<span style='font-family: \"Grand9K Pixel\"; font-size: 6pt; color: [colour]'>[bold ? "<b>[shown]</b>" : shown]</span>"

/// The one or two lines under the heading
/atom/movable/screen/alert_notice/heading/detail
	maptext_y = 4
	maptext_height = 20
