/**
 * Brainmelted: getting hit by several pulses in a row fries your brain for a while.
 * Total airhead speech, no reading or consoles, giggle fits, a dazed walk and a pink haze.
 * Taking real damage pauses it, like the other bimbo effects.
 */
/datum/status_effect/bimbo_brainmelt
	id = "bimbo_brainmelt"
	duration = BIMBO_BRAINMELT_DURATION
	status_type = STATUS_EFFECT_REFRESH
	tick_interval = 2 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/bimbo_brainmelt

/atom/movable/screen/alert/status_effect/bimbo_brainmelt
	name = "Brainmelted"
	desc = "Your brain is, like, totally fried from that weird beam..."
	icon = 'modular_~maverick/icons/hud/bimbo_alert.dmi'
	icon_state = "bimbo_heat"

/datum/client_colour/bimbo_haze
	priority = CLIENT_COLOR_HELMET_PRIORITY
	color = list(/*R*/ 1,0.1,0.2,0, /*G*/ 0.2,0.75,0.25,0, /*B*/ 0.25,0.15,0.9,0, /*A*/ 0,0,0,1, /*C*/ 0.08,0,0.05,0)
	fade_in = 1 SECONDS
	fade_out = 3 SECONDS

/datum/status_effect/bimbo_brainmelt/on_apply()
	owner.add_client_colour(/datum/client_colour/bimbo_haze, REF(src))
	to_chat(owner, span_userlove(span_big("Your brain melts into warm pink goo. Hehe. Whoops.")))
	return TRUE

/datum/status_effect/bimbo_brainmelt/on_remove()
	owner.remove_client_colour(REF(src))
	to_chat(owner, span_userlove("The pink fog thins a little. You can sort of think again."))

/datum/status_effect/bimbo_brainmelt/tick(seconds_between_ticks)
	var/datum/component/bimbo/bimbo = owner.GetComponent(/datum/component/bimbo)
	if(bimbo?.is_suspended())
		return
	owner.set_confusion_if_lower(3 SECONDS)
	owner.set_eye_blur_if_lower(3 SECONDS)
	if(prob(25))
		owner.emote(pick("giggle", "giggle", "blush"))
	if(prob(6) && owner.body_position == STANDING_UP)
		owner.visible_message(
			span_notice("[owner] giggles and stumbles over [owner.p_their()] own feet."),
			span_userlove("Whoopsie! Your feet just kind of stop working."),
		)
		owner.Knockdown(1 SECONDS)

/// Remembers pulse hits and melts the brain when enough land close together
/datum/component/bimbo
	/// world.time of recent pulse hits
	var/list/recent_pulses

/datum/component/bimbo/proc/register_pulse_hit()
	var/mob/living/carbon/human/holder = parent
	LAZYADD(recent_pulses, world.time)
	for(var/hit_time in recent_pulses.Copy())
		if(world.time - hit_time > BIMBO_BRAINMELT_WINDOW)
			recent_pulses -= hit_time
	if(length(recent_pulses) >= BIMBO_BRAINMELT_HITS)
		holder.apply_status_effect(/datum/status_effect/bimbo_brainmelt)

/// TRUE while brainmelted
/datum/component/bimbo/proc/is_brainmelted()
	var/mob/living/carbon/human/holder = parent
	return !!holder.has_status_effect(/datum/status_effect/bimbo_brainmelt)
