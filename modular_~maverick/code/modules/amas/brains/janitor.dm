/// The janitor automaton: mops up the messes nearest to it, and walks the halls looking for more
/datum/amas_brain/janitor
	name = "Janitor automaton"
	department = DEPARTMENT_SERVICE
	task_types = list(
		/datum/amas_task/clean_mess,
		/datum/amas_task/patrol,
	)

/// The janitor cyborg: the same mopping and patrols, with trips to a charger
/datum/amas_brain/janitor/unit
	name = "Janitor unit"
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/clean_mess,
		/datum/amas_task/patrol,
	)

/**
 * Mops up a messy tile.
 *
 * The janitor only notices messes it is close to, like a person would. Patrolling the halls brings it to the rest.
 */
/datum/amas_task/clean_mess
	name = "Mopping a mess"
	work_time = 4 SECONDS

/datum/amas_task/clean_mess/get_candidates()
	var/list/nearby = list()
	var/turf/here = get_turf(brain.body)
	for(var/turf/messy as anything in amas_messy_turfs())
		if(messy.z == here.z && get_dist(here, messy) <= AMAS_JANITOR_NOTICE_RANGE)
			nearby += messy
	return nearby

/datum/amas_task/clean_mess/needs_job(turf/messy)
	for(var/obj/effect/decal/cleanable/mess in messy)
		if(mess.is_mopped)
			return TRUE
	return FALSE

/datum/amas_task/clean_mess/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts mopping up the mess on [target]."))

/datum/amas_task/clean_mess/do_job(mob/living/worker)
	var/turf/messy = target
	messy.wash(CLEAN_SCRUB)
	playsound(messy, 'sound/effects/slosh.ogg', 25, TRUE)
	worker.visible_message(span_notice("[worker] mops [messy] clean."))
