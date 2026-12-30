/**
 * Offscreen recovery for NPC antagonists: one that gets away hurt and hides can come back for another round.
 *
 * Opt-in per antagonist type (offscreen_recovery), and only for the opposing force. While no living player can see it
 * and it is out of the fight, it heals slowly, and after a while unseen its worse injuries close up too. Anyone alive
 * looking at it, a fight, or fresh damage stops it at once. Ghosts watching do not count. The dead stay dead.
 *
 * This stands in for a medical routine of its own. Players still get time to chase it down and finish the fight.
 */
/datum/amas_brain/pve
	/// Whether this antagonist recovers while nobody living sees it and it is out of the fight
	var/offscreen_recovery = FALSE
	/// world.time we last took damage of any kind
	var/last_damaged_at = 0
	/// world.time since when we have been recovering unseen, or 0
	var/recovering_since = 0
	/// world.time we close up the next injury
	var/next_injury_mend_at = 0

/datum/amas_brain/pve/wizard
	offscreen_recovery = TRUE

/datum/amas_brain/pve/on_body_damaged(datum/source, damage, damagetype)
	. = ..()
	if(damage > 0)
		last_damaged_at = world.time

/datum/amas_brain/pve/process(seconds_per_tick)
	. = ..()
	if(offscreen_recovery)
		recover_offscreen(seconds_per_tick)

/// Why we cannot recover right now, or null if we can
/datum/amas_brain/pve/proc/recovery_blocked()
	if(QDELETED(body) || body.stat == DEAD)
		return "dead"
	if(body.client)
		return "under player control"
	if(is_paused())
		return "paused by an admin"
	if(world.time - last_damaged_at < AMAS_PVE_RECOVERY_DELAY)
		return "hurt recently"
	if(istype(current_task, /datum/amas_task/pve_fight))
		return "fighting"
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, body))
		if(is_foe(person) && worth_fighting(person))
			return "a foe in sight"
	if(amas_is_observed(body))
		return "seen"
	return null

/**
 * Heals a little each tick while nothing blocks it: AMAS_PVE_RECOVERY_RATE of our health a second. After
 * AMAS_PVE_RECOVERY_INJURY_DELAY unseen in one go, wounds close one at a time and lost blood comes back.
 */
/datum/amas_brain/pve/proc/recover_offscreen(seconds_per_tick)
	var/blocked = recovery_blocked()
	if(blocked)
		if(recovering_since)
			log_activity("Stopped recovering: [blocked].")
		recovering_since = 0
		return
	if(!recovering_since)
		recovering_since = world.time
		next_injury_mend_at = world.time + AMAS_PVE_RECOVERY_INJURY_DELAY
		log_activity("Out of sight and out of the fight: recovering.")
	body.heal_ordered_damage(body.maxHealth * AMAS_PVE_RECOVERY_RATE * seconds_per_tick, list(BRUTE, BURN, TOX, OXY))
	if(world.time < next_injury_mend_at || !iscarbon(body))
		return
	var/mob/living/carbon/person = body
	if(person.get_blood_volume() < BLOOD_VOLUME_NORMAL)
		person.adjust_blood_volume(AMAS_PVE_RECOVERY_BLOOD * seconds_per_tick, maximum = BLOOD_VOLUME_NORMAL)
	if(!length(person.all_wounds))
		return
	next_injury_mend_at = world.time + AMAS_PVE_RECOVERY_WOUND_GAP
	var/datum/wound/worst = person.all_wounds[1]
	for(var/datum/wound/wound as anything in person.all_wounds)
		if(wound.severity > worst.severity)
			worst = wound
	log_activity("Recovered from [worst.name].")
	worst.remove_wound()
