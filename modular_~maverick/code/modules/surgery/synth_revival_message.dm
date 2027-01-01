/*
 * Synth reboot surgery said "...is completely unaffected! Seems like they're already active!" on a synth it had just
 * brought back (Aeri, Jan 1). Skyrat's on_success revives the patient before it calls on_revived, and on_revived
 * reads the patient as already awake, so it printed the wrong line and skipped the chime, the mood and the brain
 * damage a reboot costs. on_revived only runs after a revive that worked, so it now always takes the revived path.
 */
/datum/surgery_operation/basic/revive_synth/on_revived(mob/living/surgeon, mob/living/patient)
	if(patient.stat == DEAD)
		return ..()
	patient.emote("chime")
	patient.visible_message(span_notice("...[patient] reactivates, [patient.p_their()] chassis coming online!"))
	if(HAS_MIND_TRAIT(surgeon, TRAIT_MORBID))
		surgeon.add_mood_event("morbid_revival_success", /datum/mood_event/morbid_revival_success)
	to_chat(patient, span_danger("[CONFIG_GET(string/blackoutpolicy)]"))
	patient.adjust_organ_loss(ORGAN_SLOT_BRAIN, 15, 180)
	return TRUE
