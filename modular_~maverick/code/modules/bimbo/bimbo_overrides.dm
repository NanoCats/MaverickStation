// Small overrides of upstream procs for the bimbo component.

/// Bimbos are easy to hypnotize. A mindshield halves the chance, and the bimbo component clears the hypnosis after a while.
/mob/living/carbon/human/hypnosis_vulnerable()
	. = ..()
	if(.)
		return
	var/datum/component/bimbo/bimbo = GetComponent(/datum/component/bimbo)
	if(!bimbo)
		return
	var/chance = bimbo.get_effective_intensity()
	if(HAS_MIND_TRAIT(src, TRAIT_UNCONVERTABLE))
		return prob(chance / 2)
	return chance >= BIMBO_BIMBO_INTENSITY || prob(chance)

/// Let the player finish the paper. Never rewrite shared paper inputs or obscure form fields.
/obj/item/paper/ui_static_data(mob/user)
	. = ..()
	var/datum/component/bimbo/bimbo = user?.GetComponent(/datum/component/bimbo)
	var/word_limit = bimbo?.get_reading_limit()
	if(!word_limit || !COOLDOWN_FINISHED(bimbo, reading_cooldown))
		return
	var/list/static_data = .
	for(var/list/text_input as anything in static_data[LIST_PAPER_RAW_TEXT_INPUT])
		word_limit -= length(splittext(text_input[LIST_PAPER_RAW_TEXT], " "))
		if(word_limit < 0)
			COOLDOWN_START(bimbo, reading_cooldown, 1 MINUTES)
			to_chat(user, span_userlove(pick("You read the same line three times. Okay, finger on the page this time.", "You recognize every single word. It's putting them together that's taking a minute.", "You've been tracing the little loops in the signature. Back to the top.")))
			break

/datum/component/bimbo
	COOLDOWN_DECLARE(reading_cooldown)
