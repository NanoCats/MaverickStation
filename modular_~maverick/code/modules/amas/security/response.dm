/**
 * Whether security answers the trouble AMAS knows about, and who calls the alert.
 *
 * AMAS does not judge what officers do. It looks at outcomes: a wanted person nobody from security comes near for a
 * while is trouble going unanswered. When player security lets enough of it slide, AMAS sends backup and stops handing
 * its officers over. AMAS only ever adds help and never goes easier on criminals.
 *
 * The alert level belongs to whoever can call it: a player AI, the captain, or two heads at the keycard device.
 * AMAS raises it only when nobody can, when security is failing, or when the heads let a threat go too long. Any alert
 * change AMAS did not make holds for a while, and AMAS never lowers the alert.
 */
/datum/amas_wanted
	/// world.time this person last became wanted
	var/active_since = 0
	/// world.time someone from security last came near them while they were wanted
	var/answered_at = 0

/// Whether nobody from security has come near this wanted person for too long
/datum/amas_wanted/proc/unanswered()
	if(!active || jailed || stars < 2)
		return FALSE
	var/since = answered_at ? max(active_since, answered_at) : active_since
	return world.time - since >= AMAS_UNANSWERED_TIME

/datum/controller/subsystem/amas
	/// Set while player and AMAS security together let trouble go unanswered
	var/security_failing_now = FALSE
	/// Names of the wanted people nobody answered, for the panel
	var/list/unanswered_names = list()
	/// Set while the AMAS core changes the alert, so the change is not taken for a manual one
	var/setting_alert = FALSE
	/// world.time someone other than AMAS last changed the alert, or null
	var/manual_alert_at
	/// An alert level a threat called for, held while the heads get the chance to call it themselves
	var/pending_alert_level
	/// world.time that threat was called in
	var/pending_alert_since
	/// What the pending alert is for, for the log
	var/pending_alert_reason

/// Whether this living person is security: a player in a security job, or an AMAS security body
/datum/controller/subsystem/amas/proc/is_security_member(mob/living/person)
	if(QDELETED(person) || person.stat == DEAD)
		return FALSE
	var/datum/amas_brain/brain = automatons[person] || units[person]
	if(istype(brain, /datum/amas_brain/security))
		return TRUE
	return amas_is_security_crew(person)

/// Every living security member, player or AMAS
/datum/controller/subsystem/amas/proc/security_members()
	var/list/members = list()
	for(var/mob/living/player in GLOB.player_list)
		if(is_security_member(player))
			members |= player
	for(var/mob/living/body as anything in automatons)
		if(is_security_member(body))
			members |= body
	for(var/mob/living/body as anything in units)
		if(is_security_member(body))
			members |= body
	return members

/// Marks who security came near, and works out whether security is failing. Runs on every AMAS check.
/datum/controller/subsystem/amas/proc/track_security_response()
	var/list/members = security_members()
	unanswered_names.Cut()
	var/unanswered_count = 0
	var/serious = FALSE
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(!entry.active || entry.jailed || entry.stars < 2)
			continue
		var/mob/living/person = entry.get_person()
		if(person?.stat == DEAD)
			continue
		var/turf/where = person ? get_turf(person) : entry.last_seen_turf
		if(where)
			for(var/mob/living/member as anything in members)
				if(member == person)
					continue
				var/turf/member_turf = get_turf(member)
				if(member_turf?.z == where.z && get_dist(member_turf, where) <= AMAS_ANSWER_RANGE)
					entry.answered_at = world.time
					break
		if(!entry.unanswered())
			continue
		// Someone violent nobody from security reached: the station calls for backup now, not only at five stars
		if(entry.stars >= AMAS_ASSAULT_STARS_MAX && !entry.reinforcements_sent && (isnull(person) || !amas_is_neutralized(person)))
			log_game("AMAS: nobody from security reached [entry.name] on [entry.stars] stars for [DisplayTimeText(AMAS_UNANSWERED_TIME)]. Calling for backup.")
			send_reinforcements(entry)
		unanswered_count++
		unanswered_names += "[entry.name] ([entry.stars] stars)"
		if(entry.stars >= 3)
			serious = TRUE
	var/was_failing = security_failing_now
	security_failing_now = serious || unanswered_count >= 2
	if(security_failing_now != was_failing)
		log_game("AMAS: security [security_failing_now ? "is letting trouble go unanswered: [english_list(unanswered_names)]" : "is answering trouble again"].")

/// Whether player and AMAS security are letting trouble go unanswered, as of the last check
/datum/controller/subsystem/amas/proc/security_failing()
	return security_failing_now

/// Whether someone aboard can call the alert themselves: a player AI, the captain, or two heads at the keycard device
/datum/controller/subsystem/amas/proc/heads_can_call_alert()
	for(var/mob/living/silicon/ai/ai as anything in GLOB.ai_list)
		if(ai.stat != DEAD && ai.mind)
			return TRUE
	var/heads = 0
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD || (player in automatons))
			continue
		var/datum/job/job = player.mind?.assigned_role
		if(istype(job, /datum/job/captain))
			return TRUE
		if(job?.job_flags & JOB_HEAD_OF_STAFF)
			heads++
	return heads >= 2

/// Whether the AMAS core is up to call the alert
/datum/controller/subsystem/amas/proc/core_online()
	return !QDELETED(ai_core) && !ai_core.dead

/**
 * Whether AMAS is the one running the station: its core is up, and either nobody aboard can call the alert or security
 * is letting trouble go unanswered.
 */
/datum/controller/subsystem/amas/proc/runs_the_station()
	if(!core_online())
		return FALSE
	return !heads_can_call_alert() || security_failing()

/// Whether a manual alert change still holds
/datum/controller/subsystem/amas/proc/alert_overridden()
	return !isnull(manual_alert_at) && world.time - manual_alert_at < AMAS_ALERT_OVERRIDE_TIME

/datum/controller/subsystem/amas/proc/on_alert_changed(datum/source, new_level)
	SIGNAL_HANDLER
	if(setting_alert)
		return
	manual_alert_at = world.time
	if(pending_alert_level)
		log_game("AMAS: the alert was changed by hand, the AMAS core drops the alert it was holding for [pending_alert_reason].")
		clear_pending_alert()

/**
 * A threat that calls for a higher alert was called in. The AMAS core raises the alert now if it runs the station or
 * the threat cannot wait (at_once), holds it for the heads if they can call it, and does nothing while a manual change holds.
 * Returns TRUE if the alert went up.
 */
/datum/controller/subsystem/amas/proc/request_alert(level, reason, at_once = FALSE)
	if(SSsecurity_level.get_current_level_as_number() >= level || !core_online() || alert_overridden())
		return FALSE
	if(runs_the_station() || at_once)
		raise_alert(level, reason)
		return TRUE
	if(isnull(pending_alert_level))
		pending_alert_since = world.time
		pending_alert_reason = reason
		log_game("AMAS: [reason]. The AMAS core gives the heads [DisplayTimeText(AMAS_ALERT_HEADS_GRACE)] to raise the alert.")
	pending_alert_level = max(pending_alert_level, level)
	return FALSE

/// Raises the alert held for the heads once they had their chance, or once AMAS runs the station. Runs on every AMAS check.
/datum/controller/subsystem/amas/proc/check_pending_alert()
	if(isnull(pending_alert_level))
		return
	if(SSsecurity_level.get_current_level_as_number() >= pending_alert_level || !core_online() || alert_overridden())
		clear_pending_alert()
		return
	if(!runs_the_station() && world.time - pending_alert_since < AMAS_ALERT_HEADS_GRACE)
		return
	raise_alert(pending_alert_level, "[pending_alert_reason], and nobody raised the alert")
	clear_pending_alert()

/datum/controller/subsystem/amas/proc/clear_pending_alert()
	pending_alert_level = null
	pending_alert_since = null
	pending_alert_reason = null

/// The AMAS core sets the alert. AMAS only ever raises it.
/datum/controller/subsystem/amas/proc/raise_alert(level, reason)
	setting_alert = TRUE
	SSsecurity_level.set_level(level)
	setting_alert = FALSE
	log_game("AMAS: the AMAS core raised the alert: [reason].")
