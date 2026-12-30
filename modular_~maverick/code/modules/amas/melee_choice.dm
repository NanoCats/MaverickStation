/**
 * What a body picks up to hit someone with. A body skill: crew and NPC antagonists choose the same way.
 *
 * Before snapshot 128 every brain took the heaviest thing anywhere in its kit from force 5 up, even a part buried in a
 * bag in a box, so a wizard with spells to spare beat a medic to death with a power cell. Now a real weapon (an edge or
 * point, a melee weapon, something two-handed, or anything that hits as hard as one) counts at its force. Anything else
 * counts only when it hits harder than our fists. It has to be in reach: on us, in a bag we carry, or lying next to us.
 */

/// Whether a thing is made to fight with, or hits as hard as something that is
/proc/amas_is_real_weapon(obj/item/thing)
	if(thing.get_sharpness() || istype(thing, /obj/item/melee) || thing.GetComponent(/datum/component/two_handed))
		return TRUE
	return thing.force >= AMAS_REAL_WEAPON_FORCE

/// How hard a thing hits in our hands, wielded if it takes two
/datum/amas_brain/proc/swing_force(obj/item/thing)
	var/datum/component/two_handed/two_hands = thing.GetComponent(/datum/component/two_handed)
	return two_hands ? max(thing.force, two_hands.force_wielded) : thing.force

/// How hard our bare fists hit, on average. Nothing for a body without hands.
/datum/amas_brain/proc/fist_damage()
	var/obj/item/bodypart/arm = body.get_active_hand()
	if(isnull(arm))
		return 0
	return (arm.unarmed_damage_low + arm.unarmed_damage_high) / 2

/// Whether we could take a thing into a hand now: on us, in a bag we carry, or lying loose next to us
/datum/amas_brain/proc/within_reach(obj/item/thing)
	if(thing.loc == body)
		return TRUE
	if(isturf(thing.loc))
		return !thing.anchored && body.Adjacent(thing)
	var/obj/item/holder = thing.loc
	return istype(holder) && holder.atom_storage && holder.loc == body

/// What a thing is worth swinging: its force if it is a weapon worth using, 0 if it is not one at all
/datum/amas_brain/proc/melee_value(obj/item/thing)
	if(isgun(thing) || (thing.item_flags & ABSTRACT) || istype(thing, /obj/item/stock_parts) || istype(thing, /obj/item/melee/touch_attack))
		return 0
	if(HAS_TRAIT(thing, TRAIT_NODROP) && !(thing in body.held_items))
		return 0
	if(!within_reach(thing))
		return 0
	var/force = swing_force(thing)
	if(force < AMAS_FIGHT_BACK_MIN_FORCE)
		return 0
	if(amas_is_real_weapon(thing) || force > fist_damage())
		return force
	return 0

/// The best thing in reach to hit someone with, or null when our fists are as good
/datum/amas_brain/proc/best_melee_weapon()
	var/obj/item/best
	var/best_value = 0
	var/list/candidates = body.get_all_contents()
	for(var/obj/item/loose in range(1, body))
		if(isturf(loose.loc))
			candidates += loose
	for(var/obj/item/thing in candidates)
		var/value = melee_value(thing)
		if(value > best_value)
			best = thing
			best_value = value
	return best
