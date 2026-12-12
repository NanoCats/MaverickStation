/// Watches for crew who need a doctor: anyone down in critical condition, or hurt crew waiting in medbay
/datum/amas_watchdog/medical
	name = "Medical"
	dispatch_job = /datum/job/doctor
	dispatch_automaton_brain = /datum/amas_brain/medical
	grace_period = 2 MINUTES
	warmup = 5 MINUTES

/datum/amas_watchdog/medical/measure()
	var/patients = length(amas_patients())
	status_text = patients ? "[patients] crew [patients == 1 ? "needs" : "need"] treatment" : "Nobody needs treatment"
	return patients ? 0 : 1
