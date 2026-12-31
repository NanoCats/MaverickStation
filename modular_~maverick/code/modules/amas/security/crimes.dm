/**
 * What counts as a crime, and who saw it.
 *
 * A crime only reaches AMAS when one of its bodies sees it. An officer who sees it lays the charge on the spot.
 * Anyone else grabs their radio, and the charge only lands if the call gets through. Cameras and the AI never report.
 *
 * Accidents are forgiven. One hit on a person is not a crime unless it was a heavy one. Hitting back at someone who
 * attacked you is not a crime, and neither is fighting someone security already wants.
 */

/// Tools that fire or cut like weapons. Supply staff carry them for work. Anyone else, or anyone who hurt a person with one, gets treated as armed.
/datum/amas_globals/var/list/tool_weapons

/datum/controller/subsystem/amas
	/// Weapons someone hurt a person with, as weakrefs. A tool on this list counts as a weapon from then on.
	var/list/weapons_used_on_people = list()
	/// Recent hits between people, keyed "offender ref>victim ref", as lists of world.times
	var/list/hit_ledger = list()

/// Whether someone works in supply: cargo or mining access on their ID, or a supply job
/proc/amas_is_supply_staff(mob/living/person)
	var/obj/item/card/id/card = person.get_idcard(hand_first = FALSE)
	var/list/access = card?.GetAccess()
	if((ACCESS_CARGO in access) || (ACCESS_MINING in access))
		return TRUE
	return !!(person.mind?.assigned_role?.departments_bitflags & DEPARTMENT_BITFLAG_CARGO)

/// Whether someone carries a weapons permit: weapons access on their ID, unless an officer has seen through the card
/proc/amas_has_weapons_permit(mob/living/person)
	var/obj/item/card/id/card = person.get_idcard(hand_first = FALSE)
	if(!(ACCESS_WEAPONS in card?.GetAccess()))
		return FALSE
	return !amas_id_seen_through(person, card)

/**
 * A stolen ID passes a glance, but not long around an officer (Aeri, Dec 31). Once an officer has had someone in view
 * for a while with their face showing and another person's name on their card, the card stops counting as a permit.
 */
/datum/controller/subsystem/amas
	/// world.time an officer first saw someone's face with another name on their ID, keyed by REF() of the person
	var/list/id_doubts = list()

/// Whether someone's face shows and their ID carries another person's name
/proc/amas_id_mismatch(mob/living/person, obj/item/card/id/card)
	if(!ishuman(person) || !length(card?.registered_name))
		return FALSE
	var/face = amas_seen_name(person)
	return face != "Unknown" && face != card.registered_name

/// An officer looking at someone starts the clock on a card that is not theirs, or clears it once the names match
/datum/controller/subsystem/amas/proc/note_id_doubt(mob/living/person)
	var/key = REF(person)
	if(!amas_id_mismatch(person, person.get_idcard(hand_first = FALSE)))
		id_doubts -= key
		return
	if(isnull(id_doubts[key]))
		id_doubts[key] = world.time

/// Whether officers have seen through someone's ID by now
/proc/amas_id_seen_through(mob/living/person, obj/item/card/id/card)
	var/key = REF(person)
	if(!amas_id_mismatch(person, card))
		SSamas.id_doubts -= key
		return FALSE
	var/since = SSamas.id_doubts[key]
	return !isnull(since) && world.time - since >= AMAS_STOLEN_ID_NOTICE_TIME

/// Whether security works for a living. AMAS security units and player security on their ID.
/proc/amas_is_officer(mob/living/person)
	var/datum/amas_brain/brain = SSamas.brain_of(person)
	if(brain)
		return istype(brain, /datum/amas_brain/security)
	return !!(person.mind?.assigned_role?.departments_bitflags & DEPARTMENT_BITFLAG_SECURITY)

/// What people can see someone carrying: both hands, the belt, the back and suit storage. Not what is in their bags.
/proc/amas_visible_gear(mob/living/person)
	var/list/gear = list()
	for(var/obj/item/held in person.held_items)
		gear += held
	if(ishuman(person))
		var/mob/living/carbon/human/human_person = person
		for(var/obj/item/worn in list(human_person.belt, human_person.back, human_person.s_store))
			gear += worn
	return gear

/// Whether the alert is high enough that anyone may carry weapons and contraband is ignored
/proc/amas_weapons_free()
	return SSsecurity_level.get_current_level_as_number() >= AMAS_WEAPONS_FREE_LEVEL

/// Whether carrying this item is a crime for this person. At red alert and up, carrying is never a crime.
/proc/amas_is_illegal_weapon(obj/item/item, mob/living/person)
	if(amas_weapons_free())
		return FALSE
	if(is_type_in_typecache(item, GLOB.amas.tool_weapons))
		if(WEAKREF(item) in SSamas.weapons_used_on_people)
			return TRUE
		return !amas_is_supply_staff(person) && !amas_has_weapons_permit(person)
	if(!(item.item_flags & NEEDS_PERMIT))
		return FALSE
	return !amas_has_weapons_permit(person)

/// The first weapon someone carries in plain sight without a permit, or null
/proc/amas_illegal_weapon_on(mob/living/person)
	for(var/obj/item/item as anything in amas_visible_gear(person))
		if(amas_is_illegal_weapon(item, person))
			return item
	return null

/// Whether someone is giving up: lying down with empty hands, or already cuffed
/proc/amas_is_complying(mob/living/person)
	if(person.stat != STABLE)
		return TRUE
	if(iscarbon(person))
		var/mob/living/carbon/carbon_person = person
		if(carbon_person.handcuffed)
			return TRUE
	if(person.body_position != LYING_DOWN)
		return FALSE
	for(var/obj/item/held in person.held_items)
		return FALSE
	return TRUE

/datum/controller/subsystem/amas/proc/note_hit(mob/living/offender, mob/living/victim)
	var/key = "[REF(offender)]>[REF(victim)]"
	var/list/times = hit_ledger[key]
	if(isnull(times))
		times = list()
		hit_ledger[key] = times
	times += world.time
	var/obj/item/weapon = offender.get_active_held_item()
	if(weapon)
		weapons_used_on_people |= WEAKREF(weapon)

/// How often the offender hit the victim within the window
/datum/controller/subsystem/amas/proc/recent_hits(mob/living/offender, mob/living/victim, window)
	var/list/times = hit_ledger["[REF(offender)]>[REF(victim)]"]
	. = 0
	for(var/time in times)
		if(world.time - time <= window)
			.++

/// Drops old hits from the ledger
/datum/controller/subsystem/amas/proc/prune_hit_ledger()
	for(var/key in hit_ledger)
		var/list/times = hit_ledger[key]
		for(var/time in times.Copy())
			if(world.time - time > AMAS_SELF_DEFENSE_WINDOW)
				times -= time
		if(!length(times))
			hit_ledger -= key

/// Whether this hit was a heavy one: a big weapon up close
/proc/amas_is_severe_hit(mob/living/offender, attack_flags)
	if(!(attack_flags & ATTACKER_DAMAGING_ATTACK))
		return FALSE
	var/obj/item/weapon = offender.get_active_held_item()
	return weapon?.force >= AMAS_SEVERE_FORCE

/// Every crew member AMAS watches over gets told when they are attacked or killed
/datum/controller/subsystem/amas/proc/on_job_after_spawn(datum/source, datum/job/job, mob/living/spawned)
	SIGNAL_HANDLER
	watch_crew_member(spawned)

/datum/controller/subsystem/amas/proc/watch_crew_member(mob/living/person)
	if(!isliving(person) || brain_of(person))
		return
	person.AddElement(/datum/element/relay_attackers)
	RegisterSignal(person, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_crew_attacked), override = TRUE)
	RegisterSignal(person, COMSIG_LIVING_DEATH, PROC_REF(on_crew_died), override = TRUE)

/datum/controller/subsystem/amas/proc/on_crew_attacked(mob/living/victim, atom/attacker, attack_flags)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(judge_attack), victim, attacker, attack_flags)

/**
 * Decides whether an attack on a crew member is a crime, and if so, who saw it.
 *
 * Not a crime: shoves, a single light hit, hitting someone who attacked you lately, or fighting someone security wants.
 * Assault: hitting the same person again within a short window, or one heavy hit.
 * An officer as the victim makes it assault on an officer, three stars.
 */
/datum/controller/subsystem/amas/proc/judge_attack(mob/living/victim, atom/attacker, attack_flags)
	if(!isliving(attacker) || attacker == victim || victim.stat == DEAD)
		return
	var/mob/living/offender = attacker
	if(!amas_is_lawful_subject(offender) || brain_of(offender))
		return
	note_hit(offender, victim)
	if(attack_flags & ATTACKER_SHOVING)
		return
	if(recent_hits(victim, offender, AMAS_SELF_DEFENSE_WINDOW))
		return
	if(stars_on(victim) >= 2)
		return
	var/severe = amas_is_severe_hit(offender, attack_flags)
	if(!severe && recent_hits(offender, victim, AMAS_ASSAULT_WINDOW) < 2)
		return
	if(amas_is_officer(victim))
		crime_seen(offender, "Assault on an officer", 3, victim)
	else
		crime_seen(offender, "Assault", 2, victim)

/// A crew member died. Whoever hit them last, if anyone did lately, is charged with murder by whoever saw it.
/datum/controller/subsystem/amas/proc/on_crew_died(mob/living/victim, gibbed)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(judge_death), victim)

/datum/controller/subsystem/amas/proc/judge_death(mob/living/victim)
	var/mob/living/killer = last_attacker_of(victim)
	if(isnull(killer) || stars_on(victim) >= 2)
		return
	crime_seen(killer, amas_is_officer(victim) ? "Murder of an officer" : "Murder", 4, victim)

/// Whoever hit this person last within the self-defense window, or null
/datum/controller/subsystem/amas/proc/last_attacker_of(mob/living/victim)
	var/victim_suffix = ">[REF(victim)]"
	var/latest_time = 0
	var/latest_key
	for(var/key in hit_ledger)
		if(copytext(key, -length(victim_suffix)) != victim_suffix)
			continue
		var/list/times = hit_ledger[key]
		var/last = times[length(times)]
		if(last > latest_time && world.time - last <= AMAS_SELF_DEFENSE_WINDOW)
			latest_time = last
			latest_key = key
	if(isnull(latest_key))
		return null
	var/mob/living/killer = locate(copytext(latest_key, 1, findtext(latest_key, ">")))
	return isliving(killer) ? killer : null

/// AMAS bodies that could see this happen and are able to act on it
/datum/controller/subsystem/amas/proc/witnesses_of(mob/living/offender, list/exclude)
	var/list/found = list()
	for(var/datum/amas_brain/brain as anything in all_brains())
		var/mob/living/body = brain.body
		if(QDELETED(body) || body == offender || (body in exclude) || !brain.can_work() || brain.is_paused())
			continue
		if(get_dist(body, offender) > AMAS_WITNESS_RANGE || !(offender in view(AMAS_WITNESS_RANGE, body)))
			continue
		found += brain
	return found

/**
 * Someone committed a crime. An AMAS officer who saw it lays the charge at once.
 * Otherwise the closest AMAS body that saw it radios it in, unless someone stops the call.
 * A callout, like "NUKIE", goes out on the radio as "NUKIE in the Bar!" in place of the usual report.
 * Bodies in unnoticed were looking but missed it (see obvious_crime_seen()).
 */
/datum/controller/subsystem/amas/proc/crime_seen(mob/living/offender, crime, crime_stars, atom/victim, callout, list/unnoticed)
	if(wanted_frozen || QDELETED(offender))
		return FALSE
	// Animals and monsters are put down, not booked
	if(amas_is_creature(offender))
		return FALSE
	if(!callout)
		end_threat_pardons(offender)
	var/list/witnesses = witnesses_of(offender, unnoticed ? list(victim) + unnoticed : list(victim))
	var/datum/amas_brain/closest
	var/datum/amas_brain/already_calling
	for(var/datum/amas_brain/brain as anything in witnesses)
		if(istype(brain, /datum/amas_brain/security) && !brain.emag_master_ref)
			var/datum/amas_wanted/entry = get_or_make_wanted(offender)
			entry.add_charge(crime, crime_stars, brain.body.real_name, offender)
			entry.seen(offender)
			if(callout)
				security_radio(brain.body, "[callout] in [amas_spoken_place(offender)]!")
				threat_called_in(callout, offender)
			brain.on_crime_witnessed(offender, crime)
			return TRUE
		if(brain.emag_master_ref)
			continue
		if(brain.calling_in)
			// Already on the radio about them: the worse crime goes in the same call
			if(brain.calling_in.offender_ref?.resolve() == offender)
				already_calling ||= brain
			continue
		if(isnull(closest) || get_dist(brain.body, offender) < get_dist(closest.body, offender))
			closest = brain
	if(isnull(closest) && already_calling)
		already_calling.calling_in.raise_crime(crime, crime_stars)
		return TRUE
	// Nobody with a radio closer than the warden's camera
	var/datum/amas_brain/security/warden/watcher = camera_watcher_of(offender)
	if(watcher && !(watcher.body in unnoticed))
		watcher.camera_saw(offender, crime, crime_stars, callout)
		return TRUE
	if(isnull(closest))
		return FALSE
	closest.start_witness_call(offender, crime, crime_stars, callout)
	return TRUE

/**
 * Writes a citation for a lesser crime, the way a player officer does at the records console: on the person's crew
 * record, with a PDA message and the fine evasion clock. Returns the citation, or null for someone with no record.
 */
/datum/controller/subsystem/amas/proc/issue_citation(mob/living/person, crime, fine, mob/living/officer)
	var/seen_name = amas_seen_name(person)
	if(seen_name == "Unknown")
		return null
	var/datum/record/crew/record = find_record(seen_name)
	if(isnull(record))
		return null
	var/datum/crime/citation/citation = new(name = crime, details = "Issued by [officer.real_name].", author = officer.real_name, fine = fine)
	record.citations += citation
	citation.alert_owner(officer, officer, record.name, "You have been issued a [fine][MONEY_SYMBOL] citation for [crime]. Fines are payable at Security.")
	citation.start_evasion_clock(record)
	log_game("AMAS: [officer.real_name] fined [record.name] [fine] credits for [LOWER_TEXT(crime)].")
	return citation

/datum/amas_globals/New()
	. = ..()
	tool_weapons = typecacheof(list(
	/obj/item/gun/energy/plasmacutter,
	/obj/item/gun/energy/recharge/kinetic_accelerator,
	/obj/item/kinetic_crusher,
))
