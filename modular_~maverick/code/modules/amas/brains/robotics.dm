/**
 * The roboticist automaton: repairs and reboots machines brought to Robotics.
 *
 * Synths, androids, automatons and cyborgs lying or standing in Robotics get their frames patched
 * a pass at a time, like a welder and cable coil would. A dead one gets rebooted once its frame is
 * sound enough, the way the reboot surgery does. Organic crew are not its job.
 */
/datum/amas_brain/robotics
	name = "Roboticist automaton"
	department = DEPARTMENT_SCIENCE
	task_types = list(
		/datum/amas_task/recore_protean,
		/datum/amas_task/repair_machine,
		/datum/amas_task/patrol,
	)

/// Roboticists stay close to Robotics so they are there when a machine is brought in
/datum/amas_brain/robotics/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/science/robotics) || ispath(area_type, /area/station/hallway))
			patrol_area_types += area_type
	return patrol_area_types

/// Brute and burn on a machine's frame, the damage a roboticist can fix
/proc/amas_frame_damage(mob/living/machine)
	return machine.get_brute_loss() + machine.get_fire_loss()

/// Whether a dead machine could come back once its frame is fixed
/proc/amas_can_reboot(mob/living/machine)
	if(machine.stat != DEAD)
		return FALSE
	if(HAS_TRAIT(machine, TRAIT_SUICIDED) || HAS_TRAIT(machine, TRAIT_HUSK) || HAS_TRAIT(machine, TRAIT_DEFIB_BLACKLISTED) || HAS_TRAIT(machine, TRAIT_DNR))
		return FALSE
	if(iscyborg(machine))
		var/mob/living/silicon/robot/unit = machine
		return !isnull(unit.mmi)
	if(ishuman(machine))
		return !isnull(machine.get_organ_slot(ORGAN_SLOT_BRAIN))
	return FALSE

/// Whether this machine in Robotics needs the roboticist: a dented frame, or a dead machine it could reboot
/proc/amas_needs_repair(mob/living/machine)
	if(!istype(machine) || !isturf(machine.loc) || !amas_in_robotics(machine) || !is_station_level(machine.z))
		return FALSE
	if(iscyborg(machine))
		if(machine.stat == DEAD)
			return amas_can_reboot(machine)
		return amas_frame_damage(machine) >= AMAS_REPAIR_DAMAGE
	if(!ishuman(machine) || !amas_is_robotic(machine))
		return FALSE
	// Crew, and our own automatons. Not random NPC bodies.
	if(isnull(machine.mind) && !(machine in SSamas.automatons))
		return FALSE
	if(machine.stat == DEAD)
		return amas_can_reboot(machine)
	return amas_frame_damage(machine) >= AMAS_REPAIR_DAMAGE

/// Every machine in Robotics that needs the roboticist
/proc/amas_machines_to_repair()
	var/list/machines = list()
	for(var/mob/living/silicon/robot/unit in GLOB.silicon_mobs)
		if(amas_needs_repair(unit))
			machines += unit
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(amas_needs_repair(person))
			machines += person
	return machines

/**
 * Repairs a machine in Robotics one pass at a time, and reboots it if it is dead and sound enough.
 */
/datum/amas_task/repair_machine
	name = "Repairing a machine"
	work_time = AMAS_REPAIR_TIME

/datum/amas_task/repair_machine/get_candidates()
	return amas_machines_to_repair()

/datum/amas_task/repair_machine/needs_job(mob/living/machine)
	return machine != brain.body && amas_needs_repair(machine)

/datum/amas_task/repair_machine/describe()
	var/mob/living/machine = target
	if(istype(machine) && machine.stat == DEAD)
		return "repairing and rebooting [machine] in Robotics"
	return "repairing [machine || "a machine"] in Robotics"

/datum/amas_task/repair_machine/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts welding and rewiring [target]'s frame."))
	playsound(target, 'sound/items/tools/welder.ogg', 50, TRUE)

/datum/amas_task/repair_machine/do_job(mob/living/worker)
	var/mob/living/machine = target
	if(!istype(machine))
		return
	repair(machine)
	worker.visible_message(span_notice("[worker] finishes a round of repairs on [machine]."))
	if(machine.stat == DEAD && amas_can_reboot(machine))
		reboot(worker, machine)
	else if(machine.stat != DEAD && amas_frame_damage(machine) < AMAS_REPAIR_DAMAGE)
		brain.log_activity("Repaired [machine].")

/// One pass of welding and wiring. Fixes the frame, plus enough internal damage that a reboot can take.
/datum/amas_task/repair_machine/proc/repair(mob/living/machine)
	if(iscyborg(machine))
		machine.heal_overall_damage(AMAS_REPAIR_HEAL, AMAS_REPAIR_HEAL)
		return
	machine.heal_overall_damage(AMAS_REPAIR_HEAL, AMAS_REPAIR_HEAL, required_bodytype = BODYTYPE_ROBOTIC, updating_health = FALSE)
	machine.adjust_oxy_loss(-AMAS_REPAIR_HEAL, updating_health = FALSE)
	machine.adjust_tox_loss(-AMAS_REPAIR_HEAL, updating_health = FALSE, forced = TRUE)
	machine.adjust_organ_loss(ORGAN_SLOT_BRAIN, -AMAS_REPAIR_HEAL)
	machine.updatehealth()

/// Forces a reboot, like the reboot surgery. Only works once the frame is out of the dead zone.
/datum/amas_task/repair_machine/proc/reboot(mob/living/worker, mob/living/machine)
	if(!machine.can_be_revived())
		return
	machine.notify_revival("Your frame is being rebooted by [worker].", source = machine)
	if(iscarbon(machine))
		var/mob/living/carbon/carbon_machine = machine
		carbon_machine.set_heartattack(FALSE)
	if(!machine.revive())
		return
	playsound(machine, 'sound/machines/chime.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] sends a reboot pulse through [machine]. [machine] whirs back to life!"))
	brain.log_activity("Rebooted [machine].")
