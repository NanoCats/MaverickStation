/// How many steps a single succubus milk overdose can shrink a penis or testicles. Each step is one size.
#define SUCCUBUS_MAX_SHRINK_STEPS 2

/datum/reagent/drug/aphrodisiac/succubus_milk
	/// Penis size steps this overdose has taken off so far
	var/penis_shrink_steps = 0
	/// Testicle size steps this overdose has taken off so far
	var/testicle_shrink_steps = 0

/// A succubus milk overdose shrinks a penis a little. It stops after a couple of sizes and never removes it.
/datum/reagent/drug/aphrodisiac/succubus_milk/shrink_penis(mob/living/carbon/human/exposed_mob, suppress_chat = FALSE, obj/item/organ/genital/penis/mob_penis = exposed_mob?.get_organ_slot(ORGAN_SLOT_PENIS))
	if(!mob_penis || penis_shrink_steps >= SUCCUBUS_MAX_SHRINK_STEPS || mob_penis.genital_size <= penis_min_length)
		return
	penis_shrink_steps++
	return ..()

/// Same for testicles: a couple of sizes, never removed.
/datum/reagent/drug/aphrodisiac/succubus_milk/shrink_testicles(mob/living/carbon/human/exposed_mob, suppress_chat = FALSE, obj/item/organ/genital/penis/mob_penis = exposed_mob?.get_organ_slot(ORGAN_SLOT_PENIS), obj/item/organ/genital/testicles/mob_testicles = exposed_mob?.get_organ_slot(ORGAN_SLOT_TESTICLES))
	if(!mob_testicles || testicle_shrink_steps >= SUCCUBUS_MAX_SHRINK_STEPS || mob_testicles.genital_size <= balls_min_size)
		return
	testicle_shrink_steps++
	return ..()

/datum/reagent/drug/aphrodisiac/succubus_milk/on_mob_end_metabolize(mob/living/affected_mob)
	. = ..()
	penis_shrink_steps = 0
	testicle_shrink_steps = 0

#undef SUCCUBUS_MAX_SHRINK_STEPS
