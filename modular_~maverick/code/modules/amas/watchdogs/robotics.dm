/// Watches for broken machines left in Robotics, and sends a roboticist to repair and reboot them
/datum/amas_watchdog/robotics
	name = "Robotics"
	dispatch_job = /datum/job/roboticist
	dispatch_automaton_brain = /datum/amas_brain/robotics
	grace_period = 2 MINUTES
	// Nothing is broken at roundstart
	roundstart_staffing = FALSE

/datum/amas_watchdog/robotics/measure()
	var/machines = length(amas_machines_to_repair())
	status_text = machines ? "[machines] [machines == 1 ? "machine needs" : "machines need"] repair in Robotics" : "Nothing waiting in Robotics"
	return machines ? 0 : 1
