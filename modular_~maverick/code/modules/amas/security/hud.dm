/**
 * What the wanted system puts on people's screens.
 *
 * The wanted person sees their stars in the top right corner, GTA style: white while security can see them, grey once
 * security has lost sight of them and is searching, flashing when the search is about to be called off, and red and solid
 * at six stars. When the search ends the stars leave the screen, but the charges stay on the books.
 *
 * Everyone sees a thin banner under the stars during the worst of it, Payday style, with the words scrolling across:
 * yellow while security assaults someone at four or five stars, red while the Justice Enforcer Team is locked on, and
 * green ALL CLEAR for a little while after a locked-on target goes down. It sits in the top right, clear of the action
 * buttons that fill the top left.
 */
/atom/movable/screen/amas_wanted_star
	name = "wanted level"
	icon = 'modular_~maverick/icons/hud/amas_wanted.dmi'
	icon_state = "star_small_empty"
	plane = ABOVE_HUD_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	/// Which star this is, from 1 on the left to 6 on the right
	var/position = 1
	/// Whether the flashing animation is running
	var/flashing = FALSE

/atom/movable/screen/amas_wanted_star/Initialize(mapload, datum/hud/hud_owner, new_position)
	. = ..()
	position = new_position || 1
	// Half size stars, 16 pixels apart, along the top edge of the right hand corner
	screen_loc = "EAST:[4 - (AMAS_STARS_MAX - position) * 16],NORTH:-2"

/// Sets the star to "empty", "white", "grey" or "red", and starts or stops it flashing
/atom/movable/screen/amas_wanted_star/proc/show(state, flash)
	icon_state = "star_small_[state]"
	flash = flash && state != "empty"
	if(flash == flashing)
		return
	flashing = flash
	if(flashing)
		animate(src, alpha = 40, time = 0.4 SECONDS, loop = -1)
		animate(alpha = 255, time = 0.4 SECONDS)
	else
		animate(src, alpha = 255, time = 0)

/// The coloured strip under the stars
/atom/movable/screen/amas_banner
	name = "security banner"
	icon = 'modular_~maverick/icons/hud/amas_wanted.dmi'
	icon_state = "banner_thin_yellow"
	screen_loc = "EAST-7,NORTH:-2 to EAST,NORTH:-2" // AMAS_BANNER_TILES wide
	plane = ABOVE_HUD_PLANE
	alpha = 210
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/// The words on the banner, scrolling right to left
/atom/movable/screen/amas_banner_text
	name = "security banner"
	screen_loc = "EAST-7,NORTH:-2" // The left end of the banner
	plane = ABOVE_HUD_PLANE
	layer = ABOVE_ALL_MOB_LAYER
	maptext_width = AMAS_BANNER_TILES * 32
	maptext_height = 16
	maptext_y = 2
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/datum/controller/subsystem/amas
	/// What the banner shows: one of the AMAS_BANNER_ defines, or null for no banner
	var/banner_state
	/// Set by an admin to force a banner, or null to let the wanted system pick
	var/banner_override
	/// The banner strip and text, shared by every screen
	var/atom/movable/screen/amas_banner/banner
	var/atom/movable/screen/amas_banner_text/banner_text
	/// The banner's words, repeated, as one loop that scrolls past
	var/banner_message
	/// The colour of the banner's words
	var/banner_text_colour
	/// How far along the loop the scrolling has got, in characters
	var/banner_scroll = 1
	/// The timer that scrolls the words
	var/banner_scroll_timer

/// Works out which banner should show and puts it up or takes it down
/datum/controller/subsystem/amas/proc/update_banner()
	var/new_state = banner_override
	var/datum/amas_wanted/locked
	if(isnull(new_state))
		// The freshest chase decides: someone being chased right now beats a trail that went cold
		var/lost = FALSE
		for(var/datum/amas_wanted/entry as anything in wanted)
			if(!entry.locked_on && !(entry.active && entry.stars >= AMAS_STARS_LETHAL))
				continue
			var/unseen_for = world.time - entry.last_seen_at
			if(unseen_for >= AMAS_BANNER_GONE_AFTER)
				continue
			if(unseen_for >= AMAS_BANNER_LOST_AFTER)
				lost = TRUE
				continue
			if(entry.locked_on)
				locked = entry
				new_state = AMAS_BANNER_LOCKED_ON
				break
			new_state = AMAS_BANNER_ASSAULT
		if(isnull(new_state) && lost)
			new_state = AMAS_BANNER_TARGET_LOST
		if(isnull(new_state) && world.time < all_clear_until)
			new_state = AMAS_BANNER_ALL_CLEAR
	if(new_state == banner_state && (new_state != AMAS_BANNER_LOCKED_ON || banner_text?.maptext))
		return
	set_banner(new_state, locked)

/datum/controller/subsystem/amas/proc/set_banner(new_state, datum/amas_wanted/locked)
	banner_state = new_state
	if(isnull(new_state))
		deltimer(banner_scroll_timer)
		banner_scroll_timer = null
		for(var/client/viewer as anything in GLOB.clients)
			viewer.screen -= list(banner, banner_text)
		return
	if(isnull(banner))
		banner = new
		banner_text = new
	var/text
	var/colour
	switch(new_state)
		if(AMAS_BANNER_LOCKED_ON)
			var/locked_name = (locked && locked.name != "Unknown") ? uppertext(locked.name) : "TARGET"
			text = "WARNING /// [locked_name] LOCKED ON /// PLEASE REMAIN CLEAR /// "
			colour = "#ffd8d8"
			banner.icon_state = "banner_thin_red"
		if(AMAS_BANNER_TARGET_LOST)
			text = "TARGET LOST /// SEARCHING LAST KNOWN POSITION /// "
			colour = "#201a00"
			banner.icon_state = "banner_thin_yellow"
		if(AMAS_BANNER_ASSAULT)
			text = "SECURITY ASSAULT IN PROGRESS /// "
			colour = "#201a00"
			banner.icon_state = "banner_thin_yellow"
		else
			text = "ALL CLEAR /// "
			colour = "#dfffdf"
			banner.icon_state = "banner_thin_green"
	// Repeat the words until the loop is longer than the banner, so it never runs out mid scroll
	banner_message = text
	while(length(banner_message) < AMAS_BANNER_CHARACTERS * 2)
		banner_message += text
	banner_text_colour = colour
	banner_scroll = 1
	scroll_banner()
	if(!banner_scroll_timer)
		banner_scroll_timer = addtimer(CALLBACK(src, PROC_REF(scroll_banner)), AMAS_BANNER_SCROLL_DELAY, TIMER_STOPPABLE | TIMER_LOOP)
	for(var/client/viewer as anything in GLOB.clients)
		viewer.screen |= list(banner, banner_text)

/// Moves the banner's words one character along, like a ticker
/datum/controller/subsystem/amas/proc/scroll_banner()
	if(isnull(banner_text) || !banner_message)
		return
	var/loop_length = length(banner_message)
	banner_scroll = banner_scroll % loop_length + 1
	var/shown = copytext(banner_message, banner_scroll) + copytext(banner_message, 1, banner_scroll)
	shown = copytext(shown, 1, AMAS_BANNER_CHARACTERS + 1)
	banner_text.maptext = MAPTEXT_GRAND9K("<span style='color:[banner_text_colour]'><b>[html_encode(shown)]</b></span>")

/// Someone logged in: put up the banner, and their stars if they are wanted
/datum/controller/subsystem/amas/proc/on_mob_logged_in(datum/source, mob/new_mob)
	SIGNAL_HANDLER
	var/client/viewer = new_mob.client
	if(isnull(viewer))
		return
	if(banner_state && banner)
		viewer.screen |= list(banner, banner_text)
	// Someone who stopped being a ghost keeps the images ghosts were shown, so take the stars over people's heads away
	if(!isobserver(new_mob))
		for(var/datum/amas_wanted/entry as anything in wanted)
			if(entry.observer_marker_image)
				viewer.images -= entry.observer_marker_image
	if(!isliving(new_mob))
		return
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry.get_person() == new_mob)
			entry.update_stars()
