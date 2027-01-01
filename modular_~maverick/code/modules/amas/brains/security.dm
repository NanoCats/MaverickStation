
/**
 * AMAS security: officer automatons and security cyborgs.
 *
 * An officer only acts on what it knows. It recognises people with charges when it sees them, sees crimes happen in
 * front of it, and hears witness calls over the radio. It never knows where someone is without seeing them: once a
 * suspect gets out of sight, it searches where they were last seen until the heat dies down.
 *
 * Up to three stars it brings people in alive: disabler and baton, then cuffs, then a brig cell for two minutes a star.
 * At four and five stars it shoots to kill, though someone who lies down with empty hands still gets cuffed and goes to
 * the permanent brig. At six stars nobody takes them alive.
 *
 * Someone carrying a weapon without a permit gets told to put it away first, and only gets arrested for refusing.
 * At red alert and up, anyone may carry weapons and contraband is ignored.
 */
/datum/amas_brain/security
	name = "Security officer"
	department = DEPARTMENT_SECURITY
	task_types = list(
		/datum/amas_task/recharge_gun,
		/datum/amas_task/report_for_repairs,
		/datum/amas_task/dispose_changeling,
		/datum/amas_task/draw_armory_gun,
		/datum/amas_task/return_armory_gun,
		/datum/amas_task/release_escort,
		/datum/amas_task/weapon_check,
		/datum/amas_task/trespass_check,
		/datum/amas_task/seize_contraband,
		/datum/amas_task/search,
		/datum/amas_task/patrol,
	)
	/// Shoots to kill at any star count and never takes prisoners. The Justice Enforcer Team.
	var/lethal_force = FALSE
	/// People we know by sight whatever they look like, by weakref to their body, with a weakref to their wanted entry
	var/list/known_bodies = list()
	/// When we last had eyes on each of them
	var/list/known_body_seen_at = list()
	/// The look each of them had when we last noted it, so a change of look is logged once
	var/list/known_body_look = list()
	/// The ones we saw use changeling powers. We know those by any face, even after losing sight of them.
	var/list/known_changelings = list()
	/// Knows where its target is without seeing them
	var/tracks_targets = FALSE
	/// People told to put a weapon away, keyed by weakref, with the world.time they may be checked again
	var/list/weapon_checked = list()
	/// A gun we had to leave in a recharger, so we come back for it
	var/datum/weakref/gun_left_charging
	/// world.time we next check whether to put our weapons away
	var/next_holster_check = 0

/datum/amas_brain/security
	/// When we may next give each kind of status report on the radio, keyed by kind and person
	var/list/status_said_at = list()

/// The security cyborg runs on its cell, so it recharges itself rather than its gun
/datum/amas_brain/security/unit
	name = "Security unit"
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/report_for_repairs,
		/datum/amas_task/dispose_changeling,
		/datum/amas_task/weapon_check,
		/datum/amas_task/trespass_check,
		/datum/amas_task/seize_contraband,
		/datum/amas_task/search,
		/datum/amas_task/patrol,
	)

/datum/amas_brain/security/Destroy()
	if(patrol_post && body)
		GLOB.security_officer_distribution -= REF(body)
	weapon_checked = null
	return ..()

/datum/amas_brain/security/setup_body()
	. = ..()
	if(!(locate(/obj/item/breaching_charge) in body.get_all_contents()))
		for(var/i in 1 to AMAS_BREACH_CHARGES)
			if(ishuman(body))
				stow_gear(new /obj/item/breaching_charge(body))
			else
				new /obj/item/breaching_charge(body)
	if(!ishuman(body))
		return
	if(type == /datum/amas_brain/security && istype(job, /datum/job/security_officer))
		assign_patrol_post()
	fit_suit_holster()
	wear_security_belt()
	give_gear(/obj/item/melee/baton/security/loaded)
	pack_service_kit()
	// The pistol first, so it takes the holster. The taser rides in the bag.
	issue_sidearm()
	spend_vouchers()
	if(!locate(/obj/item/gun/energy) in body.get_all_contents())
		give_gear(/obj/item/gun/energy/e_gun/advtaser)

/**
 * Officers wear a stocked security belt, the one every officer's locker holds: baton, cuffs, flash, pepper spray and a
 * flashbang. Whatever sat in the belt slot, like the PDA, goes in the bag. A belt that already carries things stays on.
 */
/datum/amas_brain/security/proc/wear_security_belt()
	var/mob/living/carbon/human/officer = body
	if(officer.belt?.atom_storage)
		return
	var/obj/item/old_belt = officer.belt
	if(old_belt && !officer.temporarilyRemoveItemFromInventory(old_belt))
		return
	var/obj/item/storage/belt/security/full/belt = new(officer.drop_location())
	if(!officer.equip_to_slot_if_possible(belt, ITEM_SLOT_BELT, disable_warning = TRUE))
		qdel(belt)
		if(old_belt && !officer.equip_to_slot_if_possible(old_belt, ITEM_SLOT_BELT, disable_warning = TRUE))
			stow_gear(old_belt)
		return
	if(old_belt)
		stow_gear(old_belt)

/// Gives an automaton a piece of kit if it has none: into its bag, its hands, or at its feet
/datum/amas_brain/security/proc/give_gear(gear_type)
	if(locate(gear_type) in body.get_all_contents())
		return
	var/obj/item/gear = new gear_type(body.drop_location())
	var/mob/living/carbon/human/officer = body
	var/obj/item/pack = officer.back
	// A gun goes in the holster, where people can see it, not the bag. The flashlight the outfit put there moves to the bag.
	if(istype(gear, /obj/item/gun))
		var/obj/item/holstered = officer.s_store
		if(holstered && !istype(holstered, /obj/item/gun) && pack?.atom_storage?.attempt_insert(holstered, body, messages = FALSE))
			holstered = null
		if(!holstered && officer.equip_to_slot_if_possible(gear, ITEM_SLOT_SUITSTORE, disable_warning = TRUE))
			return
	if(pack?.atom_storage?.attempt_insert(gear, body, messages = FALSE))
		return
	if(!body.put_in_hands(gear))
		gear.forceMove(body.drop_location())

/// Officers fight anyone who attacks them, and go after suspects they see. Everything else waits.
/datum/amas_brain/security/check_danger()
	if(emag_master_ref)
		return ..()
	if(SSamas.wanted_frozen && !lethal_force)
		return
	// Handing over to player security: we finish what we started and pick up nothing new
	if(handing_off || current_task?.ordered)
		return
	// Do not replace the retreat with a fresh pursuit on the very next tick.
	if(!fights_to_the_end() && body.health < body.maxHealth * AMAS_RETREAT_HEALTH && (istype(current_task, /datum/amas_task/seek_repair) || istype(current_task, /datum/amas_task/report_for_repairs) || istype(current_task, /datum/amas_task/flee)))
		return
	// A hostile creature right on top of us comes first, even mid chase: nobody keeps walking with a carp at their heels.
	// Snapshot 74: carp circled a MaxTac squad on a hunt and nobody turned round.
	if(!istype(current_task, /datum/amas_task/cull_wildlife))
		var/datum/amas_task/arrest/escorting = current_task
		if(!istype(escorting) || escorting.stage < ARREST_ESCORT)
			var/mob/living/menace = closest_dangerous_wildlife(AMAS_SEC_CREATURE_CLOSE_RANGE, ignore_weak = TRUE, loose_counts = TRUE)
			if(menace)
				check_wildlife(menace)
				return
	var/mob/living/suspect = find_suspect()
	if(isnull(suspect))
		check_wildlife()
		return
	// A downed changeling on its way to the crematorium stays on its way there
	var/datum/amas_task/dispose_changeling/disposal = current_task
	if(istype(disposal) && (disposal.ling == suspect || amas_is_subdued(suspect)))
		return
	var/datum/amas_task/arrest/arrest = current_task
	if(istype(arrest))
		var/mob/living/current_suspect = arrest.get_suspect()
		if(current_suspect == suspect || arrest.stage >= ARREST_ESCORT)
			return
		if(current_suspect && arrest.still_needed() && priority_of(current_suspect) >= priority_of(suspect))
			return
	if(istype(current_task, /datum/amas_task/recharge) && get_charge_percent() < AMAS_RECHARGE_URGENT)
		return
	arrest = new(src)
	arrest.set_suspect(suspect)
	give_task(arrest)
	if(amas_in_cuffs(suspect))
		return
	body.say(halt_line(suspect), forced = "AMAS security")
	status_radio("pursuit [REF(suspect)]", "[capitalize(amas_status_name(suspect, wanted_for(suspect)))] was spotted in [amas_spoken_place(suspect)]. Moving in.")

/**
 * Tells the rest of security what we are doing, the way an officer keeps dispatch posted: who we are after, who we have
 * in custody, who got away. Each kind of report waits a while before it repeats, so a chase is not a wall of radio.
 */
/datum/amas_brain/security/proc/status_radio(key, message, cooldown = AMAS_STATUS_RADIO_COOLDOWN)
	if(status_said_at[key] > world.time)
		return FALSE
	status_said_at[key] = world.time + cooldown
	SSamas.security_radio(body, message)
	return TRUE

/// How a status report names someone: by the name on their charges, else by what we can see. A creature gets "the".
/// Starts in lower case for "the", so capitalize() it at the start of a sentence.
/proc/amas_status_name(mob/living/person, datum/amas_wanted/entry)
	if(entry)
		return entry.spoken_name()
	return amas_spoken_name(ishuman(person) ? amas_seen_name(person) : person)

/// With no suspect in sight, goes after any dangerous creature we can see
/datum/amas_brain/security/proc/check_wildlife(mob/living/close_menace)
	if((!close_menace && istype(current_task, /datum/amas_task/arrest)) || istype(current_task, /datum/amas_task/cull_wildlife))
		return
	if(istype(current_task, /datum/amas_task/recharge) && get_charge_percent() < AMAS_RECHARGE_URGENT)
		return
	// A creature someone reported counts even while it minds its own business
	var/mob/living/creature = close_menace || closest_dangerous_wildlife(loose_counts = TRUE) || reported_creature_in_sight()
	if(isnull(creature))
		if(!check_nests())
			take_hazard_report()
		return
	var/datum/amas_hazard_report/report = SSamas.hazard_report_on(creature)
	if(report)
		report.officer_ref = WEAKREF(body)
		report.state = AMAS_HAZARD_REPORT_INVESTIGATING
	var/datum/amas_task/cull_wildlife/cull = new(src)
	cull.set_creature(creature)
	give_task(cull)
	log_activity("Going after [creature].")
	SSamas.monster_seen(src, creature)
	body.say(amas_line("critter"), forced = "AMAS security")

/// How badly we want someone: their stars, or three for someone who attacked us
/datum/amas_brain/security/proc/priority_of(mob/living/person)
	if(skip_until[REF(person)] > world.time && amas_is_subdued(person) && !kill_on_sight(person))
		return 0
	// A partner already has hold of them: one officer cuffs and escorts, the rest find other work
	var/mob/living/custodian = amas_custodian(person)
	if(custodian && custodian != body)
		return 0
	var/priority = 0
	var/datum/amas_wanted/entry = wanted_for(person)
	if(entry && !entry.jailed && wants_entry(entry))
		priority = entry.stars
	if(is_hostile_to(person))
		priority = max(priority, 3)
	return priority

/// Whether we go after someone with these charges
/datum/amas_brain/security/proc/wants_entry(datum/amas_wanted/entry)
	return entry.stars >= 2

/// Whether we can see someone, or know where they are anyway
/datum/amas_brain/security/proc/can_see(mob/living/person)
	if(tracks_targets)
		return TRUE
	return get_dist(body, person) <= AMAS_WITNESS_RANGE && (person in view(AMAS_WITNESS_RANGE, body))

/**
 * Looks at everyone in sight. Anyone AMAS has charges on gets recognised, and the heat comes back on.
 * Returns the person we should go after first, or null.
 */
/datum/amas_brain/security/proc/find_suspect()
	var/mob/living/best
	var/best_priority = 0
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, body))
		if(person == body || amas_is_neutralized(person) || !amas_is_lawful_subject(person) || amas_above_the_law(person))
			continue
		var/datum/amas_wanted/entry = wanted_for(person)
		if(entry && !entry.jailed && entry.stars)
			if(!entry.active)
				log_activity("Recognised [entry.name], wanted on [entry.stars] [entry.stars == 1 ? "star" : "stars"].")
			entry.seen(person)
			keep_eyes_on(person, entry)
		var/priority = priority_of(person)
		if(!priority)
			continue
		if(priority > best_priority || (priority == best_priority && get_dist(body, person) < get_dist(body, best)))
			best_priority = priority
			best = person
	return best

/// The weapon check task picks people up from here, so a check is only started once in a while per person
/datum/amas_brain/security/proc/may_weapon_check(mob/living/person)
	var/next_check = weapon_checked[WEAKREF(person)]
	return isnull(next_check) || world.time >= next_check

/// A crime we saw lands right away. A violent one makes us drop what we are doing for it.
/datum/amas_brain/security/on_crime_witnessed(mob/living/offender, crime)
	log_activity("Saw [offender] commit [LOWER_TEXT(crime)].")

/// The wanted entry for someone, as far as anyone can tell from their face, ID or outfit
/datum/amas_brain/proc/wanted_for(mob/living/person)
	return SSamas.find_wanted(person)

/**
 * The wanted entry for someone in front of us. Besides what anyone can tell from their face, ID or outfit, we know two
 * kinds of people whatever they look like now: someone we never lost sight of while they changed their look, and a
 * changeling we saw show what it is. Nobody else knows them: the next officer goes by the new face.
 */
/datum/amas_brain/security/wanted_for(mob/living/person)
	var/datum/amas_wanted/entry = ..()
	if(entry)
		return entry
	var/datum/weakref/body_ref = WEAKREF(person)
	var/datum/weakref/entry_ref = known_bodies[body_ref]
	if(isnull(entry_ref))
		return null
	entry = entry_ref.resolve()
	if(QDELETED(entry) || !(entry in SSamas.wanted))
		forget_body(body_ref)
		return null
	if(!known_changelings[body_ref] && world.time - known_body_seen_at[body_ref] > AMAS_EYES_ON_GAP)
		forget_body(body_ref)
		return null
	if(!(person in view(AMAS_WITNESS_RANGE, body)))
		return null
	known_body_seen_at[body_ref] = world.time
	var/look = "[amas_seen_name(person)]|[amas_outfit_description(person)]"
	if(known_body_look[body_ref] != look)
		known_body_look[body_ref] = look
		log_activity("Still on [entry.name], now looking like [amas_seen_name(person)].")
		SSamas.note_squad(entry, "[body.real_name] kept track of the target through a change of look ([amas_seen_name(person)])")
	return entry

/// Remembers who we are looking at, so a change of face or clothes in front of us does not lose them
/datum/amas_brain/security/proc/keep_eyes_on(mob/living/person, datum/amas_wanted/entry)
	var/datum/weakref/body_ref = WEAKREF(person)
	known_bodies[body_ref] = WEAKREF(entry)
	known_body_seen_at[body_ref] = world.time
	if(ishuman(person) && !known_changelings[body_ref] && istype(amas_threat_on(person), /datum/amas_threat/changeling))
		known_changelings[body_ref] = TRUE
		log_activity("Saw [entry.name] show changeling powers. I will know them by any face.")
		SSamas.note_squad(entry, "[body.real_name] saw [entry.name] use changeling powers")

/datum/amas_brain/security/proc/forget_body(datum/weakref/body_ref)
	known_bodies -= body_ref
	known_body_seen_at -= body_ref
	known_body_look -= body_ref
	known_changelings -= body_ref

/// Whether we may kill this person: six stars or a lethal unit, or four stars and up while they still fight
/datum/amas_brain/security/proc/lethal_against(mob/living/person)
	if(lethal_force)
		return TRUE
	var/datum/amas_wanted/entry = wanted_for(person)
	return entry?.stars >= AMAS_STARS_LETHAL

/// Whether we are past taking this person alive
/datum/amas_brain/security/proc/kill_on_sight(mob/living/person)
	// Someone out of the fight gets cuffed and taken in, never shot. Boss Rush 145: a strike team fired on a wizard the
	// medics had just brought back, still down on the floor.
	if(amas_out_of_fight(person))
		return FALSE
	if(lethal_force)
		return TRUE
	var/datum/amas_wanted/entry = wanted_for(person)
	return entry?.stars >= AMAS_STARS_LOCK_ON

/// Our gun, in hand and set to the right mode: the armory gun or service pistol to kill, the taser for anything less. A cyborg only has a lethal gun while emagged.
/datum/amas_brain/security/proc/get_gun(lethal)
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		var/obj/item/gun/energy/gun = amas_cyborg_gun(unit, lethal)
		if(!amas_hold_module(unit, gun))
			return null
		amas_set_gun_mode(gun, lethal)
		return gun
	if(lethal && draws_from_armory())
		var/obj/item/gun/real_gun = ready_armory_gun()
		if(real_gun)
			return real_gun
	if(lethal)
		var/obj/item/gun/sidearm = ready_sidearm()
		if(sidearm)
			return sidearm
	// The armory gun and the service pistol are for lethal force only. Anything less goes to the taser.
	var/obj/item/gun/drawn = armory_gun()
	if(drawn && (drawn in body.held_items))
		stow(drawn)
	var/obj/item/gun/pistol = own_sidearm()
	if(!lethal && pistol && (pistol in body.held_items))
		stow(pistol)
	var/obj/item/gun/energy/gun
	for(var/obj/item/gun/energy/held in body.held_items)
		if(held != drawn)
			gun = held
			break
	if(isnull(gun))
		for(var/obj/item/gun/energy/carried in body.get_all_contents())
			if(carried != drawn && !istype(carried.loc, /obj/machinery/recharger))
				gun = carried
				break
		if(isnull(gun) || !free_a_hand() || !body.put_in_hands(gun))
			return null
	amas_set_gun_mode(gun, lethal)
	return gun

/// Our baton, in hand and switched on
/datum/amas_brain/security/proc/get_baton()
	var/obj/item/melee/baton/security/baton
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		baton = locate() in unit.model?.modules
		if(!amas_hold_module(unit, baton))
			return null
	else
		baton = locate() in body.held_items
		if(isnull(baton))
			baton = locate() in body.get_all_contents()
			if(isnull(baton) || !free_a_hand() || !body.put_in_hands(baton))
				return null
	if(!baton.active && baton.cell?.charge >= baton.cell_hit_cost)
		baton.turn_on(body)
	return baton.active ? baton : null

/// Fires at someone once our reflexes allow (see skill.dm). Returns TRUE if a shot goes off now or very soon.
/datum/amas_brain/security/proc/shoot_at(mob/living/target, lethal)
	return shoot_with(get_gun(lethal), target, "(AMAS security, [lethal ? "lethal" : "less-lethal"])")

/// Hits someone next to us with the baton once our reflexes allow. Returns TRUE if the blow lands now or very soon.
/datum/amas_brain/security/proc/strike(mob/living/target)
	var/obj/item/baton = get_baton()
	if(baton)
		// A baton only stuns people and machines. An animal takes the baton as a club, or the swing does nothing at all.
		// Snapshot 191: a security cyborg kept prodding a bee that a stun could never touch.
		if(!iscarbon(target) && !issilicon(target))
			return hit_with(baton, target, "(AMAS security, clubbing)", list(RIGHT_CLICK = TRUE))
		return hit_with(baton, target, "(AMAS security)")
	// Stripped of the baton: fists, the way anyone keeps fighting. Round 70: an officer stood there while Aeri took his
	// gear off him and killed him.
	if(iscyborg(body) || !has_free_hand())
		return FALSE
	return attack_when_ready(target, CALLBACK(src, PROC_REF(punch_now), WEAKREF(target)))


/// Something to cuff with. Automatons carry a pouch of zipties, cyborgs make them.
/datum/amas_brain/security/proc/get_restraints()
	var/obj/item/restraints/handcuffs/cuffs = locate() in body.held_items
	if(cuffs)
		return cuffs
	if(iscyborg(body))
		return new /obj/item/restraints/handcuffs/cable/zipties(body)
	if(!free_a_hand())
		return null
	cuffs = new /obj/item/restraints/handcuffs/cable/zipties(body)
	for(var/index in body.get_empty_held_indexes())
		if(body.put_in_hand(cuffs, index))
			return cuffs
	qdel(cuffs)
	return null

/// Officers put their weapons away once things are calm, the way a person holsters after a fight
/datum/amas_brain/security/check_urgent()
	. = ..()
	if(world.time < next_holster_check)
		return
	next_holster_check = world.time + 3 SECONDS
	if(is_calm())
		holster_weapons()

/// Nothing going on: walking a beat or minding the desk, with nobody hitting us lately
/datum/amas_brain/security/proc/is_calm()
	if(world.time - last_hit_at < AMAS_HOLSTER_CALM_TIME)
		return FALSE
	if(isnull(current_task))
		return TRUE
	return istype(current_task, /datum/amas_task/patrol) || istype(current_task, /datum/amas_task/man_post) || istype(current_task, /datum/amas_task/recharge) || istype(current_task, /datum/amas_task/report_for_repairs)

/// Puts away any gun or baton in our hands: a cyborg folds the module away, an automaton holsters it
/datum/amas_brain/security/proc/holster_weapons()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		for(var/obj/item/held in unit.held_items)
			if(amas_is_sidearm(held))
				unit.deactivate_module(held)
		return
	var/mob/living/carbon/human/officer = body
	for(var/obj/item/held in body.held_items)
		if(!amas_is_sidearm(held))
			continue
		if(istype(held, /obj/item/gun) && officer.equip_to_slot_if_possible(held, ITEM_SLOT_SUITSTORE, disable_warning = TRUE))
			continue
		if(officer.belt?.atom_storage?.attempt_insert(held, body, messages = FALSE))
			continue
		officer.back?.atom_storage?.attempt_insert(held, body, messages = FALSE)

/// A weapon an officer carries on duty and puts away when it is done with it
/proc/amas_is_sidearm(obj/item/item)
	return istype(item, /obj/item/gun) || istype(item, /obj/item/melee/baton)

/// What we shout on spotting a suspect. The higher their stars, the less patient it sounds.
/datum/amas_brain/security/proc/halt_line(mob/living/suspect)
	if(kill_on_sight(suspect))
		return amas_line("halt_kill")
	var/datum/amas_wanted/entry = wanted_for(suspect)
	var/stars = entry?.stars
	if(stars >= AMAS_STARS_LETHAL)
		return amas_line("halt_lethal")
	if(stars >= 2)
		return amas_line("halt_wanted")
	return amas_line("halt")

/// Pushing an officer around is not a joke: three shoves in a row and it is assault on an officer
/datum/amas_brain/security/shove_points()
	return 1

/datum/amas_brain/security
	/// When this officer may next call for backup after being attacked
	var/next_backup_call = 0

/**
 * An officer someone is really fighting calls for backup straight away, rather than waiting for the suspect's stars
 * to climb high enough that every officer comes looking. The closest free officer who can reach the spot is sent.
 */
/datum/amas_brain/security/handle_attack(mob/living/offender, attack_flags)
	. = ..()
	if(QDELETED(body) || QDELETED(offender) || emag_master_ref || world.time < next_backup_call)
		return
	// A creature mauling an officer calls for backup too. Snapshot 128 soaks: giant spiders took officers one at a time.
	if(amas_is_creature(offender))
		if(offender.stat != DEAD && amas_is_dangerous_wildlife(offender, loose_counts = TRUE))
			call_backup(offender)
		return
	if(!is_hostile_to(offender) && SSamas.stars_on(offender) < 2)
		return
	call_backup(offender)

/// Sends the closest free officer to us. Returns the brain sent, or null if nobody was free or could reach us.
/datum/amas_brain/security/proc/call_backup(mob/living/offender)
	next_backup_call = world.time + AMAS_BACKUP_CALL_COOLDOWN
	var/turf/here = get_turf(body)
	var/datum/amas_incident/incident = new(AMAS_INCIDENT_VIOLENCE, here, null)
	var/datum/amas_brain/partner = amas_find_responder(incident, list(src))
	if(isnull(partner))
		qdel(incident)
		return null
	partner.give_task(incident.make_task(partner))
	partner.log_activity("Backing up [body.real_name] in [get_area_name(here, TRUE)].")
	log_activity("Under attack by [offender]. Called [partner.body.real_name] for backup.")
	SSamas.security_radio(body, "Officer under attack in [amas_spoken_place(here)]! [partner.body.real_name], need backup.")
	qdel(incident)
	return partner

/**
 * A player officer who gets shoved shoves back, then grabs whatever fell. An officer does the same once its reflexes
 * catch up. A suspect or someone it is already fighting gets the arrest instead, which is running anyway.
 */
/datum/amas_brain/security/answer_shove(mob/living/offender)
	if(!ishuman(body) || emag_master_ref || body.stat != STABLE || HAS_TRAIT(body, TRAIT_RESTRAINED))
		return
	if(is_hostile_to(offender) || SSamas.stars_on(offender) >= 2)
		return
	attack_when_ready(offender, CALLBACK(src, PROC_REF(shove_back), WEAKREF(offender)))

/datum/amas_brain/security/proc/shove_back(datum/weakref/offender_ref)
	var/mob/living/offender = offender_ref.resolve()
	if(QDELETED(offender) || !body.Adjacent(offender) || body.incapacitated)
		return FALSE
	body.face_atom(offender)
	body.disarm(offender)
	log_combat(body, offender, "shoved back", null, "(AMAS security)")
	return TRUE

/// No "easy there" for a known criminal: a wanted suspect who hits us gets the hostile line
/datum/amas_brain/security/friendly_fire_line(mob/living/offender)
	if(SSamas.stars_on(offender) >= 2)
		return hostile_line(offender)
	return ..()

/datum/amas_brain/security/firm_warning_line(mob/living/offender)
	if(SSamas.stars_on(offender) >= 2)
		return hostile_line(offender)
	return ..()

/datum/amas_brain/security/witness_line(mob/living/offender, crime)
	return iscyborg(body) ? "Infraction recorded." : "I saw that!"

/// Security does not run from a fight
/datum/amas_brain/security/hostile_line(mob/living/offender)
	return iscyborg(body) ? pick("Assault on an officer. Responding.", "Hostile action confirmed. Subduing.") : pick("Assaulting an officer? Bad idea.", "You're done!")

/// Puts a cyborg module in one of its hands, making room if it has to. Returns TRUE if the module is held.
/proc/amas_hold_module(mob/living/silicon/robot/unit, obj/item/module)
	if(isnull(module))
		return FALSE
	if(unit.activated(module))
		return TRUE
	if(unit.held_items[1] && unit.held_items[2] && unit.held_items[3])
		unit.deactivate_module(unit.held_items[1])
	return unit.activate_module(module)

/**
 * The gun a cyborg should fire. For lethal force, any built-in gun with a killing mode (an emag laser, an upgrade,
 * an energy gun) beats the disabler. For less-lethal, any gun with a stun or disable mode.
 */
/proc/amas_cyborg_gun(mob/living/silicon/robot/unit, lethal)
	var/obj/item/gun/energy/fallback
	for(var/obj/item/gun/energy/gun in unit.model?.modules)
		if(amas_gun_has_mode(gun, lethal))
			return gun
		fallback ||= gun
	return fallback

/// Whether an energy gun has a lethal mode, or a less-lethal one
/proc/amas_gun_has_mode(obj/item/gun/energy/gun, lethal)
	for(var/obj/item/ammo_casing/energy/shot as anything in gun.ammo_type)
		if(!!shot.harmful == !!lethal)
			return TRUE
	return FALSE

/// Switches an energy gun to its lethal or less-lethal mode, if it has both
/proc/amas_set_gun_mode(obj/item/gun/energy/gun, lethal)
	if(length(gun.ammo_type) < 2)
		return
	var/wanted = amas_gun_mode_for(gun, lethal)
	if(isnull(wanted))
		return
	for(var/attempt in 1 to length(gun.ammo_type))
		if(gun.select == wanted)
			return
		gun.select_fire(null)

/**
 * The setting to fire for lethal or less-lethal force, as an index into the gun's shots, or null if it has none.
 * For less-lethal force a taser setting wins over a disabler one, so a hybrid taser puts someone down instead of only
 * wearing them out.
 */
/proc/amas_gun_mode_for(obj/item/gun/energy/gun, lethal)
	var/best
	for(var/index in 1 to length(gun.ammo_type))
		var/obj/item/ammo_casing/energy/shot = gun.ammo_type[index]
		if(!!shot.harmful != !!lethal)
			continue
		if(!lethal && istype(shot, /obj/item/ammo_casing/energy/electrode))
			return index
		best ||= index
	return best

/proc/amas_in_cuffs(mob/living/carbon/person)
	return istype(person) && !!person.handcuffed

/// Whether someone has been put down: knocked over, stunned, out cold, or lying there with empty hands
/proc/amas_is_subdued(mob/living/person)
	if(amas_is_complying(person))
		return TRUE
	return HAS_TRAIT(person, TRAIT_INCAPACITATED) || person.IsKnockdown() || person.IsParalyzed()

/// Whether someone is out of the fight: down hard or dead, held in stasis, or cuffed
/proc/amas_out_of_fight(mob/living/person)
	return person.stat >= HARD_CRIT || HAS_TRAIT(person, TRAIT_STASIS) || amas_in_cuffs(person)

/// The AMAS officer holding someone to cuff them or take them in, or null
/proc/amas_custodian(mob/living/person)
	var/mob/living/holder = person?.pulledby
	if(isnull(holder))
		return null
	var/datum/amas_brain/security/officer = SSamas.brain_of(holder)
	if(!istype(officer))
		return null
	var/datum/amas_task/arrest/arrest = officer.current_task
	if(!istype(arrest) || arrest.stage == ARREST_SUBDUE || arrest.get_suspect() != person)
		return null
	return holder

/**
 * Chases someone down and brings them in. One task in stages, so the body never forgets what it was doing halfway:
 * subdue them, pin them and cuff them once they are down, then drag them to a brig cell, walk them in and lock it.
 * Only one officer holds a prisoner. The others leave them to that officer and find other work.
 *
 * Officers shoot from range and baton up close. A suspect who gets out of sight for a few seconds is lost, and the
 * search task takes over from where they were last seen.
 */
/datum/amas_task/arrest
	name = "Making an arrest"
	continuous = TRUE
	/// Who we are after
	var/datum/weakref/suspect_ref
	/// The charges we are bringing them in on
	var/datum/weakref/entry_ref
	/// Which stage we are on
	var/stage = ARREST_SUBDUE
	/// When we last saw them
	var/last_seen_at = 0
	/// The cell turf they go in
	var/turf/cell_turf
	/// The cell's timer, or null for the permanent brig
	var/datum/weakref/cell_timer_ref
	/// Tries so far at walking the prisoner into the cell, or at walking out of it
	var/cell_tries = 0
	/// Consecutive unsuccessful attempts on a subdued suspect.
	var/cuff_failures = 0
	/// What the suspect dropped while we were after them, when they have no charges to note it on, as weakrefs
	var/list/dropped_by_suspect = list()

/datum/amas_task/arrest/Destroy()
	var/mob/living/suspect = get_suspect()
	if(suspect)
		UnregisterSignal(suspect, COMSIG_MOB_DROPPED_ITEM)
	// Evidence we already picked up stays with us, and goes to the evidence locker once we are free: see seize_contraband
	dropped_by_suspect = null
	suspect_ref = null
	entry_ref = null
	cell_turf = null
	cell_timer_ref = null
	return ..()

/// Abandoning a failed escort must release the grab as well as the path.
/datum/amas_task/arrest/on_end(mob/living/worker)
	if(worker?.pulling && worker.pulling == get_suspect())
		worker.stop_pulling()

/datum/amas_task/arrest/pick_target()
	return FALSE

/datum/amas_task/arrest/proc/set_suspect(mob/living/suspect)
	var/mob/living/old_suspect = get_suspect()
	if(old_suspect)
		UnregisterSignal(old_suspect, COMSIG_MOB_DROPPED_ITEM)
	suspect_ref = WEAKREF(suspect)
	RegisterSignal(suspect, COMSIG_MOB_DROPPED_ITEM, PROC_REF(suspect_dropped))
	target = suspect
	last_seen_at = world.time
	var/datum/amas_wanted/entry = brain.wanted_for(suspect)
	entry_ref = entry ? WEAKREF(entry) : null

/datum/amas_task/arrest/proc/get_suspect()
	return suspect_ref?.resolve()

/**
 * The suspect let go of something while we were after them: a gun knocked from their hand, or a bag thrown down.
 * It is noted on their charges, so whichever officer cuffs them in the end picks it up, even after an escape.
 */
/datum/amas_task/arrest/proc/suspect_dropped(mob/living/source, obj/item/item)
	SIGNAL_HANDLER
	if(!istype(item))
		return
	var/datum/amas_wanted/entry = entry_ref?.resolve()
	if(entry)
		entry.dropped_evidence[WEAKREF(item)] = TRUE
	else
		dropped_by_suspect[WEAKREF(item)] = TRUE

/**
 * Once they are cuffed, we pick up what they dropped nearby, the way an officer bags a dropped gun before walking off.
 * Contraband and weapons always come along. Anything else they dropped right beside them comes too, so their things
 * end up in the brig with them and not on the floor where they were caught.
 */
/datum/amas_task/arrest/proc/collect_evidence(mob/living/worker, mob/living/suspect)
	var/datum/amas_brain/security/officer = brain
	var/datum/amas_wanted/entry = get_entry()
	var/list/dropped = dropped_by_suspect.Copy()
	if(entry)
		dropped |= entry.dropped_evidence
	var/picked = 0
	for(var/datum/weakref/item_ref as anything in dropped)
		// A note can outlive what it pointed at, or never have pointed at anything
		var/obj/item/item = item_ref?.resolve()
		if(QDELETED(item))
			entry?.dropped_evidence -= item_ref
			continue
		if(!isturf(item.loc) || item.anchored || item.z != worker.z)
			continue
		var/distance = get_dist(item, suspect)
		if(distance > AMAS_EVIDENCE_RANGE && get_dist(item, worker) > AMAS_EVIDENCE_RANGE)
			continue
		if(distance > 1 && !amas_is_contraband(item, suspect))
			continue
		// A cyborg has no hands to carry things in. It leaves the evidence where it lies, noted on the charges, for an
		// officer with hands or the warden to bag. Round 70: borgs swallowed weapons and they were never seen again.
		if(iscyborg(worker))
			if(entry)
				entry.dropped_evidence[item_ref] = TRUE
			continue
		if(!officer.take_item(item))
			item.forceMove(worker)
		officer.seized += WEAKREF(item)
		entry?.dropped_evidence -= item_ref
		picked++
	dropped_by_suspect.Cut()
	if(picked)
		worker.visible_message(span_notice("[worker] picks up [picked == 1 ? "something" : "[picked] things"] [suspect] dropped."))
		brain.log_activity("Picked up [picked] [picked == 1 ? "thing" : "things"] [suspect] dropped, for evidence.")

/**
 * Puts what we picked up into the evidence locker, or the brig locker for what is not contraband. That includes
 * anything we still carried from an arrest that fell through. Returns how many went in.
 */
/datum/amas_task/arrest/proc/hand_in_evidence(mob/living/worker, mob/living/prisoner, datum/amas_wanted/entry)
	var/datum/amas_brain/security/officer = brain
	var/count = 0
	var/turf/here = get_turf(worker)
	var/obj/structure/closet/evidence = amas_evidence_locker(here)
	var/obj/structure/closet/locker = entry?.belongings_locker_ref?.resolve()
	for(var/obj/item/item as anything in officer.seized_items())
		var/atom/destination = (amas_is_contraband(item, prisoner) || isnull(locker)) ? (evidence || here) : locker
		if(evidence?.opened && destination == evidence)
			evidence.close()
		if(!officer.hand_over(item, destination))
			item.forceMove(destination)
		count++
	officer.seized.Cut()
	return count

/// The charges, even if the suspect changed clothes or hid their face on the way
/datum/amas_task/arrest/proc/get_entry()
	var/datum/amas_wanted/entry = entry_ref?.resolve()
	if(QDELETED(entry))
		var/mob/living/suspect = get_suspect()
		entry = suspect ? brain.wanted_for(suspect) : null
		entry_ref = entry ? WEAKREF(entry) : null
	return entry

/datum/amas_task/arrest/still_needed()
	var/datum/amas_brain/security/officer = brain
	if(stage == ARREST_LEAVE)
		return !QDELETED(cell_turf) && !isnull(cell_timer_ref?.resolve())
	var/mob/living/suspect = get_suspect()
	// Measured by the turf, so a suspect inside a locker or a box is still on our level
	var/turf/suspect_turf = get_turf(suspect)
	if(amas_is_neutralized(suspect) || suspect_turf?.z != officer.body.z)
		return FALSE
	var/mob/living/custodian = amas_custodian(suspect)
	if(custodian && custodian != officer.body)
		officer.log_activity("Left [suspect] to [custodian].")
		return FALSE
	var/datum/amas_wanted/entry = get_entry()
	if(stage == ARREST_ESCORT)
		if(!iscarbon(suspect))
			return FALSE
		var/mob/living/carbon/prisoner = suspect
		if(!prisoner.handcuffed)
			// They broke free
			stage = ARREST_SUBDUE
			target = suspect
			officer.body.stop_pulling()
			officer.status_radio("free [REF(suspect)]", "[capitalize(amas_status_name(suspect, entry))] broke free in [amas_spoken_place(suspect)]!")
			return TRUE
		// We lost hold of them on the way: go back and pick them up
		if(officer.body.pulling != prisoner && target != prisoner)
			target = prisoner
		return !QDELETED(cell_turf)
	// Climbing into a locker or a box in front of us is not getting away. We saw them go in, and the box is still there.
	var/obj/structure/closet/hideout = suspect.loc
	if(istype(hideout) && isturf(hideout.loc) && world.time - last_seen_at <= AMAS_PURSUIT_MEMORY && (hideout in view(AMAS_WITNESS_RANGE, officer.body)))
		last_seen_at = world.time
		if(stage == ARREST_SUBDUE && target != hideout)
			target = hideout
			officer.log_activity("Saw [suspect] hide in [hideout].")
	else if(officer.can_see(suspect))
		last_seen_at = world.time
		entry?.seen(suspect)
		if(stage == ARREST_SUBDUE && target != suspect)
			target = suspect
	else if(world.time - last_seen_at > AMAS_PURSUIT_MEMORY)
		officer.log_activity("Lost sight of [suspect].")
		officer.status_radio("lost [REF(suspect)]", "Lost sight of [amas_status_name(suspect, entry)] near [amas_spoken_place(entry?.last_seen_turf || suspect)]. Searching.")
		return FALSE
	if(entry?.jailed)
		return FALSE
	if(officer.is_hostile_to(suspect))
		return TRUE
	return entry && officer.wants_entry(entry) && (!SSamas.wanted_frozen || officer.lethal_force)

/// Shoots from where we stand while we close in. We keep walking.
/datum/amas_task/arrest/act_from_range(mob/living/worker)
	if(stage != ARREST_SUBDUE)
		return FALSE
	var/datum/amas_brain/security/officer = brain
	var/mob/living/suspect = get_suspect()
	if(isnull(suspect) || amas_in_cuffs(suspect) || get_dist(worker, suspect) <= 1 || !(suspect in view(AMAS_WITNESS_RANGE, worker)))
		return FALSE
	var/kill = officer.kill_on_sight(suspect)
	if(!kill && amas_is_subdued(suspect))
		return FALSE
	officer.shoot_at(suspect, kill || officer.lethal_against(suspect))
	return FALSE

/datum/amas_task/arrest/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/mob/living/suspect = get_suspect()
	switch(stage)
		if(ARREST_SUBDUE)
			var/obj/structure/closet/hideout = suspect.loc
			if(istype(hideout))
				if(!hideout.opened && !hideout.open(worker))
					hideout.bust_open()
				worker.visible_message(span_warning("[worker] pulls [hideout] open!"))
				brain.log_activity("Opened [hideout] on [suspect].")
				target = suspect
				return
			if(amas_in_cuffs(suspect))
				start_escort(worker)
				return
			// A changeling gets back up from anything short of the crematorium
			if(officer.start_disposal(suspect))
				return
			if(officer.kill_on_sight(suspect))
				if(!officer.shoot_at(suspect, TRUE))
					officer.strike(suspect)
				return
			if(iscarbon(suspect) && amas_is_subdued(suspect))
				stage = ARREST_CUFF
			else
				if(!(amas_is_subdued(suspect) && !iscarbon(suspect)))
					officer.strike(suspect)
				return
			// Cuff them straight away
			do_job(worker)
		if(ARREST_CUFF)
			var/mob/living/carbon/prisoner = suspect
			if(prisoner.handcuffed)
				start_escort(worker)
				return
			if(!amas_is_subdued(prisoner))
				cuff_failures = 0
				stage = ARREST_SUBDUE
				return
			// Keep them down with the baton while the cuffs go on, the way a player does it (Aeri, round 70: no pinning)
			if(!amas_is_complying(prisoner) && !HAS_TRAIT(prisoner, TRAIT_INCAPACITATED) && !prisoner.IsParalyzed())
				officer.strike(prisoner)
			hold_for_cuffs(worker, prisoner)
			INVOKE_ASYNC(src, PROC_REF(cuff), worker, prisoner)
		if(ARREST_ESCORT)
			if(target == suspect)
				// Picking them back up after they got pulled away from us
				if(!free_from_bed(worker, suspect))
					return
				worker.start_pulling(suspect)
				target = cell_turf
				return
			jail(worker)
		if(ARREST_LEAVE)
			leave_cell(worker)

/// Takes hold of a downed suspect while the cuffs go on, a plain hand on them and no pin, so partners know they are ours
/datum/amas_task/arrest/proc/hold_for_cuffs(mob/living/worker, mob/living/carbon/prisoner)
	if(worker.pulling == prisoner)
		return TRUE
	return worker.start_pulling(prisoner, supress_message = TRUE)

/**
 * Gets the prisoner onto the cell turf on foot, the way a player does it: drag them in from beside the door, or step
 * in first and pull them in after us. Returns TRUE once they are on it.
 */
/datum/amas_task/arrest/proc/place_in_cell(mob/living/worker, mob/living/carbon/prisoner)
	var/turf/prisoner_turf = get_turf(prisoner)
	if(prisoner_turf == cell_turf)
		return TRUE
	if(++cell_tries > AMAS_CELL_PLACE_TRIES)
		brain.log_activity("Could not walk [prisoner] into the cell. Putting them in.")
		amas_note("CELL STUCK [amas_note_who(worker)] could not walk [amas_note_who(prisoner)] into [amas_note_where(cell_turf)]")
		prisoner.forceMove(cell_turf)
		return TRUE
	if(worker.pulling != prisoner && !worker.start_pulling(prisoner, supress_message = TRUE))
		return FALSE
	var/turf/here = get_turf(worker)
	if(here == cell_turf)
		// Step aside, as far from them as we can, so they come in after us
		var/list/spots = list()
		for(var/turf/open/spot in orange(1, cell_turf))
			if(spot != prisoner_turf && !spot.is_blocked_turf())
				spots[spot] = get_dist(spot, prisoner_turf)
		sortTim(spots, cmp = GLOBAL_PROC_REF(cmp_numeric_dsc), associative = TRUE)
		for(var/turf/open/spot as anything in spots)
			if(worker.Move(spot, get_dir(here, spot)))
				break
		return get_turf(prisoner) == cell_turf
	if(prisoner.Adjacent(cell_turf) && worker.Move_Pulled(cell_turf) && get_turf(prisoner) == cell_turf)
		return TRUE
	// Walk in first, opening the door, and pull them in on the next step
	worker.Move(get_step_towards(worker, cell_turf), get_dir(worker, cell_turf))
	return get_turf(prisoner) == cell_turf

/// Walks out of a timed cell, then starts its timer, which shuts and locks the door behind us
/datum/amas_task/arrest/proc/leave_cell(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/obj/machinery/status_display/door_timer/timer = cell_timer_ref?.resolve()
	if(get_turf(worker) != target)
		if(++cell_tries <= AMAS_CELL_PLACE_TRIES)
			worker.Move(get_step_towards(worker, target), get_dir(worker, target))
			if(get_turf(worker) != target)
				return
		else
			officer.log_activity("Could not walk out of [timer ? timer.name : "the cell"]. Stepping out.")
			amas_note("CELL STUCK [amas_note_who(worker)] could not walk out of [amas_note_where(cell_turf)]")
			worker.forceMove(target)
	// The brig may already have started the clock while this officer was delayed.
	var/datum/amas_wanted/entry = entry_ref?.resolve()
	if(timer && !timer.timing && !entry?.sentence_started && (!entry_ref || entry?.jailed))
		timer.timer_start()
	if(timer?.timing)
		officer.log_activity("Locked [timer.name].")
	officer.finish_task()

/datum/amas_task/arrest/proc/cuff(mob/living/worker, mob/living/carbon/prisoner)
	var/datum/amas_brain/security/officer = brain
	officer.working = TRUE
	var/obj/item/restraints/handcuffs/cuffs = officer.get_restraints()
	cuffs?.attempt_to_cuff(prisoner, worker)
	if(!QDELETED(cuffs) && cuffs.loc == worker && iscyborg(worker))
		qdel(cuffs)
	officer.working = FALSE
	if(QDELETED(src) || officer.current_task != src)
		return
	if(prisoner.handcuffed)
		officer.log_activity("Cuffed [prisoner].")
		start_escort(worker)
	else if(++cuff_failures >= 3)
		officer.status_radio("cuff [REF(prisoner)]", "Need help restraining [prisoner] in [amas_spoken_place(worker)].")
		officer.cancel_task(30 SECONDS)

/// Finds them a cell and starts dragging them there
/datum/amas_task/arrest/proc/start_escort(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/mob/living/suspect = get_suspect()
	var/datum/amas_wanted/entry = get_entry()
	collect_evidence(worker, suspect)
	// Someone we only have on attacking us, with no charges filed, still gets a timed cell, not the permanent brig
	var/permanent = entry && entry.stars >= AMAS_STARS_LETHAL
	var/obj/machinery/status_display/door_timer/timer
	if(!permanent)
		timer = amas_free_brig_cell(worker)
	if(timer)
		cell_turf = amas_cell_inside(timer)
		cell_timer_ref = WEAKREF(timer)
	else
		cell_turf = amas_permabrig_turf()
		cell_timer_ref = null
	if(isnull(cell_turf))
		officer.log_activity("No brig cell free for [suspect]. Letting them go with the charges standing.")
		worker.say("No cells free. Consider yourself warned.", forced = "AMAS security")
		officer.status_radio("nocell", "No brig cell free. Releasing [amas_status_name(suspect, entry)] with the charges standing.")
		entry?.active = FALSE
		officer.finish_task()
		return
	stage = ARREST_ESCORT
	target = cell_turf
	if(!free_from_bed(worker, suspect))
		return
	if(worker.pulling != suspect)
		worker.start_pulling(suspect)
	if(worker.pulling == suspect && worker.grab_state == GRAB_AGGRESSIVE)
		worker.setGrabState(GRAB_PASSIVE)
	entry?.update_stars()
	worker.say(officer.amas_line("arrest"), forced = "AMAS security")
	officer.set_doing("Taking [suspect] to [timer ? timer.name : "the permanent brig"] ([officer.get_reason()])")
	officer.status_radio("custody [REF(suspect)]", "[capitalize(amas_status_name(suspect, entry))] in custody in [amas_spoken_place(suspect)]. Bringing them to [timer ? timer.name : "the permanent brig"].", 2 MINUTES)

/**
 * A prisoner strapped to a bed or a stasis unit cannot be dragged off, and pulling at them pulls at the bed. We take them
 * off it once they are well enough to move, and until then leave them where they are to be treated. Returns TRUE if they
 * are free to move. Boss Rush 145: officers asked to take a wizard and a priest off Medbay stasis beds 43 times and
 * never moved them.
 */
/datum/amas_task/arrest/proc/free_from_bed(mob/living/worker, mob/living/suspect)
	var/atom/movable/bed = suspect.buckled
	if(isnull(bed))
		return TRUE
	var/datum/amas_brain/security/officer = brain
	if(suspect.stat >= SOFT_CRIT)
		officer.log_activity("Left [suspect] in [get_area_name(suspect, TRUE)] to be treated. They are cuffed and going nowhere.")
		officer.skip_until[REF(suspect)] = world.time + AMAS_PRISONER_TREATMENT_WAIT
		officer.finish_task()
		return FALSE
	bed.unbuckle_mob(suspect, force = TRUE)
	officer.log_activity("Took [suspect] off \the [bed].")
	return TRUE

/datum/amas_task/arrest/proc/jail(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/mob/living/carbon/prisoner = get_suspect()
	if(!place_in_cell(worker, prisoner))
		return
	var/datum/amas_wanted/entry = get_entry()
	worker.stop_pulling()
	var/obj/machinery/status_display/door_timer/timer = cell_timer_ref?.resolve()
	// Booking: contraband to evidence, the rest of their things to a brig locker. The permanent brig gets prison clothes.
	var/booked = amas_book_prisoner(prisoner, timer, cell_turf, entry, prison_clothes = isnull(timer))
	var/handed_in = hand_in_evidence(worker, prisoner, entry)
	if(handed_in)
		booked = "[booked ? "[booked], " : ""][handed_in] picked up at the arrest"
	entry?.identify(prisoner)
	// Booking settles it: nobody holds a grudge against someone in a cell, or they would be cuffed and booked again
	for(var/datum/amas_brain/unit as anything in SSamas.all_brains())
		unit.hostile_until -= WEAKREF(prisoner)
		unit.grievances -= WEAKREF(prisoner)
	// Whatever they still wear after booking was seen and dealt with, so it does not set off another sighting
	SSamas.pardon_threats(prisoner)
	prisoner.uncuff()
	// Held down a moment while the cuffs come off, so they cannot slip out behind us
	prisoner.Paralyze(AMAS_CELL_PIN_TIME)
	var/sentence
	var/turf/outside = timer ? amas_cell_outside(timer, cell_turf) : null
	if(timer)
		var/stars = entry ? entry.stars : 1
		timer.set_timer(stars * AMAS_BRIG_TIME_PER_STAR)
		if(isnull(outside))
			timer.timer_start()
		sentence = "[DisplayTimeText(stars * AMAS_BRIG_TIME_PER_STAR)] in [timer.name]"
	else
		sentence = "the permanent brig"
	if(entry)
		entry.jailed = TRUE
		entry.jailed_at = world.time
		entry.sentence_started = FALSE
		entry.active = FALSE
		entry.cell_timer_ref = timer ? WEAKREF(timer) : null
		entry.hide_stars()
		START_PROCESSING(SSprocessing, entry)
	var/datum/record/crew/record = entry?.get_record()
	if(record)
		set_wanted_status(record, WANTED_PRISONER, "AMAS")
	worker.say(officer.amas_line("jailed"), forced = "AMAS security")
	SSamas.security_radio(worker, "[entry ? entry.name : prisoner.name] booked: [sentence][booked ? ", [booked]" : ""].")
	officer.log_activity("Jailed [prisoner]: [sentence].")
	log_game("AMAS: [worker.real_name] jailed [key_name(prisoner)]: [sentence].")
	SSamas.update_banner()
	if(outside)
		// Out of the cell before the timer shuts the door
		stage = ARREST_LEAVE
		target = outside
		cell_tries = 0
		officer.set_doing("Leaving [timer.name] ([officer.get_reason()])")
		return
	officer.finish_task()

/// An arrest that ends with the suspect dead or gone is not a delivery. Snapshot 128: a nightmare died in the Law Office on
/// its way to the permanent brig, and the escort was logged as done.
/datum/amas_task/arrest/outcome()
	if(stage == ARREST_LEAVE)
		return null
	var/mob/living/suspect = get_suspect()
	var/destination = cell_timer_ref ? "a brig cell" : "the permanent brig"
	if(QDELETED(suspect))
		return stage == ARREST_SUBDUE ? "Arrest over: the suspect is gone" : "Custody ended: the prisoner is gone, never reached [destination]"
	if(suspect.stat != DEAD)
		return null
	var/where = get_area_name(suspect, TRUE)
	log_game("AMAS: [key_name(suspect)] died at [AREACOORD(suspect)] while [key_name(brain.body)] was [describe()].")
	if(stage == ARREST_SUBDUE)
		return "Arrest over: [suspect] died in [where]"
	return "Custody ended: [suspect] died in [where] before reaching [destination]"

/datum/amas_task/arrest/describe()
	var/mob/living/suspect = get_suspect()
	switch(stage)
		if(ARREST_CUFF)
			return "cuffing [suspect]"
		if(ARREST_ESCORT)
			return "taking [suspect] to the brig"
		if(ARREST_LEAVE)
			return "leaving [suspect]'s cell"
	return "going after [suspect ? suspect : "a suspect"]"

/**
 * A powered brig cell timer that is not running, or null. Prisoners are always processed at central security, where the
 * evidence and the brig lockers are and where the warden keeps an eye on them (Aeri). A department's security post
 * holding cell is never used, so a prisoner's things never end up in a different wing from the prisoner.
 */
/proc/amas_free_brig_cell(mob/living/officer)
	var/obj/machinery/status_display/door_timer/best
	var/best_rank
	for(var/obj/machinery/status_display/door_timer/timer as anything in SSmachines.get_machines_by_type(/obj/machinery/status_display/door_timer))
		if(timer.z != officer.z || timer.timing || (timer.machine_stat & (NOPOWER|BROKEN)))
			continue
		var/turf/inside = amas_cell_inside(timer)
		if(isnull(inside) || (locate(/mob/living/carbon) in inside))
			continue
		var/rank = amas_brig_cell_rank(timer)
		if(rank > 2)
			continue
		if(isnull(best) || rank < best_rank || (rank == best_rank && get_dist(officer, timer) < get_dist(officer, best)))
			best = timer
			best_rank = rank
	return best

/// How much we would rather use a cell: 1 in the main brig, 2 elsewhere in security, 3 at a department's security post
/proc/amas_brig_cell_rank(obj/machinery/status_display/door_timer/timer)
	var/area/place = get_area(timer)
	if(istype(place, /area/station/security/brig))
		return 1
	if(istype(place, /area/station/security/checkpoint) || !istype(place, /area/station/security))
		return 3
	return 2

/// The turf inside a timer's cell: across its window door, on the side away from the timer
/proc/amas_cell_inside(obj/machinery/status_display/door_timer/timer)
	for(var/datum/weakref/door_ref as anything in timer.doors)
		var/obj/machinery/door/window/brigdoor/door = door_ref.resolve()
		if(!istype(door))
			continue
		var/turf/door_turf = get_turf(door)
		var/turf/across = get_step(door_turf, door.dir)
		var/turf/inside = get_dist(door_turf, timer) > get_dist(across, timer) ? door_turf : across
		if(isopenturf(inside) && !inside.is_blocked_turf())
			return inside
	return null

/// The turf just outside a timer's cell: across its window door from the inside turf
/proc/amas_cell_outside(obj/machinery/status_display/door_timer/timer, turf/inside)
	if(isnull(inside))
		return null
	for(var/datum/weakref/door_ref as anything in timer.doors)
		var/obj/machinery/door/window/brigdoor/door = door_ref.resolve()
		if(!istype(door))
			continue
		var/turf/door_turf = get_turf(door)
		var/turf/across = get_step(door_turf, door.dir)
		if(inside != door_turf && inside != across)
			continue
		var/turf/outside = inside == door_turf ? across : door_turf
		if(isopenturf(outside))
			return outside
	return null

/**
 * A free spot in the permanent brig, or anywhere in security on maps without one. Never the visitation room, which
 * opens onto the hall. Snapshot 128: a wizard sentenced to the permabrig was left in visitation and walked out.
 */
/proc/amas_permabrig_turf()
	var/list/prison_areas = list()
	var/list/security_areas = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/security/prison/visit))
			continue
		if(ispath(area_type, /area/station/security/prison))
			prison_areas += area_type
		else if(ispath(area_type, /area/station/security))
			security_areas += area_type
	if(length(prison_areas))
		return get_safe_random_station_turf(prison_areas)
	if(length(security_areas))
		return get_safe_random_station_turf(security_areas)
	return null

/**
 * Tells someone carrying a weapon without a permit to put it away.
 *
 * It costs them one star and ten seconds. Putting it away clears the star. Still holding it after that is refusing to
 * surrender a weapon, two stars, and the arrest starts.
 */
/datum/amas_task/weapon_check
	name = "Checking a weapon"
	continuous = TRUE
	/// The weapon we told them about
	var/datum/weakref/weapon_ref
	/// When we told them, or null while we walk over
	var/warned_at

/datum/amas_task/weapon_check/Destroy()
	weapon_ref = null
	return ..()

/datum/amas_task/weapon_check/pick_target()
	var/datum/amas_brain/security/officer = brain
	if(SSamas.wanted_frozen)
		return FALSE
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, officer.body))
		if(person == officer.body || person.stat == DEAD || !amas_is_lawful_subject(person) || SSamas.brain_of(person))
			continue
		if(!officer.may_weapon_check(person) || SSamas.stars_on(person) >= 2)
			continue
		SSamas.note_id_doubt(person)
		var/obj/item/weapon = amas_illegal_weapon_on(person)
		if(isnull(weapon))
			continue
		target = person
		weapon_ref = WEAKREF(weapon)
		return TRUE
	return FALSE

/datum/amas_task/weapon_check/still_needed()
	var/mob/living/person = target
	if(QDELETED(person) || person.stat == DEAD || SSamas.stars_on(person) >= 2)
		return FALSE
	if(amas_weapons_free())
		if(warned_at)
			comply(person, fine = FALSE)
		return FALSE
	var/obj/item/weapon = weapon_ref?.resolve()
	var/still_carried = weapon && (weapon in amas_visible_gear(person))
	if(!still_carried)
		if(warned_at)
			comply(person)
		return FALSE
	if(warned_at && world.time - warned_at >= AMAS_WEAPON_WARN_TIME)
		refuse(person, weapon)
		return FALSE
	return TRUE

/datum/amas_task/weapon_check/do_job(mob/living/worker)
	if(warned_at)
		return
	var/datum/amas_brain/security/officer = brain
	var/mob/living/person = target
	var/obj/item/weapon = weapon_ref?.resolve()
	warned_at = world.time
	officer.weapon_checked[WEAKREF(person)] = world.time + AMAS_WEAPON_WARN_COOLDOWN
	worker.face_atom(person)
	worker.say("You can't carry [weapon] around without a permit. Put it away. You have [DisplayTimeText(AMAS_WEAPON_WARN_TIME)].", forced = "AMAS security")
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(person)
	entry.add_charge("Carrying a weapon without a permit", 1, worker.real_name, person)
	entry.seen(person)
	officer.log_activity("Told [person] to put away [weapon].")

/// They put it away. A lesser crime gets a fine, not an arrest. At red alert there is nothing to fine.
/datum/amas_task/weapon_check/proc/comply(mob/living/person, fine = TRUE)
	var/datum/amas_brain/security/officer = brain
	var/datum/amas_wanted/entry = SSamas.find_wanted(person)
	if(entry && entry.stars <= 1)
		entry.clear("[entry.name] put the weapon away when told")
	var/datum/crime/citation/citation = fine && SSamas.issue_citation(person, "Carrying a weapon without a permit", AMAS_PERMIT_FINE, officer.body)
	if(citation)
		officer.body.say("Thank you. That's a [AMAS_PERMIT_FINE] credit fine for carrying without a permit, payable at Security.", forced = "AMAS security")
	else
		officer.body.say(officer.amas_line("permit_thanks"), forced = "AMAS security")
	officer.log_activity("[person] put the weapon away[citation ? ", fined [AMAS_PERMIT_FINE] credits" : ""].")

/datum/amas_task/weapon_check/proc/refuse(mob/living/person, obj/item/weapon)
	var/datum/amas_brain/security/officer = brain
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(person)
	entry.add_charge("Refusing to surrender a weapon", 2, officer.body.real_name, person)
	entry.seen(person)
	officer.log_activity("[person] kept [weapon] out. Arresting.")

/datum/amas_task/weapon_check/describe()
	return "telling [target] to put a weapon away"

/**
 * Searches for someone who got away: walks to where they were last seen, then around nearby, until the heat dies down.
 * For someone on four stars or more, every free officer comes, even while another is already after them.
 */
/datum/amas_task/search
	name = "Searching for a suspect"
	continuous = TRUE
	/// Who we are looking for
	var/datum/weakref/entry_ref
	/// How many spots we checked
	var/sweeps = 0

/datum/amas_task/search/Destroy()
	entry_ref = null
	return ..()

/datum/amas_task/search/pick_target()
	var/datum/amas_brain/security/officer = brain
	if(SSamas.wanted_frozen && !officer.lethal_force)
		return FALSE
	var/datum/amas_wanted/best
	for(var/datum/amas_wanted/entry as anything in SSamas.wanted)
		// Someone already on their tail covers a petty thief. Someone violent gets every officer converging on them.
		if(!entry.active || entry.jailed || !officer.wants_entry(entry) || (entry.in_pursuit() && entry.stars < AMAS_ASSAULT_STARS_MAX))
			continue
		if(isnull(entry.last_seen_turf) || entry.last_seen_turf.z != officer.body.z || !officer.is_reachable(entry.last_seen_turf))
			continue
		if(isnull(best) || get_dist(officer.body, entry.last_seen_turf) < get_dist(officer.body, best.last_seen_turf))
			best = entry
	if(isnull(best))
		return FALSE
	entry_ref = WEAKREF(best)
	target = best.last_seen_turf
	return TRUE

/datum/amas_task/search/still_needed()
	var/datum/amas_wanted/entry = entry_ref?.resolve()
	return !QDELETED(target) && entry && entry.active && !entry.jailed && sweeps < 6

/datum/amas_task/search/do_job(mob/living/worker)
	sweeps++
	// The warden may have a fresher lead from the suspect's suit sensors
	var/datum/amas_wanted/entry = entry_ref?.resolve()
	var/turf/lead = entry?.last_seen_turf
	if(lead && lead.z == worker.z && get_dist(worker, lead) > AMAS_RESPOND_LOOK_RANGE * 2 && brain.is_reachable(lead))
		target = lead
		return
	var/list/spots = list()
	for(var/turf/open/spot in RANGE_TURFS(6, get_turf(worker)))
		if(!spot.is_blocked_turf() && brain.is_reachable(spot))
			spots += spot
	if(length(spots))
		target = pick(spots)

/datum/amas_task/search/describe()
	var/datum/amas_wanted/entry = entry_ref?.resolve()
	return "searching for [entry ? entry.name : "a suspect"] around [get_area_name(target, TRUE)]"

/**
 * Takes an automaton's energy gun to a wall recharger when it runs low, and waits for it.
 */
/datum/amas_task/recharge_gun
	name = "Recharging a gun"
	continuous = TRUE
	/// The gun
	var/obj/item/gun/energy/gun

/datum/amas_task/recharge_gun/Destroy()
	gun = null
	return ..()

/datum/amas_task/recharge_gun/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/recharger)

/datum/amas_task/recharge_gun/pick_target()
	if(iscyborg(brain.body))
		return FALSE
	var/datum/amas_brain/security/officer = brain
	// A gun we left charging comes first
	var/obj/item/gun/energy/left = officer.gun_left_charging?.resolve()
	officer.gun_left_charging = null
	if(left && istype(left.loc, /obj/machinery/recharger) && left.z == officer.body.z)
		gun = left
		target = left.loc
		return TRUE
	gun = locate() in brain.body.get_all_contents()
	if(isnull(gun))
		return FALSE
	if(isnull(gun.cell) || gun.cell.percent() >= 25 || gun.selfcharge)
		return FALSE
	return ..()

/datum/amas_task/recharge_gun/needs_job(obj/machinery/recharger/charger)
	return charger.anchored && charger.is_operational && (isnull(charger.charging) || charger.charging == gun)

/datum/amas_task/recharge_gun/still_needed()
	if(QDELETED(gun) || QDELETED(target))
		return FALSE
	if(gun.loc == target)
		return TRUE
	return needs_job(target) && gun.cell?.percent() < 100

/datum/amas_task/recharge_gun/do_job(mob/living/worker)
	var/obj/machinery/recharger/charger = target
	if(gun.loc != charger)
		if(worker.temporarilyRemoveItemFromInventory(gun) || gun.loc == worker || !ismob(gun.loc))
			gun.forceMove(charger)
			brain.set_doing("Recharging [gun] at [get_area_name(charger, TRUE)]")
		return
	if(gun.cell?.percent() >= 100)
		take_gun(worker)

/datum/amas_task/recharge_gun/proc/take_gun(mob/living/worker)
	if(QDELETED(gun) || !istype(gun.loc, /obj/machinery/recharger))
		return
	if(!worker.Adjacent(gun.loc))
		var/datum/amas_brain/security/officer = brain
		officer.gun_left_charging = WEAKREF(gun)
		return
	if(!worker.put_in_hands(gun))
		gun.forceMove(worker.drop_location())
	gun = null

/datum/amas_task/recharge_gun/on_end(mob/living/worker)
	take_gun(worker)

/datum/amas_task/recharge_gun/describe()
	return "recharging a gun at [get_area_name(target, TRUE)]"


/**
 * An officer's sidearm is not up for grabs. Taking it out of their hands, off their belt, or off the floor after
 * knocking it loose is a crime, as serious as hitting an officer. Fellow officers and other units may pick it up.
 */
/datum/amas_brain/security/on_item_left(obj/item/item, atom/newloc)
	if(!amas_is_sidearm(item) || iscyborg(body))
		return
	if(isliving(newloc))
		INVOKE_ASYNC(src, PROC_REF(sidearm_taken), item, newloc)
		return
	if(!isturf(newloc))
		return
	RegisterSignal(item, COMSIG_ITEM_PICKUP, PROC_REF(on_sidearm_picked_up), override = TRUE)
	addtimer(CALLBACK(src, PROC_REF(stop_guarding_sidearm), WEAKREF(item)), AMAS_KNOCKED_LOOSE_MEMORY, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/amas_brain/security/proc/stop_guarding_sidearm(datum/weakref/item_ref)
	var/obj/item/item = item_ref?.resolve()
	if(item)
		UnregisterSignal(item, COMSIG_ITEM_PICKUP)

/datum/amas_brain/security/proc/on_sidearm_picked_up(obj/item/item, mob/living/taker)
	SIGNAL_HANDLER
	UnregisterSignal(item, COMSIG_ITEM_PICKUP)
	INVOKE_ASYNC(src, PROC_REF(sidearm_taken), item, taker)

/// Someone took our sidearm. Anyone who saw calls it in, and we saw it ourselves if we are up.
/datum/amas_brain/security/proc/sidearm_taken(obj/item/item, mob/living/taker)
	if(QDELETED(body) || !isliving(taker) || taker == body || SSamas.brain_of(taker) || amas_is_officer(taker) || !amas_is_lawful_subject(taker))
		return
	var/crime = "Stealing an officer's weapon"
	log_activity("[taker] took [item.name].")
	if(SSamas.crime_seen(taker, crime, 3, body) || emag_master_ref || body.stat != STABLE)
		return
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(taker)
	entry.add_charge(crime, 3, body.real_name, taker)
	entry.seen(taker)
	SSamas.security_radio(body, "[capitalize(entry.spoken_name())] took an officer's [item.name]!")

/datum/amas_brain/security
	/// A patrol post never replaces the officer's security chain of command.
	var/patrol_post

/datum/amas_brain/security/proc/assign_patrol_post()
	var/mob/living/carbon/human/officer = body
	if(patrol_post || !istype(officer) || !officer.w_uniform || !officer.get_idcard(hand_first = FALSE))
		return
	var/list/posts = list(
		SEC_DEPT_SUPPLY = /area/station/cargo,
		SEC_DEPT_MEDICAL = /area/station/medical,
		SEC_DEPT_ENGINEERING = /area/station/engineering,
		SEC_DEPT_SCIENCE = /area/station/science,
	)
	var/list/available = list()
	for(var/post in GLOB.available_depts)
		if(posts[post] && length(amas_station_areas_under(list(posts[post]))))
			available += post
	if(!length(available))
		return
	var/datum/job/security_officer/role = job
	patrol_post = get_new_officer_distribution_from_late_join(null, shuffle(available), GLOB.security_officer_distribution)
	GLOB.security_officer_distribution[REF(officer)] = patrol_post
	role.setup_department(officer, null, assigned_post = patrol_post)
	var/obj/item/card/id/card = officer.get_idcard(hand_first = FALSE)
	var/datum/record/record = find_record(officer.real_name)
	if(record && card)
		record.trim = card.get_trim_assignment()
		record.rank = card.assignment
	var/obj/item/modular_computer/pda/device = officer.wear_id
	if(istype(device) && device.stored_id)
		device.imprint_id(officer.real_name, device.stored_id.assignment)
	work_site_roots = list(posts[patrol_post])
	log_activity("Assigned to the [patrol_post] security post.")
