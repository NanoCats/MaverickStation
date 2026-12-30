// What UV lamp light does to a vampire. Ordinary crew never get this status effect.
// Entering the light warns and stops passive healing, three seconds weakens Fortitude, five seconds starts a burn that
// climbs while they stay. Leaving the light (or the lamp going dark) stops the burn at once and the exposure drains fast.
// Lamps: modular_~maverick/code/modules/power/lighting/uv_lamp.dm. Tuning: code/__DEFINES/~~~maverick_defines/vampire_countermeasures.dm.

/datum/status_effect/vampire_uv
	id = "vampire_uv"
	duration = STATUS_EFFECT_PERMANENT
	tick_interval = 1 SECONDS
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = null
	/// Seconds of exposure built up. Grows in the light, drains out of it.
	var/exposure = 0
	/// TRUE while a lit UV lamp shines on us.
	var/in_light = FALSE
	/// TRUE while our Fortitude is weakened by the light.
	var/fortitude_weakened = FALSE
	COOLDOWN_DECLARE(warning_cooldown)

/datum/status_effect/vampire_uv/on_remove()
	set_fortitude_weakened(FALSE)
	return ..()

/datum/status_effect/vampire_uv/tick(seconds_between_ticks)
	update_exposure(seconds_between_ticks)

/// One step of exposure. Split out of tick() so unit tests can drive it.
/datum/status_effect/vampire_uv/proc/update_exposure(seconds = 1)
	var/lit = can_be_lit() && uv_light_reaches(get_turf(owner))
	if(lit)
		if(!in_light && COOLDOWN_FINISHED(src, warning_cooldown))
			to_chat(owner, span_userdanger("The violet light sears your skin!"))
			COOLDOWN_START(src, warning_cooldown, 10 SECONDS)
		exposure += seconds
	else
		exposure = max(0, exposure - UV_EXPOSURE_DECAY * seconds)
	in_light = lit
	set_fortitude_weakened(exposure >= UV_FORTITUDE_WEAKEN_TIME)
	if(lit && exposure >= UV_BURN_START_TIME)
		var/burn_per_second = min(UV_BURN_MAX, UV_BURN_BASE + UV_BURN_RAMP * (exposure - UV_BURN_START_TIME))
		owner.adjust_fire_loss(burn_per_second * seconds)

/// Only a vampire standing in the open can be lit. Lockers, coffins and the dead are out of it.
/datum/status_effect/vampire_uv/proc/can_be_lit()
	return isturf(owner.loc) && owner.stat != DEAD && IS_BLOODSUCKER(owner)

/datum/status_effect/vampire_uv/proc/set_fortitude_weakened(state)
	if(fortitude_weakened == state)
		return
	fortitude_weakened = state
	var/datum/antagonist/bloodsucker/vampire = IS_BLOODSUCKER(owner)
	for(var/datum/action/cooldown/bloodsucker/fortitude/fortitude in vampire?.powers)
		fortitude.set_uv_weakened(state)
	if(state)
		owner.balloon_alert(owner, "fortitude falters!")

/datum/antagonist/bloodsucker/apply_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/current_mob = mob_override || owner.current
	current_mob?.apply_status_effect(/datum/status_effect/vampire_uv)

/datum/antagonist/bloodsucker/remove_innate_effects(mob/living/mob_override)
	var/mob/living/current_mob = mob_override || owner.current
	current_mob?.remove_status_effect(/datum/status_effect/vampire_uv)
	return ..()

/// No passive healing while the light is on you.
/datum/antagonist/bloodsucker/HandleHealing(mult = 1)
	var/datum/status_effect/vampire_uv/uv = owner?.current?.has_status_effect(/datum/status_effect/vampire_uv)
	if(uv?.in_light)
		return FALSE
	return ..()

/datum/action/cooldown/bloodsucker/fortitude
	/// TRUE while UV light weakens us.
	var/uv_weakened = FALSE
	/// The mob our weakening factors are applied to, if any.
	var/datum/weakref/uv_weakened_mob
	/// Physiology factors applied while weakened, so we can take back exactly what we added.
	var/uv_brute_factor = 1
	var/uv_burn_factor = 1

/datum/action/cooldown/bloodsucker/fortitude/proc/set_uv_weakened(state)
	uv_weakened = state
	refresh_uv_weakness()

/// Apply or take back the weakening so it only holds while both the light and Fortitude are on.
/datum/action/cooldown/bloodsucker/fortitude/proc/refresh_uv_weakness()
	var/mob/living/carbon/human/applied_to = uv_weakened_mob?.resolve()
	var/should_apply = uv_weakened && active && ishuman(owner) && fortitude_resist && fortitude_resist < 1
	if(uv_weakened_mob && (!should_apply || applied_to != owner))
		if(applied_to)
			MODIFY_PHYSIOLOGY(applied_to, BRUTE, 1 / uv_brute_factor)
			MODIFY_PHYSIOLOGY(applied_to, STAMINA, 1 / uv_brute_factor)
			MODIFY_PHYSIOLOGY(applied_to, BURN, 1 / uv_burn_factor)
		uv_weakened_mob = null
		uv_brute_factor = 1
		uv_burn_factor = 1
	if(!should_apply || uv_weakened_mob)
		return
	var/mob/living/carbon/human/user = owner
	var/burn_resist = GetBurnResist()
	uv_brute_factor = (1 - (1 - fortitude_resist) * UV_FORTITUDE_KEPT) / fortitude_resist
	uv_burn_factor = (1 - (1 - burn_resist) * UV_FORTITUDE_KEPT) / burn_resist
	MODIFY_PHYSIOLOGY(user, BRUTE, uv_brute_factor)
	MODIFY_PHYSIOLOGY(user, STAMINA, uv_brute_factor)
	MODIFY_PHYSIOLOGY(user, BURN, uv_burn_factor)
	uv_weakened_mob = WEAKREF(user)

/datum/action/cooldown/bloodsucker/fortitude/ActivatePower(atom/target)
	. = ..()
	refresh_uv_weakness()

/datum/action/cooldown/bloodsucker/fortitude/DeactivatePower(deactivate_flags)
	. = ..()
	refresh_uv_weakness()
