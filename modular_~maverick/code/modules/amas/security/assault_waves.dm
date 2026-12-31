/**
 * Assault waves: the escalation ladder for someone the station cannot stop.
 *
 * Each rung comes only once the one before it is down, so a dangerous suspect keeps meeting heavier help:
 * 1. Five stars: two station officers in SWAT gear.
 * 2. Officers down: a Central Command Emergency Response Team, or SolGov Marshals and SWAT, picked on the panel.
 * 3. Response team down: six stars, and the Justice Enforcer Team, MaxTac, locks on.
 * 4. MaxTac down: the Deathsquad, as many times a round as the panel allows. After that, MaxTac again.
 * Every step is announced, so the crew knows a team was lost and that the suspect is extremely dangerous.
 */
/datum/amas_wanted
	/// The highest rung of the ladder sent for this person so far
	var/wave = AMAS_WAVE_NONE
	/// Weak references to everyone sent in the current wave
	var/list/datum/weakref/wave_team = list()
	/// Whether a response team sent for this person was wiped out. Only then do crimes bring MaxTac.
	var/response_team_lost = FALSE

/datum/controller/subsystem/amas
	/// How many Deathsquads a round may see. -1 means no limit, 0 means never.
	var/deathsquad_limit = 1
	/// How many Deathsquads were sent this round
	var/deathsquads_sent = 0

/// What each wave role wears and what goes before their name
/datum/amas_globals/var/list/wave_kits = list(
	AMAS_WAVE_ERT_LEAD = list(/datum/outfit/centcom/ert/commander/alert, "ERT Commander"),
	AMAS_WAVE_ERT_OFFICER = list(/datum/outfit/centcom/ert/security/alert, "ERT Officer"),
	AMAS_WAVE_MARSHAL = list(/datum/outfit/request_911/police/amas, "Marshal"),
	AMAS_WAVE_SWAT = list(/datum/outfit/request_911/condom_destroyer/amas, "SWAT"),
	AMAS_WAVE_COMMANDO = list(/datum/outfit/centcom/death_commando, "Commando"),
)

/// Whether anyone in the wave sent for this person can still fight
/datum/controller/subsystem/amas/proc/wave_standing(datum/amas_wanted/entry)
	for(var/datum/weakref/member_ref as anything in entry.wave_team)
		var/mob/living/member = member_ref.resolve()
		if(QDELETED(member) || member.stat != STABLE)
			continue
		var/datum/amas_brain/brain = brain_of(member)
		if(brain && !brain.leaving)
			return TRUE
	return FALSE

/// Only fresh violence after the current team's grace period can bypass a stalled response.
/// A quiet trail, ordinary theft, custody and the top two rungs never qualify.
/datum/amas_wanted/proc/stalled_wave(crime)
	if(!active || jailed || locked_on || hunted || SSamas.wanted_frozen || world.time < next_team_at)
		return FALSE
	// A team that flew in late still gets its full window from landing, not from dispatch
	if(world.time < team_since + AMAS_WAVE_RESPONSE_WINDOW)
		return FALSE
	if(wave != AMAS_WAVE_OFFICERS && wave != AMAS_WAVE_RESPONSE && wave != AMAS_WAVE_SOLGOV)
		return FALSE
	if(!amas_is_killing_charge(crime) && findtext(crime, "Assault") != 1)
		return FALSE
	var/mob/living/person = get_person()
	return !amas_is_neutralized(person) && !amas_in_cuffs(person) && !amas_custodian(person)

/datum/controller/subsystem/amas/proc/check_stalled_wave(datum/amas_wanted/entry, crime)
	if(entry.stars < AMAS_STARS_REINFORCEMENTS || !entry.stalled_wave(crime) || !wave_standing(entry))
		return
	log_game("AMAS: wave [entry.wave] still deployed for [entry.name]. Fresh violence after the response window: [crime].")
	switch(entry.wave)
		if(AMAS_WAVE_OFFICERS)
			send_response_team(entry, "The officers pursuing [entry.spoken_name()] have requested support following a further attack.")
		if(AMAS_WAVE_RESPONSE)
			send_solgov_team(entry, "The Emergency Response Team pursuing [entry.spoken_name()] has requested support following a further attack.")
		if(AMAS_WAVE_SOLGOV)
			// Preserve the loss flag for actual losses. lock_on prevents another promotion during muster.
			entry.set_stars(AMAS_STARS_LOCK_ON, "continued violence after the response team deployed")

/// Checks every wave in the field: one that is all down sends the next rung
/datum/controller/subsystem/amas/proc/check_waves()
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry.wave == AMAS_WAVE_NONE || entry.jailed || !entry.active || world.time < entry.next_team_at)
			continue
		if(entry.stars < AMAS_STARS_REINFORCEMENTS)
			continue
		var/mob/living/person = entry.get_person()
		if(isnull(person) || amas_is_neutralized(person) || amas_in_cuffs(person) || amas_custodian(person))
			continue
		if(wave_standing(entry))
			continue
		escalate_wave(entry)

/// The wave sent for this person is down. Tell the station and send the next one.
/datum/controller/subsystem/amas/proc/escalate_wave(datum/amas_wanted/entry)
	var/announced_name = entry.name == "Unknown" ? "the unidentified suspect" : entry.name
	var/lost = entry.wave
	note_squad(entry, "wave [lost] is down, escalating")
	log_game("AMAS: every member of wave [lost] sent for [entry.name] is down. Escalating.")
	message_admins("AMAS: wave [lost] sent for [entry.name] is down. Escalating. The ladder can be tuned from the AMAS panel.")
	switch(lost)
		if(AMAS_WAVE_OFFICERS)
			send_response_team(entry, "Contact has been lost with the security officers pursuing [announced_name]. The suspect is to be considered EXTREMELY DANGEROUS. Crew are advised to stay clear.")
		if(AMAS_WAVE_RESPONSE)
			send_solgov_team(entry, "Contact has been lost with the Emergency Response Team pursuing [announced_name]. The suspect is EXTREMELY DANGEROUS.")
		if(AMAS_WAVE_SOLGOV)
			priority_announce("The Terran Government team pursuing [announced_name] has been lost. The suspect is EXTREMELY DANGEROUS. Lethal force is authorized. A Justice Enforcer Team is being deployed.", "Central Command Security Directive", has_important_message = TRUE)
			entry.response_team_lost = TRUE
			entry.set_stars(AMAS_STARS_LOCK_ON, "a response team was lost")
		else
			if(deathsquad_limit < 0 || deathsquads_sent < deathsquad_limit)
				send_deathsquad(entry, announced_name)
			else
				priority_announce("All contact has been lost with the Justice Enforcer Team pursuing [announced_name]. The suspect is EXTREMELY DANGEROUS. A second team is inbound. Crew are ordered to stay clear.", "Automated Management And Staffing", ANNOUNCER_INTERCEPT, has_important_message = TRUE)
				request_alert(SEC_LEVEL_RED, "a Justice Enforcer Team was lost hunting [entry.name]")
				after_muster(entry, AMAS_MUSTER_ENFORCERS_MIN, AMAS_MUSTER_ENFORCERS_MAX, CALLBACK(src, PROC_REF(drop_squad_if_locked), entry, AMAS_ENFORCER_TEAM_SIZE))

/// Starts a new wave: the old team stops counting
/datum/controller/subsystem/amas/proc/start_wave(datum/amas_wanted/entry, wave)
	entry.wave = wave
	entry.wave_team = list()
	entry.next_team_at = world.time + AMAS_WAVE_RESPONSE_WINDOW
	entry.team_since = world.time

/// The second rung: Nanotrasen's own Emergency Response Team
/datum/controller/subsystem/amas/proc/send_response_team(datum/amas_wanted/entry, lead_in)
	start_wave(entry, AMAS_WAVE_RESPONSE)
	priority_announce("[lead_in] A Central Command Emergency Response Team has been dispatched.", "Central Command Security Directive", has_important_message = TRUE)
	send_wave_team(entry, AMAS_WAVE_TEAM_SIZE, list(AMAS_WAVE_ERT_LEAD, AMAS_WAVE_ERT_OFFICER, AMAS_WAVE_ERT_OFFICER, AMAS_WAVE_ERT_OFFICER))
	request_alert(SEC_LEVEL_RED, "a response team was sent for [entry.name]")
	note_squad(entry, "ERT sent")

/// The third rung: the Terran Government answers the station's distress call with Marshals and SWAT
/datum/controller/subsystem/amas/proc/send_solgov_team(datum/amas_wanted/entry, lead_in)
	start_wave(entry, AMAS_WAVE_SOLGOV)
	priority_announce("[lead_in] The Terran Government has answered the station's distress call. Marshals and a SWAT team are en route.", "Terran Government Marshal Department", has_important_message = TRUE)
	send_wave_team(entry, AMAS_WAVE_TEAM_SIZE, list(AMAS_WAVE_MARSHAL, AMAS_WAVE_SWAT, AMAS_WAVE_SWAT, AMAS_WAVE_SWAT))
	request_alert(SEC_LEVEL_RED, "a Terran Government team was sent for [entry.name]")
	note_squad(entry, "SolGov Marshals and SWAT sent")

/// The top rung
/datum/controller/subsystem/amas/proc/send_deathsquad(datum/amas_wanted/entry, announced_name)
	deathsquads_sent++
	start_wave(entry, AMAS_WAVE_DEATHSQUAD)
	priority_announce("All contact has been lost with the Justice Enforcer Team pursuing [announced_name]. The suspect is EXTREMELY DANGEROUS. DEATH SQUAD AUTHORIZED. All crew are to shelter in place until the threat is eliminated.", "Central Command Security Directive", has_important_message = TRUE)
	request_alert(SEC_LEVEL_RED, "a Deathsquad was sent for [entry.name]")
	send_wave_team(entry, AMAS_WAVE_TEAM_SIZE, list(AMAS_WAVE_COMMANDO))
	note_squad(entry, "Deathsquad sent ([deathsquads_sent] this round)")

/// Sends a wave team the way outside help comes: by strike shuttle to the station, or by pod where the target was last seen if they are off it
/datum/controller/subsystem/amas/proc/send_wave_team(datum/amas_wanted/entry, count, list/roles)
	after_muster(entry, AMAS_MUSTER_ENFORCERS_MIN, AMAS_MUSTER_ENFORCERS_MAX, CALLBACK(src, PROC_REF(dispatch_wave_team), entry, count, roles))

/// A wave team that finished mustering sets off
/datum/controller/subsystem/amas/proc/dispatch_wave_team(datum/amas_wanted/entry, count, list/roles)
	// The responsory ERT brings a roboticist once AMAS units are already down (Aeri, Dec 31). It pods in after the team.
	if(entry.wave == AMAS_WAVE_RESPONSE && amas_casualty_census()[3] >= AMAS_WAVE_ROBOTICIST_LOSSES)
		addtimer(CALLBACK(src, PROC_REF(send_wave_roboticist), entry), AMAS_WAVE_ROBOTICIST_DELAY)
	var/turf/near = entry.last_seen_turf || get_turf(entry.get_person())
	if((isnull(near) || is_station_level(near.z)) && fly_team_in(entry, count, /datum/amas_brain/security/enforcer/wave, roles))
		return
	drop_team(entry, count, (near && !is_station_level(near.z)) ? near : (amas_arrivals_turf() || near), /datum/amas_brain/security/enforcer/wave, roles)

/**
 * The brain of an outside team below MaxTac. It hunts like an enforcer, shoots to kill like one, and stays on the job
 * while the person it came for still has five stars or more, rather than only while they are locked on.
 */
/datum/amas_brain/security/enforcer/wave
	name = "Response team"

/datum/amas_brain/security/enforcer/wave/still_wanted(datum/amas_wanted/entry)
	return ..() || (entry.stars >= AMAS_STARS_REINFORCEMENTS && entry.active && !entry.jailed)

/// Puts on gear in a slot, replacing what was there. Whatever was in the suit's storage moves to the bag.
/proc/amas_swap_gear(mob/living/carbon/human/wearer, gear_type, slot)
	var/obj/item/stored = slot == ITEM_SLOT_OCLOTHING ? wearer.s_store : null
	if(stored)
		wearer.temporarilyRemoveItemFromInventory(stored, force = TRUE)
	var/obj/item/old = wearer.get_item_by_slot(slot)
	if(old)
		qdel(old)
	wearer.equip_to_slot_or_del(new gear_type(wearer), slot)
	if(stored && !wearer.equip_to_slot_if_possible(stored, ITEM_SLOT_SUITSTORE, disable_warning = TRUE))
		var/obj/item/pack = wearer.back
		if(!pack?.atom_storage?.attempt_insert(stored, wearer, messages = FALSE))
			stored.forceMove(wearer.drop_location())

/// SolGov Marshal for an assault wave: what they cannot use here is left at home
/datum/outfit/request_911/police/amas
	name = "AMAS Wave: SolGov Marshal"
	backpack_contents = list(
		/obj/item/storage/box/survival = 1,
		/obj/item/ammo_box/c35sol = 1,
	)

/// SolGov SWAT for an assault wave: no treason reporter or beamout tool, nobody would use them
/datum/outfit/request_911/condom_destroyer/amas
	name = "AMAS Wave: SolGov SWAT"
	backpack_contents = list(
		/obj/item/storage/box/survival = 1,
		/obj/item/melee/baton/telescopic = 1,
		/obj/item/ammo_box/magazine/c40sol_rifle/standard = 3,
	)

/**
 * The red-alert commander leads with a Desert Eagle and a telescopic riot shield (Aeri, Boss Rush 145), with the modular
 * laser kept in suit storage as the backup. The old rifle magazines stay retired.
 */
/datum/outfit/centcom/ert/commander/alert
	l_hand = /obj/item/gun/ballistic/automatic/pistol/deagle
	backpack_contents = list(
		/obj/item/melee/baton/security/loaded = 1,
		/obj/item/ammo_box/magazine/m50 = 2,
		/obj/item/shield/riot/tele = 1,
	)
