// Heretic (TG code, code/modules/antagonists/heretic/) gaps under the shared antimagic rules.
// Most heretic spells are already stopped by caster inhibition (school FORBIDDEN) and by victim checks in
// magic_inhibition.dm. These are the effects that are not spells.

/// Star marks (Cosmic Expansion, Star Blast and friends) do not land on someone protected from magic.
/datum/status_effect/star_mark/on_apply()
	if(owner.can_block_magic(MAGIC_RESISTANCE))
		return FALSE
	return ..()

/// A cosmic rune does not drag along a star marked bystander who is protected from magic; their mark burns off.
/obj/effect/cosmic_rune/invoke(mob/living/user)
	for(var/mob/living/person_on_rune in get_turf(src))
		if(person_on_rune != user && person_on_rune.has_status_effect(/datum/status_effect/star_mark) && person_on_rune.can_block_magic(MAGIC_RESISTANCE))
			person_on_rune.remove_status_effect(/datum/status_effect/star_mark)
	return ..()

/// Heretic blades work as plain blades for an inhibited wielder, or against someone protected from magic:
/// no path upgrades on hit, no mark detonation, and no shattering the blade to teleport away.
/obj/item/melee/sickly_blade/proc/magic_fails_against(mob/living/user, atom/target)
	if(user?.magic_inhibited())
		return TRUE
	var/mob/living/victim = target
	return istype(victim) && victim.can_block_magic(MAGIC_RESISTANCE, charge_cost = 0)

/obj/item/melee/sickly_blade/afterattack(atom/target, mob/user, list/modifiers, list/attack_modifiers)
	if(magic_fails_against(user, target))
		return
	return ..()

/obj/item/melee/sickly_blade/ranged_interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(magic_fails_against(user, interacting_with))
		return NONE
	return ..()

/obj/item/melee/sickly_blade/attack_self(mob/user)
	if(user?.magic_inhibited())
		user.balloon_alert(user, "inhibited!")
		return
	return ..()

/// The living heart's tracking pulse is magic.
/datum/action/cooldown/track_target/IsAvailable(feedback = FALSE)
	if(owner?.magic_inhibited())
		if(feedback)
			owner.balloon_alert(owner, "inhibited!")
		return FALSE
	return ..()

/// Opening a void conduit with the blade is magic.
/datum/heretic_knowledge/void_conduit/on_blade_preattack(mob/living/source, atom/target, obj/item/sword)
	if(source?.magic_inhibited())
		return NONE
	return ..()

/// An inhibited heretic cannot perform any ritual on the transmutation rune, summons included. Some rituals skip
/// the parent snowflake check, so this sits on the rune itself and does not depend on each ritual.
/obj/effect/heretic_rune/do_ritual(mob/living/user, datum/heretic_knowledge/ritual)
	if(user?.magic_inhibited())
		loc.balloon_alert(user, "inhibited! can't perform ritual!")
		return FALSE
	return ..()

/// Nothing gets summoned for an inhibited heretic, whatever route asks for it. Summons already out stay.
/datum/heretic_knowledge/summon_ritual_mob(mob/living/user, turf/loc, mob/living/mob_to_summon)
	if(user?.magic_inhibited())
		loc?.balloon_alert(user, "inhibited! can't summon!")
		return FALSE
	return ..()

/// The ghost poll for a summon takes ten seconds. A heretic collared in that time loses the summon, cleaned up the same
/// way as a poll nobody answered. Called from summon_ritual_mob right after the poll.
/datum/heretic_knowledge/proc/cancel_summon_if_inhibited(mob/living/user, mob/living/summoned, turf/loc)
	if(!user?.magic_inhibited())
		return FALSE
	loc?.balloon_alert(user, "inhibited! ritual failed!")
	animate(summoned, 0.5 SECONDS, alpha = 0)
	QDEL_IN(summoned, 0.6 SECONDS)
	return TRUE
