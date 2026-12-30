/**
 * Holds a human's bimbo intensity and runs every effect that comes from it.
 *
 * Intensity is the quirk baseline plus whatever the ray or hexacrocin added on top.
 * Pentacamphor removes the added part. It never touches the baseline.
 * Nothing in here can kill you.
 */
/datum/component/bimbo
	dupe_mode = COMPONENT_DUPE_UNIQUE
	/// Intensity set by the quirk
	var/baseline = 0
	/// Intensity added on top of the baseline by the ray or hexacrocin
	var/bonus = 0
	/// TRUE when the quirk put us here. Quirk holders chose the size floor, so it skips the enlargement pref.
	var/from_quirk = FALSE
	/// Color of the permanent lipstick
	var/lipstick_color = BIMBO_DEFAULT_LIPSTICK_COLOR
	/// Tier we last told the holder about
	var/current_tier = BIMBO_TIER_NONE
	/// world.time until which the post-climax clarity lasts
	var/clarity_until = 0
	/// world.time until which the holder is satisfied and the arousal floor is off. Climax starts it, met needs keep it going.
	var/satiated_until = 0
	/// Start counting only after the first check on a living, opted-in holder.
	var/needs_unmet_since
	/// Counts life ticks so the slow checks only run every few ticks
	var/life_ticks = 0
	COOLDOWN_DECLARE(observation_cooldown)
	COOLDOWN_DECLARE(examine_arousal_cooldown)
	COOLDOWN_DECLARE(examining_arousal_cooldown)
	COOLDOWN_DECLARE(distraction_cooldown)
	/// Limits how often the short attention span drops an action
	COOLDOWN_DECLARE(lose_focus_cooldown)
	/// Limits how often an invasive thought pops up
	COOLDOWN_DECLARE(invasive_thought_cooldown)
	/// The Makeover button, recolors GAGS items. See bimbo_restyle.dm.
	var/datum/action/cooldown/bimbo_restyle/restyle_action

/datum/component/bimbo/Initialize(baseline = 0, from_quirk = FALSE, lipstick_color)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	src.baseline = clamp(baseline, 0, BIMBO_MAX_INTENSITY)
	src.from_quirk = from_quirk
	if(lipstick_color)
		src.lipstick_color = lipstick_color

/datum/component/bimbo/RegisterWithParent()
	ADD_TRAIT(parent, TRAIT_BIMBO, BIMBO_TRAIT_SOURCE)
	RegisterSignal(parent, COMSIG_LIVING_TREAT_MESSAGE, PROC_REF(handle_speech))
	RegisterSignal(parent, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(parent, COMSIG_CARBON_HELP_ACT, PROC_REF(on_helped))
	RegisterSignal(parent, COMSIG_LIVING_LIFE, PROC_REF(on_life))
	RegisterSignal(parent, COMSIG_MOB_EXAMINATE, PROC_REF(on_examinate))
	RegisterSignal(parent, COMSIG_CARBON_GAIN_TRAUMA, PROC_REF(on_gain_trauma))
	RegisterSignal(parent, COMSIG_HUMAN_LEWD_INTERACTION_RECEIVED, PROC_REF(on_lewd_interaction))
	RegisterSignal(parent, COMSIG_TRY_USE_MACHINE, PROC_REF(on_try_use_machine))
	RegisterSignal(parent, COMSIG_MOB_AFTER_APPLY_DAMAGE, PROC_REF(on_damaged))
	restyle_action = new(src)
	restyle_action.Grant(parent)
	refresh(instant = TRUE)

/datum/component/bimbo/UnregisterFromParent()
	var/mob/living/carbon/human/holder = parent
	UnregisterSignal(holder, list(COMSIG_LIVING_TREAT_MESSAGE, COMSIG_ATOM_EXAMINE, COMSIG_CARBON_HELP_ACT, COMSIG_LIVING_LIFE, COMSIG_MOB_EXAMINATE, COMSIG_CARBON_GAIN_TRAUMA, COMSIG_HUMAN_LEWD_INTERACTION_RECEIVED, COMSIG_TRY_USE_MACHINE, COMSIG_MOB_AFTER_APPLY_DAMAGE))
	REMOVE_TRAIT(holder, TRAIT_BIMBO, BIMBO_TRAIT_SOURCE)
	holder.remove_actionspeed_modifier(/datum/actionspeed_modifier/bimbo)
	holder.clear_mood_event("bimbo_fashion")
	holder.clear_mood_event("bimbo_heels")
	holder.clear_mood_event("bimbo_bliss")
	if(hardcore && !QDELETED(holder))
		remove_pink_hud()
	holder.clear_mood_event("bimbo_restless")
	holder.clear_alert(ALERT_BIMBO_HEAT)
	holder.remove_status_effect(/datum/status_effect/bimbo_buttons)
	stop_onset_glow()
	QDEL_NULL(restyle_action)
	var/datum/bank_account/account = SSeconomy.bank_accounts_by_id["[holder.account_id]"]
	if(account)
		account.bimbo_retainer = FALSE

/// Intensity without the arousal state. Tiers come from this so they don't flicker.
/datum/component/bimbo/proc/get_intensity()
	if(hardcore)
		return transforming ? onset_intensity : BIMBO_MAX_INTENSITY
	return clamp(baseline + bonus, 0, BIMBO_MAX_INTENSITY)

/// Intensity after arousal is taken into account. Effect strength comes from this.
/// Arousal above AROUSAL_LOW makes everything a little worse, up to BIMBO_AROUSAL_MAX_MULTIPLIER.
/datum/component/bimbo/proc/get_effective_intensity()
	var/mob/living/carbon/human/holder = parent
	var/multiplier = 1
	if(world.time < clarity_until)
		multiplier = BIMBO_CLARITY_MULTIPLIER
	else if(holder.arousal > AROUSAL_LOW)
		multiplier += (BIMBO_AROUSAL_MAX_MULTIPLIER - 1) * (holder.arousal - AROUSAL_LOW) / (AROUSAL_LIMIT - AROUSAL_LOW)
	return clamp(get_intensity() * multiplier, 0, BIMBO_MAX_INTENSITY)

/datum/component/bimbo/proc/get_tier()
	var/intensity = get_intensity()
	if(intensity >= BIMBO_BUBBLEHEADED_INTENSITY)
		return BIMBO_TIER_BUBBLEHEADED
	if(intensity >= BIMBO_BIMBO_INTENSITY)
		return BIMBO_TIER_BIMBO
	if(intensity >= BIMBO_AIRHEAD_INTENSITY)
		return BIMBO_TIER_AIRHEAD
	if(intensity > 0)
		return BIMBO_TIER_DITZY
	return BIMBO_TIER_NONE

/// Adds or removes ray intensity. Deletes the component when nothing is left.
/datum/component/bimbo/proc/adjust_bonus(amount)
	bonus = clamp(bonus + amount, 0, BIMBO_MAX_INTENSITY - baseline)
	if(!baseline && !bonus && !hardcore)
		qdel(src)
		return
	refresh()

/// Sets the quirk baseline. Deletes the component when nothing is left.
/datum/component/bimbo/proc/set_baseline(new_baseline, quirk_owned)
	baseline = clamp(new_baseline, 0, BIMBO_MAX_INTENSITY)
	from_quirk = quirk_owned
	bonus = min(bonus, BIMBO_MAX_INTENSITY - baseline)
	if(!baseline && !bonus && !hardcore)
		qdel(src)
		return
	refresh(instant = TRUE)

/// Re-applies everything that depends on intensity. instant skips the gradual size growth.
/datum/component/bimbo/proc/refresh(instant = FALSE)
	var/mob/living/carbon/human/holder = parent
	var/new_tier = get_tier()
	if(!transforming && new_tier > current_tier && current_tier != BIMBO_TIER_NONE)
		to_chat(holder, span_purple("Your thoughts go even softer and fuzzier."))
	else if(!transforming && new_tier < current_tier)
		to_chat(holder, span_notice("Your head feels a little clearer."))
	current_tier = new_tier

	holder.add_or_update_variable_actionspeed_modifier(/datum/actionspeed_modifier/bimbo, multiplicative_slowdown = BIMBO_MAX_ACTION_SLOWDOWN * get_intensity() / BIMBO_MAX_INTENSITY)
	if(transforming || !get_intensity())
		return
	enforce_size_floor(instant)
	apply_lipstick()

/datum/component/bimbo/proc/on_life(datum/source, seconds_per_tick, times_fired)
	SIGNAL_HANDLER
	// Emotes and cancelled do_afters can sleep, and a signal handler must not.
	INVOKE_ASYNC(src, PROC_REF(process_life), seconds_per_tick)

/datum/component/bimbo/proc/process_life(seconds_per_tick)
	var/mob/living/carbon/human/holder = parent
	if(holder.stat == DEAD)
		return
	if(check_cure() || transforming)
		return
	check_climax()
	handle_arousal(seconds_per_tick)
	update_heat(seconds_per_tick)
	try_lose_focus()
	try_get_distracted()
	try_invasive_thought()
	handle_cripples()

	life_ticks++
	if(life_ticks % 5)
		return
	enforce_size_floor()
	apply_lipstick()
	update_fashion_mood()
	update_heels_mood()
	update_needs_mood()
	update_bliss()
	if(hardcore)
		hardcore_upkeep()

/// Pentacamphor strips ray intensity. An overdose strips all of it. Returns TRUE if the component was deleted.
/datum/component/bimbo/proc/check_cure()
	if(!bonus || hardcore)
		return FALSE
	var/mob/living/carbon/human/holder = parent
	var/datum/reagent/cure = holder.reagents?.has_reagent(/datum/reagent/drug/aphrodisiac/camphor/pentacamphor)
	if(!istype(cure))
		return FALSE
	if(cure.overdosed)
		bonus = 0
		to_chat(holder, span_notice("Your thoughts settle back into place."))
	else
		bonus = max(bonus - BIMBO_CURE_PER_TICK, 0)
	if(!baseline && !bonus && !hardcore)
		qdel(src)
		return TRUE
	refresh()
	return FALSE

/// Climax gives a short window where everything acts weaker.
/datum/component/bimbo/proc/check_climax()
	if(world.time < clarity_until)
		return
	var/mob/living/carbon/human/holder = parent
	if(!holder.has_status_effect(/datum/status_effect/climax))
		return
	clarity_until = world.time + BIMBO_CLARITY_DURATION
	satiated_until = max(satiated_until, world.time + BIMBO_SATIETY_DURATION)
	to_chat(holder, span_notice("Your head clears up, at least for a little while."))

/// TRUE while any of the holder's needs is met: someone paid attention, they admired themselves, or the outfit is cute.
/datum/component/bimbo/proc/needs_met()
	var/mob/living/carbon/human/holder = parent
	var/datum/mood/mood = holder.mob_mood
	if(!mood)
		return FALSE
	if(mood.mood_events["bimbo_attention"] || mood.mood_events["bimbo_mirror"])
		return TRUE
	var/datum/mood_event/fashion = mood.mood_events["bimbo_fashion"]
	return istype(fashion, /datum/mood_event/bimbo_cute_outfit)

/// Keeps arousal above a floor and slows its natural drain. adjust_arousal checks the ERP pref.
/// While satiated the floor is off, so arousal drains like anyone else's. Met needs stretch that out.
/datum/component/bimbo/proc/handle_arousal(seconds_per_tick)
	if(world.time < clarity_until)
		return
	if(world.time < satiated_until)
		if(needs_met())
			satiated_until = max(satiated_until, world.time + BIMBO_SATIETY_SUSTAIN)
		return
	var/mob/living/carbon/human/holder = parent
	var/fraction = get_intensity() / BIMBO_MAX_INTENSITY
	if(holder.arousal < round(BIMBO_AROUSAL_FLOOR_MAX * fraction))
		holder.adjust_arousal(1 * seconds_per_tick)
	else
		holder.adjust_arousal(0.05 * fraction * seconds_per_tick)

	if(holder.arousal >= AROUSAL_HIGH && SPT_PROB(1, seconds_per_tick))
		to_chat(holder, span_purple(pick("It's sooo hard to think straight like this.", "Everything feels warm and fuzzy and distracting.", "Thinking is for people who aren't this cute.", "Your head is, like, totally empty except for one thing.")))

/// Heat icon and sweat while aroused. A nudge to go take care of it, never a punishment.
/datum/component/bimbo/proc/update_heat(seconds_per_tick)
	var/mob/living/carbon/human/holder = parent
	if(world.time < clarity_until || holder.arousal < AROUSAL_MEDIUM)
		holder.clear_alert(ALERT_BIMBO_HEAT)
		return
	holder.throw_alert(ALERT_BIMBO_HEAT, /atom/movable/screen/alert/bimbo_heat)
	if(SPT_PROB(4, seconds_per_tick))
		holder.emote(pick("shiver", "twitch"))
	if(!SPT_PROB(3, seconds_per_tick))
		return
	var/mutable_appearance/sweat = mutable_appearance('modular_skyrat/master_files/icons/effects/overlay_effects.dmi', "sweatdrop", ABOVE_MOB_LAYER)
	sweat.pixel_x = 10
	sweat.pixel_y = 10
	holder.flick_overlay_static(sweat, 5 SECONDS)
	to_chat(holder, span_purple(pick("You're getting all hot and sweaty.", "A bead of sweat rolls down your neck.", "Is it warm in here, or is it just you?", "Your skin is all flushed and shiny. Everyone can totally tell.", "You squirm in place. It's sooo obvious what you want.")))

/// Long do_afters can get dropped halfway through.
/datum/component/bimbo/proc/try_lose_focus()
	if(is_suspended())
		return
	var/intensity = get_effective_intensity()
	if(intensity < BIMBO_AIRHEAD_INTENSITY || !COOLDOWN_FINISHED(src, lose_focus_cooldown) || !prob(intensity / 50))
		return
	if(!interrupt_long_actions(BIMBO_ATTENTION_SPAN))
		return
	COOLDOWN_START(src, lose_focus_cooldown, BIMBO_LOSE_FOCUS_COOLDOWN)
	to_chat(parent, span_purple(pick("Wait, what was I doing?", "Um... what was this for again?", "You totally lose your train of thought.", "That was, like, way too many steps. Bored now.", "Your hands stop. Your brain left a while ago.", "Ugh, work is for people with smart brains.")))

/// Cancels any do_after of the holder that runs at least min_length. Returns TRUE if one was cancelled.
/datum/component/bimbo/proc/interrupt_long_actions(min_length = 0)
	. = FALSE
	for(var/datum/timed_action/action in SStimed_actions.processing)
		if(action.user != parent)
			continue
		if(action.end_time - action.start_time < min_length)
			continue
		if(action.cancel())
			. = TRUE

/// Shiny things nearby can pull your attention away from whatever you were doing.
/// While aroused, people nearby can too, and it happens twice as often.
/datum/component/bimbo/proc/try_get_distracted()
	if(is_suspended() || !COOLDOWN_FINISHED(src, distraction_cooldown))
		return
	var/intensity = get_effective_intensity()
	if(intensity < BIMBO_AIRHEAD_INTENSITY || !prob(intensity / 20))
		return
	var/mob/living/carbon/human/holder = parent
	var/aroused = holder.arousal >= AROUSAL_MEDIUM
	var/atom/shiny = find_shiny_thing()
	if(aroused && (!shiny || prob(50)))
		shiny = find_eye_candy() || shiny
	if(!shiny)
		return
	COOLDOWN_START(src, distraction_cooldown, aroused ? 30 SECONDS : 1 MINUTES)
	interrupt_long_actions()
	if(ishuman(shiny))
		to_chat(holder, span_purple("You catch yourself staring at [shiny]. Um, what were you doing?"))
		return
	if(istype(shiny, /obj/structure/mirror))
		holder.manual_emote("stops to admire [holder.p_them()]self in \the [shiny].")
		holder.add_mood_event("bimbo_mirror", /datum/mood_event/bimbo_mirror)
	else
		holder.manual_emote("gets distracted by \the [shiny].")
	to_chat(holder, span_purple("Ooh, pretty!"))

/datum/component/bimbo/proc/find_shiny_thing()
	var/static/list/shiny_things = typecacheof(list(
		/obj/item/clothing/gloves/ring,
		/obj/item/clothing/neck/necklace/dope,
		/obj/item/clothing/under/dress,
		/obj/item/lipstick,
		/obj/item/toy/plush,
		/obj/structure/mirror,
	))
	for(var/atom/movable/thing in view(BIMBO_SHINY_RANGE, parent))
		if(is_type_in_typecache(thing, shiny_things))
			return thing
	return null

/// Someone nearby worth staring at.
/datum/component/bimbo/proc/find_eye_candy()
	var/mob/living/carbon/human/holder = parent
	for(var/mob/living/carbon/human/other in view(3, parent))
		if(other != parent && !other.stat && bimbo_attracted_to(holder.client?.prefs?.read_preference(/datum/preference/choiced/attraction) || "Unset", bimbo_gender_class(holder), bimbo_gender_class(other)))
			return other
	return null

/datum/component/bimbo/proc/on_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/holder = parent
	switch(get_tier())
		if(BIMBO_TIER_DITZY)
			examine_list += span_userlove("[holder.p_They()] [holder.p_have()] a cute, dreamy look about [holder.p_them()].")
		if(BIMBO_TIER_AIRHEAD)
			examine_list += span_userlove("[holder.p_They()] [holder.p_have()] a sweet, carefree smile.")
		if(BIMBO_TIER_BIMBO)
			examine_list += span_userlove("[holder.p_They()] look[holder.p_s()] bubbly, glossy and happily distracted.")
		if(BIMBO_TIER_BUBBLEHEADED)
			examine_list += span_userlove("[holder.p_They()] positively glow[holder.p_es()] with ditzy, giggly charm.")

	if(hardcore && !transforming && bimbo_quirk_allowed(user?.client?.prefs) && !(holder.obscured_slots & HIDEFACIALHAIR) && holder.lip_style)
		examine_list += span_userlove("A flawless coat of gloss catches the light on [holder.p_their()] full lips.")
	if(user == holder || !ishuman(user))
		return
	if(!COOLDOWN_FINISHED(src, examine_arousal_cooldown) || !has_exposed_genitals())
		return
	COOLDOWN_START(src, examine_arousal_cooldown, 10 SECONDS)
	if(holder.adjust_arousal(BIMBO_EXAMINE_AROUSAL))
		to_chat(holder, span_purple("You feel someone's eyes on you, and you kind of like it."))

/// Looking at lewd things gets you going.
/datum/component/bimbo/proc/on_examinate(datum/source, atom/target)
	SIGNAL_HANDLER
	var/static/list/lewd_items
	if(!lewd_items)
		lewd_items = typecacheof(GLOB.erp_items)
	if(!transforming && !is_suspended() && get_intensity() >= BIMBO_AIRHEAD_INTENSITY && COOLDOWN_FINISHED(src, observation_cooldown))
		notice_detail(target)
	if(target == parent || !COOLDOWN_FINISHED(src, examining_arousal_cooldown))
		return
	var/arousing = is_type_in_typecache(target, lewd_items)
	if(!arousing && ishuman(target))
		arousing = has_exposed_genitals(target)
	if(!arousing)
		return
	COOLDOWN_START(src, examining_arousal_cooldown, 15 SECONDS)
	var/mob/living/carbon/human/holder = parent
	holder.adjust_arousal(BIMBO_EXAMINING_AROUSAL)

/datum/component/bimbo/proc/has_exposed_genitals(mob/living/carbon/human/who = parent)
	for(var/obj/item/organ/genital/genital in who.organs)
		if(istype(genital, /obj/item/organ/genital/belly))
			continue
		if(genital.is_exposed())
			return TRUE
	return FALSE

/datum/component/bimbo/proc/on_helped(datum/source, mob/living/helper)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/holder = parent
	holder.add_mood_event("bimbo_attention", /datum/mood_event/bimbo_attention)

/// Lewd interactions that use your body leave you weak at the knees. Ported in spirit from VENUS Station.
/datum/component/bimbo/proc/on_lewd_interaction(datum/source, mob/living/carbon/human/user, datum/interaction/interaction)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/holder = parent
	if(user == holder || !length(interaction.target_required_parts))
		return
	var/stamina = BIMBO_LEWD_STAMINA_MAX * get_effective_intensity() / BIMBO_MAX_INTENSITY
	if(has_synergy(/datum/quirk/masochism))
		stamina /= 2
	holder.adjust_stamina_loss(stamina)
	if(!prob(15))
		return
	if(holder.has_status_effect(/datum/status_effect/incapacitating/stamcrit))
		to_chat(holder, span_purple("It feels too good..."))
	else
		to_chat(holder, span_purple("You feel so helpless..."))

/// Mindshields do not keep hypnosis out of a bimbo, but they do clear it after a while.
/datum/component/bimbo/proc/on_gain_trauma(datum/source, datum/brain_trauma/trauma, resilience)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/holder = parent
	if(!istype(trauma, /datum/brain_trauma/hypnosis) || !HAS_MIND_TRAIT(holder, TRAIT_UNCONVERTABLE))
		return
	addtimer(CALLBACK(src, PROC_REF(shake_off_hypnosis)), BIMBO_MINDSHIELD_SHAKE_OFF, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/component/bimbo/proc/shake_off_hypnosis()
	var/mob/living/carbon/human/holder = parent
	if(!HAS_MIND_TRAIT(holder, TRAIT_UNCONVERTABLE) || !holder.has_trauma_type(/datum/brain_trauma/hypnosis))
		return
	holder.cure_trauma_type(/datum/brain_trauma/hypnosis, TRAUMA_RESILIENCE_SURGERY)
	to_chat(holder, span_notice("Your mindshield implant hums, and the voice in your head finally fades."))

/// Quirks that dovetail with Bimbo. Each one softens a downside a little.
/datum/component/bimbo/proc/has_synergy(quirk_type)
	var/mob/living/carbon/human/holder = parent
	return holder.has_quirk(quirk_type)

/atom/movable/screen/alert/bimbo_heat
	name = "Hot and Bothered"
	desc = "You're all warm and flustered, and it's making it really hard to think. Maybe you should take care of that."
	icon = 'modular_~maverick/icons/hud/bimbo_alert.dmi'
	icon_state = "bimbo_heat"

/datum/actionspeed_modifier/bimbo
	variable = TRUE

/// Lewd thoughts that pop into your head now and then, from the old hexacrocin overdose. Only with ERP on.
/datum/component/bimbo/proc/try_invasive_thought()
	var/mob/living/carbon/human/holder = parent
	if(!COOLDOWN_FINISHED(src, invasive_thought_cooldown) || world.time < clarity_until)
		return
	if(!holder.mob_consents(/datum/preference/toggle/erp))
		return
	var/intensity = get_effective_intensity()
	if(intensity < BIMBO_AIRHEAD_INTENSITY || !prob(intensity / 20))
		return
	COOLDOWN_START(src, invasive_thought_cooldown, BIMBO_INVASIVE_THOUGHT_COOLDOWN)
	var/static/list/mild_thoughts = list(
		"You feel a bit hot.",
		"Your mind keeps wandering somewhere naughty.",
		"You feel totally in the mood.",
		"Someone cute would really make your day right now.",
		"You wonder if anyone's checking you out. You kinda hope so.",
		"Your outfit could totally be shorter. Just saying.",
		"You catch yourself arching your back for no reason. Oops.",
		"Being stared at feels sooo nice. Is someone staring? Please?",
		"You forgot what you were thinking about, but it was probably about being touched.",
		"You're, like, really pretty. Somebody should tell you. Out loud. A lot.",
	)
	var/static/list/strong_thoughts = list(
		"You could charge admission for a view like this.",
		"You're trying to remember the combination to your locker. All you've got is somebody's phone number.",
		"You'd kill for a full-length mirror. And, like, five uninterrupted minutes.",
		"You catch yourself practising your autograph. The little heart stays.",
		"You know exactly how to make an entrance. It's remembering what you came in for that takes work.",
		"You wonder if you could claim a new pair of heels as a business expense.",
		"You like the idea of being someone's type. You like the idea of being everybody's type even better.",
	)
	to_chat(holder, span_userlove(pick(holder.arousal >= AROUSAL_MEDIUM ? strong_thoughts : mild_thoughts)))

/// Private, rate-limited thoughts on deliberate examination. No extra life-tick search.
/datum/component/bimbo/proc/notice_detail(atom/target)
	var/mob/living/carbon/human/holder = parent
	var/thought
	if(target == holder && hardcore)
		thought = pick("You check your reflection in the nearest shiny surface. Still got it.", "You put a hand on one hip without thinking. It's practically your signature.")
		for(var/obj/item/organ/genital/part in holder.organs)
			if(HAS_TRAIT(part, "bimbo_contour"))
				thought = pick("Worth every credit.", "You still have the clinic's number somewhere. Just in case.", "You're pretty sure they're still under warranty.")
				break
	else if(istype(target, /obj/structure/mirror))
		thought = pick("A little tilt of the chin. There you are.", "You try your serious work face. Cute.")
		holder.add_mood_event("bimbo_mirror", /datum/mood_event/bimbo_mirror)
	else if(istype(target, /obj/item/camera))
		thought = "You turn just enough to give them your good side. Both sides are your good side."
	else if(istype(target, /obj/item/lipstick))
		thought = "You could pick that shade out of a lineup at fifty paces."
	else if(istype(target, /obj/item/clothing/shoes/high_heels))
		thought = "You can already hear the click those would make on the tiles."
	else if(istype(target, /obj/item/clothing/under/dress))
		thought = pick("You mentally rearrange your entire wardrobe around that dress.", "Oh, you have the perfect shoes for that.")
	else if(istype(target, /obj/item/card/id/advanced) && hardcore)
		var/obj/item/card/id/advanced/card = target
		if(card.registered_name == holder.real_name && card.assignment == BIMBO_ID_ASSIGNMENT)
			thought = "Best ID photo on the station. Six takes, and you went with the first."
	else if(ishuman(target) && HAS_TRAIT(target, TRAIT_BIMBO))
		thought = "You recognize that smile. You two are going to get along."
	if(thought)
		COOLDOWN_START(src, observation_cooldown, 45 SECONDS)
		to_chat(holder, span_userlove(thought))

/// A narrow exception for trying to comprehend a spent rift. Grants no mindshield trait.
/datum/component/bimbo/proc/baffles_rift()
	return get_intensity() >= BIMBO_BUBBLEHEADED_INTENSITY
