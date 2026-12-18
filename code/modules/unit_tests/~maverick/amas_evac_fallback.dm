/// A unit whose best kind of spot aboard is all out of reach takes the next kind, instead of not boarding at all
/datum/unit_test/amas_evac_fallback

/datum/unit_test/amas_evac_fallback/Run()
	if(isnull(SSshuttle.emergency) || isnull(SSshuttle.getDock("emergency_home")))
		return // This map has no emergency shuttle run
	var/came_from = amas_test_dock_evac()
	TEST_ASSERT_NOTNULL(came_from, "The emergency shuttle could not dock at the station for the test.")
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	var/turf/aboard
	for(var/turf/open/spot as anything in amas_shuttle_floor(shuttle))
		if(amas_free_standing_spot(spot) && !istype(spot.loc, /area/shuttle/escape/brig))
			aboard = spot
			break
	TEST_ASSERT_NOTNULL(aboard, "The docked shuttle has no free floor outside its brig.")

	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor_body = create_amas_automaton(aboard, janitor_job)
	allocated += janitor_body
	var/datum/amas_brain/janitor/janitor = new(janitor_body, aboard, null, janitor_job)
	STOP_PROCESSING(SSprocessing, janitor)

	// Every seat aboard is out of reach: stand somewhere instead
	var/seats = 0
	for(var/turf/open/spot as anything in amas_shuttle_floor(shuttle))
		for(var/obj/structure/chair/seat in spot)
			janitor.unreachable[REF(seat)] = AMAS_MAX_PATH_FAILURES
			seats++
	var/datum/amas_task/board_evac/boarding = new(janitor)
	TEST_ASSERT(boarding.pick_target(), "With every seat out of reach ([seats] seats), the janitor found nowhere to stand.")
	TEST_ASSERT(isturf(boarding.target), "The janitor did not fall back to standing: [boarding.target].")
	TEST_ASSERT(amas_on_shuttle(boarding.target, shuttle), "The janitor's standing spot is not on the shuttle.")
	TEST_ASSERT(!istype(get_area(boarding.target), /area/shuttle/escape/brig), "The janitor stood in the shuttle brig.")
	TEST_ASSERT(!boarding.guarding, "A janitor took the flight deck watch.")
	qdel(boarding)

	// A doctor whose infirmary posts are all out of reach takes a seat
	var/list/fittings = amas_shuttle_infirmary(shuttle)
	if(length(fittings))
		var/datum/job/doctor_job = SSjob.get_job_type(/datum/job/doctor)
		var/mob/living/carbon/human/doctor_body = create_amas_automaton(aboard, doctor_job)
		allocated += doctor_body
		var/datum/amas_brain/medical/doctor = new(doctor_body, aboard, null, doctor_job)
		STOP_PROCESSING(SSprocessing, doctor)
		for(var/obj/fitting as anything in fittings)
			for(var/turf/open/spot in get_adjacent_open_turfs(fitting))
				doctor.unreachable[REF(spot)] = AMAS_MAX_PATH_FAILURES
		var/datum/amas_task/board_evac/medic_post = new(doctor)
		TEST_ASSERT(medic_post.pick_target(), "With the infirmary out of reach, the doctor did not board.")
		TEST_ASSERT(doctor.is_reachable(medic_post.target), "The doctor picked an infirmary post that was out of reach: [medic_post.target].")
		TEST_ASSERT(istype(medic_post.target, /obj/structure/chair), "With the infirmary out of reach, the doctor did not take a seat: [medic_post.target].")
		qdel(medic_post)

	amas_test_undock_evac(came_from)
