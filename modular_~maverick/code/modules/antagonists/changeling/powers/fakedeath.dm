/**
 * Reviving Stasis with revival fatigue.
 *
 * Every self revive adds a stack of fatigue, and each stack makes the next stasis LING_REVIVAL_FATIGUE_MULTIPLIER times
 * longer. Entering stasis empties the organic capacitor. Reviving grants Adrenal Surge.
 * The meters themselves live on the changeling datum (changeling_attrition.dm).
 */
/datum/action/changeling/fakedeath
	fakedeath_duration = LING_STASIS_BASE_DURATION
	/// How long the stasis we last entered takes, fatigue included. Read by sting_action for its message.
	var/last_stasis_duration = 0

/datum/action/changeling/fakedeath/enable_fakedeath(mob/living/changeling, duration_modifier = 1)
	var/datum/antagonist/changeling/ling = IS_CHANGELING(changeling)
	var/fatigue_modifier = ling ? ling.revival_fatigue_multiplier() : 1
	. = ..(changeling, duration_modifier * fatigue_modifier)
	if(!. || !ling)
		return
	ling.drain_organic_capacitor()
	last_stasis_duration = fakedeath_duration * duration_modifier * fatigue_modifier

/datum/action/changeling/fakedeath/sting_action(mob/living/user)
	var/entering_stasis = !revive_ready
	. = ..()
	if(!. || !entering_stasis)
		return
	var/datum/antagonist/changeling/ling = IS_CHANGELING(user)
	var/stasis_time = DisplayTimeText(last_stasis_duration)
	if(ling?.revival_fatigue_stacks)
		to_chat(user, span_changeling("Our body is fatigued from [ling.revival_fatigue_stacks] recent revival\s. This stasis will take [stasis_time]."))
	else
		to_chat(user, span_changeling("This stasis will take [stasis_time]."))

/datum/action/changeling/fakedeath/revive(mob/living/carbon/user)
	var/was_in_stasis = istype(user) && HAS_TRAIT_FROM(user, TRAIT_DEATHCOMA, CHANGELING_TRAIT)
	..()
	if(!was_in_stasis || QDELETED(user) || HAS_TRAIT_FROM(user, TRAIT_DEATHCOMA, CHANGELING_TRAIT))
		return
	var/datum/antagonist/changeling/ling = IS_CHANGELING(user)
	if(!ling)
		return
	ling.add_revival_fatigue()
	user.apply_status_effect(/datum/status_effect/changeling_adrenal_surge)
	to_chat(user, span_changeling("Revival fatigue: [ling.revival_fatigue_stacks]. Our next stasis will take [DisplayTimeText(fakedeath_duration * ling.revival_fatigue_multiplier())]."))

/datum/action/changeling/fakedeath/update_button_name(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	if(revive_ready || !owner)
		return
	var/datum/antagonist/changeling/ling = IS_CHANGELING(owner)
	if(!ling?.revival_fatigue_stacks)
		return
	button.desc = "[button.desc] Revival fatigue: [ling.revival_fatigue_stacks] (stasis takes [DisplayTimeText(fakedeath_duration * ling.revival_fatigue_multiplier())])."
