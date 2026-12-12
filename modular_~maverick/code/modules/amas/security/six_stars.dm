/**
 * Outside help for the worst cases.
 *
 * Five stars: two more officer automatons drop in by pod near where the suspect was last seen.
 * Six stars: the stars turn red, the station hears that the Justice Enforcer Team is locked on, and a team drops in.
 * Enforcers always know where their target is and do not take prisoners. Only the target's death, or an admin, ends it.
 * When it ends the banner reads ALL CLEAR and the team goes home.
 *
 * Someone with four stars or more who leaves the station is on the run. Keep moving and nothing happens. Sit still on
 * another level long enough and two enforcers come for you there.
 */
/datum/amas_wanted
	/// When the next enforcer team may be sent for this person, so a target who keeps changing levels is not flooded with pods
	var/next_team_at = 0

/datum/controller/subsystem/amas
	/// Set while a locked-on target was taken down, until this world.time: the ALL CLEAR banner shows
	var/all_clear_until = 0

/datum/controller/subsystem/amas/proc/lock_on(datum/amas_wanted/entry)
	if(entry.locked_on)
		return
	entry.locked_on = TRUE
	entry.active = TRUE
	entry.reinforcements_sent = TRUE
	START_PROCESSING(SSprocessing, entry)
	var/announced_name = entry.name == "Unknown" ? "UNKNOWN SUSPECT" : uppertext(entry.name)
	priority_announce("WARNING: [announced_name] LOCKED ON BY JUSTICE ENFORCER TEAM, PLEASE REMAIN CLEAR", "Automated Management And Staffing", ANNOUNCER_INTERCEPT, has_important_message = TRUE)
	log_game("AMAS: six stars on [entry.name]. Justice Enforcer Team locked on.")
	message_admins("AMAS: six stars on [entry.name]. The Justice Enforcer Team is locked on. Clear their stars from the AMAS panel to call it off.")
	var/mob/living/person = entry.get_person()
	drop_team(entry, AMAS_ENFORCER_TEAM_SIZE, person ? get_turf(person) : entry.last_seen_turf, /datum/amas_brain/security/enforcer)
	entry.update_stars()
	update_banner()

/// Ends a lock-on: the team goes home, and if the target is dead the station hears ALL CLEAR
/datum/controller/subsystem/amas/proc/end_lock_on(datum/amas_wanted/entry, reason)
	for(var/datum/amas_brain/brain as anything in all_brains())
		var/datum/amas_brain/security/enforcer/enforcer = brain
		if(istype(enforcer) && enforcer.target_entry_ref?.resolve() == entry)
			enforcer.dismiss(reason)
	sound_all_clear()

/// Shows ALL CLEAR for a little while
/datum/controller/subsystem/amas/proc/sound_all_clear()
	all_clear_until = world.time + AMAS_ALL_CLEAR_TIME
	update_banner()
	addtimer(CALLBACK(src, PROC_REF(update_banner)), AMAS_ALL_CLEAR_TIME + 1)

/datum/controller/subsystem/amas/proc/send_reinforcements(datum/amas_wanted/entry)
	if(entry.reinforcements_sent)
		return
	entry.reinforcements_sent = TRUE
	var/mob/living/person = entry.get_person()
	var/turf/near = entry.last_seen_turf || get_turf(person)
	if(isnull(near))
		return
	log_game("AMAS: five stars on [entry.name]. Sending [AMAS_REINFORCEMENT_COUNT] officers by pod.")
	var/list/team = drop_team(entry, AMAS_REINFORCEMENT_COUNT, near, /datum/amas_brain/security/reinforcement)
	if(length(team))
		security_radio(team[1], "Reinforcements inbound for [entry.name].")

/// Someone with four stars or more sat still off the station for too long. Two enforcers come for them.
/datum/controller/subsystem/amas/proc/send_kill_squad(datum/amas_wanted/entry, mob/living/person)
	if(entry.hunted)
		return
	entry.hunted = TRUE
	entry.active = TRUE
	START_PROCESSING(SSprocessing, entry)
	log_game("AMAS: [entry.name] stayed put off the station with [entry.stars] stars. Sending a kill squad to [AREACOORD(person)].")
	message_admins("AMAS: [entry.name] stayed put off the station with [entry.stars] stars. A kill squad is dropping on them at [ADMIN_VERBOSEJMP(person)].")
	drop_team(entry, AMAS_KILL_SQUAD_SIZE, get_turf(person), /datum/amas_brain/security/enforcer)

/// Drops automatons by pod around a spot, each running the given brain and sent after this person
/datum/controller/subsystem/amas/proc/drop_team(datum/amas_wanted/entry, count, turf/near, brain_type)
	if(isnull(near))
		return list()
	entry.next_team_at = world.time + 2 MINUTES
	var/list/spots = amas_landing_spots(near, count)
	var/list/team = list()
	var/enforcer = ispath(brain_type, /datum/amas_brain/security/enforcer)
	for(var/turf/spot as anything in spots)
		var/mob/living/carbon/human/member = make_team_member(spot, entry, brain_type)
		team += member
		podspawn(list(
			"target" = spot,
			"style" = enforcer ? /datum/pod_style/deathsquad : /datum/pod_style/centcom,
			"spawn" = member,
		))
	return team

/// One automaton for a pod team
/datum/controller/subsystem/amas/proc/make_team_member(turf/spot, datum/amas_wanted/entry, brain_type)
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/member = create_amas_automaton(spot, job)
	if(ispath(brain_type, /datum/amas_brain/security/enforcer))
		member.fully_replace_character_name(member.real_name, "Justice Enforcer [rand(100, 999)]")
		member.delete_equipment()
		member.equipOutfit(/datum/outfit/amas_enforcer)
	var/datum/amas_brain/security/brain = new brain_type(member, spot, null, job)
	brain.set_target_entry(entry)
	return member

/// Up to count clear floor spots a few tiles from a spot, for pods to land on
/proc/amas_landing_spots(turf/near, count)
	var/list/candidates = list()
	for(var/turf/open/spot in RANGE_TURFS(6, near))
		if(isspaceturf(spot) || spot.is_blocked_turf(exclude_mobs = FALSE) || get_dist(spot, near) < 2)
			continue
		candidates += spot
	if(!length(candidates))
		candidates += near
	var/list/spots = list()
	for(var/i in 1 to count)
		spots += length(candidates) > 1 ? pick_n_take(candidates) : candidates[1]
	return spots

/// Checks every lock-on and hunt: a target on a level with no enforcers left gets a new team
/datum/controller/subsystem/amas/proc/check_lock_ons()
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(!entry.locked_on && !entry.hunted)
			continue
		var/mob/living/person = entry.get_person()
		if(isnull(person) || person.stat == DEAD || world.time < entry.next_team_at)
			continue
		var/team_on_level = FALSE
		for(var/datum/amas_brain/brain as anything in all_brains())
			var/datum/amas_brain/security/enforcer/enforcer = brain
			if(istype(enforcer) && !enforcer.leaving && enforcer.body.stat != DEAD && enforcer.target_entry_ref?.resolve() == entry && enforcer.body.z == person.z)
				team_on_level = TRUE
				break
		if(team_on_level)
			continue
		log_game("AMAS: no enforcers left near [entry.name]. Sending another team.")
		drop_team(entry, entry.locked_on ? AMAS_ENFORCER_TEAM_SIZE : AMAS_KILL_SQUAD_SIZE, get_turf(person), /datum/amas_brain/security/enforcer)

/// The brain does not care which charges a plain officer was sent for
/datum/amas_brain/security/proc/set_target_entry(datum/amas_wanted/entry)
	return

/**
 * The Justice Enforcer Team. Knows where its target is, shoots to kill, and goes home when the target is dead.
 */
/datum/amas_brain/security/enforcer
	name = "Justice Enforcer"
	lethal_force = TRUE
	tracks_targets = TRUE
	task_types = list(
		/datum/amas_task/patrol,
	)
	/// The person we were sent for
	var/datum/weakref/target_entry_ref

/datum/amas_brain/security/enforcer/Destroy()
	target_entry_ref = null
	return ..()

/datum/amas_brain/security/enforcer/set_target_entry(datum/amas_wanted/entry)
	target_entry_ref = WEAKREF(entry)

/// Enforcers bring their own kit
/datum/amas_brain/security/enforcer/setup_body()
	return

/datum/amas_brain/security/enforcer/process(seconds_per_tick)
	// Still in the pod
	if(!isturf(body.loc))
		return
	if(!leaving)
		var/datum/amas_wanted/entry = target_entry_ref?.resolve()
		if(QDELETED(entry) || (!entry.locked_on && !entry.hunted))
			dismiss("the target was cleared")
	return ..()

/datum/amas_brain/security/enforcer/wants_entry(datum/amas_wanted/entry)
	return entry.locked_on || entry.hunted

/datum/amas_brain/security/enforcer/find_suspect()
	var/datum/amas_wanted/entry = target_entry_ref?.resolve()
	var/mob/living/person = entry?.get_person()
	if(person && person.stat != DEAD && person.z == body.z)
		return person
	return ..()

/datum/amas_brain/security/enforcer/halt_line(mob/living/suspect)
	return pick("Target acquired.", "Justice is served.", "Engaging target.", "Contact. Weapons free.")

/// Sends the enforcer home
/datum/amas_brain/security/enforcer/proc/dismiss(reason)
	stand_down(pick("Target neutralized. Returning to base.", "Situation resolved. Team, pull out."), reason)

/// Sends a pod officer home with its own line, rather than the line a recalled crew automaton says
/datum/amas_brain/security/proc/stand_down(line, reason)
	if(leaving)
		return
	leaving = TRUE
	end_task()
	if(body.stat == STABLE)
		body.say(line, forced = "AMAS security")
	log_activity("Standing down: [reason].")
	log_game("AMAS: [body.real_name] is standing down: [reason].")

/// Enforcers leave by the way they came: once nobody is looking, they are gone
/datum/amas_brain/security/enforcer/leave_station()
	stop_moving()
	if(amas_is_observed(body))
		set_doing("Waiting for extraction until nobody is looking")
		return
	log_game("AMAS: [body.real_name] was extracted from [AREACOORD(body)].")
	qdel(body)

/**
 * Officers sent by pod at five stars. They work like station officers and go home once the heat on the person
 * they came for is off.
 */
/datum/amas_brain/security/reinforcement
	name = "Reinforcement officer"
	/// The person we were sent for
	var/datum/weakref/target_entry_ref

/datum/amas_brain/security/reinforcement/Destroy()
	target_entry_ref = null
	return ..()

/datum/amas_brain/security/reinforcement/set_target_entry(datum/amas_wanted/entry)
	target_entry_ref = WEAKREF(entry)

/datum/amas_brain/security/reinforcement/process(seconds_per_tick)
	if(!isturf(body.loc))
		return
	if(!leaving)
		var/datum/amas_wanted/entry = target_entry_ref?.resolve()
		if(QDELETED(entry) || entry.jailed || !entry.active)
			stand_down("Situation's handled. Heading out.", "the situation they came for is over")
	return ..()

/datum/amas_brain/security/reinforcement/leave_station()
	stop_moving()
	if(amas_is_observed(body))
		set_doing("Waiting to leave until nobody is looking")
		return
	log_game("AMAS: [body.real_name] left from [AREACOORD(body)].")
	qdel(body)

/datum/outfit/amas_enforcer
	name = "AMAS Justice Enforcer"
	id = /obj/item/card/id/advanced/black/deathsquad
	id_trim = /datum/id_trim/centcom/deathsquad/maxtac
	uniform = /obj/item/clothing/under/rank/security/officer/beatcop
	head = /obj/item/clothing/head/helmet/toggleable/riot
	suit = /obj/item/clothing/suit/armor/riot
	ears = /obj/item/radio/headset/headset_cent/alt/maxtac
	glasses = /obj/item/clothing/glasses/night
	gloves = /obj/item/clothing/gloves/tackler/combat/insulated
	shoes = /obj/item/clothing/shoes/jackboots
	l_hand = /obj/item/gun/energy/e_gun/nuclear
	belt = /obj/item/melee/baton/security/loaded
