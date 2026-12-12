/// Watches for crew who need a doctor: anyone down in critical condition, or hurt crew waiting in medbay
/datum/amas_watchdog/medical
	name = "Medical"
	dispatch_job = /datum/job/doctor
	dispatch_automaton_brain = /datum/amas_brain/medical
	dispatch_unit_model = /mob/living/silicon/robot/model/medical
	dispatch_brain = /datum/amas_brain/medical/unit
	unit_chance = 50
	grace_period = 2 MINUTES
	warmup = 5 MINUTES

/datum/amas_watchdog/medical/measure()
	var/patients = length(amas_patients())
	status_text = patients ? "[patients] crew [patients == 1 ? "needs" : "need"] treatment" : "Nobody needs treatment"
	return patients ? 0 : 1

/// Watches for dead crew lying out on the station, and sends a paramedic to fetch them
/datum/amas_watchdog/body_recovery
	name = "Body recovery"
	dispatch_job = /datum/job/paramedic
	dispatch_automaton_brain = /datum/amas_brain/paramedic
	grace_period = 2 MINUTES
	warmup = 5 MINUTES

/datum/amas_watchdog/body_recovery/measure()
	var/bodies = length(amas_dead_crew())
	status_text = bodies ? "[bodies] [bodies == 1 ? "body" : "bodies"] to recover" : "No bodies lying out"
	return bodies ? 0 : 1
