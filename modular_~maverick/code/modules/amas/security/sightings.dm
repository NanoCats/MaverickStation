/**
 * Sightings: crew calling in a known violent fugitive they spot, and peacekeeper cyborgs keeping an eye on wanted people.
 *
 * Round 70: Aeri went around killing people in one part of the station, visibly armed and covered in blood, and nobody
 * who saw her said a word unless they saw a crime happen in front of them. People do call that in. It is kept limited:
 * only someone wanted for something serious (AMAS_SIGHTING_STARS and up), only when security has not seen them for a
 * little while, only the closest unit that sees them, and each fugitive at most once per AMAS_SIGHTING_COOLDOWN.
 *
 * Peacekeeper cyborgs are security's support model. They have no baton or cuffs, but they do know who is wanted: one
 * that sees a wanted person calls it in on the security channel and stays near them, out of reach, so the stars stay
 * lit and officers know where to come.
 */
/datum/amas_wanted
	/// When a crew sighting of them last went out
	var/last_sighting_at = -INFINITY

/// Looks for crew who can see a violent fugitive security has lost track of, and has the closest one call it in
/datum/controller/subsystem/amas/proc/check_fugitive_sightings()
	if(wanted_frozen)
		return
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(!entry.active || entry.jailed || entry.stars < AMAS_SIGHTING_STARS)
			continue
		if(world.time - entry.last_seen_at < AMAS_SIGHTING_STALE || world.time - entry.last_sighting_at < AMAS_SIGHTING_COOLDOWN)
			continue
		var/mob/living/fugitive = entry.person_ref?.resolve()
		if(QDELETED(fugitive) || fugitive.stat == DEAD)
			continue
		var/datum/amas_brain/closest
		for(var/datum/amas_brain/brain as anything in witnesses_of(fugitive))
			if(brain.emag_master_ref || brain.calling_in)
				continue
			if(isnull(closest) || get_dist(brain.body, fugitive) < get_dist(closest.body, fugitive))
				closest = brain
		if(isnull(closest))
			continue
		entry.last_sighting_at = world.time
		closest.call_in_sighting(fugitive, entry)

/// Radios security where a wanted person is, the way crew call in someone they recognise from the alert
/datum/amas_brain/proc/call_in_sighting(mob/living/fugitive, datum/amas_wanted/entry)
	var/area_name = get_area_name(fugitive, TRUE)
	var/armed = amas_visibly_armed(fugitive)
	var/bloody = amas_visibly_bloody(fugitive)
	var/details = list()
	if(armed)
		details += "armed"
	if(bloody)
		details += "covered in blood"
	var/detail_text = length(details) ? ", [english_list(details)]" : ""
	// Security hears it on its own channel. Everyone else calls for security on the common channel.
	var/channel = (istype(src, /datum/amas_brain/security) || istype(src, /datum/amas_brain/patrol_unit/peacekeeper)) ? RADIO_CHANNEL_SECURITY : null
	SSamas.dispatch_radio(body, "[channel ? "" : "Security! "][capitalize(entry.spoken_name())] was spotted in [amas_spoken_place(area_name)][detail_text].", channel)
	entry.seen(fugitive)
	log_activity("Spotted [entry.name] in [area_name] and called it in.")
	log_game("AMAS: [body.real_name] called in a sighting of [entry.name] at [AREACOORD(fugitive)].")

/// Whether someone has a weapon out where anyone can see it: a gun, or something meant for hurting people in hand
/proc/amas_visibly_armed(mob/living/person)
	for(var/obj/item/held in person.held_items)
		if(isgun(held) || held.force >= AMAS_SIGHTING_WEAPON_FORCE)
			return TRUE
	return FALSE

/// Whether someone is visibly bloody: blood on their hands, clothes or body
/proc/amas_visibly_bloody(mob/living/person)
	if(GET_ATOM_BLOOD_DNA_LENGTH(person))
		return TRUE
	if(ishuman(person))
		var/mob/living/carbon/human/human = person
		for(var/obj/item/worn in list(human.wear_suit, human.w_uniform, human.gloves))
			if(GET_ATOM_BLOOD_DNA_LENGTH(worn))
				return TRUE
	return FALSE

/datum/amas_brain/patrol_unit/peacekeeper
	name = "Peacekeeper unit"
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/keep_eyes_on_wanted,
		/datum/amas_task/patrol,
	)

/datum/amas_brain/patrol_unit/peacekeeper/setup_body()
	. = ..()
	department = DEPARTMENT_SECURITY

/**
 * A peacekeeper that sees someone with stars calls it in once and stays near them, a few tiles off, so security knows
 * where they are. It never fights. A wanted person it loses sight of is left to the officers.
 */
/datum/amas_task/keep_eyes_on_wanted
	name = "Keeping an eye on a suspect"
	continuous = TRUE
	/// When we last saw them
	var/last_seen_at = 0
	/// Whether we called it in yet
	var/called_in = FALSE

/datum/amas_task/keep_eyes_on_wanted/pick_target()
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, brain.body))
		if(person == brain.body || person.stat == DEAD || SSamas.brain_of(person) || !amas_is_lawful_subject(person))
			continue
		var/datum/amas_wanted/entry = SSamas.find_wanted(person)
		if(isnull(entry) || entry.jailed || entry.stars < 1 || amas_in_cuffs(person))
			continue
		target = person
		last_seen_at = world.time
		return TRUE
	return FALSE

/datum/amas_task/keep_eyes_on_wanted/still_needed()
	var/mob/living/person = target
	if(QDELETED(person) || person.stat == DEAD || amas_in_cuffs(person) || person.z != brain.body.z)
		return FALSE
	var/datum/amas_wanted/entry = SSamas.find_wanted(person)
	if(isnull(entry) || entry.jailed || entry.stars < 1)
		return FALSE
	if(person in view(AMAS_WITNESS_RANGE, brain.body))
		last_seen_at = world.time
		entry.seen(person)
		if(!called_in)
			called_in = TRUE
			SSamas.dispatch_radio(brain.body, "Peacekeeper here. [capitalize(entry.spoken_name())], wanted on [entry.stars] [entry.stars == 1 ? "star" : "stars"], is in [amas_spoken_place(person)]. Keeping an eye on them.", RADIO_CHANNEL_SECURITY)
			brain.log_activity("Found [entry.name], wanted, in [get_area_name(person, TRUE)]. Called it in.")
	else if(world.time - last_seen_at > AMAS_PURSUIT_MEMORY)
		brain.log_activity("Lost sight of [entry.name].")
		return FALSE
	return TRUE

/// Close enough to keep them in sight, not close enough to be in arm's reach
/datum/amas_task/keep_eyes_on_wanted/act_from_range(mob/living/worker)
	var/mob/living/person = target
	if(get_dist(worker, person) <= AMAS_PEACEKEEPER_FOLLOW_RANGE && (person in view(AMAS_WITNESS_RANGE, worker)))
		brain.stop_moving()
		worker.face_atom(person)
		return TRUE
	return FALSE

/datum/amas_task/keep_eyes_on_wanted/describe()
	return "keeping an eye on [target] in [get_area_name(target, TRUE)]"
