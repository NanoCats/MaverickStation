/// Automatons get common names, a figure from the sensible range, and take size chems like succubus milk
/datum/unit_test/amas_automaton_figure

/datum/unit_test/amas_automaton_figure/Run()
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	for(var/i in 1 to 5)
		var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, job)
		allocated += automaton
		var/list/name_parts = splittext(automaton.real_name, " ")
		var/common_name = FALSE
		for(var/first_name in GLOB.first_names_male + GLOB.first_names_female)
			if(cmptext(first_name, name_parts[1]))
				common_name = TRUE
				break
		TEST_ASSERT(common_name, "Automaton name [automaton.real_name] is not a common name.")
		if(CONFIG_GET(flag/disable_erp_preferences) || CONFIG_GET(flag/disable_lewd_items))
			continue
		var/obj/item/organ/genital/butt/butt = automaton.get_organ_slot(ORGAN_SLOT_BUTT)
		TEST_ASSERT_NOTNULL(butt, "An automaton has no butt.")
		TEST_ASSERT(butt.genital_size >= 1 && butt.genital_size <= 4, "An automaton rolled butt size [butt.genital_size].")
		var/obj/item/organ/genital/breasts/breasts = automaton.get_organ_slot(ORGAN_SLOT_BREASTS)
		if(automaton.gender != FEMALE)
			TEST_ASSERT_NULL(breasts, "A male automaton got breasts.")
			continue
		TEST_ASSERT_NOTNULL(breasts, "A female automaton has no breasts.")
		TEST_ASSERT(breasts.genital_size >= 1 && breasts.genital_size <= 5, "An automaton rolled breast size [breasts.genital_size].")

	if(CONFIG_GET(flag/disable_erp_preferences) || CONFIG_GET(flag/disable_lewd_items))
		return
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += automaton
	automaton.gender = FEMALE
	amas_give_figure(automaton)
	var/obj/item/organ/genital/breasts/breasts = automaton.get_organ_slot(ORGAN_SLOT_BREASTS)
	TEST_ASSERT_NOTNULL(breasts, "Giving a female automaton a figure gave no breasts.")
	var/start_size = breasts.genital_size
	TEST_ASSERT(amas_aphro_pref(automaton, /datum/preference/toggle/erp/breast_enlargement), "Automatons do not take breast enlargement.")
	TEST_ASSERT(!amas_aphro_pref(automaton, /datum/preference/toggle/erp/gender_change), "Automatons take gender change.")
	TEST_ASSERT(!amas_aphro_pref(automaton, /datum/preference/toggle/erp/new_genitalia_growth), "Chems can grow new genitals on automatons.")
	TEST_ASSERT(!amas_aphro_pref(automaton, /datum/preference/toggle/erp/genitalia_removal), "Chems can remove automaton parts.")
	automaton.reagents.add_reagent(/datum/reagent/drug/aphrodisiac/succubus_milk, 15)
	for(var/i in 1 to 60)
		automaton.reagents.metabolize(automaton, SSMOBS_DT, can_overdose = TRUE)
	TEST_ASSERT(breasts.genital_size > start_size, "Succubus milk did not grow an automaton's breasts.")
