// Vampire powers (Bubberstation code, modular_zubbers/.../bloodsucker/powers/) under the shared antimagic rules.
// Powers that look like magic stop while the vampire is inhibited, and drop at once if inhibition lands mid-use.
// Feeding, Fortitude, Brawn, Haste, Lunge, Masquerade and the ghoul powers read as a strong body, not magic, so they stay.
// Mesmerize and Dominate also fail on a victim protected from magic, checked for the whole channel.

/datum/action/cooldown/bloodsucker
	/// TRUE if an onlooker would call this power magic.
	var/visible_magic = FALSE

/datum/action/cooldown/bloodsucker/targeted/mesmerize
	visible_magic = TRUE

/datum/action/cooldown/bloodsucker/cloak
	visible_magic = TRUE

/datum/action/cooldown/bloodsucker/veil
	visible_magic = TRUE

/datum/action/cooldown/bloodsucker/gohome
	visible_magic = TRUE

/datum/action/cooldown/bloodsucker/targeted/trespass
	visible_magic = TRUE

/datum/action/cooldown/bloodsucker/targeted/tremere
	visible_magic = TRUE

/datum/action/cooldown/bloodsucker/can_use(mob/living/carbon/user)
	if(visible_magic && user?.magic_inhibited())
		user.balloon_alert(user, "inhibited!")
		return FALSE
	return ..()

/datum/action/cooldown/bloodsucker/ContinueActive(mob/living/user, mob/living/target)
	if(visible_magic && user?.magic_inhibited())
		return FALSE
	return ..()

/datum/action/cooldown/bloodsucker/targeted/mesmerize/CheckCanTarget(atom/target_atom)
	. = ..()
	if(!.)
		return
	var/mob/living/victim = target_atom
	if(victim.can_block_magic(MAGIC_RESISTANCE|MAGIC_RESISTANCE_MIND, charge_cost = 0))
		target_ref = null
		owner.balloon_alert(owner, "[victim] resists!")
		return FALSE

/// Dominate (Bubberstation, modular_zubbers/.../powers/tremere/dominate.dm) skips the Mesmerize checks when it revives a
/// ghoul or converts an unconscious target. Antimagic still stops that, both when the target is picked and once the
/// six second channel ends, since a protective item can be put on in between.
/datum/action/cooldown/bloodsucker/targeted/mesmerize/dominate/CheckCanTarget(atom/target_atom)
	. = ..()
	if(!.)
		return
	if(ghoulize_blocked(target_atom))
		return FALSE

/datum/action/cooldown/bloodsucker/targeted/mesmerize/dominate/proc/ghoulize_blocked(mob/living/target)
	if(!istype(target) || !target.can_block_magic(MAGIC_RESISTANCE|MAGIC_RESISTANCE_MIND, charge_cost = 0))
		return FALSE
	target_ref = null
	owner?.balloon_alert(owner, "[target] resists!")
	return TRUE
