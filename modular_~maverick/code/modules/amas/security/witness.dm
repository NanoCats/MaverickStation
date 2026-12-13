/**
 * A witness radioing in a crime, Watch Dogs style.
 *
 * An AMAS body that sees a crime grabs its radio. A triangle appears over its head, and its edge fills in red
 * over a few seconds. When it is full the call goes out on the radio, the common channel for crew and the security
 * channel for officers, and the charge lands in the records.
 * Hurting, stunning or grabbing the witness stops the call, and so does a radio jammer. Running off does not:
 * once the call starts, security hears about it unless someone stops it.
 */
/datum/amas_witness_call
	/// The brain of the body making the call
	var/datum/amas_brain/brain
	/// Who it is reporting
	var/datum/weakref/offender_ref
	/// The name the witness saw on them
	var/offender_name
	/// What they wore, for a description over the radio
	var/offender_description
	/// What they did
	var/crime
	/// Stars it is worth
	var/crime_stars
	/// What goes out on the radio for a threat sighting, like "NUKIE", or null for an ordinary report
	var/callout
	/// Where it happened
	var/turf/crime_turf
	/// world.time the call started
	var/started_at
	/// The triangle over the witness's head
	var/mutable_appearance/call_icon

/datum/amas_witness_call/New(datum/amas_brain/new_brain, mob/living/offender, new_crime, new_stars, new_callout)
	brain = new_brain
	offender_ref = WEAKREF(offender)
	offender_name = amas_seen_name(offender)
	offender_description = amas_outfit_description(offender)
	crime = new_crime
	crime_stars = new_stars
	callout = new_callout
	crime_turf = get_turf(offender)
	started_at = world.time
	brain.body.face_atom(offender)
	brain.body.say(callout ? brain.threat_line(callout) : brain.witness_line(offender, crime), forced = "AMAS witness")
	brain.log_activity("Saw [offender_name] commit [LOWER_TEXT(crime)], radioing security.")
	update_icon(0)
	START_PROCESSING(SSfastprocess, src)

/datum/amas_witness_call/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	if(brain)
		if(call_icon)
			brain.body?.cut_overlay(call_icon)
		if(brain.calling_in == src)
			brain.calling_in = null
	brain = null
	call_icon = null
	offender_ref = null
	crime_turf = null
	return ..()

/datum/amas_witness_call/process(seconds_per_tick)
	if(QDELETED(brain) || QDELETED(brain.body))
		qdel(src)
		return PROCESS_KILL
	var/stopped_by = interruption()
	if(stopped_by)
		cut_off(stopped_by)
		return PROCESS_KILL
	var/progress = (world.time - started_at) / AMAS_WITNESS_CALL_TIME
	if(progress >= 1)
		complete()
		return PROCESS_KILL
	update_icon(clamp(round(progress * AMAS_WITNESS_CALL_FRAMES), 0, AMAS_WITNESS_CALL_FRAMES - 1))

/// Why the call stopped, or null if it is still going
/datum/amas_witness_call/proc/interruption()
	var/mob/living/body = brain.body
	if(body.stat != STABLE || HAS_TRAIT(body, TRAIT_INCAPACITATED) || body.IsStun() || body.IsParalyzed() || body.IsKnockdown())
		return "the witness was knocked out"
	if(brain.last_hit_at > started_at)
		return "the witness was hurt"
	if(body.pulledby && (body.pulledby == offender_ref.resolve() || body.pulledby.grab_state >= GRAB_AGGRESSIVE))
		return "the witness was grabbed"
	if(is_within_radio_jammer_range(body))
		return "the radio was jammed"
	return null

/datum/amas_witness_call/proc/update_icon(frame)
	var/mob/living/body = brain.body
	if(call_icon)
		body.cut_overlay(call_icon)
	call_icon = mutable_appearance('modular_~maverick/icons/hud/amas_wanted.dmi', "call_[frame]", ABOVE_ALL_MOB_LAYER)
	call_icon.pixel_z = 20
	call_icon.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM | KEEP_APART
	body.add_overlay(call_icon)

/datum/amas_witness_call/proc/cut_off(reason)
	brain.log_activity("Radio call about [offender_name] cut off: [reason].")
	log_game("AMAS: [brain.body.real_name]'s report of [offender_name] for [LOWER_TEXT(crime)] was cut off: [reason].")
	qdel(src)

/// The call got through: the charge lands in the records and security hears it on the radio
/datum/amas_witness_call/proc/complete()
	var/mob/living/body = brain.body
	var/mob/living/offender = offender_ref.resolve()
	var/datum/amas_wanted/entry
	for(var/datum/amas_wanted/known as anything in SSamas.wanted)
		if(offender_name != "Unknown" ? known.name == offender_name : known.matches(offender, offender_name))
			entry = known
			break
	if(isnull(entry))
		entry = new(offender_name, offender)
		entry.description = offender_description
		SSamas.wanted += entry
	entry.last_seen_turf = crime_turf
	entry.last_seen_at = world.time
	entry.add_charge(crime, crime_stars, "[body.real_name] by radio")
	var/suspect = offender_name == "Unknown" ? "someone in [offender_description]" : offender_name
	// Officers call it in on their own channel. Everyone else calls for security on the common channel, as crew do.
	var/channel = istype(brain, /datum/amas_brain/security) ? RADIO_CHANNEL_SECURITY : null
	if(callout)
		SSamas.dispatch_radio(body, "[callout] in [get_area_name(crime_turf, TRUE)]!", channel)
		SSamas.threat_called_in(callout, crime_turf)
	else
		SSamas.dispatch_radio(body, "[channel ? "" : "Security! "][crime] at [get_area_name(crime_turf, TRUE)]. Suspect: [suspect].", channel)
	brain.log_activity("Reported [offender_name] for [LOWER_TEXT(crime)].")
	qdel(src)

/datum/amas_brain
	/// The radio call this body is making about a crime it saw, or null
	var/datum/amas_witness_call/calling_in

/// Starts a radio call about a crime this body saw
/datum/amas_brain/proc/start_witness_call(mob/living/offender, crime, crime_stars, callout)
	if(calling_in)
		return
	calling_in = new(src, offender, crime, crime_stars, callout)

/// What a witness shouts as it grabs its radio
/datum/amas_brain/proc/witness_line(mob/living/offender, crime)
	if(iscyborg(body))
		return pick("Infraction recorded. Notifying security.", "Contacting station security.", "Incident logged. Transmitting to security.")
	switch(department)
		if(DEPARTMENT_SCIENCE)
			return pick("Good heavens, what are you doing?!", "Security! We need security in here!", "Oh no. Oh no no no. Security!")
		if(DEPARTMENT_MEDICAL)
			return pick("Hey! Stop that! Security!", "I'm calling this in!", "Security, we have an assault!")
	return pick("Hey! Security!", "I'm calling security!", "Somebody help! Security!", "That's it, I'm calling this in!")

/// What a witness shouts on seeing an obvious threat, like a nuclear operative
/datum/amas_brain/proc/threat_line(callout)
	if(iscyborg(body))
		return pick("Hostile identified: [LOWER_TEXT(callout)]. Alerting security.", "Threat detected. Notifying security.")
	return pick("[capitalize(LOWER_TEXT(callout))]! Security!", "Oh no, it's a [LOWER_TEXT(callout)]!", "[callout]! [callout]!")

/// Security's radio, for witnesses and officers. It speaks from where the speaker stands, so a jammer or dead telecomms stops it.
/datum/controller/subsystem/amas/proc/security_radio(atom/movable/speaker, message)
	dispatch_radio(speaker, message, RADIO_CHANNEL_SECURITY)

/// Says something over the AMAS radio on a channel: security, medical, or null for the common channel
/datum/controller/subsystem/amas/proc/dispatch_radio(atom/movable/speaker, message, channel)
	if(QDELETED(radio))
		radio = new /obj/item/radio/amas_security
	radio.forceMove(speaker)
	radio.talk_into(speaker, message, channel)
	radio.moveToNullspace()

/datum/controller/subsystem/amas
	/// The radio witnesses, officers and the warden talk on
	var/obj/item/radio/amas_security/radio

/obj/item/radio/amas_security
	name = "AMAS security radio"
	keyslot = /obj/item/encryptionkey/amas_dispatch
	subspace_transmission = TRUE
	canhear_range = 0

/obj/item/radio/amas_security/Initialize(mapload)
	. = ..()
	set_broadcasting(TRUE)
	set_listening(FALSE)

/// Security and medical, for the warden's dispatch calls
/obj/item/encryptionkey/amas_dispatch
	name = "AMAS dispatch encryption key"
	channels = list(RADIO_CHANNEL_SECURITY = 1, RADIO_CHANNEL_MEDICAL = 1, RADIO_CHANNEL_ENGINEERING = 1)
