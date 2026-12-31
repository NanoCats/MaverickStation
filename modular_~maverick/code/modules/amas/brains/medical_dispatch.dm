/**
 * Medical dispatch: AMAS medics keep an eye on the crew monitor themselves, the way player medics do.
 *
 * Any medic with a crew monitor reads it every few seconds: paramedics and doctors carry a handheld one, and medical
 * cyborgs have one built in. The readings are shared, like a monitor everyone in medbay can glance at, so only the
 * first medic to see someone drop calls it in on the medical channel. The closest free medic then takes the patient
 * and says so, or the paramedic goes for a body.
 *
 * Medics also answer calls for a medic: anything about being hurt on the medical channel, or asking for a medic or
 * doctor on the common channel or out loud. The closest free medic says it is on the way.
 */
/datum/amas_globals/var/datum/amas_medical_watch/medical_watch = new

/datum/amas_medical_watch
	/// What each person's sensors showed on the last reading, keyed by weakref
	var/list/sensor_states = list()
	/// Patients and bodies nobody has gone for yet
	var/list/datum/amas_incident/incidents = list()
	/// world.time of the next reading
	var/next_scan = 0
	/// People who called for a medic, keyed by weakref, with the world.time we take their next call
	var/list/caller_cooldowns = list()

/// Forgets everything, for a new round of tests
/datum/amas_medical_watch/proc/reset()
	sensor_states = list()
	QDEL_LIST(incidents)
	next_scan = 0
	caller_cooldowns = list()

/// A look at the crew monitor by this medic, unless another medic looked just now
/datum/amas_medical_watch/proc/glance(datum/amas_brain/reader)
	if(world.time < next_scan || !amas_has_crew_monitor(reader))
		return FALSE
	next_scan = world.time + AMAS_WARDEN_SCAN_INTERVAL
	read(reader)
	work_incidents()
	return TRUE

/// Reads everyone's sensors. Anyone who just dropped to critical or dead gets called in by the medic reading.
/datum/amas_medical_watch/proc/read(datum/amas_brain/reader)
	var/mob/living/viewer = reader.body
	for(var/datum/weakref/key as anything in sensor_states.Copy())
		if(isnull(key.resolve()))
			sensor_states -= key
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person == viewer || isnull(person.mind) || SSamas.brain_of(person))
			continue
		if(!is_station_level(person.z) && person.z != viewer.z)
			continue
		var/datum/weakref/key = WEAKREF(person)
		var/old_state = sensor_states[key]
		var/state = amas_sensor_state(person)
		sensor_states[key] = state
		if(state == old_state || (state != AMAS_SENSOR_CRITICAL && state != AMAS_SENSOR_DEAD))
			continue
		call_in(reader, person, state)

/// Says on the medical channel who went down and where, and opens an incident if the monitor shows where
/datum/amas_medical_watch/proc/call_in(datum/amas_brain/reader, mob/living/carbon/human/person, state)
	var/turf/location = amas_sensors_show_location(person, reader.body) ? get_turf(person) : null
	var/where = location ? "in [get_area_name(location, TRUE)]" : "but their sensors don't show where"
	var/dead = state == AMAS_SENSOR_DEAD
	SSamas.dispatch_radio(reader.body, "[person.real_name] [dead ? "is reading dead" : "is in critical condition"] [where].", RADIO_CHANNEL_MEDICAL)
	reader.log_activity("Sensors: [person.real_name] [dead ? "died" : "went critical"] [where].")
	if(location)
		incidents += new /datum/amas_incident(dead ? AMAS_INCIDENT_BODY : AMAS_INCIDENT_MEDICAL, location, person)

/// The closest free medic takes each open incident. One that is dealt with, or that sits too long, is dropped.
/datum/amas_medical_watch/proc/work_incidents()
	for(var/datum/amas_incident/incident as anything in incidents.Copy())
		if(!incident.still_open() || world.time > incident.expires_at)
			incidents -= incident
			qdel(incident)
			continue
		if(world.time < incident.held_until)
			continue
		var/datum/amas_brain/responder = amas_find_responder(incident)
		if(isnull(responder))
			continue
		responder.give_task(incident.make_task(responder))
		var/mob/living/person = incident.person_ref?.resolve()
		var/place = get_area_name(incident.get_destination(), TRUE)
		var/what = incident.kind == AMAS_INCIDENT_BODY ? "[person?.real_name]'s body" : person?.real_name
		SSamas.dispatch_radio(responder.body, "I'll get [what] in [amas_spoken_place(place)].", RADIO_CHANNEL_MEDICAL)
		responder.log_activity("Took [incident.kind] call for [person?.real_name] in [place].")
		incidents -= incident
		qdel(incident)

/**
 * Puts a call for a medic back on the board, for whoever is free after a medic had to leave it as too dangerous.
 * It keeps the call's first deadline, so a call nobody can get to is not kept up forever.
 */
/datum/amas_medical_watch/proc/requeue_call(turf/location, expires_at, held_until)
	if(isnull(location) || world.time > expires_at)
		return
	var/datum/amas_incident/medic_call = new(AMAS_INCIDENT_CALL_FOR_MEDIC, location, null)
	medic_call.expires_at = expires_at
	medic_call.held_until = held_until
	incidents += medic_call

/**
 * A crew member asking for a medic. On the medical channel any word about being hurt counts, and so does "help".
 * Out loud or on the common channel they have to ask for a medic or a doctor and say they need one, so talk about
 * the doctor is left alone.
 * The room they name comes first, then where their sensors put them, then where they stand if they said it to our face.
 */
/datum/amas_medical_watch/proc/take_call(datum/amas_brain/listener, mob/living/speaker, message, frequency)
	if(frequency && frequency != FREQ_MEDICAL && frequency != FREQ_COMMON)
		return FALSE
	var/list/words = amas_message_words(message)
	if(frequency == FREQ_MEDICAL)
		if(!length(words & (SSamas.medic_words | list("help"))))
			return FALSE
	else if(!length(words & SSamas.medic_address_words) || !length(words & SSamas.medic_need_words))
		return FALSE
	var/datum/weakref/key = WEAKREF(speaker)
	if(world.time < caller_cooldowns[key])
		return FALSE
	caller_cooldowns[key] = world.time + AMAS_WARDEN_CALLER_COOLDOWN
	var/reply_channel = frequency == FREQ_MEDICAL ? RADIO_CHANNEL_MEDICAL : null
	var/speaker_name = first_name(speaker.real_name)
	var/turf/location = amas_call_location(speaker, message, frequency, listener.body, amas_has_crew_monitor(listener))
	if(isnull(location))
		SSamas.dispatch_radio(listener.body, "[speaker_name], copy. Where are you?", reply_channel)
		listener.log_activity("[speaker.real_name] called for a medic, no location.")
		return TRUE
	var/place = get_area_name(location, TRUE)
	var/datum/amas_incident/medic_call = new(AMAS_INCIDENT_CALL_FOR_MEDIC, location, null)
	var/datum/amas_brain/medic = amas_find_responder(medic_call)
	if(medic)
		medic.give_task(medic_call.make_task(medic))
		medic.log_activity("Answered [speaker.real_name]'s call for a medic in [place].")
		SSamas.dispatch_radio(medic.body, "[speaker_name], copy. On my way to [amas_spoken_place(place)].", reply_channel)
	else
		SSamas.dispatch_radio(listener.body, "[speaker_name], copy. Everyone's busy, hold tight in [amas_spoken_place(place)].", reply_channel)
		listener.log_activity("[speaker.real_name] called for a medic in [place], nobody free.")
	qdel(medic_call)
	return TRUE

/datum/controller/subsystem/amas
	/// Out loud or on the common channel, a call for a medic has to ask for one with these (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/medic_address_words = list(
		"medic", "medics", "doctor", "doc", "paramedic", "medical",
	)

/datum/controller/subsystem/amas
	/// Off the medical channel, a call for a medic also has to say they need one with one of these (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/medic_need_words = list(
		"help", "need", "needed", "hurt", "injured", "bleeding", "dying", "crit", "wounded", "emergency", "down", "quick", "please", "now",
	)

/// Whether this AMAS body can read a crew monitor: cyborgs have one built in, the rest need a handheld one
/proc/amas_has_crew_monitor(datum/amas_brain/brain)
	if(iscyborg(brain.body))
		return TRUE
	return !!(locate(/obj/item/sensor_device) in brain.body.get_all_contents())

/// Hears calls for a medic, in person or over the radio
/datum/amas_brain/proc/medic_on_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	var/atom/movable/speaker = hearing_args[HEARING_SPEAKER]
	if(istype(speaker, /atom/movable/virtualspeaker))
		var/atom/movable/virtualspeaker/virtual = speaker
		speaker = virtual.source
	if(!isliving(speaker) || speaker == body || SSamas.brain_of(speaker) || !can_work() || is_paused())
		return
	INVOKE_ASYNC(GLOB.amas.medical_watch, TYPE_PROC_REF(/datum/amas_medical_watch, take_call), src, speaker, hearing_args[HEARING_RAW_MESSAGE], hearing_args[HEARING_RADIO_FREQ])

/// Starts a medic listening for calls, and hands it a crew monitor if it is a person
/datum/amas_brain/proc/setup_medic()
	RegisterSignal(body, COMSIG_MOVABLE_HEAR, PROC_REF(medic_on_hear))
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton) || (locate(/obj/item/sensor_device) in automaton.get_all_contents()))
		return
	var/obj/item/sensor_device/monitor = new(automaton)
	if(!automaton.equip_to_storage(monitor, ITEM_SLOT_BACK, indirect_action = TRUE) && !automaton.equip_to_slot_if_possible(monitor, ITEM_SLOT_LPOCKET, disable_warning = TRUE) && !automaton.equip_to_slot_if_possible(monitor, ITEM_SLOT_RPOCKET, disable_warning = TRUE) && !automaton.put_in_hands(monitor))
		monitor.forceMove(automaton.drop_location())

/datum/amas_brain/medical/setup_body()
	. = ..()
	setup_medic()

/datum/amas_brain/medical/check_urgent()
	. = ..()
	GLOB.amas.medical_watch.glance(src)

/datum/amas_brain/paramedic/setup_body()
	. = ..()
	setup_medic()

/datum/amas_brain/paramedic/check_urgent()
	. = ..()
	GLOB.amas.medical_watch.glance(src)
