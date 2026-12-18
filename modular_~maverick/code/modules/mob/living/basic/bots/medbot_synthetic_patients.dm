// Medibots skip synthetic patients when choosing who to treat.
//
// medbot.dm already refuses to heal a robotic human (a Skyrat edit in pre_attack), but the patient
// search still picked them. The medibot then walked over, refused, bumped them instead, and
// retried forever because the synth never got healthier. It never moved on to anyone else.
// This makes the search agree with pre_attack. Organics with prosthetic limbs are still patients.

/// TRUE for a human whose whole body is robotic, the ones medbot.dm refuses to treat.
/proc/maverick_is_synthetic_patient(atom/target)
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/patient = target
	return !!(patient.mob_biotypes & MOB_ROBOTIC)

/datum/targeting_strategy/treatable_patient/is_valid_target(mob/living/living_mob, atom/target, vision_range, datum/ai_controller/controller = null)
	if(maverick_is_synthetic_patient(target))
		return FALSE
	return ..()

/datum/bt_node/ai_behavior/acquire_target/update_interaction_target/medbot_patient/on_no_valid_candidates(datum/ai_controller/controller, atom/current_target)
	. = ..()
	var/mob/living/basic/bot/bot_pawn = controller.pawn
	if(istype(bot_pawn))
		bot_pawn.maverick_set_status("No eligible patients")
