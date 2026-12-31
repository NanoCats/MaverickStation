/**
 * The warden glances at the security cameras.
 *
 * From its desk, with a camera console in reach, it flicks to one camera every so often and watches it for a few seconds,
 * the way a player warden would. It favours cameras with someone in shot, since an empty corridor is not worth a look.
 * It sees one feed at a time, so most crimes go unseen. A crime it does catch on camera lands on the wanted list, goes out
 * on the radio, and an officer is sent.
 */
/datum/amas_brain/security/warden
	/// The camera we are watching right now
	var/datum/weakref/watching_camera
	/// world.time we stop watching it
	var/watching_until = 0
	/// world.time of our next look at the cameras
	var/next_camera_glance = 0

/// A working camera console near our post, or null
/datum/amas_brain/security/warden/proc/camera_console()
	if(!at_post())
		return null
	for(var/obj/machinery/computer/security/console in range(AMAS_WARDEN_CAMERA_CONSOLE_RANGE, body))
		if(console.is_operational)
			return console
	return null

/// The camera we are watching, if we still are
/datum/amas_brain/security/warden/proc/current_camera()
	if(world.time >= watching_until || isnull(watching_camera))
		return null
	var/obj/machinery/camera/camera = watching_camera.resolve()
	if(QDELETED(camera) || !camera.can_use() || !can_work() || is_paused() || !camera_console())
		return null
	return camera

/// Picks a station camera to flick to. Cameras with someone in shot are three times as likely.
/datum/amas_brain/security/warden/proc/pick_camera()
	var/list/people = list()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person.stat != DEAD && person != body && is_station_level(person.z))
			people += person
	var/list/choices = list()
	for(var/obj/machinery/camera/camera as anything in SScameras.cameras)
		if(!is_station_level(camera.z) || !camera.can_use() || !(CAMERANET_NETWORK_SS13 in camera.network))
			continue
		var/weight = 1
		for(var/mob/living/carbon/human/person as anything in people)
			if(person.z == camera.z && get_dist(person, camera) <= camera.view_range)
				weight = 3
				break
		choices[camera] = weight
	if(!length(choices))
		return null
	return pick_weight(choices)

/datum/amas_brain/security/warden/check_urgent()
	. = ..()
	if(world.time < next_camera_glance || !camera_console())
		return
	next_camera_glance = world.time + AMAS_WARDEN_CAMERA_INTERVAL
	var/obj/machinery/camera/camera = pick_camera()
	if(isnull(camera))
		return
	watching_camera = WEAKREF(camera)
	watching_until = world.time + AMAS_WARDEN_CAMERA_WATCH

/// Whether we can see this person on the camera we are watching
/datum/amas_brain/security/warden/proc/sees_on_camera(mob/living/person)
	var/obj/machinery/camera/camera = current_camera()
	if(isnull(camera))
		return FALSE
	var/turf/spot = get_turf(person)
	return spot && (spot in camera.can_see())

/// We caught a crime on camera: it goes on the books, on the radio, and an officer is sent
/datum/amas_brain/security/warden/proc/camera_saw(mob/living/offender, crime, crime_stars, callout)
	var/obj/machinery/camera/camera = current_camera()
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(offender)
	entry.add_charge(crime, crime_stars, "[body.real_name] on camera", offender)
	entry.seen(offender)
	var/place = get_area_name(offender, TRUE)
	if(callout)
		SSamas.security_radio(body, amas_line("threat_camera", amas_callout_fill(callout, place), callout))
		SSamas.threat_called_in(callout, offender)
	else
		SSamas.security_radio(body, "On camera: [LOWER_TEXT(crime)] in [amas_spoken_place(place)]. Suspect: [entry.spoken_name()].")
	add_incident(AMAS_INCIDENT_VIOLENCE, get_turf(offender), offender)
	log_activity("Saw [offender] commit [LOWER_TEXT(crime)] on [camera?.c_tag || "a camera"].")

/// A warden who has this person on camera right now, or null
/datum/controller/subsystem/amas/proc/camera_watcher_of(mob/living/offender)
	for(var/datum/amas_brain/security/warden/warden in all_brains())
		if(warden.body == offender || warden.emag_master_ref)
			continue
		if(warden.sees_on_camera(offender))
			return warden
	return null
