// Blood cult (TG code, code/modules/antagonists/cult/) under the shared antimagic rules.
// An inhibited cultist cannot use cult actions, blood magic or invoke runes. Shackles and Hallucinations fail on a
// victim protected from magic (stun and conversion already check upstream).

/datum/action/innate/cult
	/// FALSE for cult actions that are menus rather than magic.
	var/inhibitable = TRUE

/datum/action/innate/cult/IsAvailable(feedback = FALSE)
	if(inhibitable && owner?.magic_inhibited())
		if(feedback)
			owner.balloon_alert(owner, "inhibited!")
		return FALSE
	return ..()

/// Passing on the cult master role is a menu, not magic.
/datum/action/innate/cult/master/pass_role
	inhibitable = FALSE

/obj/item/melee/blood_magic/proc/inhibited_user(mob/living/user)
	if(!user?.magic_inhibited())
		return FALSE
	user.balloon_alert(user, "inhibited!")
	return TRUE

/obj/item/melee/blood_magic/attack_self(mob/living/user)
	if(inhibited_user(user))
		return
	return ..()

/obj/item/melee/blood_magic/attack(mob/living/target_mob, mob/living/carbon/user)
	if(inhibited_user(user))
		return
	return ..()

/obj/item/melee/blood_magic/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(inhibited_user(user))
		return ITEM_INTERACT_BLOCKING
	return ..()

/obj/item/melee/blood_magic/shackles/cast_spell(atom/target, mob/living/carbon/user)
	var/mob/living/victim = target
	if(istype(victim) && !IS_CULTIST(victim) && victim.can_block_magic(MAGIC_RESISTANCE|MAGIC_RESISTANCE_HOLY))
		to_chat(user, span_warning("The spell had no effect!"))
		return FALSE
	return ..()

/datum/action/innate/cult/blood_spell/horror/do_ability(mob/living/clicker, mob/living/carbon/human/clicked_on)
	if(clicked_on.can_block_magic(MAGIC_RESISTANCE|MAGIC_RESISTANCE_MIND))
		to_chat(clicker, span_warning("The spell had no effect!"))
		return FALSE
	return ..()

/obj/effect/rune/can_invoke(mob/living/user)
	. = ..()
	var/list/invokers = .
	for(var/mob/living/invoker as anything in invokers.Copy())
		if(invoker.magic_inhibited())
			invokers -= invoker
			if(invoker == user)
				to_chat(user, span_warning("Something cuts you off from the rune!"))
