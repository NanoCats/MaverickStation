/**
 * What the wanted system puts on people's screens.
 *
 * The wanted person sees their stars in the top right corner, GTA style: white while security can see them, grey once
 * security has lost sight of them and is searching, flashing when the search is about to be called off, and red and solid
 * at six stars. When the search ends the stars leave the screen, but the charges stay on the books.
 *
 * Everyone sees a banner under the stars during the worst of it, Payday style, with the words scrolling across:
 * yellow while security assaults someone at four or five stars, red while the Justice Enforcer Team is locked on, and
 * green ALL CLEAR for a little while after a locked-on target goes down. It is the shared alert banner (see
 * alert_banner/), under the id "security", so a bigger alert like an armed nuke takes the screen from it.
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

/datum/controller/subsystem/amas
	/// What the banner shows: one of the AMAS_BANNER_ defines, or null for no banner
	var/banner_state
	/// Set by an admin to force a banner, or null to let the wanted system pick
	var/banner_override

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
	// A lock-on goes through again, in case the name on it changed
	if(new_state == banner_state && new_state != AMAS_BANNER_LOCKED_ON)
		return
	set_banner(new_state, locked)

/// Puts security's banner up through the shared alert banner (see alert_banner/), or takes it down
/datum/controller/subsystem/amas/proc/set_banner(new_state, datum/amas_wanted/locked)
	banner_state = new_state
	switch(new_state)
		if(null)
			clear_alert_banner("security")
		if(AMAS_BANNER_LOCKED_ON)
			show_alert_preset("locked_on", "security", (locked && locked.name != "Unknown") ? locked.name : null)
		if(AMAS_BANNER_TARGET_LOST)
			show_alert_preset("target_lost", "security")
		if(AMAS_BANNER_ASSAULT)
			show_alert_preset("security_assault", "security")
		else
			show_alert_preset("all_clear", "security", duration = max(1, all_clear_until - world.time))

/// Someone logged in: put up the banner, and their stars if they are wanted
/datum/controller/subsystem/amas/proc/on_mob_logged_in(datum/source, mob/new_mob)
	SIGNAL_HANDLER
	var/client/viewer = new_mob.client
	if(isnull(viewer))
		return
	alert_display?.show_to(viewer)
	alert_notice_display?.show_to(viewer)
	alert_music?.play_to(viewer)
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
