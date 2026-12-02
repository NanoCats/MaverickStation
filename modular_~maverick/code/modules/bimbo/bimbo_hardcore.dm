// Hardcore bimbofication: permanent, absolute, and announced like it means it.
// Ways in: the quirk's Hardcore box, or a third reality overwrite (Bimbonium overdoses, from pulses or pills).

/datum/component/bimbo
	/// Hardcore: intensity is pinned at max for good
	var/hardcore = FALSE
	/// Reality overwrites so far. The third one makes it permanent.
	var/overwrites = 0

/// Counts an overwrite, warns on the second, and makes the third permanent.
/datum/component/bimbo/proc/count_overwrite()
	if(hardcore)
		return
	overwrites++
	var/mob/living/carbon/human/holder = parent
	if(overwrites == BIMBO_HARDCORE_WARNING_OVERWRITES)
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(to_chat), holder, boxed_message(span_userdanger("Something about you feels... loose. Like one more push of pink and you'll stay this way forever. Like, permanently permanently."))), BIMBO_OVERWRITE_KNOCKOUT + 2 SECONDS)
	else if(overwrites >= BIMBO_HARDCORE_OVERWRITES)
		holder.gain_trauma(/datum/brain_trauma/very_special/bimbo_hardcore, TRAUMA_RESILIENCE_ABSOLUTE)

/datum/brain_trauma/very_special/bimbo_hardcore
	name = "Total Bimbofication"
	desc = "The patient's personality has been overwritten by something pink, giggly and very sure of itself. No known treatment."
	scan_desc = "total bimbofication"
	gain_text = ""
	lose_text = span_notice("The pink haze finally lifts. You feel like yourself again.")
	can_gain = TRUE
	random_gain = FALSE
	resilience = TRAUMA_RESILIENCE_ABSOLUTE

/datum/brain_trauma/very_special/bimbo_hardcore/on_gain()
	. = ..()
	var/mob/living/carbon/human/human_owner = owner
	if(!istype(human_owner))
		return
	var/datum/component/bimbo/bimbo = human_owner.GetComponent(/datum/component/bimbo) || human_owner.AddComponent(/datum/component/bimbo)
	if(!bimbo)
		return
	bimbo.hardcore = TRUE
	// The onset grows the body on cue, so hold the gradual growth until it is done
	bimbo.transforming = TRUE
	bimbo.refresh()
	bimbo.hardcore_onset_step(1)

/datum/brain_trauma/very_special/bimbo_hardcore/on_lose(silent)
	var/datum/component/bimbo/bimbo = owner.GetComponent(/datum/component/bimbo)
	if(bimbo)
		bimbo.hardcore = FALSE
		bimbo.refresh()
	return ..()

/**
 * The hardcore onset: a werewolf transformation, but pink and a lot sillier.
 *
 * The holder knows exactly what is coming, and that it has happened before. Each stage has a few versions,
 * so a hardcore quirk character does not read the same lines every round. The body changes happen on the
 * matching line, then the reality overwrite takes them.
 */
/datum/component/bimbo
	/// Set while the hardcore onset runs. Gradual growth waits, since the onset grows the body on cue.
	var/transforming = FALSE

/datum/component/bimbo/proc/hardcore_onset_step(stage)
	var/mob/living/carbon/human/holder = parent
	if(holder.stat == DEAD)
		transforming = FALSE
		return
	switch(stage)
		if(1)
			to_chat(holder, span_userlove(pick(
				"Oh no. Oh no no no. You know that tingle.",
				"A warm, fizzy feeling starts at the back of your skull. Not again. Not right now.",
				"Your ears start ringing with something that sounds a lot like a giggle. Uh oh.",
			)))
			holder.emote("shiver")
		if(2)
			var/obj/item/clothing/under/uniform = holder.w_uniform
			if(uniform)
				holder.visible_message(
					span_notice("[holder]'s [uniform.name] creaks at the seams."),
					span_userlove(pick(
						"Your [uniform.name] suddenly feels two sizes too small. Every seam is complaining.",
						"Your [uniform.name] pinches in places it really shouldn't. You know what that means.",
					)),
				)
			else
				to_chat(holder, span_userlove("Your skin prickles all over, like it's getting ready for something."))
			holder.emote("gasp")
			holder.adjust_jitter_up_to(4 SECONDS, 10 SECONDS)
		if(3)
			onset_body_stage()
			holder.emote("blush")
		if(4)
			to_chat(holder, span_userlove(pick(
				"You try to remember your job title. It starts with... um. It's, like, right there.",
				"Your vocabulary is packing its bags. Every word longer than three syllables waves goodbye.",
				"You try to count to ten and lose track around, like, four.",
			)))
			holder.emote("giggle")
			to_chat(holder, span_userlove("A giggle escapes you. You did NOT tell it to do that."))
		if(5)
			if(holder.get_bodypart(BODY_ZONE_HEAD))
				holder.update_lips("lipstick", lipstick_color)
				holder.visible_message(
					span_userlove("[holder]'s lips swell into a glossy pink pout."),
					span_userlove(pick(
						"Your lips plump up and tingle. Is that... strawberry?",
						"Your lips puff up into a pout you definitely did not practice. Again.",
					)),
				)
			to_chat(holder, span_userlove(pick(
				"Your lashes flutter all on their own, long and heavy.",
				"Your nails itch. You just know they're turning pink.",
			)))
		if(6)
			holder.visible_message(
				span_userlove("[holder] doubles over, shimmering faintly pink!"),
				span_userdanger(pick(
					"You grit your teeth and hold on to one last serious thought. It's... it was... pink. It's all going pink.",
					"You know exactly how this ends. You fight it anyway. You always do. It never works.",
				)),
			)
			holder.Knockdown(2 SECONDS)
			shake_camera(holder, 2 SECONDS, 1)
			playsound(holder, 'sound/effects/magic.ogg', 40, TRUE)
			addtimer(CALLBACK(src, PROC_REF(finish_hardcore_onset)), BIMBO_HARDCORE_ONSET_STEP)
			return
	addtimer(CALLBACK(src, PROC_REF(hardcore_onset_step), stage + 1), BIMBO_HARDCORE_ONSET_STEP)

/// The chest stage. Grows the body to the full size floor at once, with lines to match. Respects the growth pref.
/datum/component/bimbo/proc/onset_body_stage()
	var/mob/living/carbon/human/holder = parent
	if(!can_grow())
		holder.visible_message(
			span_notice("[holder] shudders from head to toe."),
			span_userlove("Your whole body tingles like a limb waking up, everywhere at once."),
		)
		return
	if(holder.get_organ_slot(ORGAN_SLOT_BREASTS))
		holder.visible_message(
			span_userlove("[holder]'s chest swells, straining against [holder.p_their()] clothes!"),
			span_userlove(pick(
				"Your chest swells against your top, tight and heavy. You were just getting used to buttons.",
				"Your chest pushes forward, straining every stitch. Oh, come ON.",
			)),
		)
	else
		holder.visible_message(
			span_userlove("[holder]'s hips round out with a creak of fabric."),
			span_userlove("Your hips push outward, and your walk picks up a sway you never asked for."),
		)
	enforce_size_floor(instant = TRUE)

/datum/component/bimbo/proc/finish_hardcore_onset()
	transforming = FALSE
	var/mob/living/carbon/human/holder = parent
	if(holder.stat == DEAD)
		return
	reality_overwrite()

// LustWish pills: two of them is an overdose.
/obj/item/reagent_containers/applicator/pill/bimbonium
	name = "Bimbonium pill"
	desc = "A glittery pink pill shaped like a pair of lips. LustWish warns not to take more than one."
	icon_state = "pill_happy"
	list_reagents = list(/datum/reagent/drug/aphrodisiac/bimbonium = BIMBONIUM_PILL_DOSE)

/obj/item/reagent_containers/applicator/pill/bimbonium/Initialize(mapload)
	. = ..()
	add_atom_colour(BIMBO_LUSTWISH_PINK, FIXED_COLOUR_PRIORITY)

/obj/item/storage/pill_bottle/bimbonium
	name = "LustWish Bimbonium pills"
	desc = "A pink bottle of pink pills. The label says \"Take ONE. Results may be permanent. Like, totally.\""
	spawn_count = 4
	spawn_type = /obj/item/reagent_containers/applicator/pill/bimbonium

/obj/machinery/vending/dorms/build_inventories(start_empty)
	contraband[/obj/item/storage/pill_bottle/bimbonium] = 2
	return ..()
