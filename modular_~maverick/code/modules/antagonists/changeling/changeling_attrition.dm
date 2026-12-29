/**
 * Changeling attrition rebalance.
 *
 * A losing changeling could fight forever: revive in stasis, Technophagic Shriek the officers' gear and cybernetics, die,
 * revive again. This file holds the two meters that stop that loop:
 * - Revival fatigue: every self revive makes the next Reviving Stasis longer. Stacks wear off while the changeling lives.
 * - Organic capacitor: both shrieks need a full capacitor, which charges while the changeling is alive and empties on
 *   death, on entering stasis, and on every shriek.
 * Counterbalances live here too: faster chemical regeneration, Adrenal Surge after a revive, and EMP protection for
 * changelings who own a shriek. Numbers are in code/__DEFINES/~~~maverick_defines/changeling_attrition.dm.
 */
/datum/antagonist/changeling
	chem_recharge_rate = LING_CHEM_RECHARGE_RATE
	/// Stacks of revival fatigue. Each one multiplies the next Reviving Stasis length.
	var/revival_fatigue_stacks = 0
	/// Seconds spent alive toward shedding the next fatigue stack.
	var/revival_fatigue_progress = 0
	/// Organic capacitor charge, in seconds of life. Full at LING_CAPACITOR_CHARGE_SECONDS.
	var/organic_capacitor = 0

/datum/antagonist/changeling/apply_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/living_mob = mob_override || owner.current
	if(isliving(living_mob))
		RegisterSignal(living_mob, COMSIG_LIVING_DEATH, PROC_REF(on_attrition_death), override = TRUE)

/datum/antagonist/changeling/remove_innate_effects(mob/living/mob_override)
	var/mob/living/living_mob = mob_override || owner.current
	if(living_mob)
		UnregisterSignal(living_mob, COMSIG_LIVING_DEATH)
	return ..()

/datum/antagonist/changeling/on_life(datum/source, seconds_per_tick)
	SIGNAL_HANDLER
	. = ..()
	process_attrition(seconds_per_tick, is_alive_for_attrition())

/// Alive for the meters: not dead and not lying in Reviving Stasis.
/datum/antagonist/changeling/proc/is_alive_for_attrition()
	var/mob/living/body = owner?.current
	if(!isliving(body) || body.stat == DEAD)
		return FALSE
	if(HAS_TRAIT_FROM(body, TRAIT_DEATHCOMA, CHANGELING_TRAIT))
		return FALSE
	return TRUE

/**
 * Advances both meters. Called every life tick; unit tests call it directly.
 *
 * Arguments:
 * * seconds - how much time passed
 * * alive - whether the changeling spent that time alive (see is_alive_for_attrition)
 */
/datum/antagonist/changeling/proc/process_attrition(seconds, alive)
	if(!alive)
		organic_capacitor = 0
		return
	organic_capacitor = min(organic_capacitor + seconds, LING_CAPACITOR_CHARGE_SECONDS)
	if(revival_fatigue_stacks <= 0)
		revival_fatigue_progress = 0
		return
	revival_fatigue_progress += seconds
	while(revival_fatigue_stacks > 0 && revival_fatigue_progress >= LING_REVIVAL_FATIGUE_DECAY_SECONDS)
		revival_fatigue_progress -= LING_REVIVAL_FATIGUE_DECAY_SECONDS
		revival_fatigue_stacks--
		if(owner?.current)
			to_chat(owner.current, span_changeling("Our cells recover. Revival fatigue: [revival_fatigue_stacks]."))
		update_fakedeath_button()

/datum/antagonist/changeling/proc/on_attrition_death(mob/living/source, gibbed)
	SIGNAL_HANDLER
	drain_organic_capacitor()

/// How much longer the next Reviving Stasis takes because of fatigue.
/datum/antagonist/changeling/proc/revival_fatigue_multiplier()
	return LING_REVIVAL_FATIGUE_MULTIPLIER ** revival_fatigue_stacks

/// One more stack of revival fatigue. Called on every self revive.
/datum/antagonist/changeling/proc/add_revival_fatigue()
	revival_fatigue_stacks++
	revival_fatigue_progress = 0
	update_fakedeath_button()

/// Refreshes the Reviving Stasis button so its tooltip shows the current fatigue.
/datum/antagonist/changeling/proc/update_fakedeath_button()
	for(var/datum/action/changeling/fakedeath/stasis in innate_powers)
		stasis.build_all_button_icons(UPDATE_BUTTON_NAME)

/// Whether the capacitor is full.
/datum/antagonist/changeling/proc/organic_capacitor_full()
	return organic_capacitor >= LING_CAPACITOR_CHARGE_SECONDS

/// Seconds of life left until the capacitor is full.
/datum/antagonist/changeling/proc/organic_capacitor_seconds_left()
	return max(0, CEILING(LING_CAPACITOR_CHARGE_SECONDS - organic_capacitor, 1))

/// Checks the capacitor for a shriek and tells the user why it is refused. Returns TRUE when the shriek may go ahead.
/datum/antagonist/changeling/proc/check_organic_capacitor(mob/living/user)
	if(organic_capacitor_full())
		return TRUE
	var/seconds_left = organic_capacitor_seconds_left()
	user?.balloon_alert(user, "capacitor charging!")
	to_chat(user, span_warning("Our organic capacitor is still charging: [seconds_left] second\s left."))
	return FALSE

/// Empties the capacitor. Death, stasis and every shriek do this.
/datum/antagonist/changeling/proc/drain_organic_capacitor()
	organic_capacitor = 0

/**
 * Adrenal Surge: a short damage reduction after a changeling revives itself from stasis.
 */
/datum/status_effect/changeling_adrenal_surge
	id = "changeling_adrenal_surge"
	duration = LING_ADRENAL_SURGE_DURATION
	status_type = STATUS_EFFECT_REFRESH
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = null

/datum/status_effect/changeling_adrenal_surge/on_apply()
	RegisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE_MODIFIERS, PROC_REF(modify_damage))
	to_chat(owner, span_changeling("Adrenaline floods our new tissue. We will shrug off some harm for a while."))
	return TRUE

/datum/status_effect/changeling_adrenal_surge/on_remove()
	UnregisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE_MODIFIERS)
	to_chat(owner, span_changeling("Our adrenal surge fades."))

/datum/status_effect/changeling_adrenal_surge/proc/modify_damage(mob/living/source, list/damage_mods, damage_amount, damagetype, def_zone, sharpness, attack_direction, obj/item/attacking_item)
	SIGNAL_HANDLER
	if(damagetype == BRUTE || damagetype == BURN)
		damage_mods += LING_ADRENAL_SURGE_DAMAGE_MOD

/**
 * EMP protection while the changeling owns a shriek, so its own Technophagic Shriek does not fry its own body.
 * Hidden from examine, so it does not give the changeling away.
 */
/datum/status_effect/changeling_emp_shield
	id = "changeling_emp_shield"
	status_type = STATUS_EFFECT_UNIQUE
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = null

/datum/status_effect/changeling_emp_shield/on_apply()
	owner.AddElement(/datum/element/empprotection, EMP_PROTECT_ALL|EMP_NO_EXAMINE)
	return TRUE

/datum/status_effect/changeling_emp_shield/on_remove()
	owner.RemoveElement(/datum/element/empprotection, EMP_PROTECT_ALL|EMP_NO_EXAMINE)

/// Gives or takes the shriek EMP shield, depending on whether the mob still holds a shriek power.
/proc/update_changeling_emp_shield(mob/living/target)
	if(!isliving(target) || QDELETED(target))
		return
	for(var/datum/action/changeling/power in target.actions)
		if(istype(power, /datum/action/changeling/resonant_shriek) || istype(power, /datum/action/changeling/dissonant_shriek))
			target.apply_status_effect(/datum/status_effect/changeling_emp_shield)
			return
	target.remove_status_effect(/datum/status_effect/changeling_emp_shield)
