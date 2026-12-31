/**
 * PVE changeling tactics: a borrowed face before the hunt, and Reviving Stasis when a fight goes badly.
 *
 * Snapshot 145: the changeling only ever took a face by absorbing someone in private, so a changeling that went loud
 * before its first quiet kill never disguised at all, and it never played dead.
 *
 * - Disguise: while quiet, it takes a DNA sample from someone with a silent sting from a couple of tiles away, then
 *   changes into them once nobody is watching. Absorbing someone still gives it their face and their ID as before.
 * - Reviving Stasis: knocked into critical condition, or killed, it falls into stasis if it has the chemicals. Once the
 *   stasis is ready it gets back up, as soon as nobody is standing over it or after waiting a while regardless.
 *   Revival fatigue (changeling_attrition.dm) makes each later stasis longer.
 * It still commits once it goes loud: it does not go back to hiding behind a new face mid fight.
 */
/datum/amas_brain/pve/changeling
	/// Whether we wear someone else's face right now
	var/disguised = FALSE
	/// world.time the stasis became ready to revive, to stop waiting for a clear room after a while
	var/stasis_ready_at = 0
	/// world.time we next look at whether to enter or leave stasis
	var/next_stasis_check = 0

/// Changes into a stored profile, the way the Transform power does
/datum/amas_brain/pve/changeling/proc/wear_profile(datum/changeling_profile/profile)
	var/datum/antagonist/changeling/changeling = changeling_datum()
	if(isnull(changeling) || isnull(profile))
		return FALSE
	hide_blade()
	changeling.transform(body, profile)
	changeling.adjust_chemicals(-AMAS_PVE_CHANGELING_TRANSFORM_COST)
	SEND_SIGNAL(body, COMSIG_CHANGELING_TRANSFORM)
	disguised = TRUE
	log_activity("Now passing as [body.real_name].")
	log_game("PVE changeling [key_name(body)] changed into [profile.name] at [AREACOORD(body)].")
	return TRUE

/// A stored face that is not our own, newest first, or null
/datum/amas_brain/pve/changeling/proc/borrowed_profile()
	var/datum/antagonist/changeling/changeling = changeling_datum()
	if(isnull(changeling))
		return null
	for(var/i in length(changeling.stored_profiles) to 1 step -1)
		var/datum/changeling_profile/profile = changeling.stored_profiles[i]
		if(profile != changeling.first_profile && profile.name != body.real_name)
			return profile
	return null

/// Whether anyone at all can see us, for changing faces where nobody is looking
/datum/amas_brain/pve/changeling/proc/anyone_watching()
	return witnessed(null)

/// Quiet and still wearing our own face: change into a face we already have the moment nobody is looking
/datum/amas_brain/pve/changeling/proc/check_disguise()
	if(loud || disguised)
		return
	var/datum/antagonist/changeling/changeling = changeling_datum()
	if(isnull(changeling) || changeling.chem_charges < AMAS_PVE_CHANGELING_TRANSFORM_COST)
		return
	var/datum/changeling_profile/profile = borrowed_profile()
	if(isnull(profile) || anyone_watching())
		return
	wear_profile(profile)

/**
 * Takes a DNA sample with a silent sting. Like the absorb, this works on AMAS androids too, which a player's sting would
 * not, so the changeling can disguise on a station run by AMAS.
 */
/datum/amas_brain/pve/changeling/proc/sting_for_dna(mob/living/carbon/human/target)
	var/datum/antagonist/changeling/changeling = changeling_datum()
	if(isnull(changeling) || QDELETED(target) || changeling.chem_charges < AMAS_PVE_CHANGELING_STING_COST)
		return FALSE
	if(changeling.has_profile_with_dna(target.dna) || HAS_TRAIT(target, TRAIT_HUSK))
		return FALSE
	if(get_dist(body, target) > changeling.sting_range || !(target in view(changeling.sting_range, body)))
		return FALSE
	changeling.adjust_chemicals(-AMAS_PVE_CHANGELING_STING_COST)
	changeling.add_new_profile(target)
	log_combat(body, target, "stung", "extraction sting (PVE changeling)")
	log_activity("Took a DNA sample from [target.real_name].")
	return TRUE

/**
 * Sneaking up on someone for a DNA sample, while we still wear our own face and have no other. A couple of tiles is
 * close enough, and they never feel it.
 */
/datum/amas_task/changeling_sample
	name = "Taking a DNA sample"
	continuous = TRUE

/datum/amas_task/changeling_sample/get_candidates()
	var/datum/amas_brain/pve/changeling/changeling = brain
	. = list()
	if(changeling.loud || changeling.disguised || changeling.borrowed_profile())
		return
	var/datum/antagonist/changeling/ling = changeling.changeling_datum()
	if(isnull(ling) || ling.chem_charges < AMAS_PVE_CHANGELING_STING_COST)
		return
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person.z != brain.body.z || person == brain.body || person.stat == DEAD || changeling.is_ally(person))
			continue
		. += person

/datum/amas_task/changeling_sample/needs_job(mob/living/carbon/human/person)
	var/datum/amas_brain/pve/changeling/changeling = brain
	if(HAS_TRAIT(person, TRAIT_HUSK) || !is_station_level(person.z))
		return FALSE
	var/datum/antagonist/changeling/ling = changeling.changeling_datum()
	return ling && !ling.has_profile_with_dna(person.dna)

/datum/amas_task/changeling_sample/candidate_cost(atom/candidate)
	return get_dist(brain.body, candidate)

/datum/amas_task/changeling_sample/still_needed()
	var/datum/amas_brain/pve/changeling/changeling = brain
	var/mob/living/carbon/human/person = target
	if(QDELETED(person) || person.stat == DEAD || person.z != brain.body.z)
		return FALSE
	return !changeling.loud && !changeling.disguised && isnull(changeling.borrowed_profile())

/// Stings from a couple of tiles away rather than walking up close
/datum/amas_task/changeling_sample/act_from_range(mob/living/worker)
	var/datum/amas_brain/pve/changeling/changeling = brain
	if(get_dist(worker, target) > 2)
		return FALSE
	if(!changeling.sting_for_dna(target))
		return FALSE
	changeling.stop_moving()
	changeling.end_task()
	return TRUE

/datum/amas_task/changeling_sample/do_job(mob/living/worker)
	var/datum/amas_brain/pve/changeling/changeling = brain
	changeling.sting_for_dna(target)

/datum/amas_task/changeling_sample/describe()
	return "following [target] for a DNA sample in [get_area_name(target, TRUE)]"

/datum/amas_task/changeling_sample/brief()
	return "Following [target]"

/// Our Reviving Stasis power, or null
/datum/amas_brain/pve/changeling/proc/stasis_power()
	var/datum/antagonist/changeling/changeling = changeling_datum()
	if(isnull(changeling))
		return null
	for(var/datum/action/changeling/fakedeath/stasis in changeling.innate_powers + changeling.purchased_powers)
		return stasis
	return null

/// Whether we are lying in Reviving Stasis
/datum/amas_brain/pve/changeling/proc/in_stasis()
	return HAS_TRAIT_FROM(body, TRAIT_DEATHCOMA, CHANGELING_TRAIT)

/// Whether we could still get back up from where we lie: in stasis already, or able to enter it
/datum/amas_brain/pve/changeling/proc/can_get_back_up()
	if(QDELETED(body) || HAS_TRAIT(body, TRAIT_HUSK) || !body.get_organ_slot(ORGAN_SLOT_BRAIN))
		return FALSE
	if(in_stasis())
		return TRUE
	var/datum/antagonist/changeling/changeling = changeling_datum()
	return !isnull(stasis_power()) && changeling?.chem_charges >= AMAS_PVE_CHANGELING_STASIS_COST

/**
 * Enters stasis when we are down for the count, and gets back up when it is ready. Runs every tick, since the brain
 * itself stops thinking once the body is down.
 */
/datum/amas_brain/pve/changeling/proc/check_stasis()
	if(world.time < next_stasis_check || QDELETED(body) || !isturf(body.loc))
		return
	next_stasis_check = world.time + AMAS_PVE_CHANGELING_STASIS_INTERVAL
	var/datum/action/changeling/fakedeath/stasis = stasis_power()
	if(isnull(stasis))
		return
	if(in_stasis())
		if(!stasis.revive_ready)
			stasis_ready_at = 0
			return
		if(!stasis_ready_at)
			stasis_ready_at = world.time
		// Someone standing over us would see us get up: wait for them to leave, but not forever
		if(world.time - stasis_ready_at < AMAS_PVE_CHANGELING_REVIVE_PATIENCE && foe_standing_over())
			return
		INVOKE_ASYNC(src, PROC_REF(revive_from_stasis), stasis)
		return
	if(body.stat < HARD_CRIT || HAS_TRAIT(body, TRAIT_HUSK))
		return
	var/datum/antagonist/changeling/changeling = changeling_datum()
	if(changeling.chem_charges < AMAS_PVE_CHANGELING_STASIS_COST)
		return
	changeling.adjust_chemicals(-AMAS_PVE_CHANGELING_STASIS_COST)
	if(!stasis.enable_fakedeath(body))
		changeling.adjust_chemicals(AMAS_PVE_CHANGELING_STASIS_COST)
		return
	stasis_ready_at = 0
	log_activity("Fell into Reviving Stasis.")
	log_game("PVE changeling [key_name(body)] entered Reviving Stasis at [AREACOORD(body)].")

/// Someone hostile, awake and right next to us
/datum/amas_brain/pve/changeling/proc/foe_standing_over()
	for(var/mob/living/person in range(1, body))
		if(person == body || person.stat != STABLE || is_ally(person))
			continue
		if(ishuman(person) || iscyborg(person))
			return TRUE
	return FALSE

/datum/amas_brain/pve/changeling/proc/revive_from_stasis(datum/action/changeling/fakedeath/stasis)
	if(QDELETED(body) || !in_stasis())
		return
	stasis.revive(body)
	stasis.reset_chemical_cost()
	if(in_stasis())
		return
	stasis_ready_at = 0
	go_loud("rose from stasis")
	log_activity("Got back up from Reviving Stasis.")
	log_game("PVE changeling [key_name(body)] revived from stasis at [AREACOORD(body)].")

/datum/amas_brain/pve/changeling/process(seconds_per_tick)
	check_stasis()
	return ..()
