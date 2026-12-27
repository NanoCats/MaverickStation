/**
 * Security and the station's anomaly alerts.
 *
 * From the fourth grand rune on, the station announces "anomalous energy fluctuations" in the room where a wizard draws
 * one. Every crewmember hears it, and everyone aboard knows what it means. Free AMAS officers go to that room and look,
 * a few at a time, so a wizard deep in its rituals has to deal with security instead of leaving it all to the player.
 * Once there, an officer reacts to what it sees like anywhere else: a wizard in robes is a 5 star threat on sight.
 */
/datum/controller/subsystem/amas
	/// Grand runes the station announced as anomalies, by weakref, with the world.time of the alert
	var/list/anomaly_alerts = list()

/obj/effect/grand_rune/announce_rune()
	. = ..()
	if(potency >= GRAND_RITUAL_RUNES_WARNING_POTENCY)
		SSamas.anomaly_alert(src)

/// The station announced an anomaly at this rune: security will come and look
/datum/controller/subsystem/amas/proc/anomaly_alert(obj/effect/grand_rune/rune)
	anomaly_alerts[WEAKREF(rune)] = world.time
	log_game("AMAS: the station announced an anomaly at [AREACOORD(rune)]. Free officers will go and look.")

/// Runes still under an alert: not finished and not too old. Drops the rest.
/datum/controller/subsystem/amas/proc/open_anomaly_alerts()
	var/list/open = list()
	for(var/datum/weakref/rune_ref as anything in anomaly_alerts.Copy())
		var/obj/effect/grand_rune/rune = rune_ref.resolve()
		if(QDELETED(rune) || world.time - anomaly_alerts[rune_ref] > AMAS_ANOMALY_ALERT_TIME)
			anomaly_alerts -= rune_ref
			continue
		open += rune
	return open

/// How many AMAS officers are on their way to this rune, or there already
/datum/controller/subsystem/amas/proc/anomaly_responders(obj/effect/grand_rune/rune)
	. = 0
	for(var/datum/amas_brain/security/officer in all_brains())
		var/datum/amas_task/investigate_anomaly/answer = officer.current_task
		if(istype(answer) && answer.target == rune)
			.++

/datum/amas_brain/security
	/// world.time we next look for an anomaly alert to answer
	var/next_anomaly_check = 0

/// A free officer answers an anomaly alert nobody has enough officers on yet
/datum/amas_brain/security/check_urgent()
	. = ..()
	if(world.time < next_anomaly_check || !free_for_anomaly())
		return
	next_anomaly_check = world.time + 5 SECONDS
	for(var/obj/effect/grand_rune/rune as anything in SSamas.open_anomaly_alerts())
		if(rune.z != body.z || !is_reachable(rune) || SSamas.anomaly_responders(rune) >= AMAS_ANOMALY_RESPONDERS)
			continue
		var/datum/amas_task/investigate_anomaly/answer = new(src)
		answer.target = rune
		give_task(answer)
		SSamas.dispatch_radio(body, "On my way to the anomaly in [get_area_name(rune, TRUE)].", RADIO_CHANNEL_SECURITY)
		log_activity("Answering the anomaly alert in [get_area_name(rune, TRUE)].")
		return

/// Walking a beat or minding the desk: anything busier comes first
/datum/amas_brain/security/proc/free_for_anomaly()
	if(isnull(current_task))
		return TRUE
	return istype(current_task, /datum/amas_task/patrol) || istype(current_task, /datum/amas_task/man_post)

/**
 * Going to the room of an anomaly alert and looking around for a while. Whatever the officer sees there, it deals with
 * the usual way.
 */
/datum/amas_task/investigate_anomaly
	name = "Answering an anomaly alert"
	continuous = TRUE
	shared_target = TRUE
	/// world.time we got there
	var/arrived_at

/datum/amas_task/investigate_anomaly/pick_target()
	return FALSE

/datum/amas_task/investigate_anomaly/still_needed()
	if(QDELETED(target))
		return FALSE
	return isnull(arrived_at) || world.time - arrived_at < AMAS_ANOMALY_LOOK_TIME

/datum/amas_task/investigate_anomaly/do_job(mob/living/worker)
	if(isnull(arrived_at))
		arrived_at = world.time
		brain.log_activity("At the anomaly in [get_area_name(target, TRUE)]. Looking around.")

/datum/amas_task/investigate_anomaly/describe()
	return "answering the anomaly alert in [get_area_name(target, TRUE)]"

/datum/amas_task/investigate_anomaly/brief()
	return "Answering an anomaly alert"
