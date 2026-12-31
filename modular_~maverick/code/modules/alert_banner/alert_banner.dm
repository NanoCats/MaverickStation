/**
 * Alert banners: a Payday style strip in the top right of everyone's screen.
 *
 * A banner is a coloured bar with words scrolling across it, and a small icon box to its right. There are four kinds,
 * and the kind sets the colour: yellow when something is going on, red when there is no way back, green when it is
 * over, and blue for a countdown, which shows a timer beside the words. Each banner can pick its own icon, and its own
 * colours in place of the kind's, so each threat can have a look of its own.
 *
 * Anything can put up a banner: an antagonist going loud, AMAS security, a nuke, an admin. Each banner has an id, so
 * whoever put it up can change it or take it down. Only one shows at a time: the one of the highest kind, and the newest
 * of those. The rest wait their turn. A banner can name a music track, which plays for everyone while it is up.
 *
 * The banner opens smoothly: the icon box fades in, the bar slides out of it to the left, then the words fade in. It
 * closes the same way, backwards.
 *
 * show_alert_banner() puts one up with any text. show_alert_preset() puts up one from the list in presets.dm.
 * clear_alert_banner() takes one down.
 */

/// One banner that wants to be on screen
/datum/alert_banner
	/// Who put it up, so they can change it or take it down: "security", "threat_wizard", "nuke_[ref]"
	var/id
	/// The words. They scroll, with /// between repeats.
	var/text
	/// One of the ALERT_BANNER_ kinds
	var/kind = ALERT_BANNER_ASSAULT
	/// The icon in the box: "warning", "padlock" and so on, from alert_banner.dmi. Null takes the kind's own.
	var/icon_name
	/// The music that plays while it is up, by name (see music.dm), or null for none
	var/music
	/// Which banner wins the screen: the highest priority, then the newest. Null takes the kind's (see
	/// alert_banner_kind_priority()). A routine station condition sits below an assault; a nuke countdown above it.
	var/priority
	/// Whether the bar's fill pulses red once a second while it is up. Null takes the kind's: only Endless pulses.
	var/pulse
	/// Its own colours, in place of the kind's: a list with "text", "bar" and, if it differs from the text, "trim" for the
	/// brackets and the icon box. Null takes the kind's.
	var/list/colours
	/// The world.time the countdown reaches zero, for a countdown banner, or 0
	var/countdown_end = 0
	/// The world.time it takes itself down, or 0 to stay until cleared
	var/expires_at = 0
	/// When it was put up or last changed, so the newest of a kind wins
	var/raised_at = 0

/datum/alert_banner/proc/get_icon_name()
	return icon_name || alert_banner_kind_icon(kind)

/datum/alert_banner/proc/get_priority()
	return isnull(priority) ? alert_banner_kind_priority(kind) : priority

/datum/alert_banner/proc/pulses()
	return isnull(pulse) ? alert_banner_kind_pulses(kind) : pulse

/// The colours it shows in: a list of the text colour, the bar colour and the trim colour, for the brackets and the box
/datum/alert_banner/proc/get_colours()
	var/list/kind_colours = alert_banner_kind_colours(kind)
	var/text_colour = colours?["text"] || kind_colours[1]
	return list(text_colour, colours?["bar"] || kind_colours[2], colours?["trim"] || text_colour)

/// The kind's place, quietest first. A higher kind takes the screen.
/proc/alert_banner_kind_rank(kind)
	var/list/kinds = ALERT_BANNER_KINDS
	return kinds.Find(kind)

/// The kind's two colours: the bright one for the words, brackets and box, and the dark one for the bar
/proc/alert_banner_kind_colours(kind)
	switch(kind)
		if(ALERT_BANNER_ENDLESS)
			return list("#ff2a55", "#4a0c18")
		if(ALERT_BANNER_SURVIVED)
			return list("#5cff6e", "#17401c")
		if(ALERT_BANNER_COUNTDOWN)
			return list("#8fe6ff", "#3a4c5a")
	return list("#ffe81a", "#4a4a10")

/// A kind's priority when the banner gives none
/proc/alert_banner_kind_priority(kind)
	switch(kind)
		if(ALERT_BANNER_SURVIVED)
			return ALERT_PRIORITY_SURVIVED
		if(ALERT_BANNER_COUNTDOWN)
			return ALERT_PRIORITY_COUNTDOWN
		if(ALERT_BANNER_ENDLESS)
			return ALERT_PRIORITY_ENDLESS
	return ALERT_PRIORITY_ASSAULT

/// Whether a kind's bar pulses by default. Only Endless does: the escalation the player has to notice.
/proc/alert_banner_kind_pulses(kind)
	return kind == ALERT_BANNER_ENDLESS

/// The icon a kind shows when the banner does not pick its own
/proc/alert_banner_kind_icon(kind)
	switch(kind)
		if(ALERT_BANNER_ENDLESS)
			return "padlock"
		if(ALERT_BANNER_COUNTDOWN)
			return "runner"
	return "warning"

/**
 * Puts up a banner, or changes the one already up under this id.
 *
 * * id - who it belongs to, to change or clear it later
 * * text - the words. Keep them short: they scroll, with /// between repeats.
 * * kind - ALERT_BANNER_ASSAULT (yellow), ALERT_BANNER_ENDLESS (red), ALERT_BANNER_SURVIVED (green) or ALERT_BANNER_COUNTDOWN (blue)
 * * icon_name - the icon in the box, or null for the kind's own
 * * music - a music name from music.dm to play while it is up, or null
 * * countdown - for a countdown banner, how long until zero, in deciseconds
 * * duration - how long until it takes itself down, in deciseconds. A green banner without one stays ALERT_BANNER_SURVIVED_TIME.
 * * colours - its own colours, as list("text" = "#d8b8ff", "bar" = "#1c3a9c"), with "trim" for the brackets and box
 *   if they differ from the text. Null for the kind's.
 * * pulse - TRUE or FALSE for whether the bar's fill pulses red once a second, or null for the kind's (only Endless)
 * * priority - which banner wins the screen, one of the ALERT_PRIORITY_ defines, or null for the kind's
 */
/proc/show_alert_banner(id, text, kind = ALERT_BANNER_ASSAULT, icon_name, music, countdown, duration, list/colours, pulse, priority)
	return SSamas.show_alert_banner(id, text, kind, icon_name, music, countdown, duration, colours, pulse, priority)

/// Takes a banner down by its id
/proc/clear_alert_banner(id)
	SSamas.clear_alert_banner(id)

/datum/controller/subsystem/amas
	/// Every banner that wants to be on screen, by id
	var/list/alert_banners = list()
	/// What everyone sees: the screen objects and the banner on them
	var/datum/alert_banner_display/alert_display

/datum/controller/subsystem/amas/proc/show_alert_banner(id, text, kind = ALERT_BANNER_ASSAULT, icon_name, music, countdown, duration, list/colours, pulse, priority)
	if(!id || !text)
		CRASH("An alert banner needs an id and some words.")
	if(!alert_banner_kind_rank(kind))
		CRASH("Unknown alert banner kind: [kind]")
	var/datum/alert_banner/banner = alert_banners[id]
	if(isnull(banner))
		banner = new
		banner.id = id
		alert_banners[id] = banner
	banner.text = uppertext(text)
	banner.kind = kind
	banner.icon_name = icon_name
	banner.music = music
	banner.colours = colours
	banner.pulse = pulse
	banner.priority = priority
	banner.countdown_end = countdown ? world.time + countdown : 0
	banner.raised_at = world.time
	if(!duration && kind == ALERT_BANNER_SURVIVED)
		duration = ALERT_BANNER_SURVIVED_TIME
	banner.expires_at = duration ? world.time + duration : 0
	if(duration)
		addtimer(CALLBACK(src, PROC_REF(expire_alert_banner), id), duration + 1)
	update_alert_display()
	return banner

/datum/controller/subsystem/amas/proc/clear_alert_banner(id)
	if(isnull(alert_banners[id]))
		return
	alert_banners -= id
	update_alert_display()

/// Takes a banner down when its time is up, unless it was put up again since with more time
/datum/controller/subsystem/amas/proc/expire_alert_banner(id)
	var/datum/alert_banner/banner = alert_banners[id]
	if(banner?.expires_at && banner.expires_at <= world.time)
		clear_alert_banner(id)

/// The banner that should be on screen: the highest priority, and the newest of those
/datum/controller/subsystem/amas/proc/pick_alert_banner()
	RETURN_TYPE(/datum/alert_banner)
	var/datum/alert_banner/best
	for(var/id in alert_banners)
		var/datum/alert_banner/banner = alert_banners[id]
		if(isnull(best))
			best = banner
			continue
		var/rank = banner.get_priority()
		var/best_rank = best.get_priority()
		if(rank > best_rank || (rank == best_rank && banner.raised_at > best.raised_at))
			best = banner
	return best

/// Shows whichever banner should be up, and plays whichever music should play
/datum/controller/subsystem/amas/proc/update_alert_display()
	if(isnull(alert_display))
		alert_display = new
	alert_display.show(pick_alert_banner())
	update_alert_music()

/**
 * The screen objects of the banner, shared by every screen, and the animation that opens and closes them.
 */
/datum/alert_banner_display
	/// The banner on screen, or the one opening
	var/datum/alert_banner/current
	/// The banner to open once the one on screen has closed
	var/datum/alert_banner/waiting
	/// "closed", "opening", "open" or "closing"
	var/state = "closed"
	var/atom/movable/screen/alert_banner/bar/bar
	/// The brackets, over the bar and the glow, so a pulse never dims them
	var/atom/movable/screen/alert_banner/frame/frame
	/// The brighter fill that fades in and out over the bar for a pulsing banner. Only clients that allow flashing see it.
	var/atom/movable/screen/alert_banner/glow/glow
	var/atom/movable/screen/alert_banner/box/box
	var/atom/movable/screen/alert_banner/words/words
	var/atom/movable/screen/alert_banner/words/timer
	/// The timer for the next step of the animation
	var/step_timer
	/// The words repeated as one loop, the letter the scroll has got to, and the timer that moves it on
	var/scroll_message
	var/scroll_position = 1
	var/scroll_timer
	/// The timer that ticks a countdown down
	var/countdown_timer
	/// The words, kind and icon on screen now, to tell a real change from a refresh
	var/shown_signature
	/// Whether the glow is pulsing now
	var/pulsing = FALSE

/datum/alert_banner_display/New()
	. = ..()
	bar = new
	frame = new
	glow = new
	box = new
	words = new
	timer = new
	timer.maptext_x = ALERT_BANNER_BAR_WIDTH - 34
	timer.maptext_width = 30

/datum/alert_banner_display/Destroy()
	hide_from_everyone()
	QDEL_NULL(bar)
	QDEL_NULL(frame)
	QDEL_NULL(glow)
	QDEL_NULL(box)
	QDEL_NULL(words)
	QDEL_NULL(timer)
	return ..()

/// Every screen object of the banner
/datum/alert_banner_display/proc/parts()
	return list(bar, frame, box, words, timer)

/// Whether a client sees the pulse. Players with the darkened flashes accessibility setting get a steady bar.
/proc/alert_banner_allows_pulse(client/viewer)
	return !viewer?.prefs?.read_preference(/datum/preference/toggle/darkened_flash)

/// Whether this client has the banner on screen
/datum/alert_banner_display/proc/is_shown_to(client/viewer)
	return state != "closed" && (box in viewer?.screen)

/datum/alert_banner_display/proc/show_to(client/viewer)
	if(state != "closed" && viewer)
		viewer.screen |= parts()
		if(pulsing && alert_banner_allows_pulse(viewer))
			viewer.screen |= glow

/datum/alert_banner_display/proc/hide_from_everyone()
	var/list/all_parts = parts() + glow
	for(var/client/viewer as anything in GLOB.clients)
		viewer.screen -= all_parts

/// Puts this banner on screen: opens it, swaps to it, or closes the one up when given nothing
/datum/alert_banner_display/proc/show(datum/alert_banner/banner)
	if(banner == current && state != "closing")
		// Same banner: change the words in place if they changed, without opening it again. A pulse that should go on
		// carries on without a restart.
		if(banner && state == "open" && shown_signature != signature_of(banner))
			fill(banner)
			if(banner.pulses())
				start_pulse()
			else
				stop_pulse()
		return
	waiting = banner
	switch(state)
		if("closed")
			open_waiting()
		if("closing")
			return // open_waiting runs when it has shut
		else
			close()

/datum/alert_banner_display/proc/signature_of(datum/alert_banner/banner)
	return "[banner.kind]|[banner.get_icon_name()]|[banner.text]|[banner.countdown_end]|[jointext(banner.get_colours(), ",")]|[banner.pulses()]"

/// Colours the parts, sets the icon and the words for a banner
/datum/alert_banner_display/proc/fill(datum/alert_banner/banner)
	shown_signature = signature_of(banner)
	var/list/colours = banner.get_colours()
	// A pulsing bar rests at a darker shade of its fill, and the glow brings it up to a stronger one
	var/list/fill_rgb = rgb2num(colours[2])
	bar.paint(banner.pulses() ? rgb(fill_rgb[1] * 0.3, fill_rgb[2] * 0.3, fill_rgb[3] * 0.3) : colours[2])
	glow.color = rgb(min(255, fill_rgb[1] * 1.3), min(255, fill_rgb[2] * 1.3), min(255, fill_rgb[3] * 1.3))
	frame.color = colours[3]
	box.paint(colours[3], banner.get_icon_name())
	var/timed = banner.countdown_end > 0
	words.maptext_width = (timed ? ALERT_BANNER_BAR_WIDTH - 40 : ALERT_BANNER_BAR_WIDTH - 8)
	words.text_colour = colours[1]
	timer.text_colour = "#ffffff"
	scroll_message = banner.text + ALERT_BANNER_SEPARATOR
	var/characters = timed ? ALERT_BANNER_CHARACTERS_TIMED : ALERT_BANNER_CHARACTERS
	while(length(scroll_message) < characters * 2)
		scroll_message += banner.text + ALERT_BANNER_SEPARATOR
	scroll_position = 1
	scroll()
	deltimer(countdown_timer)
	countdown_timer = null
	timer.set_words("")
	if(timed)
		tick_countdown()

/datum/alert_banner_display/proc/open_waiting()
	current = waiting
	waiting = null
	if(isnull(current))
		state = "closed"
		hide_from_everyone()
		return
	state = "opening"
	SSamas.alert_notice_display?.reposition()
	fill(current)
	// Start shut: the box clear, the bar squeezed into its right edge, the words clear
	box.alpha = 0
	bar.alpha = 0
	bar.transform = bar.shut_matrix()
	frame.alpha = 0
	frame.transform = bar.shut_matrix()
	words.alpha = 0
	timer.alpha = 0
	var/list/all_parts = parts()
	for(var/client/viewer as anything in GLOB.clients)
		viewer.screen |= all_parts
	animate(box, alpha = 255, time = ALERT_BANNER_BOX_TIME)
	deltimer(step_timer)
	step_timer = addtimer(CALLBACK(src, PROC_REF(open_bar)), ALERT_BANNER_BOX_TIME, TIMER_STOPPABLE)

/datum/alert_banner_display/proc/open_bar()
	animate(bar, alpha = 255, transform = matrix(), time = ALERT_BANNER_OPEN_TIME, easing = CUBIC_EASING | EASE_OUT)
	animate(frame, alpha = 255, transform = matrix(), time = ALERT_BANNER_OPEN_TIME, easing = CUBIC_EASING | EASE_OUT)
	step_timer = addtimer(CALLBACK(src, PROC_REF(open_words)), ALERT_BANNER_OPEN_TIME, TIMER_STOPPABLE)

/datum/alert_banner_display/proc/open_words()
	step_timer = null
	state = "open"
	animate(words, alpha = 255, time = ALERT_BANNER_TEXT_FADE)
	animate(timer, alpha = 255, time = ALERT_BANNER_TEXT_FADE)
	if(!scroll_timer)
		scroll_timer = addtimer(CALLBACK(src, PROC_REF(scroll)), ALERT_BANNER_SCROLL_DELAY, TIMER_STOPPABLE | TIMER_LOOP)
	if(current?.pulses())
		start_pulse()
	// Something else may have wanted the screen while we opened
	if(waiting)
		close()

/// Closes the banner: the words fade, the bar slides back into the box, the box fades
/datum/alert_banner_display/proc/close()
	if(state == "closed" || state == "closing")
		return
	state = "closing"
	stop_pulse()
	deltimer(step_timer)
	animate(words, alpha = 0, time = ALERT_BANNER_TEXT_FADE)
	animate(timer, alpha = 0, time = ALERT_BANNER_TEXT_FADE)
	step_timer = addtimer(CALLBACK(src, PROC_REF(close_bar)), ALERT_BANNER_TEXT_FADE, TIMER_STOPPABLE)

/datum/alert_banner_display/proc/close_bar()
	animate(bar, transform = bar.shut_matrix(), time = ALERT_BANNER_OPEN_TIME, easing = CUBIC_EASING | EASE_IN)
	animate(alpha = 0, time = 0)
	animate(frame, transform = bar.shut_matrix(), time = ALERT_BANNER_OPEN_TIME, easing = CUBIC_EASING | EASE_IN)
	animate(alpha = 0, time = 0)
	step_timer = addtimer(CALLBACK(src, PROC_REF(close_box)), ALERT_BANNER_OPEN_TIME, TIMER_STOPPABLE)

/datum/alert_banner_display/proc/close_box()
	animate(box, alpha = 0, time = ALERT_BANNER_BOX_TIME)
	step_timer = addtimer(CALLBACK(src, PROC_REF(closed)), ALERT_BANNER_BOX_TIME, TIMER_STOPPABLE)

/datum/alert_banner_display/proc/closed()
	step_timer = null
	deltimer(scroll_timer)
	scroll_timer = null
	deltimer(countdown_timer)
	countdown_timer = null
	state = "closed"
	stop_pulse()
	current = null
	shown_signature = null
	hide_from_everyone()
	if(waiting)
		open_waiting()
	else
		SSamas.alert_notice_display?.reposition()

/**
 * Starts the bar pulsing: the glow fades up over half a second and back down over the next, for as long as the banner
 * stays up. Only the fill pulses. The brackets, box, icon, words and timer keep their brightness. Calling it again while
 * it pulses changes nothing, so a timer tick or a refresh never restarts it.
 */
/datum/alert_banner_display/proc/start_pulse()
	if(pulsing)
		return
	pulsing = TRUE
	glow.alpha = 0
	for(var/client/viewer as anything in GLOB.clients)
		if(alert_banner_allows_pulse(viewer))
			viewer.screen |= glow
	animate(glow, alpha = ALERT_BANNER_PULSE_ALPHA, time = ALERT_BANNER_PULSE_TIME / 2, loop = -1, easing = SINE_EASING)
	animate(alpha = 0, time = ALERT_BANNER_PULSE_TIME / 2, easing = SINE_EASING)

/// Stops the pulse at once and takes the glow off every screen
/datum/alert_banner_display/proc/stop_pulse()
	if(!pulsing)
		return
	pulsing = FALSE
	animate(glow, alpha = 0, time = 0)
	for(var/client/viewer as anything in GLOB.clients)
		viewer.screen -= glow

/// Moves the words on by one letter, like a ticker
/datum/alert_banner_display/proc/scroll()
	if(!scroll_message)
		return
	var/loop_length = length(scroll_message)
	var/characters = current?.countdown_end ? ALERT_BANNER_CHARACTERS_TIMED : ALERT_BANNER_CHARACTERS
	var/shown = copytext(scroll_message, scroll_position) + copytext(scroll_message, 1, scroll_position)
	words.set_words(copytext(shown, 1, characters + 1))
	scroll_position = scroll_position % loop_length + 1

/// Shows the time left on a countdown, and comes back in a second
/datum/alert_banner_display/proc/tick_countdown()
	countdown_timer = null
	if(isnull(current) || !current.countdown_end)
		return
	var/left = max(0, round((current.countdown_end - world.time) / 10))
	var/minutes = round(left / 60)
	var/seconds = left % 60
	timer.set_words("[minutes < 10 ? "0" : ""][minutes]:[seconds < 10 ? "0" : ""][seconds]")
	if(left > 0)
		countdown_timer = addtimer(CALLBACK(src, PROC_REF(tick_countdown)), 1 SECONDS, TIMER_STOPPABLE)

/// The parts of the banner. Every part draws on the same 128 by 32 canvas, so they all share one screen_loc.
/atom/movable/screen/alert_banner
	name = "alert"
	icon = 'modular_~maverick/icons/hud/alert_banner.dmi'
	icon_state = ""
	screen_loc = ALERT_BANNER_SCREEN_LOC
	plane = ABOVE_HUD_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = APPEARANCE_UI

/// The dark bar with bright brackets at its corners. It opens from its right edge, out of the icon box.
/atom/movable/screen/alert_banner/bar
	icon_state = "bar_fill"
	layer = 1

/// Squeezed into the bar's right edge, which is where it opens from and shuts to
/atom/movable/screen/alert_banner/bar/proc/shut_matrix()
	var/squeeze = 0.02
	var/centre = ALERT_BANNER_ICON_WIDTH / 2
	return matrix(squeeze, 0, (ALERT_BANNER_BAR_WIDTH - centre) * (1 - squeeze), 0, 1, 0)

/atom/movable/screen/alert_banner/bar/proc/paint(fill)
	// A little see-through, like Payday's
	color = "[fill]e6"

/// The pulse: the bar's shape in a stronger shade of its fill, fading in and out over it
/atom/movable/screen/alert_banner/glow
	icon_state = "bar_fill"
	alpha = 0
	layer = 1.1

/// The four corner brackets, over the bar and the glow
/atom/movable/screen/alert_banner/frame
	icon_state = "bar_brackets"
	layer = 1.2

/// The bright square to the right of the bar, with the banner's icon in it
/atom/movable/screen/alert_banner/box
	icon_state = "box"
	layer = 1.2

/atom/movable/screen/alert_banner/box/proc/paint(trim, icon_name)
	color = trim
	cut_overlays()
	if(!icon_exists(icon, "icon_[icon_name]"))
		icon_name = "warning"
	add_overlay(mutable_appearance(icon, "icon_[icon_name]", appearance_flags = RESET_COLOR))

/// Words on the bar: the scrolling text, or the countdown's timer
/atom/movable/screen/alert_banner/words
	layer = 1.3
	maptext_x = 4
	// Grand9K's capitals are 7 pixels tall and start 3 pixels below the top of the maptext box, so this puts them in
	// the middle of the 22 pixel bar: 8 pixels clear above, 7 below.
	maptext_y = ALERT_BANNER_BAR_Y + 5
	maptext_width = ALERT_BANNER_BAR_WIDTH - 8
	maptext_height = 12
	/// The colour the words are written in
	var/text_colour = "#ffffff"

/atom/movable/screen/alert_banner/words/proc/set_words(new_words)
	if(!new_words)
		maptext = null
		return
	maptext = "<span style='font-family: \"Grand9K Pixel\"; font-size: 6pt; color: [text_colour]'>[html_encode(new_words)]</span>"
