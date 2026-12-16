/// Watches for crew who need a doctor: anyone down in critical condition, or hurt crew waiting in medbay. Stands down while a player doctor is aboard.
/datum/amas_watchdog/medical
	name = "Medical"
	dispatch_job = /datum/job/doctor
	dispatch_automaton_brain = /datum/amas_brain/medical
	dispatch_unit_model = /mob/living/silicon/robot/model/medical
	dispatch_brain = /datum/amas_brain/medical/unit
	unit_chance = 50
	grace_period = 2 MINUTES
	max_bodies = 2

/datum/amas_watchdog/medical/measure()
	// A player doctor has the seat: AMAS does not send a second one over their head
	if(SSamas.job_has_players(list(/datum/job/doctor, /datum/job/chief_medical_officer)))
		status_text = "A doctor is on duty"
		return 1
	var/patients = length(amas_patients())
	status_text = patients ? "[patients] crew [patients == 1 ? "needs" : "need"] treatment" : "Nobody needs treatment"
	return patients ? 0 : 1

/// Watches for dead crew, and crew down in crit, lying out on the station, and sends a paramedic to fetch them. Stands down while a player paramedic is aboard.
/datum/amas_watchdog/body_recovery
	name = "Body recovery"
	dispatch_job = /datum/job/paramedic
	dispatch_automaton_brain = /datum/amas_brain/paramedic
	grace_period = 2 MINUTES
	// Nobody is lying out at roundstart
	roundstart_staffing = FALSE

/datum/amas_watchdog/body_recovery/measure()
	if(SSamas.job_has_players(list(/datum/job/paramedic)))
		status_text = "A paramedic is on duty"
		return 1
	// Crew down in crit and waiting for a bed count too
	// Broken down machines are the roboticist's to fetch, so the Robotics watchdog counts those
	var/bodies = length(amas_crit_crew())
	for(var/mob/living/carbon/human/body as anything in amas_dead_crew())
		if(!amas_is_robotic(body))
			bodies++
	for(var/obj/item/mod/control/suit as anything in amas_downed_protean_suits())
		if(!amas_in_robotics(suit))
			bodies++
	status_text = bodies ? "[bodies] [bodies == 1 ? "person" : "people"] to recover" : "Nobody lying out"
	return bodies ? 0 : 1
