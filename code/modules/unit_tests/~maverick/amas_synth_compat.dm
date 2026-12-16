/// Automatons take chems like synths: size chems overdose, the figure is plated not skin toned, and examine shows it
/datum/unit_test/amas_synth_compat

/datum/unit_test/amas_synth_compat/Run()
	if(CONFIG_GET(flag/disable_erp_preferences) || CONFIG_GET(flag/disable_lewd_items))
		return
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += automaton
	automaton.gender = FEMALE
	amas_give_figure(automaton)

	TEST_ASSERT(!HAS_TRAIT(automaton, TRAIT_OVERDOSEIMMUNE), "Automatons are overdose immune, unlike synths")
	var/obj/item/organ/genital/breasts/breasts = automaton.get_organ_slot(ORGAN_SLOT_BREASTS)
	TEST_ASSERT_NOTNULL(breasts, "A female automaton has no breasts")
	TEST_ASSERT(!breasts.uses_skintones, "Automaton breasts use the skin tone sprite")
	var/obj/item/organ/genital/butt/butt = automaton.get_organ_slot(ORGAN_SLOT_BUTT)
	TEST_ASSERT(!butt?.uses_skintones, "The automaton butt uses the skin tone sprite")
	TEST_ASSERT_NOTNULL(automaton.dna.species.mutant_bodyparts[ORGAN_SLOT_BREASTS], "Examine cannot see automaton breasts")
	TEST_ASSERT_NOTNULL(automaton.dna.species.mutant_bodyparts[ORGAN_SLOT_BUTT], "Examine cannot see the automaton butt")

	automaton.reagents.add_reagent(/datum/reagent/drug/aphrodisiac/succubus_milk, 30)
	automaton.reagents.metabolize(automaton, SSMOBS_DT, can_overdose = TRUE)
	var/datum/reagent/milk = automaton.reagents.has_reagent(/datum/reagent/drug/aphrodisiac/succubus_milk)
	TEST_ASSERT(milk?.overdosed, "Thirty units of succubus milk did not overdose an automaton")
