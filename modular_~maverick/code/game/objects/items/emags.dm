/*
 * Emag your own arm implants.
 *
 * Using an emag in hand tries it on every arm implant you have, the same as
 * swiping it on an implant that was cut out of you. If no implant takes it,
 * the card falls back to the upstream behaviour and you show it to people.
 *
 * Doorjacks and the battlecruiser card are left out on purpose: they only work
 * on airlocks and the communications console, so they would only spit out an
 * error. The fake Donk Co. emag is a different type and is not touched here.
 */

/obj/item/card/emag/attack_self(mob/user)
	if(!iscarbon(user) || istype(src, /obj/item/card/emag/doorjack) || istype(src, /obj/item/card/emag/battlecruiser))
		return ..()
	if(!emag_own_implants(user))
		return ..()
	add_fingerprint(user)

/// Tries the card on the user's arm implants. Returns TRUE if any implant took it.
/obj/item/card/emag/proc/emag_own_implants(mob/living/carbon/user)
	var/list/obj/item/organ/cyberimp/arm/candidates = list()
	for(var/obj/item/organ/cyberimp/arm/implant in user.organs)
		if(implant.obj_flags & EMAGGED)
			continue
		candidates += implant
	if(!length(candidates))
		return FALSE

	// One check per use, like one swipe. Charge based cards spend one charge here.
	if(!can_emag(candidates[1], user))
		return FALSE

	var/emagged_any = FALSE
	for(var/obj/item/organ/cyberimp/arm/implant as anything in candidates)
		log_combat(user, implant, "attempted to emag")
		if(!implant.emag_act(user, src))
			continue
		SSblackbox.record_feedback("tally", "atom_emagged", 1, implant.type)
		emagged_any = TRUE

	if(emagged_any)
		user.visible_message(
			span_warning("[user] runs [src] along [user.p_their()] arm. Something inside it clicks."),
			span_notice("You run [src] along your arm and override your implant's safeties."),
		)
		playsound(user, SFX_SPARKS, 50, TRUE, SILENCED_SOUND_EXTRARANGE)
	return emagged_any
