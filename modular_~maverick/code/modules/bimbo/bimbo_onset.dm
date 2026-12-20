/// The cause stays unexplained. Only the player gets the internal monologue.
/// The glow and countdown are shared with the full smite, which has its own intensity.
/datum/component/bimbo
	/// Set while the hardcore onset runs. Gradual growth waits, since the onset grows the body on cue.
	var/transforming = FALSE
	/// The shift onset reaches full intensity only at blackout. Smite uses its own bonus.
	var/onset_intensity = 0
	/// The next unplayed stage, only while dead.
	var/paused_stage = 0
	/// Time between onset stages. A var so tests can run it fast.
	var/onset_step = BIMBO_HARDCORE_ONSET_STEP

/// Only opted-in listeners in the same room hear the one-shot cues.
/datum/component/bimbo/proc/play_onset_cue(cue)
	var/turf/origin = get_turf(parent)
	if(!origin)
		return
	for(var/mob/listener in get_hearers_in_view(4, origin))
		if(!bimbo_quirk_allowed(listener.client?.prefs) || !listener.mob_consents(/datum/preference/toggle/erp/sounds))
			continue
		listener.playsound_local(origin, cue, 24, FALSE, max_distance = 4, use_reverb = FALSE)

/datum/component/bimbo/proc/hardcore_onset_step(stage)
	var/mob/living/carbon/human/holder = parent
	if(!transforming)
		return
	if(holder.stat == DEAD)
		stop_onset_glow()
		RegisterSignal(holder, COMSIG_LIVING_REVIVE, PROC_REF(resume_onset), override = TRUE)
		paused_stage = stage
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
				"The air tastes faintly of strawberry. You swallow. The taste gets stronger.",
				"You catch yourself smiling. You stop. A second later the corners of your mouth start creeping up again.",
				"A little shiver runs down your back. Another follows exactly the same path, slow enough to count the vertebrae.",
			)))
			holder.emote("shiver")
		if(2)
			to_chat(holder, span_userlove("You ought to get to Medbay. It takes a disturbing amount of effort to hold on to that perfectly sensible thought."))
			holder.adjust_jitter_up_to(4 SECONDS, 10 SECONDS)
		if(3)
			to_chat(holder, span_userlove((uniform ? "You slip a finger inside the collar of your [uniform.name]. It fit just fine a minute ago." : "The air feels cool against your skin. Why are you so warm?")))
			holder.emote("gasp")
		if(4)
			onset_chest_stage()
		if(5)
			onset_rear_stage()
		if(6)
			holder.visible_message(span_notice("[holder] flushes to the tips of [holder.p_their()] ears."), span_userlove("For one awful second you're sure everybody's looking. You sneak a glance around to see if anybody actually is."))
			holder.adjust_arousal(BIMBO_ONSET_AROUSAL)
		if(7)
			to_chat(holder, span_userlove(pick(
				"You try to work out what could possibly have done this. Halfway through the list you catch yourself picking out a dress.",
				"Something is terribly wrong. So why does the thought of having it fixed suddenly seem like such a waste?",
			)))
			holder.adjust_arousal(BIMBO_ONSET_AROUSAL)
		if(8)
			var/job_title = holder.mind?.assigned_role?.title
			to_chat(holder, span_userlove((job_title ? "Name. Rank. <b>[job_title]</b>. See? Easy. Now where did you put your lip gloss?" : "You write your name in the air with one finger. Since when do you finish it with a little heart?")))
		if(9)
			to_chat(holder, span_userlove("You try to explain what's happening. You get as far as taking a breath before a ridiculous little giggle slips out."))
			holder.emote("giggle")
		if(10)
			if(holder.get_bodypart(BODY_ZONE_HEAD))
				holder.update_lips("lipstick", lipstick_color)
				holder.visible_message(span_userlove("[holder] presses [holder.p_their()] lips together, leaving a perfect glossy pout."), span_userlove("Your lips feel fuller. You blot the thick, glossy colour on the back of your hand. Huh. Not a mark."), pref_to_check = /datum/preference/toggle/erp/bimbofication)
		if(11)
			to_chat(holder, span_userlove(pick("You were going to call somebody. Oh, right! You wanted a second opinion on the outfit.", "Okay, focus. You can totally fix this. You just need to remember what you wanted to fix.")))
		if(12)
			holder.visible_message(span_notice("A pink shimmer runs over [holder] from head to toe."), span_userdanger("Everything hits at once. Your knees give. For one brilliant, dizzy second you feel absolutely perfect."))
			holder.Knockdown(2 SECONDS)
			shake_camera(holder, 2 SECONDS, 1)
			addtimer(CALLBACK(src, PROC_REF(finish_hardcore_onset)), onset_step)
			return
	addtimer(CALLBACK(src, PROC_REF(hardcore_onset_step), stage + 1), onset_step)

/// A single size step above the floor, never a reduction. Upkeep uses the ordinary floor.
/proc/bimbo_onset_size(current, minimum, maximum)
	return max(current, min(maximum, current < minimum ? minimum : floor(current) + 1))

/datum/component/bimbo/proc/onset_chest_stage()
	var/mob/living/carbon/human/holder = parent
	var/was_present = !!holder.get_organ_slot(ORGAN_SLOT_BREASTS)
	feminize()
	var/obj/item/organ/genital/breasts/chest = holder.get_organ_slot(ORGAN_SLOT_BREASTS)
	if(!chest || !can_grow())
		to_chat(holder, span_notice("A shiver works its way up your spine."))
		return
	var/previous = chest.genital_size
	var/datum/reagent/drug/aphrodisiac/succubus_milk/milk = succubus_milk()
	var/grew = grow_to_floor(chest, bimbo_onset_size(previous, BIMBO_BREAST_FLOOR_MAX, milk.max_breast_size), instant = TRUE)
	ADD_TRAIT(chest, "bimbo_contour", BIMBO_TRAIT_SOURCE)
	if(grew || !was_present)
		play_onset_cue(pick('modular_~maverick/sound/bimbo/boing1.ogg', 'modular_~maverick/sound/bimbo/boing2.ogg'))
	holder.update_body()
	var/message
	if(!was_present)
		message = "The sudden weight of a pair of breasts tips you forward. Firm, perfectly round implants. Where the hell did those come from?"
	else if(previous >= BIMBO_BREAST_FLOOR_MAX)
		message = "Your breasts lift and firm up, settling into matching curves with the unmistakable feel of implants."
	else
		message = "Your breasts swell into two impossibly neat curves. They feel firm and unmistakably artificial."
	if(grew)
		message = "<i>Bwoing.</i> [message]"
	holder.visible_message(span_userlove("[holder]'s figure takes on a high, conspicuously rounded silhouette."), span_userlove(message), pref_to_check = /datum/preference/toggle/erp/bimbofication)

/// Only create a missing part on a compatible body with explicit permission.
/datum/component/bimbo/proc/add_missing_rear()
	var/mob/living/carbon/human/holder = parent
	var/list/feature = holder.dna?.mutant_bodyparts[ORGAN_SLOT_BUTT]
	if(!islist(feature) || !feature[MUTANT_INDEX_NAME] || CONFIG_GET(flag/disable_lewd_items) || CONFIG_GET(flag/disable_erp_preferences))
		return
	if(!holder.mob_consents(/datum/preference/toggle/allow_genitals) || !holder.mob_consents(/datum/preference/toggle/erp/new_genitalia_growth))
		return
	var/old_name = feature[MUTANT_INDEX_NAME]
	if(old_name == SPRITE_ACCESSORY_NONE)
		feature[MUTANT_INDEX_NAME] = "Pair"
	if(!SSaccessories.sprite_accessories[ORGAN_SLOT_BUTT][feature[MUTANT_INDEX_NAME]])
		feature[MUTANT_INDEX_NAME] = old_name
		return
	var/obj/item/organ/genital/butt/part = new
	part.build_from_dna(holder.dna, ORGAN_SLOT_BUTT)
	part.Insert(holder, FALSE, FALSE)
	if(holder.get_organ_slot(ORGAN_SLOT_BUTT) != part)
		feature[MUTANT_INDEX_NAME] = old_name
		qdel(part)
		return
	return part

/datum/component/bimbo/proc/onset_rear_stage()
	var/mob/living/carbon/human/holder = parent
	var/obj/item/organ/genital/butt/rear = holder.get_organ_slot(ORGAN_SLOT_BUTT)
	var/was_present = !!rear
	if(!rear && can_grow())
		rear = add_missing_rear()
	if(!rear || !can_grow())
		to_chat(holder, span_notice("You shift your weight to steady yourself."))
		return
	var/previous = rear.genital_size
	var/grew = grow_to_floor(rear, bimbo_onset_size(previous, BIMBO_BUTT_FLOOR_MAX, BUTT_MAX_SIZE), instant = TRUE)
	ADD_TRAIT(rear, "bimbo_contour", BIMBO_TRAIT_SOURCE)
	if(grew || !was_present)
		play_onset_cue(pick('modular_~maverick/sound/bimbo/bounce1.ogg', 'modular_~maverick/sound/bimbo/bounce2.ogg'))
	holder.update_body()
	var/message
	if(!was_present)
		message = "Your balance shifts. One glance over your shoulder confirms it. You've acquired a distinctly artificial rear."
	else if(previous >= BIMBO_BUTT_FLOOR_MAX)
		message = "Your rear firms up and lifts into a sculpted curve. You can feel the difference just standing still."
	else
		message = "Your rear rounds out, full and firm as a pair of implants. Your weight settles on one hip."
	if(grew)
		message = "<i>Bwoom.</i> [message]"
	holder.visible_message(span_userlove("[holder] shifts [holder.p_their()] stance as [holder.p_their()] hips round out."), span_userlove(message), pref_to_check = /datum/preference/toggle/erp/bimbofication)

/**
 * With the gender change pref, the body turns female: gender, body type, and breasts if there were none.
 * set_gender and create_breasts check their own prefs. Returns TRUE if anything changed.
 */
/datum/component/bimbo/proc/feminize()
	var/mob/living/carbon/human/holder = parent
	var/changed = FALSE
	if(holder.gender != FEMALE)
		holder.set_gender(FEMALE, silent = TRUE)
		changed = (holder.gender == FEMALE)
	if(holder.gender == FEMALE && holder.physique != FEMALE && holder.mob_consents(/datum/preference/toggle/erp/gender_change))
		holder.physique = FEMALE
		changed = TRUE
	if(!CONFIG_GET(flag/disable_lewd_items) && can_grow() && holder.mob_consents(/datum/preference/toggle/allow_genitals) && !holder.get_organ_slot(ORGAN_SLOT_BREASTS) && holder.dna?.mutant_bodyparts[ORGAN_SLOT_BREASTS])
		if(succubus_milk().create_breasts(holder, suppress_chat = TRUE))
			changed = TRUE
	if(!changed)
		return FALSE
	holder.update_body()
	holder.update_appearance(UPDATE_OVERLAYS)
	return TRUE

/datum/component/bimbo/proc/resume_onset(mob/living/holder)
	SIGNAL_HANDLER
	UnregisterSignal(holder, COMSIG_LIVING_REVIVE)
	if(!transforming || !paused_stage)
		return
	if(paused_stage > 12)
		addtimer(CALLBACK(src, PROC_REF(finish_hardcore_onset)), 1)
	else
		addtimer(CALLBACK(src, PROC_REF(hardcore_onset_step), paused_stage), 1)
	paused_stage = 0

/datum/component/bimbo/proc/finish_hardcore_onset()
	if(!transforming)
		return
	stop_onset_glow()
	var/mob/living/carbon/human/holder = parent
	if(holder.stat == DEAD)
		paused_stage = 13
		RegisterSignal(holder, COMSIG_LIVING_REVIVE, PROC_REF(resume_onset), override = TRUE)
		return
	transforming = FALSE
	if(hardcore)
		remember_identity()
	reality_overwrite()
