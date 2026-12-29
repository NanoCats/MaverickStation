/**
 * Noxious Cloud: a free escape tool. Bursts a cloud of choking smoke around the changeling that blocks sight, makes
 * people cough and drop what they hold, and halves the damage of beams fired through it.
 */
/datum/action/changeling/noxious_cloud
	name = "Noxious Cloud"
	desc = "We vent a cloud of choking spores from our pores. Those caught inside cough, drop what they hold and cannot see through it, and beams lose strength passing through. Costs 20 chemicals."
	helptext = "Releases a thick cloud of bad smoke around us. It blocks vision, makes anyone breathing it cough and drop their held items, and weakens laser fire that passes through. Breathing gear protects against it, and it affects us too."
	button_icon_state = "biodegrade"
	category = "combat"
	chemical_cost = LING_NOXIOUS_CLOUD_COST
	dna_cost = 0
	req_human = TRUE
	disabled_by_fire = FALSE

/datum/action/changeling/noxious_cloud/sting_action(mob/living/user)
	..()
	if(user.movement_type & VENTCRAWLING)
		user.balloon_alert(user, "can't in pipes!")
		return FALSE
	var/turf/origin = get_turf(user)
	if(isnull(origin))
		return FALSE
	user.visible_message(
		span_danger("[user] bursts into a cloud of foul, choking smoke!"),
		span_changeling("We vent a noxious cloud."),
	)
	playsound(origin, 'sound/effects/smoke.ogg', 50, TRUE)
	do_smoke(LING_NOXIOUS_CLOUD_RANGE, user, origin, smoke_type = /datum/effect_system/fluid_spread/smoke/bad, log = TRUE)
	return TRUE
