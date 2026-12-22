/**
 * A cyborg of a model AMAS has no work for yet. It walks its department and the halls so the station feels lived in,
 * and goes to a charger when its cell runs low. Admins build these from the Build AMAS Unit verb.
 */
/datum/amas_brain/patrol_unit
	name = "Patrol unit"
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/patrol,
	)

/// The department each station cyborg model walks. Models not listed walk the halls and common rooms only.
/datum/amas_globals/var/list/model_departments = list(
	/obj/item/robot_model/cargo = DEPARTMENT_CARGO,
	/obj/item/robot_model/clown = DEPARTMENT_SERVICE,
	/obj/item/robot_model/engineering = DEPARTMENT_ENGINEERING,
	/obj/item/robot_model/janitor = DEPARTMENT_SERVICE,
	/obj/item/robot_model/medical = DEPARTMENT_MEDICAL,
	/obj/item/robot_model/miner = DEPARTMENT_CARGO,
	/obj/item/robot_model/sci = DEPARTMENT_SCIENCE,
	/obj/item/robot_model/security = DEPARTMENT_SECURITY,
	/obj/item/robot_model/service = DEPARTMENT_SERVICE,
)

/// Station cyborg models admins can have AMAS build as patrol units. Security cyborgs come from the security watchdog, with a security brain.
/datum/amas_globals/var/list/patrol_models = list(
	/mob/living/silicon/robot/model/clown,
	/mob/living/silicon/robot/model/engineering,
	/mob/living/silicon/robot/model/janitor,
	/mob/living/silicon/robot/model/medical,
	/mob/living/silicon/robot/model/miner,
	/mob/living/silicon/robot/model/peacekeeper,
	/mob/living/silicon/robot/model/sci,
	/mob/living/silicon/robot/model/service,
)

/datum/amas_brain/patrol_unit/setup_body()
	. = ..()
	var/mob/living/silicon/robot/unit = body
	department = GLOB.amas.model_departments[unit.model?.type] || DEPARTMENT_UNASSIGNED

/// The Peacekeeper model must withdraw even if a utility tool has a force value.
/datum/amas_brain/patrol_unit/should_fight_back(mob/living/threat)
	if(istype(body, /mob/living/silicon/robot/model/peacekeeper))
		return FALSE
	return ..()
