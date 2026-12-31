// Shared antimagic rules for Maverick (audit of Dec 30 2026).
// Leadership's test: if any reasonable person watching would say "that's magic", antimagic affects it.
//
// Two sides, one rule each:
// - Victim protection: the target's can_block_magic() (TG). Null rods, holy water, TRAIT_ANTIMAGIC, the Iconoclast slug.
// - Caster inhibition: magic_inhibited() below. Today that is TRAIT_MANSUS_INHIBITION, which the irreality collar
//   (Bubber) and the FLUX Iconoclast slug both apply. Anything new that should cut a caster off from magic gives that trait.
// Every check in this folder goes through these two, so a new source of either only needs to hook in once.
//
// Per antagonist: vampire_antimagic.dm, cult_antimagic.dm, heretic_antimagic.dm. Spells (wizard, heretic, cult spells,
// chaplain, psychic powers) are handled here by school.

/// TRUE if something cuts this mob off from casting magic.
/mob/proc/magic_inhibited()
	return HAS_TRAIT(src, TRAIT_MANSUS_INHIBITION)

/datum/action/cooldown/spell
	/// TRUE if an onlooker would call this spell magic. null means decide by school.
	var/visible_magic = null

/// Spells are magic unless they have no school (mob and tech abilities that happen to use the spell datum) or are mime routines.
/datum/action/cooldown/spell/proc/is_visible_magic()
	if(!isnull(visible_magic))
		return visible_magic
	return school != SCHOOL_UNSET && school != SCHOOL_MIME

/// Heretic and cult spells skip victim antimagic in many places upstream. These schools get a shared check.
/datum/action/cooldown/spell/proc/checks_victim_antimagic()
	return antimagic_flags != NONE && (school == SCHOOL_FORBIDDEN || school == SCHOOL_SANGUINE)

/datum/action/cooldown/spell/can_cast_spell(feedback = TRUE)
	if(owner && is_visible_magic() && owner.magic_inhibited())
		if(feedback)
			owner.balloon_alert(owner, "inhibited! can't cast!")
		return FALSE
	return ..()

/// The ghost cafe "return" button is an out of character tool, not magic.
/datum/action/cooldown/spell/return_back
	visible_magic = FALSE

/datum/action/cooldown/spell/pointed/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	if(!checks_victim_antimagic() || !isliving(cast_on) || cast_on == owner)
		return
	var/mob/living/victim = cast_on
	if(victim.can_block_magic(antimagic_flags))
		owner.balloon_alert(owner, "no effect!")
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/aoe/get_things_to_cast_on(atom/center)
	. = ..()
	if(!checks_victim_antimagic())
		return
	var/list/things = .
	for(var/mob/living/victim in things.Copy())
		if(victim.can_block_magic(antimagic_flags))
			things -= victim

/datum/action/cooldown/spell/cone/do_mob_cone_effect(mob/living/target_mob, atom/caster, level)
	if(checks_victim_antimagic() && target_mob != caster && target_mob.can_block_magic(antimagic_flags))
		return
	return ..()
