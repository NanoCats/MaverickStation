/**
 * A pink glow that builds over the hardcore onset, so the people nearby can see the change coming.
 * It starts faint on the first stage, gets brighter each stage, flares on the last one, and goes out when the onset ends.
 */

/// Filter name for the glow outline
#define BIMBO_GLOW_FILTER "bimbo_onset_glow"

/datum/component/bimbo
	/// The light the onset glow casts, while it runs
	var/obj/effect/dummy/lighting_obj/moblight/onset_light

/// Sets the glow for this onset stage. Stage 1 lights it, later stages make it stronger.
/datum/component/bimbo/proc/update_onset_glow(stage)
	var/mob/living/carbon/human/holder = parent
	var/strength = clamp(stage / 12, 0, 1)
	var/outline_alpha = round(80 + 120 * strength)
	var/outline_color = "[BIMBO_MAKEOVER_PINK][num2hex(outline_alpha, 2)]"
	holder.remove_filter(BIMBO_GLOW_FILTER)
	holder.add_filter(BIMBO_GLOW_FILTER, 2, outline_filter(stage >= 9 ? 2 : 1, outline_color))
	var/filter = holder.get_filter(BIMBO_GLOW_FILTER)
	if(filter)
		// A slow pulse, like a held breath
		animate(filter, alpha = 255, time = 1 SECONDS, loop = -1, easing = SINE_EASING)
		animate(alpha = 110, time = 1 SECONDS, easing = SINE_EASING)
	var/light_range = 1.5 + strength * 1.5
	var/light_power = 0.6 + strength * 1.2
	if(QDELETED(onset_light))
		onset_light = holder.mob_light(light_range, light_power, BIMBO_MAKEOVER_PINK)
	else
		onset_light.set_light_range_power_color(light_range, light_power, BIMBO_MAKEOVER_PINK)

/// The last stage: a bright flash, then the glow holds at full until the blackout.
/datum/component/bimbo/proc/flare_onset_glow()
	update_onset_glow(12)
	var/mob/living/carbon/human/holder = parent
	holder.flash_lighting_fx(4, 2, BIMBO_MAKEOVER_PINK, 0.5 SECONDS)

/// Turns the glow off. Safe to call when it isn't on.
/datum/component/bimbo/proc/stop_onset_glow()
	var/mob/living/carbon/human/holder = parent
	holder?.remove_filter(BIMBO_GLOW_FILTER)
	QDEL_NULL(onset_light)

#undef BIMBO_GLOW_FILTER
