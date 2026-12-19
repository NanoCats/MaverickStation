/// The medbay bed search looks through medbay only, finds the same bed the old search of the whole world found, and costs less
/datum/unit_test/amas_local_bed_search

/datum/unit_test/amas_local_bed_search/Run()
	var/turf/open/start
	for(var/area/station/place in GLOB.areas)
		if(!amas_in_medbay(place))
			continue
		for(var/turf/open/floor/spot in place.get_turfs_from_all_zlevels())
			if(!spot.is_blocked_turf())
				start = spot
				break
		if(start)
			break
	if(isnull(start))
		TEST_NOTICE(src, "This map has no medbay floor, so the bed search was not compared.")
		return
	var/datum/job/paramedic = SSjob.get_job_type(/datum/job/paramedic)
	var/mob/living/carbon/human/automaton = create_amas_automaton(start, paramedic)
	allocated += automaton
	var/datum/amas_brain/paramedic/brain = new(automaton, start, null, paramedic)
	brain.paused = TRUE
	var/datum/amas_task/recover_body/task = new(brain)

	var/started_at = TICK_USAGE_REAL
	var/atom/old_pick = old_find_bed(task, automaton)
	var/old_ms = TICK_USAGE_TO_MS(started_at)
	started_at = TICK_USAGE_REAL
	var/atom/new_pick = task.find_bed(automaton)
	var/new_ms = TICK_USAGE_TO_MS(started_at)
	TEST_NOTICE(src, "Bed search: whole world [round(old_ms, 0.01)] ms, medbay only [round(new_ms, 0.01)] ms.")

	if(isnull(old_pick))
		TEST_ASSERT_NULL(new_pick, "The medbay search found a bed the world search did not.")
	else
		// Two beds at the same distance may come back in either order
		TEST_ASSERT_NOTNULL(new_pick, "The medbay search missed [old_pick] at [AREACOORD(old_pick)].")
		TEST_ASSERT_EQUAL(bed_score(new_pick, automaton), bed_score(old_pick, automaton), "The medbay search picked [new_pick] over the closer [old_pick].")
	qdel(task)
	qdel(brain)

/datum/unit_test/amas_local_bed_search/proc/bed_score(atom/bed, mob/living/worker)
	return get_dist(worker, bed) - (istype(bed, /obj/machinery/stasis) ? 50 : 0)

/// The search as it was, over every object in the world, kept here to compare against
/datum/unit_test/amas_local_bed_search/proc/old_find_bed(datum/amas_task/recover_body/task, mob/living/worker)
	var/atom/best
	var/best_distance = INFINITY
	for(var/obj/candidate in world)
		if(!istype(candidate, /obj/machinery/stasis) && !istype(candidate, /obj/structure/bed) && !istype(candidate, /obj/structure/table/optable))
			continue
		if(candidate.z != worker.z || !amas_in_medbay(candidate) || !task.brain.is_reachable(candidate) || amas_spot_taken(candidate, worker, task.patient))
			continue
		var/distance = bed_score(candidate, worker)
		if(distance < best_distance)
			best_distance = distance
			best = candidate
	return best

/// A loose refactory is found through the registry, and leaves it when deleted
/datum/unit_test/amas_refactory_registry

/datum/unit_test/amas_refactory_registry/Run()
	var/obj/item/organ/stomach/protean/part = allocate(/obj/item/organ/stomach/protean, run_loc_floor_bottom_left)
	TEST_ASSERT(part in GLOB.amas.protean_refactories, "A new refactory did not register.")
	qdel(part)
	TEST_ASSERT(!(part in GLOB.amas.protean_refactories), "A deleted refactory stayed registered.")
