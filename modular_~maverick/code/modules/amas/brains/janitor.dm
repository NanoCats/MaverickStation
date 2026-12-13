/// The janitor automaton: mops up the messes nearest to it, and walks the station room by room looking for more
/datum/amas_brain/janitor
	name = "Janitor automaton"
	department = DEPARTMENT_SERVICE
	task_types = list(
		/datum/amas_task/clean_mess,
		/datum/amas_task/patrol/sweep,
	)

/// The janitor cyborg: the same mopping and rounds, with trips to a charger
/datum/amas_brain/janitor/unit
	name = "Janitor unit"
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/clean_mess,
		/datum/amas_task/patrol/sweep,
	)

/// When each station room last had a janitor walk through it, keyed by area. Shared by every janitor, so two of them split the rounds.
/datum/controller/subsystem/amas/var/list/swept_rooms = list()

/**
 * A janitor's rounds: walks to the room that has gone longest without a janitor looking in, so every room gets a turn.
 *
 * The janitor still only sees messes close to it. The rounds are what bring it close to them, in place of a random walk.
 */
/datum/amas_task/patrol/sweep
	name = "Doing the rounds"

/datum/amas_task/patrol/sweep/pick_target()
	var/list/rooms = list()
	for(var/area_type in GLOB.the_station_areas)
		var/area/room = GLOB.areas_by_type[area_type]
		if(!isnull(room) && amas_is_kept_area(room))
			rooms += room
	// Oldest first, a coin flip between rooms swept at the same time so the rounds do not always run in the same order
	var/list/by_age = list()
	for(var/area/room as anything in shuffle(rooms))
		var/swept_at = SSamas.swept_rooms[room] || 0
		var/position = length(by_age) + 1
		for(var/i in 1 to length(by_age))
			if(swept_at < (SSamas.swept_rooms[by_age[i]] || 0))
				position = i
				break
		by_age.Insert(position, room)
	for(var/area/room as anything in by_age)
		// Mark it now so another janitor takes a different room
		SSamas.swept_rooms[room] = world.time
		var/turf/spot = get_safe_random_station_turf(list(room.type))
		if(isnull(spot) || spot.z != brain.body.z || !brain.is_reachable(spot))
			continue
		target = spot
		return TRUE
	return FALSE

/datum/amas_task/patrol/sweep/describe()
	return "doing the rounds in [get_area_name(target, TRUE)]"

/datum/amas_task/patrol/sweep/brief()
	return "Cleaning rounds ([get_area_name(target, TRUE)])"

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
