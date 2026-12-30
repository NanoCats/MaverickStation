/**
 * Alert music: a loop that plays for everyone while a banner that names it is up.
 *
 * Every name has a synthesized loop that ships with the game, in modular_~maverick/sound/alert_music/. They are
 * placeholders. A server can play its own music instead: anything in config/maverick/loud_music/ named for the music
 * plays in its place, like blob.ogg, or several files like blob_1.ogg and blob_theme.ogg, or any files in a blob/
 * folder. With several, one is picked at random each time it starts. That folder is not committed, so music that cannot
 * be hosted in the repository stays on the server. The README in that folder lists every name.
 *
 * Of the banners up, the music of the highest kind plays, the newest of those. When no banner names any music, it
 * fades out. While it plays, it takes over from anyone's wanted music, which comes back when it stops.
 *
 * It follows the player's alert music volume, which the wanted music follows too, and does not play when that is 0.
 */

/// Every music name that ships with a loop. A name that is not here plays the "assault" loop unless a server has its own.
/proc/alert_music_names()
	return list("assault", "blob", "changeling", "fleshmind", "lone_op", "nightmare", "voidwalker", "wizard")

/// The loop that ships for a music name
/proc/alert_music_shipped(name)
	switch(name)
		if("blob")
			return 'modular_~maverick/sound/alert_music/blob.ogg'
		if("changeling")
			return 'modular_~maverick/sound/alert_music/changeling.ogg'
		if("fleshmind")
			return 'modular_~maverick/sound/alert_music/fleshmind.ogg'
		if("lone_op")
			return 'modular_~maverick/sound/alert_music/lone_op.ogg'
		if("nightmare")
			return 'modular_~maverick/sound/alert_music/nightmare.ogg'
		if("voidwalker")
			return 'modular_~maverick/sound/alert_music/voidwalker.ogg'
		if("wizard")
			return 'modular_~maverick/sound/alert_music/wizard.ogg'
	return 'modular_~maverick/sound/alert_music/assault.ogg'

/// How loud alert music plays for someone: their alert music volume and the music level. 0 means off.
/proc/alert_music_volume(client/listener)
	var/volume = listener?.prefs?.read_preference(/datum/preference/numeric/volume/sound_alert_music)
	if(!volume)
		return 0
	return clamp(round(volume * ALERT_MUSIC_VOLUME / 100), 1, 100)

/datum/controller/subsystem/amas
	/// Plays the music of the banners up
	var/datum/alert_music_player/alert_music

/// Plays the music the banners up call for, or fades it out when none do
/datum/controller/subsystem/amas/proc/update_alert_music()
	if(isnull(alert_music))
		alert_music = new
	var/datum/alert_banner/best
	for(var/id in alert_banners)
		var/datum/alert_banner/banner = alert_banners[id]
		if(!banner.music)
			continue
		var/rank = alert_banner_kind_rank(banner.kind)
		if(isnull(best) || rank > alert_banner_kind_rank(best.kind) || (rank == alert_banner_kind_rank(best.kind) && banner.raised_at > best.raised_at))
			best = banner
	alert_music.play(best?.music)

/// Whether alert music is playing for this client, so their wanted music keeps quiet
/datum/controller/subsystem/amas/proc/alert_music_heard_by(client/listener)
	return listener && alert_music?.playing && (listener in alert_music.listeners)

/datum/alert_music_player
	/// The music name playing, or null
	var/playing
	/// The file playing, the same for everyone
	var/playing_file
	/// Who hears it
	var/list/client/listeners = list()
	/// The two channels it swaps between, so one can fade out while the next starts
	var/list/channels
	/// Which of the two is playing now
	var/slot = 1
	/// The music for each name: the server's own files where it has some, the shipped loop otherwise. Read once a round.
	var/list/files_by_name = list()

/datum/alert_music_player/proc/channel(which)
	if(isnull(channels))
		channels = list(SSsounds.reserve_sound_channel_for_datum(src), SSsounds.reserve_sound_channel_for_datum(src))
	return channels[which]

/// The files for a music name: the server's own if it has any, the shipped loop otherwise
/datum/alert_music_player/proc/files_for(name)
	if(files_by_name[name])
		return files_by_name[name]
	var/list/found = list()
	var/list/entries = fexists(ALERT_MUSIC_FOLDER) ? flist(ALERT_MUSIC_FOLDER) : list()
	for(var/entry in entries)
		if(amas_music_folder_for(entry, name))
			for(var/inner in flist("[ALERT_MUSIC_FOLDER][entry]"))
				if(amas_is_music_file(inner))
					found += file("[ALERT_MUSIC_FOLDER][entry][inner]")
		else if(amas_music_file_for(entry, name))
			found += file("[ALERT_MUSIC_FOLDER][entry]")
	if(length(found))
		log_game("Alert music: [length(found)] custom [length(found) == 1 ? "track" : "tracks"] for [name].")
	else
		found += alert_music_shipped(name)
	files_by_name[name] = found
	return found

/// Starts a music name for everyone, fading out what played before, or fades it all out when given nothing
/datum/alert_music_player/proc/play(name)
	if(name == playing)
		return
	var/old_slot = slot
	var/list/old_listeners = listeners.Copy()
	var/was_playing = playing
	playing = name
	listeners = list()
	if(was_playing)
		for(var/client/listener as anything in old_listeners)
			fade_out(listener, old_slot)
	if(isnull(name))
		playing_file = null
		SSamas.refresh_all_wanted_music()
		return
	slot = old_slot == 1 ? 2 : 1
	playing_file = pick(files_for(name))
	for(var/client/listener as anything in GLOB.clients)
		play_to(listener)
	SSamas.refresh_all_wanted_music()

/// Starts the music for one client, who just joined or turned their volume up
/datum/alert_music_player/proc/play_to(client/listener)
	if(isnull(listener) || !playing || (listener in listeners))
		return
	var/volume = alert_music_volume(listener)
	if(!volume)
		return
	listeners += listener
	SEND_SOUND(listener, sound(playing_file, repeat = TRUE, wait = FALSE, volume = volume, channel = channel(slot)))

/// Stops the music for one client at once
/datum/alert_music_player/proc/stop_for(client/listener)
	listeners -= listener
	if(channels)
		for(var/each in channels)
			SEND_SOUND(listener, sound(null, channel = each))

/datum/alert_music_player/proc/fade_out(client/listener, fading_slot)
	var/volume = alert_music_volume(listener)
	for(var/step in 1 to ALERT_MUSIC_FADE_STEPS)
		addtimer(CALLBACK(src, PROC_REF(fade_step), listener, fading_slot, round(volume * (1 - step / ALERT_MUSIC_FADE_STEPS))), step * ALERT_MUSIC_FADE_TIME / ALERT_MUSIC_FADE_STEPS)

/datum/alert_music_player/proc/fade_step(client/listener, fading_slot, volume)
	if(isnull(listener))
		return
	// The slot started playing something new since, so leave it be
	if(fading_slot == slot && playing && (listener in listeners))
		return
	if(volume <= 0)
		SEND_SOUND(listener, sound(null, channel = channel(fading_slot)))
		return
	var/sound/update = sound(null, channel = channel(fading_slot), volume = volume)
	update.status = SOUND_UPDATE
	SEND_SOUND(listener, update)

/// Starts or stops everyone's wanted music again, after alert music started or stopped
/datum/controller/subsystem/amas/proc/refresh_all_wanted_music()
	for(var/datum/amas_wanted/entry as anything in wanted)
		entry.update_stars()

/// How loud alert music and wanted music play
/datum/preference/numeric/volume/sound_alert_music
	category = PREFERENCE_CATEGORY_GAME_PREFERENCES
	savefile_key = "maverick_sound_alert_music"
	savefile_identifier = PREFERENCE_PLAYER

/datum/preference/numeric/volume/sound_alert_music/apply_to_client(client/client, value)
	if(isnull(SSamas) || isnull(client))
		return
	SSamas.alert_music?.stop_for(client)
	SSamas.alert_music?.play_to(client)
	SSamas.refresh_wanted_music(client)
