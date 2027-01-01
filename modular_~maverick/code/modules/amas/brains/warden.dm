/**
 * The warden automaton: security dispatch.
 *
 * It sits at the crew monitor in the warden's office and works from what a player warden would see: suit sensors and
 * the radio. When someone's sensors drop to critical or dead with brute or burn injuries on their vitals, it sends an
 * officer to look for whoever did it. Crew who call for help on the security channel, or call for security on the
 * common channel, get an officer sent to the room they name, or to where their sensors put them. It also tells officers
 * where a wanted suspect's sensors show them, so a search starts in the right place.
 *
 * Medical calls are not its job: AMAS medics watch their own crew monitors and answer calls for a medic themselves.
 *
 * Away from its post it reads its handheld crew monitor. Without either, it is blind. It is still a security officer,
 * so it arrests suspects that walk past its desk.
 */
/datum/amas_brain/security/warden
	name = "Warden automaton"
	task_types = list(
		/datum/amas_task/recharge_gun,
		/datum/amas_task/release_escort,
		/datum/amas_task/man_post,
		/datum/amas_task/patrol,
	)
	/// What each person's sensors showed on the last reading, keyed by weakref
	var/list/sensor_states = list()
	/// Incidents nobody has been sent to yet
	var/list/datum/amas_incident/incidents = list()
	/// world.time of the next crew monitor reading
	var/next_scan = 0
	/// People who radioed in, keyed by weakref, with the world.time we take their next call
	var/list/caller_cooldowns = list()
	/// Wanted entries we passed a sensor lead on for, keyed by weakref, with the world.time we may pass on another
	var/list/lead_cooldowns = list()

/datum/amas_brain/security/warden/Destroy()
	sensor_states = null
	QDEL_LIST(incidents)
	caller_cooldowns = null
	lead_cooldowns = null
	return ..()

/datum/amas_brain/security/warden/setup_body()
	. = ..()
	RegisterSignal(body, COMSIG_MOVABLE_HEAR, PROC_REF(on_hear))
	if(!ishuman(body))
		return
	give_gear(/obj/item/sensor_device)

/// Whether we carry a handheld crew monitor
/datum/amas_brain/security/warden/proc/has_crew_monitor()
	return !!(locate(/obj/item/sensor_device) in body.get_all_contents())

/// Whether we stand at our post, in reach of the console
/datum/amas_brain/security/warden/proc/at_post()
	var/datum/amas_task/man_post/post = current_task
	return istype(post) && !QDELETED(post.target) && body.Adjacent(post.target)

/// The crew monitor we work from: the closest working one, and one in Security before any other
/datum/amas_brain/security/warden/proc/find_post()
	var/obj/machinery/computer/best
	var/best_score = INFINITY
	for(var/obj/machinery/computer/crew/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/crew))
		if(console.z != body.z || !console.is_operational || !is_reachable(console))
			continue
		var/score = get_dist(body, console)
		if(istype(get_area(console), /area/station/security))
			score -= 1000
		if(score < best_score)
			best_score = score
			best = console
	return best

/// Reads the crew monitor every few seconds, at our post or on the handheld
/datum/amas_brain/security/warden/check_urgent()
	. = ..()
	if(world.time < next_scan)
		return
	if(!at_post() && !has_crew_monitor())
		return
	next_scan = world.time + AMAS_WARDEN_SCAN_INTERVAL
	watch_sensors()
	work_incidents()

/**
 * One look at the crew monitor. Anyone whose sensors just dropped to critical or dead with fight injuries on their
 * vitals gets an officer sent to where they fell.
 */
/datum/amas_brain/security/warden/proc/watch_sensors()
	for(var/datum/weakref/key as anything in sensor_states.Copy())
		if(isnull(key.resolve()))
			sensor_states -= key
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person == body || isnull(person.mind) || SSamas.brain_of(person))
			continue
		if(!is_station_level(person.z) && person.z != body.z)
			continue
		var/datum/weakref/key = WEAKREF(person)
		var/old_state = sensor_states[key]
		var/state = amas_sensor_state(person)
		sensor_states[key] = state
		if(state == old_state || (state != AMAS_SENSOR_CRITICAL && state != AMAS_SENSOR_DEAD))
			continue
		report_assault(person, state, old_state)
	pass_on_leads()

/// Someone's sensors just dropped. When we watched them fall and the vitals show a beating, it goes out on security.
/datum/amas_brain/security/warden/proc/report_assault(mob/living/carbon/human/person, state, old_state)
	if(old_state != AMAS_SENSOR_ALIVE || !amas_sensors_show_location(person, body) || !amas_sensors_show_injuries(person))
		return
	var/turf/location = get_turf(person)
	var/dead = state == AMAS_SENSOR_DEAD
	SSamas.security_radio(body, "Possible assault: [amas_sensor_name(person)]'s sensors show [dead ? "them dead" : "them critical"] with [amas_injury_kind(person)] injuries in [amas_spoken_place(location)].")
	log_activity("Sensors: possible assault on [amas_sensor_name(person)] in [get_area_name(location, TRUE)].")
	add_incident(AMAS_INCIDENT_VIOLENCE, location, person)

/datum/amas_brain/security/warden/proc/add_incident(kind, turf/location, mob/living/person)
	incidents += new /datum/amas_incident(kind, location, person)

/**
 * Tries to send someone to each open incident. One that is dealt with, or that sits too long, is dropped.
 * Responders already busy are left alone: the next free one gets it.
 */
/datum/amas_brain/security/warden/proc/work_incidents()
	for(var/datum/amas_incident/incident as anything in incidents.Copy())
		if(!incident.still_open() || world.time > incident.expires_at)
			incidents -= incident
			qdel(incident)
			continue
		var/datum/amas_brain/responder = amas_find_responder(incident)
		if(isnull(responder))
			continue
		send(responder, incident)
		incidents -= incident
		qdel(incident)

/// Gives the responder its job, and says who is going over the radio
/datum/amas_brain/security/warden/proc/send(datum/amas_brain/responder, datum/amas_incident/incident)
	var/datum/amas_task/task = incident.make_task(responder)
	responder.give_task(task)
	var/place = get_area_name(incident.get_destination(), TRUE)
	SSamas.security_radio(body, "[responder.body.real_name], [incident.order_text()] in [amas_spoken_place(place)].")
	log_activity("Sent [responder.body.real_name] to [incident.kind] in [place].")
	responder.log_activity("Sent by the warden to [incident.kind] in [place].")

/**
 * Wanted suspects whose sensors show where they are: their last known spot moves there, so a search starts in the
 * right room. It is only a lead. It does not count as being seen, so the heat still dies down when nobody finds them.
 */
/datum/amas_brain/security/warden/proc/pass_on_leads()
	for(var/datum/amas_wanted/entry as anything in SSamas.wanted)
		if(!entry.active || entry.jailed || !wants_entry(entry) || entry.in_pursuit())
			continue
		var/mob/living/carbon/human/suspect = entry.get_person()
		if(!istype(suspect) || suspect.stat == DEAD || !amas_sensors_show_location(suspect, body))
			continue
		// The monitor lists people by the ID they wear. Someone wearing another person's ID is not on it under their own name.
		if(entry.name == "Unknown" || amas_sensor_name(suspect) != entry.name)
			continue
		var/turf/lead = get_turf(suspect)
		if(entry.last_seen_turf && entry.last_seen_turf.z == lead.z && get_dist(entry.last_seen_turf, lead) <= AMAS_RESPOND_LOOK_RANGE)
			continue
		entry.last_seen_turf = lead
		var/datum/weakref/key = WEAKREF(entry)
		if(world.time < lead_cooldowns[key])
			continue
		lead_cooldowns[key] = world.time + 1 MINUTES
		SSamas.security_radio(body, "[capitalize(entry.spoken_name())]'s suit sensors put them in [amas_spoken_place(lead)].")
		log_activity("Sensor lead: [entry.name] in [get_area_name(lead, TRUE)].")

/// Hears calls for help, in person or over the radio
/datum/amas_brain/security/warden/proc/on_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	var/atom/movable/speaker = hearing_args[HEARING_SPEAKER]
	// The name we hear them by: over the radio, the name on their ID, not who they really are
	var/heard_name = speaker.name
	if(istype(speaker, /atom/movable/virtualspeaker))
		var/atom/movable/virtualspeaker/virtual = speaker
		speaker = virtual.source
	if(!isliving(speaker) || speaker == body || SSamas.brain_of(speaker) || !can_work() || is_paused())
		return
	INVOKE_ASYNC(src, PROC_REF(take_call), speaker, hearing_args[HEARING_RAW_MESSAGE], hearing_args[HEARING_RADIO_FREQ], heard_name)

/**
 * A crew member asking for security. Over the security channel any word about trouble counts. Out loud or on the
 * common channel they have to ask for security, so ordinary chatter about a fight is left alone. A plain call for a
 * medic is the medics' to answer.
 * The room they name comes first, then where their sensors put them, then where they stand if they said it to our face.
 */
/datum/amas_brain/security/warden/proc/take_call(mob/living/speaker, message, frequency, heard_name)
	if(frequency && frequency != FREQ_SECURITY && frequency != FREQ_COMMON)
		return FALSE
	var/list/words = amas_message_words(message)
	var/list/trouble = words & SSamas.trouble_words
	// "Help, I need a medic" asks for a medic, not for us
	if(length(words & SSamas.medic_words))
		trouble -= "help"
	if(!length(trouble))
		return FALSE
	if(frequency != FREQ_SECURITY && !length(words & SSamas.address_words))
		return FALSE
	var/datum/weakref/key = WEAKREF(speaker)
	if(world.time < caller_cooldowns[key])
		return FALSE
	caller_cooldowns[key] = world.time + AMAS_WARDEN_CALLER_COOLDOWN
	var/reply_channel = frequency == FREQ_SECURITY ? RADIO_CHANNEL_SECURITY : null
	var/speaker_name = first_name(heard_name || speaker.name)
	var/turf/location = amas_call_location(speaker, message, frequency, body, at_post() || has_crew_monitor())
	if(isnull(location))
		reply(reply_channel, "[speaker_name], copy. What's your location?")
		log_activity("[speaker.real_name] called for security, no location.")
		return TRUE
	var/place = get_area_name(location, TRUE)
	log_activity("[speaker.real_name] called for security in [place].")
	var/datum/amas_incident/violence = new(AMAS_INCIDENT_VIOLENCE, location, null)
	var/datum/amas_brain/officer = amas_find_responder(violence)
	if(officer)
		officer.give_task(violence.make_task(officer))
		officer.log_activity("Sent by the warden to a call for help in [place].")
		reply(reply_channel, "[speaker_name], copy. [officer.body.real_name] is on the way to [place].")
	else
		reply(reply_channel, "[speaker_name], copy. Nobody free right now, hold tight in [place].")
	qdel(violence)
	return TRUE

/// Answers on the channel the call came in on, or out loud
/datum/amas_brain/security/warden/proc/reply(channel, message)
	SSamas.dispatch_radio(body, message, channel)

/**
 * Stands at the crew monitor. The reading itself happens every few seconds in check_urgent(), so it carries on
 * whatever the warden is doing, as long as it is at its post or has its handheld monitor.
 */
/datum/amas_task/man_post
	name = "Watching the crew monitor"
	continuous = TRUE

/datum/amas_task/man_post/pick_target()
	var/datum/amas_brain/security/warden/warden = brain
	target = warden.find_post()
	return !isnull(target)

/datum/amas_task/man_post/still_needed()
	var/obj/machinery/console = target
	return !QDELETED(console) && console.is_operational

/datum/amas_task/man_post/describe()
	return "watching the crew monitor in [get_area_name(target, TRUE)]"

/**
 * Where to stand at the console: square in front of it, in its chair if it has one, not off at a corner.
 * Aeri, snapshot 189: the warden watched his monitor from a diagonal.
 */
/datum/amas_task/man_post/interaction_spot(atom/thing)
	var/obj/machinery/console = thing
	if(!istype(console) || !isturf(console.loc))
		return null
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/spot = get_step(console, direction)
		if(!isopenturf(spot) || spot.is_blocked_turf(exclude_mobs = TRUE, source_atom = brain.body))
			continue
		var/mob/living/someone = locate() in spot
		if(someone && someone != brain.body)
			continue
		var/score = 0
		var/obj/structure/chair/chair = locate() in spot
		if(chair)
			score += 2
			// A chair turned toward the console is the one meant for it
			if(get_step(spot, chair.dir) == console.loc)
				score += 2
		if(direction == console.dir)
			score += 1
		if(score > best_score)
			best_score = score
			best = spot
	return best

/// Walks to the spot in front of the console, then takes its chair
/datum/amas_task/man_post/act_from_range(mob/living/worker)
	var/turf/spot = interaction_spot(target)
	if(isnull(spot))
		return FALSE
	if(get_turf(worker) != spot)
		if(!brain.is_reachable(spot))
			return FALSE
		if(worker.buckled)
			worker.buckled.unbuckle_mob(worker)
		if(get_dist(worker, spot) <= 1 && !worker.Move(spot, get_dir(worker, spot)))
			return FALSE
		if(get_turf(worker) != spot)
			brain.head_to(spot)
			return TRUE
	var/obj/structure/chair/chair = locate() in spot
	if(chair && !worker.buckled && chair.can_buckle && !chair.has_buckled_mobs())
		brain.stop_moving()
		chair.buckle_mob(worker)
	return FALSE

/**
 * Something the warden wants someone sent to: a patient, a body, or a spot where there was trouble.
 */
/datum/amas_incident
	/// One of the AMAS_INCIDENT_ kinds
	var/kind
	/// Where it happened
	var/turf/location
	/// Who it is about, if anyone
	var/datum/weakref/person_ref
	/// world.time the warden gives up on it
	var/expires_at
	/// world.time before which nobody is sent, for a call a medic had to leave because it was too dangerous
	var/held_until = 0

/datum/amas_incident/New(new_kind, turf/new_location, mob/living/person)
	kind = new_kind
	location = new_location
	person_ref = person ? WEAKREF(person) : null
	expires_at = world.time + AMAS_INCIDENT_TIME

/datum/amas_incident/Destroy()
	location = null
	person_ref = null
	return ..()

/// Where the responder goes: the patient or body if there is one, the spot otherwise
/datum/amas_incident/proc/get_destination()
	switch(kind)
		if(AMAS_INCIDENT_MEDICAL, AMAS_INCIDENT_BODY)
			return person_ref?.resolve()
	return location

/// Whether this still needs someone
/datum/amas_incident/proc/still_open()
	var/mob/living/carbon/human/person = person_ref?.resolve()
	switch(kind)
		if(AMAS_INCIDENT_MEDICAL)
			return amas_needs_treatment(person) && !amas_someone_on(person)
		if(AMAS_INCIDENT_BODY)
			return amas_needs_recovery(person) && !amas_someone_on(person)
	return !QDELETED(location)

/// Whether this AMAS body is the right kind to send
/datum/amas_incident/proc/can_respond(datum/amas_brain/brain)
	switch(kind)
		if(AMAS_INCIDENT_MEDICAL, AMAS_INCIDENT_CALL_FOR_MEDIC)
			return istype(brain, /datum/amas_brain/medical) || istype(brain, /datum/amas_brain/paramedic)
		if(AMAS_INCIDENT_BODY)
			return istype(brain, /datum/amas_brain/paramedic)
		if(AMAS_INCIDENT_VIOLENCE)
			if(!istype(brain, /datum/amas_brain/security) || istype(brain, /datum/amas_brain/security/warden))
				return FALSE
			var/datum/amas_brain/security/officer = brain
			return !officer.lethal_force && !officer.emag_master_ref
	return FALSE

/// The task that sends a responder here
/datum/amas_incident/proc/make_task(datum/amas_brain/responder)
	switch(kind)
		if(AMAS_INCIDENT_MEDICAL)
			var/datum/amas_task/treat_patient/treat = new(responder)
			treat.target = get_destination()
			return treat
		if(AMAS_INCIDENT_BODY)
			var/datum/amas_task/recover_body/recover = new(responder)
			recover.target = get_destination()
			recover.patient = recover.target
			return recover
	var/datum/amas_task/respond/respond = new(responder)
	respond.target = location
	respond.origin = location
	respond.kind = kind
	respond.call_expires_at = expires_at
	return respond

/// What the warden tells the responder over the radio, before " in <place>"
/datum/amas_incident/proc/order_text()
	var/mob/living/person = person_ref?.resolve()
	switch(kind)
		if(AMAS_INCIDENT_MEDICAL)
			return "go treat [person?.real_name]"
		if(AMAS_INCIDENT_BODY)
			return "recover [person?.real_name]'s body"
		if(AMAS_INCIDENT_CALL_FOR_MEDIC)
			return "someone needs a medic"
	return "check for whoever did it"

/**
 * Goes where the warden sent us and looks around. An officer checks a few spots and deals with anyone it catches
 * on the way. A medic patches up the first hurt person it finds there.
 */
/datum/amas_task/respond
	name = "Responding to a call"
	continuous = TRUE
	/// The incident kind, for the description and what we do on arrival
	var/kind = AMAS_INCIDENT_VIOLENCE
	/// Spots checked so far
	var/sweeps = 0
	/// The hurt person a medic found, once it found one
	var/mob/living/carbon/human/patient
	/// When the call it answers goes stale, so a call set aside for danger is not kept up forever
	var/call_expires_at = 0
	/// Where the call was, before we started sweeping around it
	var/turf/origin
	/// Officers who could not get there, so the call is not handed back to one of them
	var/list/tried_by = list()

/datum/amas_task/respond/Destroy()
	patient = null
	origin = null
	tried_by = null
	return ..()

/**
 * We could not get to the call. Before, it simply died with us, and nobody else went. Snapshot 80: SEC-418 took the
 * Vault motion alarm and could not reach it 17 seconds later, and the alarm went unanswered. Now the next closest
 * free officer who can reach it gets it, up to AMAS_RESPOND_HANDOFFS times, the way a partner takes over on the radio.
 */
/datum/amas_task/respond/on_unreachable(mob/living/worker)
	// Only a call we never reached: a spot we could not get to while sweeping around it is not worth a partner
	if(kind != AMAS_INCIDENT_VIOLENCE || patient || QDELETED(origin) || target != origin || length(tried_by) >= AMAS_RESPOND_HANDOFFS)
		return
	if(call_expires_at && world.time >= call_expires_at)
		return
	var/list/tried = tried_by.Copy()
	tried |= brain
	var/datum/amas_incident/incident = new(kind, origin, null)
	incident.expires_at = call_expires_at || incident.expires_at
	var/datum/amas_brain/partner = amas_find_responder(incident, tried)
	if(isnull(partner))
		brain.log_activity("Could not get through to the call in [get_area_name(origin, TRUE)], and nobody else free can reach it.")
		qdel(incident)
		return
	var/datum/amas_task/respond/handoff = incident.make_task(partner)
	handoff.tried_by = tried
	partner.give_task(handoff)
	partner.log_activity("Taking over the call in [get_area_name(origin, TRUE)] from [worker.real_name], who could not get through.")
	SSamas.security_radio(worker, "Can't get through to [amas_spoken_place(origin)]. [partner.body.real_name], take it.")
	qdel(incident)

/// Only dispatch hands these out: the warden for officers, the medics for each other
/datum/amas_task/respond/pick_target()
	return FALSE

/datum/amas_task/respond/still_needed()
	if(patient)
		return !QDELETED(patient) && amas_is_hurt(patient)
	return !QDELETED(target) && sweeps < AMAS_RESPOND_SWEEPS

/datum/amas_task/respond/describe()
	if(patient)
		return "treating [patient] in [get_area_name(patient, TRUE)]"
	return "responding to [kind == AMAS_INCIDENT_VIOLENCE ? "a report of violence" : "a call for a medic"] in [get_area_name(target, TRUE)]"

/datum/amas_task/respond/start_job(mob/living/worker)
	if(patient)
		worker.visible_message(span_notice("[worker] [iscyborg(worker) ? "rolls up to" : "kneels by"] [patient] and starts patching [patient.p_them()] up."))

/datum/amas_task/respond/do_job(mob/living/worker)
	if(patient)
		amas_patch_up(worker, patient)
		return
	sweeps++
	if(kind == AMAS_INCIDENT_CALL_FOR_MEDIC)
		var/mob/living/carbon/human/found = find_patient(worker)
		if(found)
			patient = found
			target = found
			work_time = 5 SECONDS
			sweeps = 0
			brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")
			return
	var/list/spots = list()
	for(var/turf/open/spot in RANGE_TURFS(AMAS_RESPOND_LOOK_RANGE, get_turf(worker)))
		if(!spot.is_blocked_turf() && brain.is_reachable(spot))
			spots += spot
	if(length(spots))
		target = pick(spots)

/// The closest hurt crew member in sight
/datum/amas_task/respond/proc/find_patient(mob/living/worker)
	var/mob/living/carbon/human/best
	var/best_distance = INFINITY
	for(var/mob/living/carbon/human/person in view(AMAS_RESPOND_LOOK_RANGE, worker))
		if(person == worker || isnull(person.mind) || amas_is_robotic(person) || !amas_is_hurt(person))
			continue
		var/distance = get_dist(worker, person)
		if(distance < best_distance)
			best_distance = distance
			best = person
	return best

/// The closest AMAS body free to take this incident, or null
/proc/amas_find_responder(datum/amas_incident/incident, list/exclude)
	var/atom/destination = incident.get_destination()
	if(isnull(destination))
		return null
	var/datum/amas_brain/best
	var/best_distance = INFINITY
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if((brain in exclude) || !incident.can_respond(brain) || !amas_free_to_respond(brain))
			continue
		if(destination.z != brain.body.z || !brain.is_reachable(destination) || brain.in_danger_zone(destination))
			continue
		var/distance = get_dist(brain.body, destination)
		if(distance < best_distance)
			best_distance = distance
			best = brain
	return best

/**
 * Where a call for help came from, as whoever took it would know: the room the caller named, then where their sensors
 * put them on the listener's crew monitor, then where they stand if they said it out loud. Null if none of those.
 */
/proc/amas_call_location(mob/living/speaker, message, frequency, mob/living/listener, sees_sensors = TRUE)
	var/area/named_area = amas_area_named_in(message)
	if(named_area)
		var/turf/spot = amas_spot_in_area(named_area, listener.z)
		if(spot)
			return spot
	if(sees_sensors && ishuman(speaker) && amas_sensors_show_location(speaker, listener))
		return get_turf(speaker)
	if(!frequency)
		return get_turf(speaker)
	return null

/// Whether this person could use a medic: alive, not a machine, and down, bleeding or badly hurt
/proc/amas_is_hurt(mob/living/carbon/human/person)
	if(!istype(person) || person.stat == DEAD || amas_is_robotic(person))
		return FALSE
	if(person.stat >= SOFT_CRIT || person.is_bleeding())
		return TRUE
	return person.get_brute_loss() + person.get_fire_loss() + person.get_tox_loss() >= AMAS_MEDBAY_TREATMENT_DAMAGE

/// Whether an AMAS body is idle or only walking a patrol, so the warden can hand it a job
/proc/amas_free_to_respond(datum/amas_brain/brain)
	if(brain.leaving || brain.working || brain.is_paused() || !brain.can_work())
		return FALSE
	return isnull(brain.current_task) || istype(brain.current_task, /datum/amas_task/patrol)

/// The AMAS body already treating or fetching this person, or null
/proc/amas_someone_on(mob/living/person)
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/datum/amas_task/task = brain.current_task
		if(isnull(task))
			continue
		if(task.target == person)
			return brain
		var/datum/amas_task/recover_body/recovery = task
		if(istype(recovery) && recovery.patient == person)
			return brain
		var/datum/amas_task/respond/respond = task
		if(istype(respond) && respond.patient == person)
			return brain
	return null

/**
 * What a crew monitor shows of someone's vitals: alive, critical or dead, or null when their sensors are off,
 * broken or missing. Sensors on the lowest setting only tell alive from dead.
 */
/proc/amas_sensor_state(mob/living/carbon/human/person)
	var/mode = amas_sensor_mode(person)
	if(mode < SENSOR_LIVING)
		return null
	if(person.stat == DEAD)
		return AMAS_SENSOR_DEAD
	if(mode >= SENSOR_VITALS && person.stat >= SOFT_CRIT)
		return AMAS_SENSOR_CRITICAL
	return AMAS_SENSOR_ALIVE

/// The sensor setting a crew monitor reads for someone, SENSOR_OFF when it reads nothing
/proc/amas_sensor_mode(mob/living/carbon/human/person)
	if(!istype(person))
		return SENSOR_OFF
	if(person in GLOB.nanite_sensors_list)
		return SENSOR_COORDS
	if(!(person in GLOB.suit_sensors_list))
		return SENSOR_OFF
	var/obj/item/clothing/under/uniform = person.w_uniform
	if(!istype(uniform) || uniform.has_sensor <= NO_SENSORS)
		return SENSOR_OFF
	return uniform.sensor_mode

/// Whether the vitals show injuries from a fight: sensors on vitals or better, and more brute and burn than anything else
/proc/amas_sensors_show_injuries(mob/living/carbon/human/person)
	if(amas_sensor_mode(person) < SENSOR_VITALS)
		return FALSE
	var/wounds = person.get_brute_loss() + person.get_fire_loss()
	return wounds >= 40 && wounds > person.get_oxy_loss() + person.get_tox_loss()

/// "brute", "burn" or "brute and burn", for the radio
/proc/amas_injury_kind(mob/living/carbon/human/person)
	var/brute = person.get_brute_loss()
	var/burn = person.get_fire_loss()
	if(brute >= 20 && burn >= 20)
		return "brute and burn"
	return brute >= burn ? "brute" : "burn"

/// A message cut into lower case words
/proc/amas_message_words(message)
	var/static/regex/not_letters = regex(@"[^a-z]+", "g")
	return splittext(trim(not_letters.Replace(LOWER_TEXT(message), " ")), " ")

/datum/controller/subsystem/amas
	/// Words that mean someone wants security, over the security channel (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/trouble_words = list(
		"help", "security", "sec", "officer", "officers", "police", "assault", "attack", "attacked", "attacking",
		"murder", "murderer", "shooting", "shot", "stabbed", "stabbing", "fight", "fighting", "killing", "killer",
		"traitor", "changeling", "ling", "emergency", "intruder", "break", "breaking", "robbery", "thief", "hostage",
	)

/datum/controller/subsystem/amas
	/// Words that mean someone wants a medic (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/medic_words = list(
		"medic", "medics", "doctor", "medical", "hurt", "injured", "bleeding", "dying", "crit", "wounded",
	)

/datum/controller/subsystem/amas
	/// Out loud or on the common channel, a call has to ask for someone with one of these (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/address_words = list(
		"help", "security", "sec", "officer", "officers", "police", "warden", "medic", "medics", "doctor",
	)

/datum/controller/subsystem/amas
	/// Words in area names that say nothing about which room it is (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/area_filler_words = list(
		"the", "of", "and", "a", "central", "primary", "secondary", "station", "area", "room", "hallway", "aft", "fore",
		"port", "starboard", "upper", "lower", "north", "south", "east", "west", "center", "main",
	)

/**
 * The station area a message names: the full name first, then the area whose telling words all appear in it.
 * "Help, someone's shooting in the bar" finds the Bar, and "medbay" finds Medbay Central. Null if none fits.
 */
/proc/amas_area_named_in(message)
	var/text = " [jointext(amas_message_words(message), " ")] "
	var/area/best
	var/best_score = 0
	for(var/area_type in GLOB.the_station_areas)
		var/area/place = GLOB.areas_by_type[area_type]
		if(isnull(place))
			continue
		var/list/name_words = amas_message_words(place.name)
		if(!length(name_words))
			continue
		var/score = 0
		if(findtext(text, " [jointext(name_words, " ")] "))
			score = 100 + length(name_words)
		else
			var/list/telling = name_words - SSamas.area_filler_words
			if(!length(telling))
				continue
			var/all_there = TRUE
			for(var/word in telling)
				if(!findtext(text, " [word] "))
					all_there = FALSE
					break
			if(!all_there)
				continue
			score = length(telling)
		if(score > best_score)
			best_score = score
			best = place
	return best

/// An open spot in an area to send someone to, on the given level if the area has one there
/proc/amas_spot_in_area(area/place, z_level)
	var/list/spots = list()
	var/list/spots_on_level = list()
	for(var/turf/open/floor/spot in place.get_turfs_from_all_zlevels())
		if(spot.is_blocked_turf())
			continue
		spots += spot
		if(spot.z == z_level)
			spots_on_level += spot
	if(length(spots_on_level))
		return pick(spots_on_level)
	return length(spots) ? pick(spots) : null

/// Up out of the chair to go and do something else
/datum/amas_task/man_post/on_end(mob/living/worker)
	if(istype(worker?.buckled, /obj/structure/chair))
		worker.buckled.unbuckle_mob(worker)
	return ..()
