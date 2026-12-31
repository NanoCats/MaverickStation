/**
 * Outside help for the worst cases.
 *
 * Five stars: two more officer automatons drop in by pod near where the suspect was last seen.
 * Six stars: the stars turn red, the station hears that the Justice Enforcer Team is locked on, the alert goes to red,
 * and a MaxTac squad drops in at arrivals. They hunt by leads like anyone else: where officers, cameras and witnesses
 * last saw the target. They do not take prisoners. The target's death, deletion, or an admin ends it, and so does the
 * target staying out of sight long enough: then the stars drop to five, so anyone who spots them again still goes for
 * the arrest. When it ends the banner reads ALL CLEAR and the squad walks back to arrivals and leaves by pod.
 *
 * Someone with four stars or more who leaves the station is on the run. Keep moving and nothing happens. Sit still on
 * another level long enough and two enforcers come for you there.
 */
/datum/amas_wanted
	/// When the next enforcer team may be sent for this person, so a target who keeps changing levels is not flooded with pods
	var/next_team_at = 0
	/// When the newest enforcer team was sent. The trail only goes cold once a team that can still fight has searched a while.
	var/team_since = 0
	/// world.time the team called for this person sets off, while it is still gearing up, or 0
	var/muster_until = 0
	/// The timer that sends the mustering team, so it goes away with this entry
	var/muster_timer

/datum/controller/subsystem/amas
	/// Set while a locked-on target was taken down, until this world.time: the ALL CLEAR banner shows
	var/all_clear_until = 0

/datum/controller/subsystem/amas/proc/lock_on(datum/amas_wanted/entry)
	if(entry.locked_on)
		return
	entry.locked_on = TRUE
	check_irredeemable(entry)
	entry.active = TRUE
	entry.reinforcements_sent = TRUE
	START_PROCESSING(SSprocessing, entry)
	priority_announce("WARNING: [entry.announced_name()] LOCKED ON BY JUSTICE ENFORCER TEAM, PLEASE REMAIN CLEAR", "Automated Management And Staffing", ANNOUNCER_INTERCEPT, has_important_message = TRUE)
	log_game("AMAS: six stars on [entry.name]. Justice Enforcer Team locked on.")
	message_admins("AMAS: six stars on [entry.name]. The Justice Enforcer Team is locked on. Clear their stars from the AMAS panel to call it off.")
	request_alert(SEC_LEVEL_RED, "the Justice Enforcer Team locked on to [entry.name]")
	file_death_warrant(entry)
	after_muster(entry, AMAS_MUSTER_ENFORCERS_MIN, AMAS_MUSTER_ENFORCERS_MAX, CALLBACK(src, PROC_REF(drop_squad_if_locked), entry, AMAS_ENFORCER_TEAM_SIZE))
	entry.update_stars()
	update_banner()

/**
 * A locked-on target nobody has seen for long enough got away. The team goes home, but the charges stand at five stars.
 * A team that is down was not looking, so the clock only runs while enforcers who can still fight are out searching.
 */
/datum/amas_wanted/proc/escape_lock_on()
	// Early in a round world.time can be smaller than the search time, so an unset team_since must not count
	var/search_from = team_since ? max(last_seen_at, team_since) : last_seen_at
	if(!locked_on || world.time - search_from < AMAS_BANNER_GONE_AFTER)
		return FALSE
	if(team_since && !length(SSamas.enforcers_in_the_fight(src)))
		return FALSE
	var/old_stars = stars
	locked_on = FALSE
	stars = min(stars, AMAS_STARS_REINFORCEMENTS)
	log_game("AMAS: [name] got away from the Justice Enforcer Team. Down to [stars] stars.")
	var/list/searchers = SSamas.enforcers_in_the_fight(src)
	if(length(searchers))
		var/datum/amas_brain/security/enforcer/speaker = searchers[1]
		SSamas.security_radio(speaker.body, "Lost [spoken_name()]. Enforcer team standing down. Suspect still wanted, arrest on sight.")
	SSamas.note_squad(src, "target lost after [DisplayTimeText(world.time - search_from)] of searching")
	SSamas.end_lock_on(src, "[name] got away")
	SSamas.on_stars_changed(src, old_stars)
	update_stars()
	return TRUE

/// Sends a MaxTac squad: by strike shuttle to the station, or by pod where the target was last seen if they are off it
/datum/controller/subsystem/amas/proc/drop_squad(datum/amas_wanted/entry, count)
	start_wave(entry, AMAS_WAVE_MAXTAC)
	var/turf/lead = entry.last_seen_turf || get_turf(entry.get_person())
	var/turf/drop_zone = lead
	if(isnull(lead) || is_station_level(lead.z))
		entry.next_team_at = world.time + 2 MINUTES
		entry.team_since = world.time
		if(fly_team_in(entry, count, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_SQUAD_ROLES))
			note_squad(entry, "[count] enforcers sent by strike shuttle")
			return
		drop_zone = amas_arrivals_turf() || lead
	drop_team(entry, count, drop_zone, /datum/amas_brain/security/enforcer)

/// Enforcers sent for this person who are up and not on their way home, on one level or any
/datum/controller/subsystem/amas/proc/enforcers_in_the_fight(datum/amas_wanted/entry, z_level)
	var/list/fighting = list()
	for(var/datum/amas_brain/brain as anything in all_brains())
		var/datum/amas_brain/security/enforcer/enforcer = brain
		if(!istype(enforcer) || enforcer.leaving || enforcer.target_entry_ref?.resolve() != entry)
			continue
		if(QDELETED(enforcer.body) || enforcer.body.stat != STABLE)
			continue
		if(z_level && enforcer.body.z != z_level)
			continue
		// Still shut in on the strike shuttle is not out searching
		var/datum/amas_strike_shuttle/ride = enforcer.riding_shuttle
		if(ride && ride.is_aboard(enforcer.body))
			continue
		fighting += enforcer
	return fighting

/**
 * A clear spot in the station's own arrivals, where outside help lands so it has to cross the station like anyone else.
 *
 * Only station levels count. The Interlink uses the same arrivals area type, but it is not part of the station.
 */
/proc/amas_arrivals_turf()
	var/list/candidates = list()
	for(var/area/arrivals in GLOB.areas)
		if(!istype(arrivals, /area/station/hallway/secondary/entry))
			continue
		for(var/turf/open/floor/spot in arrivals.get_turfs_from_all_zlevels())
			if(is_station_level(spot.z) && !spot.is_blocked_turf(exclude_mobs = FALSE))
				candidates += spot
	if(length(candidates))
		return pick(candidates)
	for(var/atom/tracker as anything in shuffle(SSjob.latejoin_trackers))
		var/turf/seat = get_turf(tracker)
		if(seat && is_station_level(seat.z))
			return seat
	return null

/**
 * Ends a lock-on. The team moves on to another target still locked on, or goes home if there is none. The station
 * hears ALL CLEAR only when nothing else is loose. Boss Rush 145: the team declared all clear and left after one
 * creature died, with the rest of the Fleshmind and a wirepriest still on the station.
 */
/datum/controller/subsystem/amas/proc/end_lock_on(datum/amas_wanted/entry, reason)
	var/datum/amas_wanted/next = next_lock_on(entry)
	for(var/datum/amas_brain/brain as anything in all_brains())
		var/datum/amas_brain/security/enforcer/enforcer = brain
		if(!istype(enforcer) || enforcer.target_entry_ref?.resolve() != entry)
			continue
		if(next)
			enforcer.set_target_entry(next)
			enforcer.log_activity("[entry.name] is done. Moving on to [next.name].")
			continue
		if(amas_fleshmind_active())
			enforcer.log_activity("[entry.name] is done. Staying on while the Fleshmind is on the station.")
			continue
		enforcer.dismiss(reason)
	if(!threats_remain(entry))
		sound_all_clear()

/// Another lock-on whose target is still alive, for a team whose target is done, or null
/datum/controller/subsystem/amas/proc/next_lock_on(datum/amas_wanted/done)
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry == done || !(entry.locked_on || entry.hunted))
			continue
		var/mob/living/person = entry.get_person()
		if(!isnull(person) && person.stat != DEAD)
			return entry
	return null

/// Whether anything that calls for security's guns is still loose: someone else wanted at lethal stars, or the Fleshmind
/datum/controller/subsystem/amas/proc/threats_remain(datum/amas_wanted/done)
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry == done || !(entry.locked_on || (entry.active && entry.stars >= AMAS_STARS_LETHAL)))
			continue
		var/mob/living/person = entry.get_person()
		if(!isnull(person) && person.stat != DEAD)
			return TRUE
	return amas_fleshmind_active()

/// Shows ALL CLEAR for a little while
/datum/controller/subsystem/amas/proc/sound_all_clear()
	all_clear_until = world.time + AMAS_ALL_CLEAR_TIME
	update_banner()
	addtimer(CALLBACK(src, PROC_REF(update_banner)), AMAS_ALL_CLEAR_TIME + 1)

/datum/controller/subsystem/amas/proc/send_reinforcements(datum/amas_wanted/entry)
	if(entry.reinforcements_sent)
		return
	entry.reinforcements_sent = TRUE
	var/announced_name = entry.name == "Unknown" ? "an unidentified suspect" : entry.name
	priority_announce("Station security has called for backup in the pursuit of [announced_name]. Additional officers are being dispatched.", "Central Command Security Directive", has_important_message = TRUE)
	after_muster(entry, AMAS_MUSTER_REINFORCEMENTS_MIN, AMAS_MUSTER_REINFORCEMENTS_MAX, CALLBACK(src, PROC_REF(dispatch_reinforcements), entry))

/// The five star officers have geared up and set off
/datum/controller/subsystem/amas/proc/dispatch_reinforcements(datum/amas_wanted/entry)
	var/mob/living/person = entry.get_person()
	var/turf/near = entry.last_seen_turf || get_turf(person)
	if(isnull(near))
		return
	start_wave(entry, AMAS_WAVE_OFFICERS)
	var/datum/callback/radio_in = CALLBACK(src, PROC_REF(announce_reinforcements), entry)
	if(is_station_level(near.z) && fly_team_in(entry, AMAS_REINFORCEMENT_COUNT, /datum/amas_brain/security/reinforcement, AMAS_MAXTAC_SQUAD_ROLES, radio_in))
		log_game("AMAS: five stars on [entry.name]. Sending [AMAS_REINFORCEMENT_COUNT] officers by strike shuttle.")
		return
	log_game("AMAS: five stars on [entry.name]. Sending [AMAS_REINFORCEMENT_COUNT] officers by pod.")
	radio_in.Invoke(drop_team(entry, AMAS_REINFORCEMENT_COUNT, near, /datum/amas_brain/security/reinforcement))

/**
 * Outside help takes time to gear up and set off, the way a real response team would, so a sighting does not bring
 * a squad down on someone seconds later. Runs send after a random muster time, if the person is still wanted by then.
 * The next rung of the ladder waits for this team to arrive and have a go first.
 */
/datum/controller/subsystem/amas/proc/after_muster(datum/amas_wanted/entry, min_time, max_time, datum/callback/send)
	var/wait = instant_response ? 0 : rand(min_time, max_time)
	entry.next_team_at = max(entry.next_team_at, world.time + wait + AMAS_WAVE_RESPONSE_WINDOW)
	if(!wait)
		send.Invoke()
		return
	entry.muster_until = world.time + wait
	note_squad(entry, "mustering, sets off in [DisplayTimeText(wait)]")
	deltimer(entry.muster_timer)
	entry.muster_timer = addtimer(CALLBACK(src, PROC_REF(muster_done), entry, send), wait, TIMER_STOPPABLE)

/datum/controller/subsystem/amas/proc/muster_done(datum/amas_wanted/entry, datum/callback/send)
	if(QDELETED(entry))
		return
	entry.muster_timer = null
	entry.muster_until = 0
	if(!entry.active || entry.jailed || !entry.stars)
		return
	var/mob/living/person = entry.get_person()
	if(person && amas_is_neutralized(person))
		return
	send.Invoke()

/// A Justice Enforcer Team that finished mustering drops in, unless the lock-on ended while it geared up
/datum/controller/subsystem/amas/proc/drop_squad_if_locked(datum/amas_wanted/entry, count)
	if(entry.locked_on)
		drop_squad(entry, count)

/// The first of a reinforcement team radios that they are coming
/datum/controller/subsystem/amas/proc/announce_reinforcements(datum/amas_wanted/entry, list/team)
	if(length(team) && !QDELETED(entry))
		var/mob/living/caller_body = team[1]
		var/turf/landed = get_turf(caller_body)
		if(isnull(landed) || !is_station_level(landed.z) || !isturf(caller_body.loc))
			security_radio(team[1], "Reinforcements inbound for [entry.spoken_name()].")
			return
		security_radio(team[1], "Backup on station at [amas_spoken_place(landed)]. Moving on [entry.spoken_name()][entry.last_seen_turf ? ", last seen in [amas_spoken_place(entry.last_seen_turf)]" : ""].")

/// Someone with four stars or more sat still off the station for too long. Two enforcers come for them.
/datum/controller/subsystem/amas/proc/send_kill_squad(datum/amas_wanted/entry, mob/living/person)
	if(entry.hunted)
		return
	entry.hunted = TRUE
	entry.active = TRUE
	START_PROCESSING(SSprocessing, entry)
	log_game("AMAS: [entry.name] stayed put off the station with [entry.stars] stars. Sending a kill squad to [AREACOORD(person)].")
	message_admins("AMAS: [entry.name] stayed put off the station with [entry.stars] stars. A kill squad is dropping on them at [ADMIN_VERBOSEJMP(person)].")
	drop_team(entry, AMAS_KILL_SQUAD_SIZE, get_turf(person), /datum/amas_brain/security/enforcer, list(AMAS_MAXTAC_MANTIS, AMAS_MAXTAC_ASSAULT))

/// Drops automatons by pod around a spot, each running the given brain and sent after this person
/datum/controller/subsystem/amas/proc/drop_team(datum/amas_wanted/entry, count, turf/near, brain_type, list/roles = AMAS_MAXTAC_SQUAD_ROLES)
	if(isnull(near))
		return list()
	entry.next_team_at = world.time + 2 MINUTES
	entry.team_since = world.time
	note_squad(entry, "[count] [ispath(brain_type, /datum/amas_brain/security/enforcer) ? "enforcers" : "officers"] dropping by pod at [get_area_name(near, TRUE)]")
	var/list/spots = amas_landing_spots(near, count)
	var/list/team = list()
	var/enforcer = ispath(brain_type, /datum/amas_brain/security/enforcer)
	for(var/i in 1 to length(spots))
		var/turf/spot = spots[i]
		var/mob/living/carbon/human/member = make_team_member(spot, entry, brain_type, roles[(i - 1) % length(roles) + 1])
		team += member
		podspawn(list(
			"target" = spot,
			"style" = enforcer ? /datum/pod_style/deathsquad : /datum/pod_style/centcom,
			"spawn" = member,
		))
	tell_ghosts_team_sent(entry, team, brain_type, roles)
	return team

/**
 * One automaton for an outside team. Enforcers get the kit for their role and an ERT style name: "Mantis Ramirez".
 * Assault wave roles, like an ERT officer or a Commando, get their own kit. Every enforcer gets a mindshield.
 * The advanced tiers, MaxTac and the Deathsquad, carry guns with mindshield firing pins, so a stolen gun will not fire for the thief.
 * Reinforcement officers come in SWAT gear. Everyone counts towards the wave sent for this person.
 */
/datum/controller/subsystem/amas/proc/make_team_member(turf/spot, datum/amas_wanted/entry, brain_type, role = AMAS_MAXTAC_ASSAULT)
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/member = create_amas_automaton(spot, job)
	var/enforcer = ispath(brain_type, /datum/amas_brain/security/enforcer)
	var/list/kit = GLOB.amas.wave_kits[role]
	if(enforcer)
		member.fully_replace_character_name(member.real_name, "[kit ? kit[2] : role] [pick(GLOB.last_names)]")
		member.delete_equipment()
		member.equipOutfit(kit ? kit[1] : amas_maxtac_outfit(role))
		amas_name_id(member)
		if(kit || !(locate(/obj/item/implant/mindshield) in member.implants))
			var/obj/item/implant/mindshield/shield = new
			shield.implant(member, null, silent = TRUE)
		if(!kit || role == AMAS_WAVE_COMMANDO)
			amas_mindshield_pins(member)
		var/obj/item/mod/control/suit = member.back
		if(istype(suit))
			suit.quick_activation()
	else if(ispath(brain_type, /datum/amas_brain/security/reinforcement))
		amas_swap_gear(member, /obj/item/clothing/head/helmet/swat/nanotrasen, ITEM_SLOT_HEAD)
		amas_swap_gear(member, /obj/item/clothing/suit/armor/swat, ITEM_SLOT_OCLOTHING)
	var/datum/amas_brain/security/brain = new brain_type(member, spot, null, job)
	brain.set_target_entry(entry)
	if(enforcer)
		var/datum/amas_brain/security/enforcer/enforcer_brain = brain
		enforcer_brain.role = role
	entry?.wave_team += WEAKREF(member)
	return member

/// Swaps the firing pin of every gun this person carries for a mindshield pin. Guns with no pin stay as they are.
/proc/amas_mindshield_pins(mob/living/carbon/human/member)
	for(var/obj/item/gun/gun in member.get_all_contents())
		if(gun.pinless || isnull(gun.pin) || istype(gun.pin, /obj/item/firing_pin/implant/mindshield))
			continue
		qdel(gun.pin)
		var/obj/item/firing_pin/implant/mindshield/pin = new
		pin.gun_insert(null, gun, starting = TRUE)

/// The MaxTac outfit for a squad role
/proc/amas_maxtac_outfit(role)
	switch(role)
		if(AMAS_MAXTAC_COMMANDER)
			return /datum/outfit/centcom/ert/maxtac/commander
		if(AMAS_MAXTAC_MANTIS)
			return /datum/outfit/centcom/ert/maxtac/mantis
		if(AMAS_MAXTAC_HEAVY)
			return /datum/outfit/centcom/ert/maxtac/heavy
		if(AMAS_MAXTAC_MEDIC)
			return /datum/outfit/centcom/ert/maxtac/medic
		if(AMAS_MAXTAC_SNIPER)
			return /datum/outfit/centcom/ert/maxtac/sniper
	return /datum/outfit/centcom/ert/maxtac

/// Puts the wearer's own name on their ID, so the crew monitor and records show it rather than the card's default
/proc/amas_name_id(mob/living/carbon/human/wearer)
	var/obj/item/card/id/card = wearer.get_idcard(hand_first = FALSE)
	if(isnull(card))
		return
	card.registered_name = wearer.real_name
	card.update_label()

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
		if(isnull(person) || amas_is_neutralized(person) || world.time < entry.next_team_at)
			continue
		// A team that is down does not count: it is not looking for anyone
		if(length(enforcers_in_the_fight(entry, person.z)))
			continue
		// A whole wave down is for the escalation ladder, not a fresh team of the same kind
		if(entry.locked_on && entry.wave && !length(enforcers_in_the_fight(entry)))
			continue
		log_game("AMAS: no enforcers left near [entry.name]. Sending another team.")
		note_squad(entry, "no enforcers left in the fight near the target, sending another team")
		// Whoever is still chasing on another level goes home, so teams never pile up
		for(var/datum/amas_brain/security/enforcer/enforcer as anything in enforcers_in_the_fight(entry))
			enforcer.stand_down(enforcer.amas_line("stand_down_offlevel"), "the target left their level")
		if(entry.locked_on)
			request_alert(SEC_LEVEL_RED, "a Justice Enforcer Team was lost hunting [entry.name]")
			drop_squad(entry, AMAS_ENFORCER_TEAM_SIZE)
		else
			drop_team(entry, AMAS_KILL_SQUAD_SIZE, get_turf(person), /datum/amas_brain/security/enforcer, list(AMAS_MAXTAC_MANTIS, AMAS_MAXTAC_ASSAULT))

/// The brain does not care which charges a plain officer was sent for
/datum/amas_brain/security/proc/set_target_entry(datum/amas_wanted/entry)
	return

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
	amas_remove_body(body)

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
	amas_remove_body(body)
