/**
 * What the wanted system puts on people's screens.
 *
 * The wanted person sees their stars in the top right corner, GTA style: white while security can see them, grey once
 * security has lost sight of them and is searching, flashing when the search is about to be called off, and red and solid
 * at six stars. When the search ends the stars leave the screen, but the charges stay on the books.
 *
 * Everyone sees a banner across the top of the screen during the worst of it, Payday style: yellow while security
 * assaults someone at four or five stars, red while the Justice Enforcer Team is locked on, and green ALL CLEAR for a
 * little while after a locked-on target goes down.
 */
/atom/movable/screen/amas_wanted_star
	name = "wanted level"
	icon = 'modular_~maverick/icons/hud/amas_wanted.dmi'
	icon_state = "star_empty"
	plane = ABOVE_HUD_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	/// Which star this is, from 1 on the left to 6 on the right
	var/position = 1
	/// Whether the flashing animation is running
	var/flashing = FALSE

/atom/movable/screen/amas_wanted_star/Initialize(mapload, datum/hud/hud_owner, new_position)
	. = ..()
	position = new_position || 1
	screen_loc = "EAST-[AMAS_STARS_MAX - position]:-4,NORTH:-4"

/// Sets the star to "empty", "white", "grey" or "red", and starts or stops it flashing
/atom/movable/screen/amas_wanted_star/proc/show(state, flash)
	icon_state = "star_[state]"
	flash = flash && state != "empty"
	if(flash == flashing)
		return
	flashing = flash
	if(flashing)
		animate(src, alpha = 40, time = 0.4 SECONDS, loop = -1)
		animate(alpha = 255, time = 0.4 SECONDS)
	else
		animate(src, alpha = 255, time = 0)

/// The coloured strip across the top of the screen
/atom/movable/screen/amas_banner
	name = "security banner"
	icon = 'modular_~maverick/icons/hud/amas_wanted.dmi'
	icon_state = "banner_yellow"
	screen_loc = "WEST,NORTH-1 to EAST,NORTH-1"
	plane = ABOVE_HUD_PLANE
	alpha = 210
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/// The words on the banner
/atom/movable/screen/amas_banner_text
	name = "security banner"
	screen_loc = "CENTER-7,NORTH-1"
	plane = ABOVE_HUD_PLANE
	layer = ABOVE_ALL_MOB_LAYER
	maptext_width = 480
	maptext_height = 32
	maptext_y = 9
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/datum/controller/subsystem/amas
	/// What the banner shows: one of the AMAS_BANNER_ defines, or null for no banner
	var/banner_state
	/// Set by an admin to force a banner, or null to let the wanted system pick
	var/banner_override
	/// The banner strip and text, shared by every screen
	var/atom/movable/screen/amas_banner/banner
	var/atom/movable/screen/amas_banner_text/banner_text

/// Works out which banner should show and puts it up or takes it down
/datum/controller/subsystem/amas/proc/update_banner()
	var/new_state = banner_override
	var/datum/amas_wanted/locked
	if(isnull(new_state))
		for(var/datum/amas_wanted/entry as anything in wanted)
			if(entry.locked_on)
				locked = entry
				new_state = AMAS_BANNER_LOCKED_ON
				break
			if(entry.active && entry.stars >= AMAS_STARS_LETHAL)
				new_state = AMAS_BANNER_ASSAULT
		if(isnull(new_state) && world.time < all_clear_until)
			new_state = AMAS_BANNER_ALL_CLEAR
	if(new_state == banner_state && (new_state != AMAS_BANNER_LOCKED_ON || banner_text?.maptext))
		return
	set_banner(new_state, locked)

/datum/controller/subsystem/amas/proc/set_banner(new_state, datum/amas_wanted/locked)
	banner_state = new_state
	if(isnull(new_state))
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
			text = "WARNING /// [locked_name] LOCKED ON /// PLEASE REMAIN CLEAR"
			colour = "#ffd8d8"
			banner.icon_state = "banner_red"
		if(AMAS_BANNER_ASSAULT)
			text = "SECURITY ASSAULT IN PROGRESS /// SECURITY ASSAULT IN PROGRESS"
			colour = "#201a00"
			banner.icon_state = "banner_yellow"
		else
			text = "ALL CLEAR /// ALL CLEAR /// ALL CLEAR"
			colour = "#dfffdf"
			banner.icon_state = "banner_green"
	banner_text.maptext = MAPTEXT_GRAND9K("<div style='text-align:center;color:[colour]'><b>[text]</b></div>")
	for(var/client/viewer as anything in GLOB.clients)
		viewer.screen |= list(banner, banner_text)

/// Someone logged in: put up the banner, and their stars if they are wanted
/datum/controller/subsystem/amas/proc/on_mob_logged_in(datum/source, mob/new_mob)
	SIGNAL_HANDLER
	var/client/viewer = new_mob.client
	if(isnull(viewer))
		return
	if(banner_state && banner)
		viewer.screen |= list(banner, banner_text)
	if(!isliving(new_mob))
		return
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry.get_person() == new_mob)
			entry.update_stars()
