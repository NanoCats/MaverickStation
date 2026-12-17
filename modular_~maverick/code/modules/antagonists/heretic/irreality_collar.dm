// The irreality collar came with Bubberstation's Acolyte rework. Maverick keeps it for TG's heretic.
// Its Mansus Grasp and ritual blocks lived in Acolyte files that are cut, so they are restored here.
// Spells of SCHOOL_FORBIDDEN are already blocked by the edit in code/modules/spells/spell.dm.

/// A collared heretic can still draw and erase runes, but the grasp does nothing to anyone or anything else.
/datum/action/cooldown/spell/touch/mansus_grasp/can_hit_with_hand(atom/victim, mob/living/caster)
	. = ..()
	if(!.)
		return FALSE
	if(!isturf(victim) && HAS_TRAIT(caster, TRAIT_MANSUS_INHIBITION))
		caster.balloon_alert(caster, "inhibited! can only draw runes!")
		return FALSE
	return TRUE

/// No rituals while collared, ascension included.
/obj/effect/heretic_rune/try_rituals(mob/living/user)
	if(HAS_TRAIT(user, TRAIT_MANSUS_INHIBITION))
		loc.balloon_alert(user, "inhibited! can't perform rituals!")
		return
	return ..()

/obj/item/clothing/neck/antimagic_collar/examine(mob/user)
	var/list/lines = ..()
	for(var/i in 1 to length(lines))
		if(istext(lines[i]))
			lines[i] = replacetext(lines[i], "Acolyte", "heretic")
	return lines

/obj/item/storage/box/antimagic
	desc = "Contains a pair of anti-heretic collars, as well as a key to unlock them with."

/datum/supply_pack/security/antimagic_collar
	desc = "Contains a pair of anti-heretic collars, as well as a key to unlock them with."
