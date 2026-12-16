/// Watches for broken machines, in Robotics or on their way there, and sends a roboticist to repair and reboot them.
/// Broken synthetic bodies out in the halls count, so a roboticist is hired while the paramedic carries them in.
/datum/amas_watchdog/robotics
	name = "Robotics"
	dispatch_job = /datum/job/roboticist
	dispatch_automaton_brain = /datum/amas_brain/robotics
	grace_period = 2 MINUTES
	// Nothing is broken at roundstart
	roundstart_staffing = FALSE

/datum/amas_watchdog/robotics/measure()
	var/machines = length(amas_machines_to_repair())
	for(var/obj/item/mod/control/suit as anything in amas_downed_protean_suits())
		if(amas_in_robotics(suit))
			machines++
	var/on_the_way = 0
	for(var/mob/living/carbon/human/body as anything in amas_dead_crew())
		if(amas_is_robotic(body))
			on_the_way++
	if(!machines && !on_the_way)
		status_text = "Nothing waiting in Robotics"
		return 1
	var/list/parts = list()
	if(machines)
		parts += "[machines] [machines == 1 ? "machine needs" : "machines need"] repair"
	if(on_the_way)
		parts += "[on_the_way] broken down out on the station"
	status_text = jointext(parts, ", ")
	return 0
