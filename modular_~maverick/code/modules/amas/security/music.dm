/**
 * Wanted music: a loop plays for anyone with stars on their screen, and gets more intense as the stars climb.
 *
 * Four basic loops ship with the game, one per tier. A server can play its own music instead: a file named for the
 * tier (low, mid, high or lockon, as .ogg, .mp3 or .wav) in config/maverick/wanted_music/ replaces that tier's loop.
 * That folder is not committed, so music that cannot be hosted in the repository stays on the server.
 *
 * The music follows the player's ambience volume setting, and does not play at all when that is off.
 */
GLOBAL_LIST_INIT(amas_wanted_music_shipped, list(
	AMAS_MUSIC_LOW = 'modular_~maverick/sound/amas/wanted/low.ogg',
	AMAS_MUSIC_MID = 'modular_~maverick/sound/amas/wanted/mid.ogg',
	AMAS_MUSIC_HIGH = 'modular_~maverick/sound/amas/wanted/high.ogg',
	AMAS_MUSIC_LOCKON = 'modular_~maverick/sound/amas/wanted/lockon.ogg',
))

/datum/controller/subsystem/amas
	/// The sound channel wanted music plays on, reserved the first time it plays
	var/wanted_music_channel
	/// The music for each tier, the server's own where it has some, the shipped loop otherwise. Read once a round.
	var/list/wanted_music_files

/// The music for a tier: the server's own file if one was dropped in, the shipped loop otherwise
/datum/controller/subsystem/amas/proc/wanted_music_file(tier)
	if(isnull(wanted_music_files))
		wanted_music_files = list()
		for(var/each in GLOB.amas_wanted_music_shipped)
			var/music = GLOB.amas_wanted_music_shipped[each]
			for(var/extension in list("ogg", "mp3", "wav"))
				var/path = "[AMAS_WANTED_MUSIC_FOLDER][each].[extension]"
				if(fexists(path))
					music = file(path)
					break
			wanted_music_files[each] = music
	return wanted_music_files[tier]

/// Starts a tier's music looping for someone, at their ambience volume
/datum/controller/subsystem/amas/proc/play_wanted_music(client/listener, tier)
	var/volume = listener.prefs?.read_preference(/datum/preference/numeric/volume/sound_ambience_volume)
	if(!volume)
		return FALSE
	if(!wanted_music_channel)
		wanted_music_channel = SSsounds.reserve_sound_channel_for_datum(src)
	SEND_SOUND(listener, sound(wanted_music_file(tier), repeat = TRUE, wait = FALSE, volume = volume * AMAS_WANTED_MUSIC_VOLUME / 100, channel = wanted_music_channel))
	return TRUE

/datum/controller/subsystem/amas/proc/stop_wanted_music(client/listener)
	if(wanted_music_channel && listener)
		SEND_SOUND(listener, sound(null, channel = wanted_music_channel))

/// Starts the music again for whoever it plays for, after they change their volume
/datum/controller/subsystem/amas/proc/refresh_wanted_music(client/listener)
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry.music_client == listener)
			entry.stop_music()
			entry.update_stars()

/datum/amas_wanted
	/// The tier of music playing for this person, or null
	var/music_tier
	/// Who it plays for
	var/client/music_client

/// The music tier for how many stars this person has
/datum/amas_wanted/proc/get_music_tier()
	if(locked_on || stars >= AMAS_STARS_MAX)
		return AMAS_MUSIC_LOCKON
	if(stars >= 5)
		return AMAS_MUSIC_HIGH
	if(stars >= 3)
		return AMAS_MUSIC_MID
	return AMAS_MUSIC_LOW

/// Plays the right music for this person's stars, switching only when the tier changes
/datum/amas_wanted/proc/update_music(client/viewer)
	if(isnull(viewer))
		stop_music()
		return
	var/tier = get_music_tier()
	if(viewer == music_client && tier == music_tier)
		return
	stop_music()
	music_client = viewer
	music_tier = tier
	SSamas.play_wanted_music(viewer, tier)

/datum/amas_wanted/proc/stop_music()
	SSamas.stop_wanted_music(music_client)
	music_client = null
	music_tier = null

/datum/preference/numeric/volume/sound_ambience_volume/apply_to_client(client/client, value)
	. = ..()
	SSamas?.refresh_wanted_music(client)
