/**
 * The PVE space changeling: when nobody takes the space changeling role, the game runs one.
 *
 * It lands in its meat meteor the way a player's would, with the same powers a player picks most: the arm blade, void
 * adaptation, fleshmend, adrenaline, biodegrade and the resonant shriek. It plays it quiet first. It puts its blade away,
 * stalks someone who is on their own, cuts them down where nobody can see and absorbs them, then walks off wearing their
 * face and carrying their ID. AMAS crew count, so the antagonist works on a station run by AMAS.
 *
 * With no quiet kill yet, it stings someone for a DNA sample and changes into them out of sight. Knocked down for good,
 * it falls into Reviving Stasis and gets back up later (changeling_tactics.dm).
 *
 * Once it goes loud it commits. Being seen at work, or attacked, turns it loud: the blade stays out, it fights anyone it
 * sees, and it uses its powers to stay alive. Between fights it may duck into maintenance and come out with another face.
 */
/datum/amas_brain/pve/changeling
	name = "Changeling"
	pve_faction = "changeling"
	task_types = list(
		/datum/amas_task/changeling_absorb,
		/datum/amas_task/changeling_slip_away,
		/datum/amas_task/changeling_sample,
		/datum/amas_task/changeling_stalk,
		/datum/amas_task/patrol,
	)
	/// Whether we have given ourselves away. A loud changeling fights instead of hiding.
	var/loud = FALSE
	/// world.time we next look at our health, our cuffs and the crowd
	var/next_power_check = 0

/datum/amas_brain/pve/changeling/proc/changeling_datum()
	return IS_CHANGELING(body)

/// The power we have of this type, or null
/datum/amas_brain/pve/changeling/proc/power(power_type)
	var/datum/antagonist/changeling/changeling = changeling_datum()
	return changeling?.purchased_powers[power_type]

/// Uses a power on ourselves the way a player clicking its button would. Returns TRUE if it worked.
/datum/amas_brain/pve/changeling/proc/use_power(power_type)
	var/datum/action/changeling/action = power(power_type)
	if(isnull(action))
		return FALSE
	return action.try_to_sting(body)

/// In its meteor it is cargo, not a pilot
/datum/amas_brain/pve/changeling/think()
	if(!isturf(body.loc))
		return
	return ..()

/// Hitting us gives us away
/datum/amas_brain/pve/changeling/handle_attack(mob/living/offender, attack_flags)
	. = ..()
	if(!QDELETED(offender) && !is_ally(offender))
		go_loud("attacked by [offender]")

/datum/amas_brain/pve/changeling/proc/go_loud(reason)
	if(loud)
		return
	loud = TRUE
	attacks_on_sight = TRUE
	log_activity("Going loud: [reason].")
	log_game("PVE changeling [key_name(body)] went loud ([reason]) at [AREACOORD(body)].")

/// Whether anyone besides us and our victim can see this spot: a witness turns a quiet kill into a loud one
/datum/amas_brain/pve/changeling/proc/witnessed(mob/living/victim)
	for(var/mob/living/carbon/human/onlooker in view(AMAS_WITNESS_RANGE, body))
		if(onlooker == body || onlooker == victim || IS_UNCONSCIOUS_OR_CRIT(onlooker) || is_ally(onlooker))
			continue
		if(onlooker.is_blind())
			continue
		return TRUE
	for(var/mob/living/silicon/robot/borg in view(AMAS_WITNESS_RANGE, body))
		if(borg.stat != DEAD && !IS_UNCONSCIOUS(borg))
			return TRUE
	return FALSE

/// The arm blade, out if it is not already
/datum/amas_brain/pve/changeling/melee_weapon()
	var/obj/item/melee/arm_blade/blade = locate() in body.held_items
	if(blade)
		return blade
	var/datum/action/changeling/weapon/arm_blade/blade_power = power(/datum/action/changeling/weapon/arm_blade)
	// The weapon power's try_to_sting returns nothing either way, so look for the blade afterwards
	if(blade_power && free_a_hand())
		blade_power.try_to_sting(body)
		blade = locate(/obj/item/melee/arm_blade) in body.held_items
	return blade || ..()

/// Puts the arm blade away, so a quiet changeling does not walk the halls with it out
/datum/amas_brain/pve/changeling/proc/hide_blade()
	var/datum/action/changeling/weapon/arm_blade/blade_power = power(/datum/action/changeling/weapon/arm_blade)
	blade_power?.unequip_held(body)

/// The powers a changeling player would reach for, checked every couple of seconds
/datum/amas_brain/pve/changeling/check_urgent()
	check_disguise()
	if(world.time >= next_power_check)
		next_power_check = world.time + AMAS_PVE_CHANGELING_POWER_INTERVAL
		use_survival_powers()
	if(!loud && !istype(current_task, /datum/amas_task/pve_fight) && !istype(current_task, /datum/amas_task/changeling_stalk) && (locate(/obj/item/melee/arm_blade) in body.held_items))
		hide_blade()
	return ..()

/datum/amas_brain/pve/changeling/proc/use_survival_powers()
	var/datum/antagonist/changeling/changeling = changeling_datum()
	if(isnull(changeling) || body.stat == DEAD)
		return
	// Cuffs and webs come off first: nothing else matters while we cannot fight
	var/mob/living/carbon/human/ling = body
	if((ling.handcuffed || ling.legcuffed) && use_power(/datum/action/changeling/biodegrade))
		go_loud("broke out of restraints")
		return
	// Knocked down in a fight: get back up
	if(loud && (HAS_TRAIT(body, TRAIT_INCAPACITATED) || body.body_position == LYING_DOWN) && use_power(/datum/action/changeling/adrenaline))
		return
	// Hurt: knit back together. Fleshmend keeps working for a while, so once is enough.
	if(body.health < body.maxHealth * AMAS_PVE_CHANGELING_MEND_HEALTH && !body.has_status_effect(/datum/status_effect/fleshmend) && use_power(/datum/action/changeling/fleshmend))
		return
	// Ganged up on: the shriek knocks everyone near us off their feet and blows out the lights
	if(loud)
		var/close_foes = 0
		for(var/mob/living/person in view(2, body))
			if(is_foe(person) && !IS_UNCONSCIOUS_OR_CRIT(person))
				close_foes++
		if(close_foes >= AMAS_PVE_CHANGELING_SHRIEK_CROWD)
			use_power(/datum/action/changeling/resonant_shriek)

/// A blow struck where someone can see it gives us away
/datum/amas_brain/pve/changeling/attack_foe(mob/living/foe)
	if(!loud && witnessed(foe))
		go_loud("seen attacking [foe]")
	return ..()

/**
 * Absorbs someone down at our feet, the way a changeling player does: a choke hold, a long drink, a husk left behind.
 * We take their face and, with it, their ID.
 */
/datum/amas_brain/pve/changeling/proc/absorb(mob/living/carbon/human/victim)
	var/datum/antagonist/changeling/changeling = changeling_datum()
	if(isnull(changeling) || QDELETED(victim) || HAS_TRAIT(victim, TRAIT_HUSK))
		return FALSE
	body.visible_message(span_danger("[body] sucks the fluids from [victim]!"))
	playsound(body, 'sound/effects/blob/blobattack.ogg', 50, TRUE)
	// AMAS crew are androids, which a changeling cannot normally copy. This one can, so the antagonist works on an AMAS station.
	var/datum/changeling_profile/profile
	if(!changeling.has_profile_with_dna(victim.dna))
		profile = changeling.add_new_profile(victim)
		changeling.true_absorbs++
	changeling.adjust_chemicals(10)
	if(body.nutrition < NUTRITION_LEVEL_WELL_FED)
		body.set_nutrition(min(body.nutrition + victim.nutrition, NUTRITION_LEVEL_WELL_FED))
	victim.investigate_log("has died from being absorbed by a PVE changeling.", INVESTIGATE_DEATHS)
	victim.death(FALSE)
	// Bubber's drain hook infects the husk with changeling zombie cells, which a body with no genes cannot take
	if(can_become_changeling_zombie(victim))
		victim.Drain()
	else
		victim.become_husk(AMAS_PVE_CHANGELING_DRAIN)
		victim.blood_volume = 0
	log_activity("Absorbed [victim.real_name].")
	log_game("PVE changeling [key_name(body)] absorbed [key_name(victim)] at [AREACOORD(body)].")
	if(!loud && profile)
		take_identity(victim, profile)
	return TRUE

/// Wears the victim's face and carries their ID, so doors and onlookers take us for them
/datum/amas_brain/pve/changeling/proc/take_identity(mob/living/carbon/human/victim, datum/changeling_profile/profile)
	var/datum/antagonist/changeling/changeling = changeling_datum()
	hide_blade()
	var/obj/item/card/id/card = victim.get_idcard(hand_first = FALSE)
	changeling.transform(body, profile)
	changeling.adjust_chemicals(-AMAS_PVE_CHANGELING_TRANSFORM_COST)
	SEND_SIGNAL(body, COMSIG_CHANGELING_TRANSFORM)
	disguised = TRUE
	var/mob/living/carbon/human/ling = body
	if(card)
		if(ling.wear_id)
			qdel(ling.wear_id) // A flesh copy of their card, which opens nothing
		victim.temporarilyRemoveItemFromInventory(card, TRUE)
		if(!ling.equip_to_slot_if_possible(card, ITEM_SLOT_ID, disable_warning = TRUE))
			body.put_in_hands(card)
	log_activity("Now passing as [body.real_name].")

/// Builds a PVE changeling body. Admins can spawn one by hand; the event drops one in a meteor.
/mob/living/carbon/human/pve_changeling

/mob/living/carbon/human/pve_changeling/Initialize(mapload)
	. = ..()
	INVOKE_ASYNC(src, PROC_REF(wake_up_changeling))

/// Becomes a changeling and takes over the body. Taking over can wait on timers, which Initialize must not.
/mob/living/carbon/human/pve_changeling/proc/wake_up_changeling()
	randomize_human_appearance(~RANDOMIZE_SPECIES)
	dna.update_dna_identity()
	mind_initialize()
	mind.add_antag_datum(/datum/antagonist/changeling/space)
	var/datum/antagonist/changeling/changeling = IS_CHANGELING(src)
	for(var/power_type in list(
		/datum/action/changeling/void_adaption,
		/datum/action/changeling/weapon/arm_blade,
		/datum/action/changeling/fleshmend,
		/datum/action/changeling/adrenaline,
		/datum/action/changeling/biodegrade,
		/datum/action/changeling/resonant_shriek,
	))
		if(!changeling.purchased_powers[power_type])
			changeling.give_power(power_type)
	changeling.adjust_chemicals(changeling.total_chem_storage)
	new /datum/amas_brain/pve/changeling(src, get_turf(src))

/datum/round_event/ghost_role/changeling
	wild_type = /mob/living/carbon/human/pve_changeling

/// No ghost took it: the game runs one, landing in a meat meteor like a player's
/datum/round_event/ghost_role/changeling/spawn_role()
	. = ..()
	if(. != NOT_ENOUGH_PLAYERS)
		return .
	var/turf/start = amas_changeling_meteor_start()
	if(isnull(start))
		return MAP_ERROR
	var/mob/living/carbon/human/pve_changeling/changeling = new(start)
	var/obj/effect/meteor/meaty/changeling/meteor = new(start, get_random_station_turf())
	changeling.forceMove(meteor)
	spawned_mobs += changeling
	message_admins("No ghost took the space changeling role, so the game runs one: [ADMIN_LOOKUPFLW(changeling)].")
	log_game("No ghost took the space changeling role, so a PVE changeling was launched at the station.")
	return SUCCESSFUL_SPAWN

/// Where a changeling meteor starts: the edge of space, or a carp spawn on a planet
/proc/amas_changeling_meteor_start()
	if(SSmapping.is_planetary())
		var/list/possible_start = list()
		for(var/obj/effect/landmark/carpspawn/spawn_point in GLOB.landmarks_list)
			possible_start += get_turf(spawn_point)
		return length(possible_start) ? pick(possible_start) : null
	var/start_z = pick(SSmapping.levels_by_trait(ZTRAIT_STATION))
	return spaceDebrisStartLoc(pick(GLOB.cardinals), start_z)

/**
 * Stalking someone on their own, cutting them down when nobody else can see. If someone turns up, we hang back.
 */
/datum/amas_task/changeling_stalk
	name = "Stalking"
	continuous = TRUE

/datum/amas_task/changeling_stalk/get_candidates()
	var/datum/amas_brain/pve/changeling/changeling = brain
	. = list()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person.z != brain.body.z || person == brain.body || person.stat == DEAD || changeling.is_ally(person))
			continue
		. += person

/datum/amas_task/changeling_stalk/needs_job(mob/living/carbon/human/person)
	var/datum/amas_brain/pve/changeling/changeling = brain
	if(HAS_TRAIT(person, TRAIT_HUSK) || !is_station_level(person.z))
		return FALSE
	var/datum/antagonist/changeling/ling = changeling.changeling_datum()
	if(ling?.has_profile_with_dna(person.dna))
		return FALSE
	// An armed officer is trouble, not prey, unless we are already fighting
	if(!changeling.loud && amas_is_officer(person))
		return FALSE
	return amas_alone(person, changeling.body)

/// Prefer prey close by
/datum/amas_task/changeling_stalk/candidate_cost(atom/candidate)
	return get_dist(brain.body, candidate)

/datum/amas_task/changeling_stalk/still_needed()
	var/mob/living/carbon/human/prey = target
	if(QDELETED(prey) || prey.stat == DEAD || prey.z != brain.body.z)
		return FALSE
	// Down: the absorb task takes over
	return !IS_UNCONSCIOUS_OR_CRIT(prey) && !HAS_TRAIT(prey, TRAIT_INCAPACITATED)

/// Someone came along: hang back and wait for them to leave instead of striking in front of them
/datum/amas_task/changeling_stalk/act_from_range(mob/living/worker)
	var/datum/amas_brain/pve/changeling/changeling = brain
	if(changeling.loud || get_dist(worker, target) > 2)
		return FALSE
	if(changeling.witnessed(target))
		changeling.stop_moving()
		return TRUE
	return FALSE

/datum/amas_task/changeling_stalk/do_job(mob/living/worker)
	var/datum/amas_brain/pve/changeling/changeling = brain
	changeling.mark_foe(target)
	changeling.attack_foe(target)

/datum/amas_task/changeling_stalk/describe()
	return "stalking [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/changeling_stalk/brief()
	return "Stalking [target]"

/**
 * Absorbing someone down at our feet. It takes a while, and someone walking in on it gives us away.
 */
/datum/amas_task/changeling_absorb
	name = "Absorbing"
	work_time = AMAS_PVE_CHANGELING_ABSORB_TIME

/datum/amas_task/changeling_absorb/get_candidates()
	. = list()
	for(var/mob/living/carbon/human/person in view(AMAS_WITNESS_RANGE, brain.body))
		. += person

/datum/amas_task/changeling_absorb/needs_job(mob/living/carbon/human/person)
	var/datum/amas_brain/pve/changeling/changeling = brain
	if(person == brain.body || changeling.is_ally(person) || HAS_TRAIT(person, TRAIT_HUSK) || person.stat == DEAD)
		return FALSE
	if(!IS_UNCONSCIOUS_OR_CRIT(person) && !HAS_TRAIT(person, TRAIT_INCAPACITATED))
		return FALSE
	// Not in the middle of a fight: finish the fight first
	for(var/mob/living/other in view(AMAS_WITNESS_RANGE, brain.body))
		if(other != person && changeling.is_foe(other) && !IS_UNCONSCIOUS_OR_CRIT(other))
			return FALSE
	return TRUE

/datum/amas_task/changeling_absorb/still_needed()
	var/mob/living/carbon/human/victim = target
	return !QDELETED(victim) && !HAS_TRAIT(victim, TRAIT_HUSK) && victim.stat != DEAD

/// Takes them by the throat before the long drink
/datum/amas_task/changeling_absorb/start_job(mob/living/worker)
	var/datum/amas_brain/pve/changeling/changeling = brain
	changeling.hide_blade()
	var/mob/living/victim = target
	if(worker.pulling != victim)
		worker.start_pulling(victim, supress_message = TRUE)
	if(worker.pulling == victim)
		worker.setGrabState(GRAB_KILL)
		victim.visible_message(span_danger("[worker] seizes [victim] by the neck!"))

/datum/amas_task/changeling_absorb/do_job(mob/living/worker)
	var/datum/amas_brain/pve/changeling/changeling = brain
	if(!changeling.loud && changeling.witnessed(target))
		changeling.go_loud("seen absorbing [target]")
	changeling.absorb(target)
	worker.stop_pulling()

/datum/amas_task/changeling_absorb/on_end(mob/living/worker)
	if(worker?.pulling == target)
		worker.stop_pulling()

/datum/amas_task/changeling_absorb/describe()
	return "absorbing [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/changeling_absorb/brief()
	return "Absorbing [target]"

/// Whether this person is on their own: nobody else awake in sight of them but the one asking
/proc/amas_alone(mob/living/person, mob/living/asking)
	for(var/mob/living/carbon/human/other in view(AMAS_WITNESS_RANGE, person))
		if(other == person || other == asking || other.stat == DEAD || IS_UNCONSCIOUS_OR_CRIT(other))
			continue
		return FALSE
	for(var/mob/living/silicon/robot/borg in view(AMAS_WITNESS_RANGE, person))
		if(borg.stat != DEAD)
			return FALSE
	return TRUE
