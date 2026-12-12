/**
 * The medical automaton: treats crew who are down anywhere on the station, and hurt crew who come to medbay.
 *
 * It patches people up on the spot with its own supplies. It does not do surgery or revive the dead yet.
 */
/datum/amas_brain/medical
	name = "Medical automaton"
	department = DEPARTMENT_MEDICAL
	task_types = list(
		/datum/amas_task/treat_patient,
		/datum/amas_task/patrol,
	)

/**
 * Whether this person needs a medical automaton: crew in critical condition anywhere,
 * or hurt crew who walked into medbay for help. Automatons are left to the roboticists.
 */
/proc/amas_needs_treatment(mob/living/carbon/human/patient)
	if(!istype(patient) || patient.stat == DEAD || isnull(patient.mind) || (patient in SSamas.automatons))
		return FALSE
	if(patient.stat >= SOFT_CRIT)
		return TRUE
	if(!istype(get_area(patient), /area/station/medical))
		return FALSE
	return patient.get_brute_loss() + patient.get_fire_loss() + patient.get_tox_loss() >= AMAS_MEDBAY_TREATMENT_DAMAGE || patient.is_bleeding()

/// Every crew member on the station who needs treatment right now
/proc/amas_patients()
	var/list/patients = list()
	for(var/mob/living/carbon/human/patient as anything in GLOB.human_list)
		if(is_station_level(patient.z) && amas_needs_treatment(patient))
			patients += patient
	return patients

/**
 * Patches up one patient: a few seconds of work heals a chunk of damage and slows bleeding.
 * The patient is treated again until they no longer need it.
 */
/datum/amas_task/treat_patient
	name = "Treating a patient"
	work_time = 5 SECONDS

/datum/amas_task/treat_patient/get_candidates()
	return amas_patients()

/datum/amas_task/treat_patient/needs_job(mob/living/carbon/human/patient)
	return amas_needs_treatment(patient)

/datum/amas_task/treat_patient/describe()
	return "treating [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/treat_patient/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] kneels by [target] and starts patching [target.p_them()] up."))

/datum/amas_task/treat_patient/do_job(mob/living/worker)
	var/mob/living/carbon/human/patient = target
	if(patient.stat >= SOFT_CRIT)
		patient.adjust_oxy_loss(-AMAS_TREATMENT_OXY_HEAL)
	patient.heal_overall_damage(brute = AMAS_TREATMENT_HEAL, burn = AMAS_TREATMENT_HEAL)
	patient.adjust_tox_loss(-AMAS_TREATMENT_HEAL / 2)
	for(var/datum/wound/wound as anything in patient.all_wounds)
		if(wound.blood_flow)
			wound.adjust_blood_flow(-AMAS_TREATMENT_BLEED_REDUCTION)
	playsound(patient, 'sound/items/gauze/bandage_end1.ogg', 30, TRUE)
	worker.visible_message(span_notice("[worker] patches up [patient]'s injuries."))
	log_game("AMAS: [worker.real_name] treated [key_name(patient)] at [AREACOORD(patient)].")
