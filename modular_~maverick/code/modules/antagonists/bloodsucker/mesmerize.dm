// Mesmerize (Bubberstation vampire power, modular_zubbers/.../powers/targeted/mesmerize.dm) fixes.
// 1. Vampire eyes see mobs through walls, and the upstream range check used view() from the vampire, so Mesmerize
//    worked through walls and closed doors. Now it needs a clear line with no opaque turf in it, during the whole
//    channel (ContinueActive runs CheckCanTarget every tick) and at completion. Glass does not block it.
// 2. A mindshield implant cuts the trance and its mute and blindness to MESMERIZE_MINDSHIELD_MULT of their length.

/datum/action/cooldown/bloodsucker/targeted/mesmerize
	/// Multiplier on effect lengths for the victim being handled right now.
	var/victim_time_mult = 1

/datum/action/cooldown/bloodsucker/targeted/mesmerize/CheckCanTarget(atom/target_atom)
	. = ..()
	if(!.)
		return
	if(!maverick_has_sightline(owner, target_atom))
		target_ref = null
		owner.balloon_alert(owner, "no line of sight.")
		return FALSE

/datum/action/cooldown/bloodsucker/targeted/mesmerize/proc/victim_mult(mob/living/victim)
	return HAS_TRAIT(victim, TRAIT_MINDSHIELD) ? MESMERIZE_MINDSHIELD_MULT : 1

/datum/action/cooldown/bloodsucker/targeted/mesmerize/get_power_time()
	return ..() * victim_time_mult

/datum/action/cooldown/bloodsucker/targeted/mesmerize/mute_target(mob/living/mesmerized_target)
	var/old_mult = victim_time_mult
	victim_time_mult = victim_mult(mesmerized_target)
	. = ..()
	victim_time_mult = old_mult

/datum/action/cooldown/bloodsucker/targeted/mesmerize/mesmerize_effects(mob/living/user, mob/living/mesmerized_target)
	var/old_mult = victim_time_mult
	victim_time_mult = victim_mult(mesmerized_target)
	. = ..()
	victim_time_mult = old_mult

/datum/action/cooldown/bloodsucker/targeted/mesmerize/combat_mesmerize_effects(mob/living/user, mob/living/mesmerized_target)
	var/old_mult = victim_time_mult
	victim_time_mult = victim_mult(mesmerized_target)
	. = ..()
	victim_time_mult = old_mult
