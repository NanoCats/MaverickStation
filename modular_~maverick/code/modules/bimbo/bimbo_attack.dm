/**
 * Pink attacks: like an asthma attack, only pinker.
 *
 * Hardcore holders get one now and then. It builds, peaks with you holding on to something
 * while it rolls through you, and ebbs. Taking real damage stops one from starting, and pauses one that is running.
 */
/datum/component/bimbo/proc/try_pink_attack()
	var/mob/living/carbon/human/holder = parent
	if(!COOLDOWN_FINISHED(src, attack_cooldown) || is_suspended() || holder.stat != STABLE)
		return
	if(holder.has_status_effect(/datum/status_effect/bimbo_attack))
		return
	// on_life runs this about every 10 seconds
	if(!prob(100 * (10 SECONDS) / (BIMBO_ATTACK_AVERAGE_GAP - BIMBO_ATTACK_MIN_GAP)))
		return
	COOLDOWN_START(src, attack_cooldown, BIMBO_ATTACK_MIN_GAP)
	holder.apply_status_effect(/datum/status_effect/bimbo_attack)

/datum/status_effect/bimbo_attack
	id = "bimbo_attack"
	duration = BIMBO_ATTACK_DURATION
	status_type = STATUS_EFFECT_UNIQUE
	tick_interval = 5 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/bimbo_attack
	/// Ticks so far. The third one is the peak.
	var/ticks = 0

/atom/movable/screen/alert/status_effect/bimbo_attack
	name = "Pink Attack"
	desc = "Oh no. Here it comes again..."
	icon = 'modular_~maverick/icons/hud/bimbo_alert.dmi'
	icon_state = "bimbo_heat"

/datum/status_effect/bimbo_attack/on_apply()
	owner.visible_message(
		span_userlove("[owner] suddenly flushes bright pink."),
		span_userlove(pick(
			"Oh no. Not now. That tingle's back.",
			"Your heartbeat goes thick and pink. Here it comes.",
			"Uh oh. You know that feeling. Everybody act normal.",
		)),
	)
	owner.add_movespeed_modifier(/datum/movespeed_modifier/bimbo_attack)
	return TRUE

/datum/status_effect/bimbo_attack/on_remove()
	owner.remove_movespeed_modifier(/datum/movespeed_modifier/bimbo_attack)
	to_chat(owner, span_userlove(pick(
		"It ebbs. You're still pink. You're always still pink.",
		"The wave passes, leaving you giggly, flushed and a little dumber than before. Probably.",
	)))

/datum/status_effect/bimbo_attack/tick(seconds_between_ticks)
	var/datum/component/bimbo/bimbo = owner.GetComponent(/datum/component/bimbo)
	if(!bimbo || bimbo.is_suspended())
		return
	ticks++
	var/mob/living/carbon/human/human_owner = owner
	if(istype(human_owner))
		human_owner.adjust_arousal(BIMBO_ONSET_AROUSAL / 2)
	if(ticks == 3)
		owner.visible_message(
			span_userlove("[owner] stops short, flushed pink and breathing hard."),
			span_userlove("You have to stop and hold on to something while it rolls through you."),
		)
		owner.Immobilize(3 SECONDS)
		owner.emote("lewdmoan")
		bimbo.interrupt_long_actions()
		return
	to_chat(owner, span_userlove(pick(
		"A hot flush rolls up from your belly and makes your knees wobble.",
		"Your hips rock once, all by themselves.",
		"Something between your legs feels warm. Your knees shudder.",
		"Your lips throb, glossy and heavy.",
		"Every thought you had goes fizzy and floats away.",
	)))
	if(prob(50))
		owner.emote("giggle")

/datum/movespeed_modifier/bimbo_attack
	multiplicative_slowdown = 0.5
