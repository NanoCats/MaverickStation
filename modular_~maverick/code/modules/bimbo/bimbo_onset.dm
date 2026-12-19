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
	/// The shift onset reaches full intensity only at blackout. Smite uses its own bonus.
	var/onset_intensity = 0
	/// Time between onset stages. A var so tests can run it fast.
	var/onset_step = BIMBO_HARDCORE_ONSET_STEP

/// Keep the jingle within a few tiles. Use normal hearing, pressure and wall checks.
/datum/component/bimbo/proc/play_onset_cue(cue)
	playsound(parent, cue, 24, FALSE, extrarange = 4 - SOUND_RANGE, ignore_walls = FALSE, use_reverb = FALSE)

/datum/component/bimbo/proc/hardcore_onset_step(stage)
	var/mob/living/carbon/human/holder = parent
	if(holder.stat == DEAD)
		transforming = FALSE
		stop_onset_glow()
		refresh()
		return
	if(hardcore)
		switch(stage)
			if(1)
				onset_intensity = 0
			if(6)
				onset_intensity = BIMBO_AIRHEAD_INTENSITY
			if(8)
				onset_intensity = BIMBO_BIMBO_INTENSITY
			if(10)
				onset_intensity = BIMBO_BUBBLEHEADED_INTENSITY
			if(12)
				onset_intensity = BIMBO_MAX_INTENSITY
		refresh()
	if(stage < 12)
		update_onset_glow(stage)
	else
		flare_onset_glow()
	var/obj/item/clothing/under/uniform = holder.w_uniform
	switch(stage)
		if(1)
			to_chat(holder, span_userlove(pick(
				"Your tongue finds a trace of strawberry on your lips. You scrubbed it off twice on the shuttle. Here we go again.",
				"You know the order by heart. The warmth behind your ears. The shiver. Then about a minute to get somewhere private.",
				"There's a little crescent in your palm where your nails dug in last time. Your fingers curl into it.",
			)))
			play_onset_cue('modular_~maverick/sound/bimbo/tell.ogg')
			holder.emote("shiver")
		if(2)
			to_chat(holder, span_userlove("Two notes. You know there's a third. You bite your tongue before you can hum it."))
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
				span_notice("[holder] flushes all the way to the tips of [holder.p_their()] ears."),
				span_userlove("You can still picture the shuttle ride in. Only now you remember doing your makeup in the dark glass of the window."),
			)
			holder.adjust_arousal(BIMBO_ONSET_AROUSAL)
		if(7)
			to_chat(holder, span_userlove(pick(
				"You know how to slow this down. Feet flat. Shoulders straight. You get as far as shoulders before you start wondering how you'd look in a strapless dress.",
				"For a few seconds you could swear you're back in the interview. Same desk. Same questions. This time they're asking which side photographs better.",
			)))
			holder.emote("shiver")
			holder.adjust_arousal(BIMBO_ONSET_AROUSAL)
		if(8)
			var/job_title = holder.mind?.assigned_role?.title
			if(job_title)
				to_chat(holder, span_userlove("You repeat <b>[job_title]</b> under your breath. That's your job. That's your... oh, that's who you were supposed to meet today!"))
			else
				to_chat(holder, span_userlove("You try to remember what you signed up for. You can picture every loop of your signature. There's a little heart over the last one."))
		if(9)
			to_chat(holder, span_userlove("You hear a familiar giggle. You've heard it at the end of every one of these little spells. This time you feel it start."))
			holder.emote("giggle")
		if(10)
			if(holder.get_bodypart(BODY_ZONE_HEAD))
				holder.update_lips("lipstick", lipstick_color)
			holder.visible_message(
				span_userlove("[holder]'s lips swell into a huge, glossy pout."),
				span_userlove("Strawberry. You press your lips together to spread the gloss evenly. You know the shade. They've been out of it for weeks."),
			)
		if(11)
			holder.visible_message(
				span_notice("[holder]'s lashes thicken and flutter."),
				span_userlove("Your eyes flutter shut. The photographer asks you to tilt your chin. You remember the flash, the little stool, the photo on your very first ID."),
			)
		if(12)
			holder.visible_message(
				span_userlove("[holder] doubles over, shimmering pink!"),
				span_userdanger(pick(
					"There's still time to warn someone. You open your mouth. What comes out is the little laugh you practiced for the camera.",
					"You remember two first days on the station. Just for a second, you get to miss the other one.",
				)),
			)
			holder.Knockdown(2 SECONDS)
			shake_camera(holder, 2 SECONDS, 1)
			play_onset_cue('modular_~maverick/sound/bimbo/tell.ogg')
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
				"There's that first sharp tug at the seams. You draw a shallow breath. The fabric pulls tighter anyway.",
				"You get a finger under your collar just in time. Your chest fills out against the fabric, one heartbeat at a time.",
			)),
		)
	else
		holder.visible_message(
			span_userlove("[holder]'s chest swells out, full and heavy!"),
			span_userlove("The sudden weight in your chest tips you forward. Your shoulders settle back into a posture you remember all too well."),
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
			span_userlove("Your [uniform.name] pulls tight across your hips. You shift your weight and find yourself posing."),
		)
	else
		holder.visible_message(
			span_userlove("[holder]'s rear fills out, round and heavy, with a soft wobble."),
			span_userlove("Your balance shifts again. One foot slides ahead of the other, heel raised. There. That's comfortable."),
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
