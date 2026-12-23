// Atmos machines join SSair processing as soon as they initialize. In a lazy template (the nuke ops
// base, the wizard den) that is before their pipenets are built, so for a few seconds the base's
// pipes, pumps and vents runtime on null air. Hold machines made during a lazy load and start them
// once the template is fully set up.

/datum/controller/subsystem/air
	/// Lazy templates loading right now
	var/lazy_template_loads = 0
	/// Machines made during a lazy template load, waiting for it to finish
	var/list/obj/machinery/held_template_machines = list()

/datum/controller/subsystem/air/start_processing_machine(obj/machinery/machine)
	if(lazy_template_loads > 0 && !machine.atmos_processing && !QDELETED(machine))
		held_template_machines |= machine
		return
	return ..()

/datum/controller/subsystem/air/stop_processing_machine(obj/machinery/machine)
	held_template_machines -= machine
	return ..()

/// Starts every machine held back during lazy template loads
/datum/controller/subsystem/air/proc/release_template_machines()
	var/list/held = held_template_machines
	held_template_machines = list()
	for(var/obj/machinery/machine as anything in held)
		if(!QDELETED(machine))
			start_processing_machine(machine)

/datum/lazy_template/lazy_load()
	SSair.lazy_template_loads++
	try
		. = ..()
	catch(var/exception/error)
		finish_air_hold()
		throw error
	finish_air_hold()

/datum/lazy_template/proc/finish_air_hold()
	SSair.lazy_template_loads = max(SSair.lazy_template_loads - 1, 0)
	if(!SSair.lazy_template_loads)
		SSair.release_template_machines()
