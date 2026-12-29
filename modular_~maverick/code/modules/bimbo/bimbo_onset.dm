/**
 * The hardcore onset: a werewolf transformation, but pink and a lot sillier.
 *
 * The holder knows exactly what is coming, and that it has happened before. Some stages have a few versions,
 * so a hardcore quirk character does not read the same lines every round.
 * The body changes happen on the matching line, and the people nearby see them happen, clothes or no clothes.
 * Twelve stages, then the reality overwrite. From a hardcore quirk spawn, the blackout lands at one minute.
 *
 * A pink glow builds on the holder the whole way through (bimbo_onset_glow.dm).
 * The lewd lines only go to the holder. Hardcore needs the bimbo quirk (an ERP quirk) or the bimbofication pref.
 */
/datum/component/bimbo
	/// Set while the hardcore onset runs. Gradual growth waits, since the onset grows the body on cue.
	var/transforming = FALSE
	/// Time between onset stages. A var so tests can run it fast.
	var/onset_step = BIMBO_HARDCORE_ONSET_STEP

/// Keep the stage cues local and respect each listener's preferences.
/datum/component/bimbo/proc/play_onset_cue(cue)
	var/turf/origin = get_turf(parent)
	if(!origin || CONFIG_GET(flag/disable_erp_preferences))
		return
	for(var/mob/listener in get_hearers_in_view(4, origin))
		if(!listener.client?.prefs || !listener.mob_consents(/datum/preference/toggle/master_erp_preferences))
			continue
		if(!listener.mob_consents(/datum/preference/toggle/erp/bimbofication) || !listener.mob_consents(/datum/preference/toggle/erp/sounds))
			continue
		listener.playsound_local(origin, cue, 24, FALSE, max_distance = 4, use_reverb = FALSE)

/datum/component/bimbo/proc/hardcore_onset_step(stage)
	var/mob/living/carbon/human/holder = parent
	if(holder.stat == DEAD)
		transforming = FALSE
		stop_onset_glow()
		return
	if(stage < 12)
		update_onset_glow(stage)
	else
		flare_onset_glow()
	var/obj/item/clothing/under/uniform = holder.w_uniform
	switch(stage)
		if(1)
			to_chat(holder, span_userlove(pick(
				"Oh no. You know that tingle.",
				"A warm, fizzy feeling starts at the back of your skull. Not again. Not right now.",
			)))
			holder.emote("shiver")
		if(2)
			to_chat(holder, span_userlove("It's in your chest, in your ass, and low between your legs, all at once, a hot tingling with no business being in any one of those places, let alone all three."))
			holder.adjust_jitter_up_to(4 SECONDS, 10 SECONDS)
		if(3)
			if(uniform)
				holder.visible_message(
					span_notice("[holder]'s [uniform.name] creaks at the seams."),
					span_userlove("Your [uniform.name] pinches in places it really shouldn't. You know exactly what that means."),
				)
			else
				holder.visible_message(
					span_notice("Goosebumps rush across [holder]'s bare skin."),
					span_userlove("Your skin tingles, every inch of it, like it's getting ready for something."),
				)
			holder.emote("gasp")
		if(4)
			onset_chest_stage(uniform)
		if(5)
			onset_rear_stage(uniform)
		if(6)
			holder.visible_message(
				span_userlove("[holder] blushes, hot all the way down [holder.p_their()] neck."),
				span_userlove(pick(
					"You blush, hot all the way down your neck, and the heat doesn't stop at your face. It sinks. You get a sticky feeling in your crotch, and your thighs press together on reflex.",
					"Something between your legs feels warm. Your knees shudder.",
				)),
			)
			holder.adjust_arousal(BIMBO_ONSET_AROUSAL)
		if(7)
			to_chat(holder, span_userlove(pick(
				"It feels good. That's the worst part. It feels really good, and some part of you has clearly already decided to enjoy this.",
				"You make a noise you'd be embarrassed by, if you had any room left over for embarrassment.",
				"Your hips rock once, all by themselves.",
			)))
			holder.emote("lewdmoan")
			holder.adjust_arousal(BIMBO_ONSET_AROUSAL)
		if(8)
			to_chat(holder, span_userlove(pick(
				"You try to count to ten to calm yourself and lose track around four. By six you've forgotten why you were counting.",
				"You try to remember your job title. It starts with... um. It's, like, right there. It's short and it's pink and then it's gone.",
			)))
		if(9)
			to_chat(holder, span_userlove(pick(
				"A giggle bubbles up out of your chest and gets out before you can catch it, and it is not a small one.",
				"The giggle gets out on its own. Louder than you'd have made it.",
			)))
			holder.emote("giggle")
		if(10)
			if(holder.get_bodypart(BODY_ZONE_HEAD))
				holder.update_lips("lipstick", lipstick_color)
			holder.visible_message(
				span_userlove("[holder]'s lips swell into a huge, glossy pout."),
				span_userlove(pick(
					"Your lips plump and tingle, then keep going: swelling past plump, past pouty, into something soft and heavy and frankly unreasonable. Wet gloss blooms across them and sets, permanently imbued with an unnatural color, and you can taste it. They feel huge, large enough to make speaking a little hard.",
					"Your lips tingle and swell, and a fresh coat of gloss blooms across them. It sets before you can think to lick it off.",
					"Your lips puff into a pout. They're too big, too glossy, and you can feel them distinctly.",
				)),
			)
		if(11)
			holder.visible_message(
				span_notice("[holder]'s lashes thicken and flutter."),
				span_userlove("Your lashes flutter all on their own, long and heavy enough to weigh on your eyes."),
			)
		if(12)
			holder.visible_message(
				span_userlove("[holder] doubles over, shimmering pink!"),
				span_userdanger(pick(
					"You grit your teeth and hold onto one last serious thought. It's... it was... pink. It's all going pink.",
					"You know exactly how this ends. You fight it anyway, because what else is there to do. It never works. It feels better every time, and you keep forgetting that part.",
				)),
			)
			holder.Knockdown(2 SECONDS)
			shake_camera(holder, 2 SECONDS, 1)
			playsound(holder, 'sound/effects/magic.ogg', 40, TRUE)
			addtimer(CALLBACK(src, PROC_REF(finish_hardcore_onset)), onset_step)
			return
	addtimer(CALLBACK(src, PROC_REF(hardcore_onset_step), stage + 1), onset_step)

/**
 * The chest stage. With the gender change pref the body turns female and grows breasts first.
 * Then the breasts grow to the full size floor. Every part checks its own pref.
 */
/datum/component/bimbo/proc/onset_chest_stage(obj/item/clothing/under/uniform)
	var/mob/living/carbon/human/holder = parent
	feminize()
	var/obj/item/organ/genital/breasts/breasts = holder.get_organ_slot(ORGAN_SLOT_BREASTS)
	if(!breasts || !can_grow())
		holder.visible_message(
			span_notice("[holder] shudders from head to toe."),
			span_userlove("Your chest tightens and tingles, and your whole body hums like a limb waking up, everywhere at once."),
		)
		return
	if(grow_to_floor(breasts, BIMBO_BREAST_FLOOR_MAX, instant = TRUE))
		play_onset_cue(pick('modular_~maverick/sound/bimbo/boing1.ogg', 'modular_~maverick/sound/bimbo/boing2.ogg'))
	holder.update_body()
	if(uniform)
		holder.visible_message(
			span_userlove("[holder]'s chest swells, straining against [holder.p_their()] [uniform.name]!"),
			span_userlove(pick(
				"Your chest pushes forward, straining every stitch, and your nipples stiffen and drag against the inside of it. Oh, come ON.",
				"Your chest swells against your top, tight and heavy, stiff nipples dragging on the fabric. You were just getting used to buttons.",
			)),
		)
	else
		holder.visible_message(
			span_userlove("[holder]'s chest swells out, full and heavy!"),
			span_userlove("Your chest swells out, heavy and full, and your nipples stiffen in the open air. Oh, come ON."),
		)

/// The rear stage. Grows the butt to the full size floor, or rolls the hips if there is nothing to grow.
/datum/component/bimbo/proc/onset_rear_stage(obj/item/clothing/under/uniform)
	var/mob/living/carbon/human/holder = parent
	var/obj/item/organ/genital/butt/butt = holder.get_organ_slot(ORGAN_SLOT_BUTT)
	if(!butt || !can_grow())
		holder.visible_message(
			span_notice("[holder]'s hips sway once, all on their own."),
			span_userlove("Your hips rock once, all by themselves."),
		)
		return
	if(grow_to_floor(butt, BIMBO_BUTT_FLOOR_MAX, instant = TRUE))
		play_onset_cue(pick('modular_~maverick/sound/bimbo/bounce1.ogg', 'modular_~maverick/sound/bimbo/bounce2.ogg'))
	holder.update_body()
	if(uniform)
		holder.visible_message(
			span_userlove("[holder]'s rear fills out [holder.p_their()] [uniform.name] with an audible creak."),
			span_userlove("Your ass fills out your [uniform.name]. You can feel the weight, and it's so sudden it makes a sound."),
		)
	else
		holder.visible_message(
			span_userlove("[holder]'s rear fills out, round and heavy, with a soft wobble."),
			span_userlove("Your ass fills out, round and heavy. You can feel the weight, and it's so sudden it makes a sound."),
		)

/**
 * With the gender change pref, the body turns female: gender, body type, and breasts if there were none.
 * set_gender and create_breasts check their own prefs. Returns TRUE if anything changed.
 */
/datum/component/bimbo/proc/feminize()
	var/mob/living/carbon/human/holder = parent
	var/changed = FALSE
	if(holder.gender != FEMALE)
		holder.set_gender(FEMALE)
		changed = (holder.gender == FEMALE)
	if(holder.gender == FEMALE && holder.physique != FEMALE)
		holder.physique = FEMALE
		changed = TRUE
	if(holder.gender == FEMALE && !holder.get_organ_slot(ORGAN_SLOT_BREASTS) && holder.dna?.mutant_bodyparts[ORGAN_SLOT_BREASTS])
		if(succubus_milk().create_breasts(holder, suppress_chat = TRUE))
			changed = TRUE
	if(!changed)
		return FALSE
	holder.update_body()
	holder.update_appearance(UPDATE_OVERLAYS)
	holder.visible_message(
		span_userlove("[holder]'s figure softens and reshapes into a curvier silhouette."),
		span_userlove("Your whole body tingles as your figure softens and curves."),
	)
	return TRUE

/datum/component/bimbo/proc/finish_hardcore_onset()
	transforming = FALSE
	stop_onset_glow()
	var/mob/living/carbon/human/holder = parent
	if(holder.stat == DEAD)
		return
	reality_overwrite()
