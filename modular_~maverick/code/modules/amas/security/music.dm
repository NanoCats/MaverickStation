/**
 * Wanted music: a loop plays for anyone with stars on their screen, and gets more intense as the stars climb.
 *
 * Four loops ship with the game, one per tier, plus a short stinger that covers the change when the heat goes up.
 * A server can play its own music instead. Anything in config/maverick/wanted_music/ named for a tier plays for that
 * tier: low.ogg, or several files like low_1.ogg and low_rooftops.ogg, or any files in a low/ folder. With several,
 * one is picked at random each time the tier starts. stinger.ogg replaces the stinger. That folder is not committed,
 * so music that cannot be hosted in the repository stays on the server. Each tier has a volume trim in the config,
 * so a host can level tracks that were mastered at different loudness.
 *
 * Tracks rarely share a key, so the change between tiers is short: the new tier starts on the next bar line of the
 * shipped loop that is playing, under the stinger, while the old one fades in half a second. A server's own track has
 * no known tempo, so the change happens at once.
 *
 * The music follows the player's alert music volume setting, and does not play at all when that is 0. While going-loud
 * music plays for someone (see alert_banner/music.dm), their wanted music keeps quiet and comes back after.
 */
/// The loop that ships for a tier. These are procs, not global lists, because the test build sits at the engine's limit on global variables.
/proc/amas_wanted_music_shipped(tier)
	switch(tier)
		if(AMAS_MUSIC_LOW)
			return 'modular_~maverick/sound/amas/wanted/low.ogg'
		if(AMAS_MUSIC_MID)
			return 'modular_~maverick/sound/amas/wanted/mid.ogg'
		if(AMAS_MUSIC_HIGH)
			return 'modular_~maverick/sound/amas/wanted/high.ogg'
		if(AMAS_MUSIC_LOCKON)
			return 'modular_~maverick/sound/amas/wanted/lockon.ogg'

/// How long one bar of a tier's shipped loop lasts, in deciseconds, so a change can wait for the next bar line
/proc/amas_wanted_music_bar_length(tier)
	switch(tier)
		if(AMAS_MUSIC_LOW)
			return (240 / 120) SECONDS
		if(AMAS_MUSIC_MID)
			return (240 / 130) SECONDS
		if(AMAS_MUSIC_HIGH)
			return (240 / 105) SECONDS
		if(AMAS_MUSIC_LOCKON)
			return (240 / 174) SECONDS
	return 0

/// The tiers, quietest first
#define AMAS_WANTED_MUSIC_TIERS list(AMAS_MUSIC_LOW, AMAS_MUSIC_MID, AMAS_MUSIC_HIGH, AMAS_MUSIC_LOCKON)

/// File types a server's own wanted music may use
#define AMAS_WANTED_MUSIC_EXTENSIONS list("ogg", "mp3", "wav")

/datum/controller/subsystem/amas
	/// The two sound channels wanted music swaps between, so one can fade while the next starts, and the stinger's
	var/list/wanted_music_channels
	/// The music for each tier, as a list of files: the server's own where it has some, the shipped loop otherwise. Read once a round.
	var/list/wanted_music_files
	/// Which tiers play the server's own music, so the change does not wait for a bar line it cannot know
	var/list/wanted_music_custom
	/// The stinger that covers a change up a tier
	var/wanted_music_stinger

/// Whether a file name is a sound file the game can play as music
/proc/amas_is_music_file(name)
	var/dot = findlasttext(name, ".")
	return dot && (LOWER_TEXT(copytext(name, dot + 1)) in AMAS_WANTED_MUSIC_EXTENSIONS)

/// The other names a host might give a tier's files or folder, since "medium" for "mid" is an easy slip
/proc/amas_music_names_for(tier)
	switch(tier)
		if(AMAS_MUSIC_MID)
			return list(AMAS_MUSIC_MID, "medium", "med")
		if(AMAS_MUSIC_LOCKON)
			return list(AMAS_MUSIC_LOCKON, "lock_on", "lock-on", "lock on")
	return list(tier)

/**
 * Whether a file name is a music file named for a tier: low.ogg, low_2.ogg, low-rooftops.mp3, Medium.ogg.
 * Case does not matter, and neither does a doubled extension like low.ogg.ogg from a system that hides extensions.
 */
/proc/amas_music_file_for(name, prefix)
	if(!amas_is_music_file(name))
		return FALSE
	var/dot = findlasttext(name, ".")
	var/stem = LOWER_TEXT(copytext(name, 1, dot))
	for(var/alias in amas_music_names_for(prefix))
		if(stem == alias)
			return TRUE
		var/separator = copytext(stem, length(alias) + 1, length(alias) + 2)
		if(findtext(stem, alias) == 1 && (separator in list("_", "-", " ", ".")))
			return TRUE
	return FALSE

/// Whether a folder entry is the folder for a tier, like low/ or Medium/
/proc/amas_music_folder_for(name, tier)
	return copytext(name, -1) == "/" && (LOWER_TEXT(copytext(name, 1, -1)) in amas_music_names_for(tier))

/// Reads the drop-in folder: every file named for a tier, and the files in a folder named for it
/datum/controller/subsystem/amas/proc/load_wanted_music()
	wanted_music_files = list()
	wanted_music_custom = list()
	wanted_music_stinger = 'modular_~maverick/sound/amas/wanted/stinger.ogg'
	var/list/entries = fexists(AMAS_WANTED_MUSIC_FOLDER) ? flist(AMAS_WANTED_MUSIC_FOLDER) : list()
	for(var/name in entries)
		if(amas_music_file_for(name, "stinger"))
			wanted_music_stinger = file("[AMAS_WANTED_MUSIC_FOLDER][name]")
	for(var/tier in AMAS_WANTED_MUSIC_TIERS)
		var/list/found = list()
		for(var/name in entries)
			if(amas_music_folder_for(name, tier))
				for(var/inner in flist("[AMAS_WANTED_MUSIC_FOLDER][name]"))
					if(amas_is_music_file(inner))
						found += file("[AMAS_WANTED_MUSIC_FOLDER][name][inner]")
			else if(amas_music_file_for(name, tier))
				found += file("[AMAS_WANTED_MUSIC_FOLDER][name]")
		if(length(found))
			wanted_music_custom[tier] = TRUE
			log_game("AMAS: [length(found)] custom wanted music [length(found) == 1 ? "track" : "tracks"] for the [tier] tier.")
		else
			found += amas_wanted_music_shipped(tier)
			log_game("AMAS: no custom wanted music for the [tier] tier, playing the stock loop.")
		wanted_music_files[tier] = found

/// The music for a tier: one of the server's own files if any were dropped in, the shipped loop otherwise
/datum/controller/subsystem/amas/proc/wanted_music_file(tier)
	if(isnull(wanted_music_files))
		load_wanted_music()
	return pick(wanted_music_files[tier])

/// How long a bar of the tier's music lasts, or 0 when it is a server's own track with no known tempo
/datum/controller/subsystem/amas/proc/wanted_music_bar(tier)
	if(isnull(wanted_music_files))
		load_wanted_music()
	return wanted_music_custom[tier] ? 0 : amas_wanted_music_bar_length(tier)

/// The host's volume trim for a tier, in decibels, from the config
/proc/amas_wanted_music_trim(tier)
	switch(tier)
		if(AMAS_MUSIC_LOW)
			return CONFIG_GET(number/maverick_amas_wanted_music_trim_low)
		if(AMAS_MUSIC_MID)
			return CONFIG_GET(number/maverick_amas_wanted_music_trim_mid)
		if(AMAS_MUSIC_HIGH)
			return CONFIG_GET(number/maverick_amas_wanted_music_trim_high)
		if(AMAS_MUSIC_LOCKON)
			return CONFIG_GET(number/maverick_amas_wanted_music_trim_lockon)
	return 0

/// How loud a tier plays for someone: their alert music volume, the music level and the host's trim. 0 means off.
/datum/controller/subsystem/amas/proc/wanted_music_volume(client/listener, tier)
	var/volume = listener?.prefs?.read_preference(/datum/preference/numeric/volume/sound_alert_music)
	if(!volume)
		return 0
	volume *= AMAS_WANTED_MUSIC_VOLUME / 100
	if(tier)
		volume *= 10 ** (amas_wanted_music_trim(tier) / 20)
	return clamp(round(volume), 1, 100)

/// The channel for one of the two music slots, or the stinger's at slot 3, reserved the first time music plays
/datum/controller/subsystem/amas/proc/wanted_music_channel(slot)
	if(isnull(wanted_music_channels))
		wanted_music_channels = list()
		for(var/each in 1 to 3)
			wanted_music_channels += SSsounds.reserve_sound_channel_for_datum(src)
	return wanted_music_channels[slot]

/// Starts a tier's music looping for someone on one of the two slots. Returns FALSE when their ambience is off.
/datum/controller/subsystem/amas/proc/play_wanted_music(client/listener, tier, slot = 1)
	var/volume = wanted_music_volume(listener, tier)
	if(!volume)
		return FALSE
	SEND_SOUND(listener, sound(wanted_music_file(tier), repeat = TRUE, wait = FALSE, volume = volume, channel = wanted_music_channel(slot)))
	return TRUE

/// Plays the stinger that covers a change up a tier
/datum/controller/subsystem/amas/proc/play_wanted_stinger(client/listener)
	var/volume = wanted_music_volume(listener)
	if(!volume || isnull(wanted_music_stinger))
		return
	SEND_SOUND(listener, sound(wanted_music_stinger, repeat = FALSE, wait = FALSE, volume = volume, channel = wanted_music_channel(3)))

/// Changes how loud a music slot plays, without restarting it
/datum/controller/subsystem/amas/proc/set_wanted_music_volume(client/listener, slot, volume)
	if(isnull(listener) || isnull(wanted_music_channels))
		return
	var/sound/update = sound(null, channel = wanted_music_channel(slot), volume = volume)
	update.status = SOUND_UPDATE
	SEND_SOUND(listener, update)

/datum/controller/subsystem/amas/proc/stop_wanted_music(client/listener, slot)
	if(isnull(wanted_music_channels) || isnull(listener))
		return
	if(slot)
		SEND_SOUND(listener, sound(null, channel = wanted_music_channel(slot)))
		return
	for(var/channel in wanted_music_channels)
		SEND_SOUND(listener, sound(null, channel = channel))

/// Starts the music again for whoever it plays for, after they change their volume
/datum/controller/subsystem/amas/proc/refresh_wanted_music(client/listener)
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry.music_client == listener)
			entry.stop_music()
			entry.update_stars()

/datum/amas_wanted
	/// The tier of music playing for this person, or null
	var/music_tier
	/// The tier we are about to change to at the next bar line, or null
	var/music_next_tier
	/// Who it plays for
	var/client/music_client
	/// Which of the two music slots is playing now
	var/music_slot = 1
	/// When the music on the current slot started, by REALTIMEOFDAY, to find the bar lines
	var/music_started_at = 0
	/// The timer for a change waiting on the next bar line
	var/music_change_timer

/// The music tier for how many stars this person has
/datum/amas_wanted/proc/get_music_tier()
	if(locked_on || stars >= AMAS_STARS_MAX)
		return AMAS_MUSIC_LOCKON
	if(stars >= 5)
		return AMAS_MUSIC_HIGH
	if(stars >= 3)
		return AMAS_MUSIC_MID
	return AMAS_MUSIC_LOW

/// Where a tier sits, quietest first, to tell a change up from a change down
/proc/amas_music_rank(tier)
	var/list/tiers = AMAS_WANTED_MUSIC_TIERS
	return tiers.Find(tier)

/// Plays the right music for this person's stars. A change of tier waits for the next bar line of the loop playing.
/datum/amas_wanted/proc/update_music(client/viewer)
	// Going-loud music plays over everything, and the wanted music comes back when it stops. It fades out under the
	// banner's music rather than cutting off, so the swap does not jump.
	if(isnull(viewer) || SSamas.alert_music_heard_by(viewer))
		if(viewer && viewer == music_client && music_tier)
			fade_out_music()
		else
			stop_music()
		return
	var/tier = get_music_tier()
	if(viewer != music_client || isnull(music_tier))
		stop_music()
		music_client = viewer
		music_tier = tier
		music_slot = 1
		music_started_at = REALTIMEOFDAY
		if(!SSamas.play_wanted_music(viewer, tier, music_slot))
			music_client = null
			music_tier = null
		return
	if(tier == (music_next_tier || music_tier))
		return
	if(tier == music_tier)
		// Back where we were before the bar line came
		music_next_tier = null
		deltimer(music_change_timer)
		music_change_timer = null
		return
	music_next_tier = tier
	deltimer(music_change_timer)
	var/bar = SSamas.wanted_music_bar(music_tier)
	var/wait = bar ? bar - ((REALTIMEOFDAY - music_started_at) % bar) : 0
	if(wait < 1)
		change_music()
		return
	music_change_timer = addtimer(CALLBACK(src, PROC_REF(change_music)), wait, TIMER_STOPPABLE)

/// Swaps to the next tier: the stinger on the way up, the new loop on the other slot, and the old one fades out
/datum/amas_wanted/proc/change_music()
	music_change_timer = null
	var/tier = music_next_tier
	music_next_tier = null
	if(isnull(music_client) || isnull(tier))
		return
	var/old_slot = music_slot
	var/old_volume = SSamas.wanted_music_volume(music_client, music_tier)
	var/going_up = amas_music_rank(tier) > amas_music_rank(music_tier)
	music_slot = old_slot == 1 ? 2 : 1
	music_tier = tier
	music_started_at = REALTIMEOFDAY
	if(going_up)
		SSamas.play_wanted_stinger(music_client)
	SSamas.play_wanted_music(music_client, tier, music_slot)
	for(var/step in 1 to AMAS_MUSIC_FADE_STEPS)
		addtimer(CALLBACK(src, PROC_REF(fade_step), music_client, old_slot, round(old_volume * (1 - step / AMAS_MUSIC_FADE_STEPS))), step * AMAS_MUSIC_FADE_TIME / AMAS_MUSIC_FADE_STEPS)

/// One step of a fade on a slot that is no longer the one playing
/datum/amas_wanted/proc/fade_step(client/listener, slot, volume)
	if(QDELETED(src) || listener != music_client || slot == music_slot)
		return
	if(volume <= 0)
		SSamas.stop_wanted_music(listener, slot)
		return
	SSamas.set_wanted_music_volume(listener, slot, volume)

/// Fades the wanted music out over AMAS_MUSIC_FADE_TIME and forgets it, as stop_music() does at once
/datum/amas_wanted/proc/fade_out_music()
	var/client/listener = music_client
	var/slot = music_slot
	var/volume = SSamas.wanted_music_volume(listener, music_tier)
	deltimer(music_change_timer)
	music_change_timer = null
	music_client = null
	music_tier = null
	music_next_tier = null
	for(var/step in 1 to AMAS_MUSIC_FADE_STEPS)
		addtimer(CALLBACK(src, PROC_REF(fade_out_step), listener, slot, round(volume * (1 - step / AMAS_MUSIC_FADE_STEPS))), step * AMAS_MUSIC_FADE_TIME / AMAS_MUSIC_FADE_STEPS)

/// One step of fade_out_music(). Leaves the slot alone if the wanted music started again on it meanwhile.
/datum/amas_wanted/proc/fade_out_step(client/listener, slot, volume)
	if(QDELETED(src) || isnull(listener) || (listener == music_client && slot == music_slot))
		return
	if(volume <= 0)
		SSamas.stop_wanted_music(listener, slot)
		return
	SSamas.set_wanted_music_volume(listener, slot, volume)

/datum/amas_wanted/proc/stop_music()
	SSamas.stop_wanted_music(music_client)
	deltimer(music_change_timer)
	music_change_timer = null
	music_client = null
	music_tier = null
	music_next_tier = null

#undef AMAS_WANTED_MUSIC_EXTENSIONS
#undef AMAS_WANTED_MUSIC_TIERS
