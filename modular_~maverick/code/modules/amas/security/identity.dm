/**
 * Who AMAS thinks someone is.
 *
 * AMAS knows people by their face. An ID card on someone whose face is hidden is only a claim, since anyone can kill the
 * warden and wear their card, so a masked suspect stays an unidentified person in an outfit, and the name on the card
 * never collects charges or warrants. Once a unit or a camera sees the face of someone AMAS was tracking, the charges
 * move to that name.
 *
 * The AMAS core files paperwork the way a records officer would: it opens a security record for a suspect with none
 * when one of the station's cameras can see their face, with the camera's picture of them, and flags a suspect whose
 * face it cannot read as a person of interest instead. A suspect locked on by the Justice Enforcer Team gets a death
 * warrant, but only under a name AMAS has put a face to, and only at amber alert or higher, like a hand-set one.
 */

/// How often the core looks for a suspect on the cameras to file paperwork on them
#define AMAS_CORE_PAPERWORK_INTERVAL (30 SECONDS)

/datum/amas_wanted
	/// The name on the ID card they carried when last seen with their face hidden. Shown, never charged.
	var/id_shown
	/// world.time the core next looks for them on the cameras to file a record or flag them
	var/next_paperwork_at = 0

/// The name on someone's ID card, or null. A claim, not an identification.
/proc/amas_id_shown(mob/living/person)
	if(!ishuman(person))
		return null
	var/mob/living/carbon/human/human_person = person
	var/id_name = human_person.get_id_name("")
	return length(id_name) ? id_name : null

/// How AMAS refers to a wanted person out loud: their name, or what they look like when it has no face to go by
/datum/amas_wanted/proc/spoken_name()
	if(name != "Unknown")
		return name
	return description ? "the unidentified suspect in [description]" : "the unidentified suspect"

/// The same, in capitals for announcements and banners
/datum/amas_wanted/proc/announced_name()
	return name == "Unknown" ? "UNIDENTIFIED SUSPECT" : uppertext(name)

/**
 * A working station camera that can see this person right now, or null.
 * Any camera on the station network counts, whether or not anyone is watching it, since the core reads every feed.
 */
/proc/amas_camera_on(mob/living/person)
	var/turf/spot = get_turf(person)
	if(isnull(spot))
		return null
	for(var/obj/machinery/camera/camera as anything in SScameras.cameras)
		if(camera.z != spot.z || get_dist(camera, spot) > camera.view_range)
			continue
		if(!camera.can_use() || !(CAMERANET_NETWORK_SS13 in camera.network))
			continue
		if(length(camera.can_see() & list(spot)))
			return camera
	return null

/**
 * The core's paperwork on a wanted person: a record for a face it can see on camera, or a person of interest flag for
 * someone it cannot identify. Runs at most once every AMAS_CORE_PAPERWORK_INTERVAL per person unless forced.
 */
/datum/controller/subsystem/amas/proc/core_paperwork(datum/amas_wanted/entry, force = FALSE)
	if(!core_online() || QDELETED(entry) || !entry.stars)
		return
	if(!force && world.time < entry.next_paperwork_at)
		return
	entry.next_paperwork_at = world.time + AMAS_CORE_PAPERWORK_INTERVAL
	var/mob/living/person = entry.get_culprit()
	if(QDELETED(person) || person.stat == DEAD)
		return
	if(entry.name == "Unknown")
		// Cameras can resolve a previously masked suspect when their face is visible on the same live trail.
		if(entry.active && person == entry.get_person() && amas_seen_name(person) != "Unknown" && amas_camera_on(person))
			entry.identify(person)
			return
		flag_person_of_interest(entry, person)
		return
	if(!entry.get_record() && amas_seen_name(person) == entry.name)
		var/obj/machinery/camera/camera = amas_camera_on(person)
		if(camera)
			core_file_record(entry, person, camera)
	// A lock-on that came before amber alert, or before a face, gets its warrant once both are there
	if(entry.locked_on)
		file_death_warrant(entry)

/**
 * Opens a security record for a named suspect seen on a camera, with the camera's picture of them as the photo.
 * Returns the record.
 */
/datum/controller/subsystem/amas/proc/core_file_record(datum/amas_wanted/entry, mob/living/carbon/human/suspect, obj/machinery/camera/camera)
	if(!istype(suspect) || entry.name == "Unknown")
		return null
	var/obj/item/card/id/id_card = suspect.get_idcard(hand_first = FALSE)
	// A card only says what job they claim, and only when it carries their own name
	var/rank = (id_card?.registered_name == entry.name && id_card.get_job_title()) || "Unknown"
	var/mutable_appearance/camera_picture = new(suspect.appearance)
	var/datum/record/crew/record = new /datum/record/crew(
		age = suspect.age,
		chrono_age = suspect.chrono_age,
		character_appearance = camera_picture,
		dna_string = "Unknown",
		fingerprint = "Unknown",
		gender = suspect.gender == MALE ? "Male" : (suspect.gender == FEMALE ? "Female" : "Other"),
		name = entry.name,
		rank = rank,
		initial_rank = rank,
		species = suspect.dna?.species?.name || "Unknown",
		trim = rank,
		security_note = "Filed by AMAS from camera [camera.c_tag] at [round_timestamp()]. No record was on file.",
	)
	for(var/charge in entry.charges)
		record.crimes += new /datum/crime(name = amas_charge_crime(charge), details = "Charged by AMAS before this record was filed.", author = "AMAS")
	// Someone already booked is filed as a prisoner. Filed as wanted, the record read as security letting them go.
	set_wanted_status(record, entry.jailed ? WANTED_PRISONER : (entry.stars >= 2 ? WANTED_ARREST : WANTED_SUSPECT), "AMAS")
	log_game("AMAS: the core filed a security record for [key_name(suspect)] as [entry.name], seen on camera [camera.c_tag] at [AREACOORD(camera)].")
	return record

/// The crime out of a charge line, which reads "hh:mm:ss Crime (reporter)"
/proc/amas_charge_crime(charge)
	var/crime_start = findtext(charge, " ") + 1
	var/reporter_start = findlasttext(charge, " (")
	if(reporter_start <= crime_start)
		return copytext(charge, crime_start)
	return copytext(charge, crime_start, reporter_start)

/**
 * Flags a suspect AMAS cannot put a name to as a person of interest, when a camera can see them.
 * Security HUDs then mark them, and the flag follows the outfit until they change out of it unseen.
 */
/datum/controller/subsystem/amas/proc/flag_person_of_interest(datum/amas_wanted/entry, mob/living/person)
#ifdef WANTED_EXECUTE
	if(person.GetComponent(/datum/component/person_of_interest))
		return FALSE
	var/obj/machinery/camera/camera = amas_camera_on(person)
	if(isnull(camera))
		return FALSE
	person.AddComponent(/datum/component/person_of_interest, "AMAS")
	person.investigate_log("was flagged as a person of interest by AMAS, seen on camera [camera.c_tag] as [entry.spoken_name()].", INVESTIGATE_RECORDS)
	log_game("AMAS: the core flagged [key_name(person)] as a person of interest, seen on camera [camera.c_tag] at [AREACOORD(camera)].")
	return TRUE
#else
	return FALSE
#endif

/**
 * Files a death warrant on a locked-on suspect's record and puts out the wanted order.
 * Only under a name AMAS put a face to: an unidentified suspect gets none, whatever ID card they carry.
 * Only at amber alert or higher, the same rule as a death warrant set by hand. Tried again with the paperwork until then.
 */
/datum/controller/subsystem/amas/proc/file_death_warrant(datum/amas_wanted/entry)
#ifdef WANTED_EXECUTE
	if(QDELETED(entry) || !entry.locked_on || entry.name == "Unknown")
		return FALSE
	var/datum/record/crew/record = entry.get_record()
	if(isnull(record))
		var/mob/living/person = entry.get_culprit()
		var/obj/machinery/camera/camera = (ishuman(person) && amas_seen_name(person) == entry.name) ? amas_camera_on(person) : null
		if(camera)
			record = core_file_record(entry, person, camera)
	if(isnull(record) || record.wanted_status == WANTED_EXECUTE)
		return FALSE
	// The same rule as a death warrant set by hand: amber alert or higher. The core can raise the alert on a mass casualty incident.
	if(!death_warrants_active(record))
		return FALSE
	var/reason = amas_warrant_grounds(entry)
	record.wanted_status = WANTED_EXECUTE
	record.death_warrant_reason = reason
	update_matching_security_huds(record.name)
	log_warrant_status_change(record, WANTED_EXECUTE, null, reason, "AMAS")
	distribute_wanted_order(record, reason, null)
	log_game("AMAS: filed a death warrant on [record.name] ([reason]).")
	return TRUE
#else
	return FALSE
#endif

/**
 * What a death warrant cites: the worst of the charges on the sheet, the way an officer writes it up. Boss Rush 145: the
 * warrant read "Locked on by the Justice Enforcer Team", which says what security did, not what the suspect did.
 */
/proc/amas_warrant_grounds(datum/amas_wanted/entry)
	var/list/counts = list()
	for(var/charge in entry.charges)
		var/crime = amas_charge_crime(charge)
		if(length(crime))
			counts[crime] = (counts[crime] || 0) + 1
	if(!length(counts))
		return "Lethal threat to the station"
	// Killings first, then whatever happened most
	var/worst
	for(var/crime in counts)
		if(isnull(worst))
			worst = crime
			continue
		var/killing = amas_is_killing_charge(crime)
		var/worst_killing = amas_is_killing_charge(worst)
		if((killing && !worst_killing) || (killing == worst_killing && counts[crime] > counts[worst]))
			worst = crime
	var/grounds = amas_warrant_wording(worst, counts[worst])
	var/others = length(counts) - 1
	return others ? "[grounds], plus [others] other charge\s" : grounds

/// A crime as a warrant puts it, for one count or several
/proc/amas_warrant_wording(crime, count)
	var/static/list/repeated = list(
		"Destroying a security unit" = "Repeated destruction of security units",
		"Destroying an AMAS unit" = "Repeated destruction of station units",
		"Assault on an officer" = "Repeated assault on officers",
		"Assault" = "Repeated assault",
		"Murder" = "Multiple murders",
	)
	if(count > 1)
		return repeated[crime] || "[crime], [count] counts"
	return crime

#undef AMAS_CORE_PAPERWORK_INTERVAL
