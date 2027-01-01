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

/// They did something worse while the call was going: report that instead, without starting the call over
/datum/amas_witness_call/proc/raise_crime(new_crime, new_stars)
	if(new_stars < crime_stars && !amas_is_killing_charge(new_crime))
		return
	if(amas_is_killing_charge(crime) && !amas_is_killing_charge(new_crime))
		return
	crime = new_crime
	crime_stars = max(crime_stars, new_stars)
	brain.log_activity("Saw [offender_name] commit [LOWER_TEXT(crime)] as well.")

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
	entry.add_charge(crime, crime_stars, "[body.real_name] by radio", offender)
	var/suspect = offender_name == "Unknown" ? "someone in [offender_description]" : offender_name
	// Officers call it in on their own channel. Everyone else calls for security on the common channel, as crew do.
	var/channel = istype(brain, /datum/amas_brain/security) ? RADIO_CHANNEL_SECURITY : null
	if(callout)
		SSamas.dispatch_radio(body, brain.amas_line("threat_radio", amas_callout_fill(callout, get_area_name(crime_turf, TRUE)), callout), channel)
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
	AMAS_CREW_ONLY
	if(calling_in)
		return
	calling_in = new(src, offender, crime, crime_stars, callout)

/// What a witness shouts as it grabs its radio
/datum/amas_brain/proc/witness_line(mob/living/offender, crime)
	return amas_line("witness")

/// What a witness shouts on seeing an obvious threat, like a nuclear operative
/datum/amas_brain/proc/threat_line(callout)
	return amas_line("threat_spot", amas_callout_fill(callout), callout)

/// Security's radio, for witnesses and officers. It speaks from where the speaker stands, so a jammer or dead telecomms stops it.
/datum/controller/subsystem/amas/proc/security_radio(atom/movable/speaker, message)
	dispatch_radio(speaker, message, RADIO_CHANNEL_SECURITY)

/**
 * Says something over the radio on a channel: security, medical, engineering, or null for the common channel.
 *
 * A unit of the crew talks on the radio it carries, like anyone: its headset, or a cyborg's built in radio. A channel
 * its radio does not have goes out on the common channel instead, which is how a botanist calls security, and with no
 * radio at all the unit says it out loud. Only AMAS itself, like the AI core's station announcements, talks on the
 * dispatch radio, which carries the security, medical and engineering channels.
 */
/datum/controller/subsystem/amas/proc/dispatch_radio(atom/movable/speaker, message, channel)
	var/mob/living/talker = speaker
	// The crew's radio path. An NPC antagonist talks to its own side with radio_own_side().
	var/datum/amas_brain/pve/opfor = GLOB.amas_pve_brains[talker]
	if(opfor)
		opfor.note_crew_leak("dispatch_radio")
		return
	if(isliving(talker) && brain_of(talker))
		var/obj/item/radio/own = amas_own_radio(talker)
		if(isnull(own))
			talker.say(message, forced = "AMAS radio")
			return
		// A radio with no keys can hold a plain list of channels, which a name cannot index
		if(channel && !(channel in own.channels))
			channel = null
		own.talk_into(talker, message, channel)
		return
	if(QDELETED(radio))
		radio = new /obj/item/radio/amas_security
	radio.forceMove(speaker)
	radio.talk_into(speaker, message, channel)
	radio.moveToNullspace()

/// The radio a unit carries and can talk into: a cyborg's own, or a headset or radio on a person
/proc/amas_own_radio(mob/living/talker)
	if(iscyborg(talker))
		var/mob/living/silicon/robot/unit = talker
		return unit.radio
	if(ishuman(talker))
		var/mob/living/carbon/human/person = talker
		if(istype(person.ears, /obj/item/radio))
			return person.ears
		for(var/obj/item/radio/carried in person.held_items)
			return carried
	return null

/datum/controller/subsystem/amas
	/// The radio AMAS itself talks on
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
