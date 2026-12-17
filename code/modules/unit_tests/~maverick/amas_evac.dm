/// Docks the emergency shuttle at the station for a test. Returns the port it came from, to send it back with amas_test_undock_evac().
/proc/amas_test_dock_evac()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	var/obj/docking_port/stationary/came_from = shuttle.get_docked()
	if(shuttle.initiate_docking(SSshuttle.getDock("emergency_home"), force = TRUE) != DOCKING_SUCCESS)
		return null
	shuttle.mode = SHUTTLE_DOCKED
	return came_from || TRUE

/proc/amas_test_undock_evac(obj/docking_port/stationary/came_from)
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(istype(came_from))
		shuttle.initiate_docking(came_from, force = TRUE)
	shuttle.mode = SHUTTLE_IDLE

/// When the emergency shuttle docks, units get aboard: crew take a seat, medics the infirmary, security the brig
/datum/unit_test/amas_evac_board

/datum/unit_test/amas_evac_board/Run()
	if(isnull(SSshuttle.emergency) || isnull(SSshuttle.getDock("emergency_home")))
		return // This map has no emergency shuttle run
	TEST_ASSERT_NULL(amas_evac_shuttle(), "AMAS saw an evacuation with the shuttle away.")
	var/came_from = amas_test_dock_evac()
	TEST_ASSERT_NOTNULL(came_from, "The emergency shuttle could not dock at the station for the test.")
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	TEST_ASSERT_EQUAL(amas_evac_shuttle(), shuttle, "AMAS did not see the docked shuttle as an evacuation.")
	var/list/floor = amas_shuttle_floor(shuttle)
	TEST_ASSERT(length(floor), "The docked shuttle has no floor.")
	var/turf/aboard
	for(var/turf/open/spot as anything in floor)
		if(amas_free_standing_spot(spot) && !istype(spot.loc, /area/shuttle/escape/brig))
			aboard = spot
			break
	TEST_ASSERT_NOTNULL(aboard, "The docked shuttle has no free floor outside its brig.")
	TEST_ASSERT_EQUAL(aboard.z, shuttle.z, "The shuttle's floor is not on its level.")

	// A janitor drops its work and makes for a seat, outside the brig
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor_body = create_amas_automaton(aboard, janitor_job)
	allocated += janitor_body
	var/datum/amas_brain/janitor/janitor = new(janitor_body, aboard, null, janitor_job)
	STOP_PROCESSING(SSprocessing, janitor)
	janitor.current_task = new /datum/amas_task/patrol(janitor)
	janitor.check_evac()
	var/datum/amas_task/board_evac/boarding = janitor.current_task
	TEST_ASSERT(istype(boarding), "The janitor did not drop its patrol to board the shuttle.")
	var/obj/structure/chair/seat = boarding.target
	TEST_ASSERT(istype(seat), "The janitor did not pick a seat aboard: [boarding.target].")
	TEST_ASSERT(amas_on_shuttle(seat, shuttle), "The janitor's seat is not on the shuttle.")
	TEST_ASSERT(!istype(get_area(seat), /area/shuttle/escape/brig), "The janitor picked a seat in the shuttle brig.")
	TEST_ASSERT(janitor.has_real_work(), "A unit boarding the shuttle could doze off.")
	// Sitting down once there
	janitor_body.forceMove(get_turf(seat))
	TEST_ASSERT(!boarding.act_from_range(janitor_body), "The janitor kept walking once on its seat.")
	boarding.do_job(janitor_body)
	TEST_ASSERT_EQUAL(janitor_body.buckled, seat, "The janitor did not sit down in its seat.")
	TEST_ASSERT(boarding.still_needed(), "The janitor got up while the shuttle waited.")

	// A doctor stands by the infirmary's beds, if the shuttle has any, and goes to the injured aboard
	var/list/fittings = amas_shuttle_infirmary(shuttle)
	var/datum/job/doctor_job = SSjob.get_job_type(/datum/job/doctor)
	var/mob/living/carbon/human/doctor_body = create_amas_automaton(aboard, doctor_job)
	allocated += doctor_body
	var/datum/amas_brain/medical/doctor = new(doctor_body, aboard, null, doctor_job)
	STOP_PROCESSING(SSprocessing, doctor)
	doctor.check_evac()
	var/datum/amas_task/board_evac/medic_post = doctor.current_task
	TEST_ASSERT(istype(medic_post), "The doctor did not board the shuttle.")
	if(length(fittings))
		var/by_a_bed = FALSE
		for(var/obj/fitting as anything in fittings)
			if(get_dist(fitting, medic_post.target) <= 1)
				by_a_bed = TRUE
		TEST_ASSERT(by_a_bed, "The doctor's post is not beside the shuttle infirmary.")
	var/mob/living/carbon/human/patient = amas_test_person(aboard, "Patient Test")
	allocated += patient
	patient.mind_initialize()
	patient.adjust_brute_loss(60)
	TEST_ASSERT(amas_needs_treatment(patient), "The test patient did not need treatment.")
	medic_post.look_for_patients()
	var/datum/amas_task/treat_patient/treat = doctor.current_task
	TEST_ASSERT(istype(treat), "The doctor did not go to the injured aboard.")
	TEST_ASSERT_EQUAL(treat.target, patient, "The doctor went to someone other than the injured aboard.")
	TEST_ASSERT(treat.evac_ok(shuttle), "Treating someone aboard made way for boarding.")

	// Security holds the brig, if the shuttle has one, and an arrest ends cuffed to a brig seat
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(aboard, officer_job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, aboard, null, officer_job)
	STOP_PROCESSING(SSprocessing, officer)
	officer.check_evac()
	var/datum/amas_task/board_evac/brig_post = officer.current_task
	TEST_ASSERT(istype(brig_post), "The officer did not board the shuttle.")
	var/list/brig = amas_shuttle_brig_floor(shuttle)
	if(length(brig))
		TEST_ASSERT(istype(get_area(brig_post.target), /area/shuttle/escape/brig), "The officer did not take up a post in the shuttle brig.")
		var/mob/living/carbon/human/prisoner = amas_test_person(aboard, "Prisoner Test")
		allocated += prisoner
		prisoner.set_handcuffed(new /obj/item/restraints/handcuffs(prisoner))
		var/datum/amas_task/arrest/arrest = new(officer)
		arrest.set_suspect(prisoner)
		officer.give_task(arrest)
		arrest.start_escort(officer_body)
		TEST_ASSERT_NOTNULL(arrest.evac_brig_seat, "The arrest did not head for a seat in the shuttle brig.")
		TEST_ASSERT(istype(get_area(arrest.evac_brig_seat), /area/shuttle/escape/brig), "The prisoner's seat is not in the shuttle brig.")
		var/obj/structure/chair/brig_seat = arrest.evac_brig_seat
		arrest.jail(officer_body)
		TEST_ASSERT_EQUAL(prisoner.buckled, brig_seat, "The prisoner was not buckled to the shuttle brig seat.")
		TEST_ASSERT(prisoner.handcuffed, "The prisoner was uncuffed in the shuttle brig.")
		if(prisoner.buckled)
			prisoner.buckled.unbuckle_mob(prisoner, force = TRUE)

	if(janitor_body.buckled)
		janitor_body.buckled.unbuckle_mob(janitor_body, force = TRUE)
	amas_test_undock_evac(came_from)
	TEST_ASSERT_NULL(amas_evac_shuttle(), "AMAS still saw an evacuation once the shuttle was away.")

/// Roundstart staffing starts a body at its job's spawn point in the department, like crew, not at the factory or arrivals
/datum/unit_test/amas_roundstart_in_department

/datum/unit_test/amas_roundstart_in_department/Run()
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/turf/spot = amas_roundstart_spot(engineer_job)
	if(isnull(spot))
		return // This map has no free engineer spawn point
	TEST_ASSERT(istype(get_area(spot), /area/station/engineering), "The engineer spawn point picked is outside engineering: [get_area_name(spot, TRUE)].")
	var/datum/amas_watchdog/power/watchdog = SSamas.watchdogs[/datum/amas_watchdog/power]
	if(isnull(SSamas.pick_factory()))
		return // No factory to make a cyborg for this map
	// The real roundstart staffing may already have filled power, so make room for the bodies started here
	var/old_max = watchdog.max_bodies
	watchdog.max_bodies = 100
	var/mob/living/silicon/robot/unit = SSamas.place_roundstart_unit(watchdog, spot)
	if(!istype(unit))
		watchdog.max_bodies = old_max
	TEST_ASSERT(istype(unit), "No engineering cyborg was started for roundstart staffing.")
	allocated += unit
	TEST_ASSERT_EQUAL(get_turf(unit), spot, "The roundstart cyborg did not start at the engineer spawn point.")
	var/datum/amas_brain/brain = SSamas.units[unit]
	TEST_ASSERT_NOTNULL(brain, "The roundstart cyborg has no brain.")
	STOP_PROCESSING(SSprocessing, brain)
	TEST_ASSERT(istype(brain.home, /obj/machinery/cyborg_factory), "The roundstart cyborg's home is not its factory.")
	TEST_ASSERT_EQUAL(brain.assignment, watchdog, "The roundstart cyborg is not assigned to power.")
	// The spot is taken now, so the next body gets another one, or none
	TEST_ASSERT_NOTEQUAL(amas_roundstart_spot(engineer_job), spot, "A taken spawn point was handed out again.")

	var/turf/automaton_spot = amas_roundstart_spot(engineer_job)
	// Power sends only cyborgs. A function that also sends automatons starts them the same way.
	if(isnull(automaton_spot) || isnull(watchdog.dispatch_automaton_brain))
		watchdog.max_bodies = old_max
		return
	var/mob/living/carbon/human/automaton = SSamas.place_roundstart_automaton(watchdog, engineer_job, automaton_spot)
	watchdog.max_bodies = old_max
	TEST_ASSERT(istype(automaton), "No engineer automaton was started for roundstart staffing.")
	allocated += automaton
	TEST_ASSERT_EQUAL(get_turf(automaton), automaton_spot, "The roundstart automaton did not start at the engineer spawn point.")
	var/datum/amas_brain/automaton_brain = SSamas.automatons[automaton]
	STOP_PROCESSING(SSprocessing, automaton_brain)
