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
