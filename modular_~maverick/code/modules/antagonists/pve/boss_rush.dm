/**
 * Boss Rush: a debug mode for testing NPC antagonists without waiting for the storyteller.
 *
 * An admin starts it from the AMAS control panel's Tools tab, or with the Boss Rush verb. It deploys NPC antagonists one
 * after another. Each one is announced with what it is and where it landed, and admins and ghosts get a link that
 * follows it. The next one comes a short breather after the current one dies, or when the time limit runs out.
 *
 * Every NPC antagonist the storyteller can run by itself needs a /datum/boss_rush_entry here. The boss_rush_roster unit
 * test fails if a ghost role event has a wild_type with no entry, so new ones can't be forgotten.
 */

#define BOSS_RUSH_PLACE_HALLWAYS "Station hallways"
#define BOSS_RUSH_PLACE_USUAL "Their usual way in"
#define BOSS_RUSH_PLACE_HERE "Where I stand"

/// The Boss Rush, made the first time an admin starts one
GLOBAL_DATUM(boss_rush, /datum/boss_rush)

/datum/boss_rush
	/// Whether bosses are being deployed
	var/running = FALSE
	/// The entries the admin picked
	var/list/datum/boss_rush_entry/roster = list()
	/// Entries still to come this lap. A fresh shuffled lap starts when it runs out.
	var/list/datum/boss_rush_entry/queue = list()
	/// Where bosses are put: one of the BOSS_RUSH_PLACE defines
	var/placement = BOSS_RUSH_PLACE_HALLWAYS
	/// The spot the admin stood on, for BOSS_RUSH_PLACE_HERE
	var/turf/here
	/// How long a boss gets before the next one comes anyway. The old one stays.
	var/time_limit = 10 MINUTES
	/// The pause between a boss going down and the next one
	var/breather = 30 SECONDS
	/// Whether the station hears about each boss too, not only admins and ghosts
	var/station_announcement = TRUE
	/// The boss we are waiting on
	var/mob/living/current_boss
	/// What the current boss is
	var/datum/boss_rush_entry/current_entry
	/// Timer for the next deployment, or the current boss's time limit
	var/next_timer
	/// world.time the next boss is due
	var/next_due = 0
	/// How many bosses this rush has deployed
	var/deployed = 0
	/// How many of them went down
	var/defeated = 0

/datum/boss_rush/Destroy()
	stop()
	here = null
	return ..()

/// Starts deploying bosses. The first one comes after a few seconds.
/datum/boss_rush/proc/start(list/datum/boss_rush_entry/picked, new_placement, turf/new_here)
	if(!length(picked))
		return FALSE
	stop()
	roster = picked.Copy()
	queue = list()
	placement = new_placement
	here = new_here
	deployed = 0
	defeated = 0
	running = TRUE
	schedule_next(5 SECONDS)
	return TRUE

/// Stops the rush. Bosses already out stay unless delete_bosses is set.
/datum/boss_rush/proc/stop(delete_bosses = FALSE)
	running = FALSE
	if(next_timer)
		deltimer(next_timer)
		next_timer = null
	next_due = 0
	var/mob/living/boss = current_boss
	release_boss()
	if(delete_bosses && !QDELETED(boss))
		qdel(boss)

/// Deploys the next boss in a moment
/datum/boss_rush/proc/schedule_next(delay)
	if(next_timer)
		deltimer(next_timer)
	next_due = world.time + delay
	next_timer = addtimer(CALLBACK(src, PROC_REF(deploy_next)), delay, TIMER_STOPPABLE)

/// Takes the next entry from the lap, shuffling a new lap when this one is done
/datum/boss_rush/proc/next_entry()
	if(!length(queue))
		queue = shuffle(roster.Copy())
	var/datum/boss_rush_entry/entry = queue[1]
	queue.Cut(1, 2)
	return entry

/// Deploys one boss now. Returns the boss, or null if nothing could be put down.
/datum/boss_rush/proc/deploy_next(turf/forced_spot)
	// Called early by an admin or a test, a deployment still waiting must not fire as well
	if(next_timer)
		deltimer(next_timer)
		next_timer = null
	if(!running)
		return null
	if(current_boss)
		// The old boss ran out of time. It stays where it is; we stop waiting on it.
		message_admins("Boss Rush: time is up for [current_boss] ([current_entry.name]), so the next one is coming. [ADMIN_FLW(current_boss)]")
		release_boss()
	var/datum/boss_rush_entry/entry = next_entry()
	var/use_usual = placement == BOSS_RUSH_PLACE_USUAL
	var/turf/spot = forced_spot
	if(isnull(spot))
		switch(placement)
			if(BOSS_RUSH_PLACE_HERE)
				spot = here
			if(BOSS_RUSH_PLACE_USUAL)
				spot = entry.usual_spawn_turf()
		if(isnull(spot))
			// No usual way in on this map, or no spot was saved: a hallway always works
			use_usual = FALSE
			spot = boss_rush_hallway_turf()
	if(isnull(spot))
		message_admins("Boss Rush: found nowhere to put [entry.name]. Trying again in a minute.")
		schedule_next(1 MINUTES)
		return null
	var/mob/living/boss = entry.deploy(spot, use_usual)
	if(QDELETED(boss))
		message_admins("Boss Rush: [entry.name] failed to spawn. Trying the next one in a minute.")
		schedule_next(1 MINUTES)
		return null
	current_boss = boss
	current_entry = entry
	deployed++
	RegisterSignal(boss, COMSIG_LIVING_DEATH, PROC_REF(on_boss_down))
	RegisterSignal(boss, COMSIG_QDELETING, PROC_REF(on_boss_down))
	announce(boss, entry, spot, use_usual)
	if(time_limit > 0)
		next_due = world.time + time_limit
		next_timer = addtimer(CALLBACK(src, PROC_REF(deploy_next)), time_limit, TIMER_STOPPABLE)
	else
		next_due = 0
	return boss

/// Stops watching the current boss
/datum/boss_rush/proc/release_boss()
	if(current_boss)
		UnregisterSignal(current_boss, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	current_boss = null
	current_entry = null

/// The current boss died or was deleted: a short breather, then the next one
/datum/boss_rush/proc/on_boss_down(mob/living/source)
	SIGNAL_HANDLER
	if(source != current_boss)
		return
	defeated++
	var/name = current_entry.name
	var/turf/where = get_turf(source)
	release_boss()
	if(!running)
		return
	message_admins("Boss Rush: [name] is down[where ? " in [get_area_name(where, TRUE)]" : ""]. The next one comes in [DisplayTimeText(breather)].")
	schedule_next(breather)

/// Tells admins and ghosts where the boss is, with a link to follow it, and the station if that is on
/datum/boss_rush/proc/announce(mob/living/boss, datum/boss_rush_entry/entry, turf/spot, used_usual_way)
	var/where = used_usual_way ? entry.usual_way_text(spot) : get_area_name(spot, TRUE)
	var/follow_link = "<a href='byond://?_src_=holder;[HrefToken(forceGlobal = TRUE)];adminplayerobservefollow=[REF(boss)]'>Follow it</a>"
	var/jump_link = "<a href='byond://?_src_=holder;[HrefToken(forceGlobal = TRUE)];adminplayerobservecoodjump=1;X=[spot.x];Y=[spot.y];Z=[spot.z]'>Jump to where it landed</a>"
	message_admins(span_adminnotice("<b>Boss Rush #[deployed]:</b> [entry.name] deployed to [where]. [follow_link] | [jump_link]"))
	log_admin("Boss Rush: [entry.name] ([boss.type]) deployed at [AREACOORD(spot)].")
	deadchat_broadcast(" [entry.name] deployed to [where].", "<b>Boss Rush</b>", follow_target = boss, turf_target = spot, message_type = DEADCHAT_ANNOUNCEMENT)
	if(station_announcement)
		minor_announce("[entry.name] deployed to [where].", "Boss Rush")

/// A line for the AMAS control panel
/datum/boss_rush/proc/status_text()
	if(!running)
		return "Off"
	var/list/parts = list()
	if(current_boss)
		parts += "[current_entry.name] is out ([DisplayTimeText(max(next_due - world.time, 0))] left)"
	else if(next_due)
		parts += "next boss in [DisplayTimeText(max(next_due - world.time, 0))]"
	parts += "[deployed] deployed, [defeated] down"
	return jointext(parts, ", ")

/**
 * A random open spot in a station hallway, primary hallways first. The boss lands in plain sight, which is the point
 * of a debug mode. Null only on a map without usable hallways or station floor.
 */
/proc/boss_rush_hallway_turf()
	for(var/hallway_type in list(/area/station/hallway/primary, /area/station/hallway))
		var/list/turfs = get_area_turfs(hallway_type, 0, TRUE)
		for(var/attempt in 1 to 50)
			if(!length(turfs))
				break
			var/turf/candidate = pick_n_take(turfs)
			if(boss_rush_spot_ok(candidate))
				return candidate
	return get_safe_random_station_turf()

/// Whether a boss can stand here: station floor with air, nothing solid in the way
/proc/boss_rush_spot_ok(turf/candidate)
	if(!isopenturf(candidate) || isgroundlessturf(candidate) || candidate.density || !is_station_level(candidate.z))
		return FALSE
	if(!is_safe_turf(candidate))
		return FALSE
	for(var/atom/movable/thing in candidate)
		if(thing.density)
			return FALSE
	return TRUE

/// One entry per selectable boss, made once
/proc/boss_rush_entries()
	var/static/list/datum/boss_rush_entry/entries
	if(isnull(entries))
		entries = list()
		for(var/entry_type in subtypesof(/datum/boss_rush_entry))
			var/datum/boss_rush_entry/entry = new entry_type
			if(entry.selectable)
				entries += entry
			else
				qdel(entry)
	return entries

/**
 * One kind of NPC antagonist Boss Rush can deploy.
 *
 * Its mob type is the same one the storyteller spawns when no ghost takes the role, so Boss Rush tests exactly what
 * shows up in a real round.
 */
/datum/boss_rush_entry
	/// What the announcement calls it
	var/name = "Debug boss"
	/// The mob to spawn. It sets itself up as an NPC antagonist in Initialize.
	var/mob/living/mob_type
	/// Whether admins can pick it. Off for the base type and test entries.
	var/selectable = FALSE

/// Where this kind of antagonist comes in during a real round, or null to use a hallway instead
/datum/boss_rush_entry/proc/usual_spawn_turf()
	return null

/// How the announcement names the usual way in
/datum/boss_rush_entry/proc/usual_way_text(turf/spot)
	return get_area_name(spot, TRUE)

/// Spawns the boss at a spot. usual_way is set when the spot came from usual_spawn_turf().
/datum/boss_rush_entry/proc/deploy(turf/spot, usual_way)
	return new mob_type(spot)

/datum/boss_rush_entry/voidwalker
	name = "Voidwalker"
	mob_type = /mob/living/basic/voidwalker/wild
	selectable = TRUE

/datum/boss_rush_entry/voidwalker/usual_spawn_turf()
	return find_space_spawn()

/datum/boss_rush_entry/voidwalker/usual_way_text(turf/spot)
	return "space near the station"

/datum/boss_rush_entry/voidwalker/deploy(turf/spot, usual_way)
	. = ..()
	playsound(spot, 'sound/effects/magic/ethereal_exit.ogg', 50, TRUE, -1)

/datum/boss_rush_entry/changeling
	name = "Space Changeling"
	mob_type = /mob/living/carbon/human/pve_changeling
	selectable = TRUE

/datum/boss_rush_entry/changeling/usual_spawn_turf()
	return amas_changeling_meteor_start()

/datum/boss_rush_entry/changeling/usual_way_text(turf/spot)
	return "a meat meteor headed for the station"

/// Its usual way in is a meat meteor, like the real event
/datum/boss_rush_entry/changeling/deploy(turf/spot, usual_way)
	var/mob/living/carbon/human/pve_changeling/changeling = new mob_type(spot)
	if(usual_way)
		var/obj/effect/meteor/meaty/changeling/meteor = new(spot, get_random_station_turf())
		changeling.forceMove(meteor)
	return changeling

/datum/boss_rush_entry/nightmare
	name = "Nightmare"
	mob_type = /mob/living/carbon/human/pve_nightmare
	selectable = TRUE

/datum/boss_rush_entry/nightmare/usual_spawn_turf()
	return find_maintenance_spawn(atmos_sensitive = TRUE, require_darkness = TRUE)

/datum/boss_rush_entry/lone_operative
	name = "Lone Operative"
	mob_type = /mob/living/carbon/human/pve_lone_operative
	selectable = TRUE

/datum/boss_rush_entry/lone_operative/usual_spawn_turf()
	return find_maintenance_spawn()

/// Put down on the station, a wizard skips the den and the Federation announces it at once
/datum/boss_rush_entry/wizard
	name = "Space Wizard"
	mob_type = /mob/living/carbon/human/pve_wizard
	selectable = TRUE

/datum/boss_rush_entry/wizard/usual_spawn_turf()
	SSmapping.lazy_load_template(LAZY_TEMPLATE_KEY_WIZARDDEN)
	if(!length(GLOB.wizardstart))
		return null
	return get_turf(pick(GLOB.wizardstart))

/datum/boss_rush_entry/wizard/usual_way_text(turf/spot)
	return "the Wizard Federation den"

ADMIN_VERB(boss_rush, R_SPAWN, "Boss Rush", "Debug mode for NPC antagonists: deploys them one after another, each announced with a link to follow it.", ADMIN_CATEGORY_EVENTS)
	if(SSticker.current_state != GAME_STATE_PLAYING)
		to_chat(user, span_warning("Boss Rush needs a round in progress."))
		return
	var/datum/boss_rush/rush = GLOB.boss_rush
	if(rush?.running)
		boss_rush_running_menu(user, rush)
		return
	var/list/entries_by_name = list()
	for(var/datum/boss_rush_entry/entry as anything in boss_rush_entries())
		entries_by_name[entry.name] = entry
	var/list/picked_names = tgui_input_checkboxes(user, "Which NPC antagonists? They come one at a time in a random order, and the order reshuffles after each lap.", "Boss Rush", sort_list(entries_by_name), min_checked = 1)
	if(!length(picked_names))
		return
	var/new_placement = tgui_alert(user, "Where do they land? Hallways put them in plain sight. Their usual way in is the same as a real round (maintenance, space, a meteor, the wizard den).", "Boss Rush", list(BOSS_RUSH_PLACE_HALLWAYS, BOSS_RUSH_PLACE_USUAL, BOSS_RUSH_PLACE_HERE))
	if(!new_placement)
		return
	var/list/picked = list()
	for(var/name in picked_names)
		picked += entries_by_name[name]
	if(isnull(GLOB.boss_rush))
		GLOB.boss_rush = new
	rush = GLOB.boss_rush
	rush.start(picked, new_placement, get_turf(user.mob))
	log_admin("[key_name(user)] started Boss Rush: [jointext(picked_names, ", ")], placed in [LOWER_TEXT(new_placement)].")
	message_admins("[key_name_admin(user)] started Boss Rush: [jointext(picked_names, ", ")]. The first boss comes in a few seconds.")
	BLACKBOX_LOG_ADMIN_VERB("Boss Rush")

/// What an admin can do while Boss Rush is running
/proc/boss_rush_running_menu(client/user, datum/boss_rush/rush)
	var/static/list/choices = list("Next boss now", "Change time limit", "Station announcements on or off", "Stop", "Stop and delete the current boss")
	var/choice = tgui_input_list(user, "Boss Rush is running: [rush.status_text()].", "Boss Rush", choices)
	if(!choice || !rush.running)
		return
	switch(choice)
		if("Next boss now")
			rush.deploy_next()
			message_admins("[key_name_admin(user)] skipped Boss Rush to the next boss.")
		if("Change time limit")
			var/minutes = tgui_input_number(user, "Minutes a boss gets before the next one comes anyway. The old one stays. 0 waits for it to die, however long that takes.", "Boss Rush", rush.time_limit / (1 MINUTES), max_value = 120, min_value = 0)
			if(isnull(minutes))
				return
			rush.time_limit = minutes MINUTES
			message_admins("[key_name_admin(user)] set the Boss Rush time limit to [minutes] minutes. It counts from the next boss.")
		if("Station announcements on or off")
			rush.station_announcement = !rush.station_announcement
			message_admins("[key_name_admin(user)] turned Boss Rush station announcements [rush.station_announcement ? "on" : "off"].")
		if("Stop", "Stop and delete the current boss")
			rush.stop(delete_bosses = (choice == "Stop and delete the current boss"))
			log_admin("[key_name(user)] stopped Boss Rush.")
			message_admins("[key_name_admin(user)] stopped Boss Rush.")

#undef BOSS_RUSH_PLACE_HALLWAYS
#undef BOSS_RUSH_PLACE_USUAL
#undef BOSS_RUSH_PLACE_HERE
