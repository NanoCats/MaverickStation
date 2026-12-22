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

	// The flight deck is for command: nobody else sits there, an officer watches its door, and anyone else inside is trespassing
	var/datum/amas_flight_deck/deck = amas_flight_deck(shuttle)
	if(deck)
		TEST_ASSERT(!deck.turfs[get_turf(seat)], "The janitor picked a seat on the flight deck.")
		var/turf/guarded_door
		for(var/datum/weakref/door_ref as anything in deck.command_doors)
			var/obj/machinery/door/door = door_ref.resolve()
			if(door)
				guarded_door = get_turf(door)
				break
		TEST_ASSERT_NOTNULL(guarded_door, "The flight deck has no cockpit door.")
		// The first officer holds the brig again, so the next one takes the watch
		if(length(brig))
			officer.check_evac()
		var/datum/amas_brain/security/watch_officer = officer
		var/datum/amas_task/board_evac/watch = officer.current_task
		if(length(brig))
			var/mob/living/carbon/human/second_body = create_amas_automaton(aboard, officer_job)
			allocated += second_body
			watch_officer = new(second_body, aboard, null, officer_job)
			STOP_PROCESSING(SSprocessing, watch_officer)
			watch_officer.check_evac()
			watch = watch_officer.current_task
		TEST_ASSERT(istype(watch), "The officer meant to watch the flight deck did not board.")
		TEST_ASSERT(watch.guarding, "No officer kept watch on the flight deck: [watch.describe()].")
		TEST_ASSERT(!deck.turfs[get_turf(watch.target)], "The flight deck watch stands on the flight deck.")
		watch_officer.body.forceMove(get_turf(watch.target))
		// Someone with no access steps onto the flight deck, where the watch can see them
		var/turf/on_deck
		var/closest = INFINITY
		var/list/in_sight = view(AMAS_WITNESS_RANGE, watch_officer.body)
		for(var/turf/open/spot as anything in deck.turfs)
			if(amas_free_standing_spot(spot) && (spot in in_sight) && get_dist(spot, watch.target) < closest)
				closest = get_dist(spot, watch.target)
				on_deck = spot
		TEST_ASSERT_NOTNULL(on_deck, "The flight deck watch cannot see any of the flight deck.")
		var/mob/living/carbon/human/stowaway = amas_test_person(on_deck, "Stowaway Test")
		allocated += stowaway
		stowaway.mind_initialize()
		TEST_ASSERT(amas_is_trespassing(stowaway), "Someone with no access on the flight deck was not trespassing.")
		watch.look_for_deck_trespass()
		var/datum/amas_task/trespass_check/check = watch_officer.current_task
		TEST_ASSERT(istype(check), "The flight deck watch did nothing about someone on the flight deck.")
		TEST_ASSERT_EQUAL(check.target, stowaway, "The flight deck watch went after someone else.")
		TEST_ASSERT_EQUAL(check.place_name, "the flight deck", "The flight deck watch called the place something else.")
		TEST_ASSERT(check.evac_ok(shuttle), "Clearing the flight deck made way for boarding.")
		// Command crew belong there
		var/obj/item/card/id/advanced/card = new(on_deck)
		card.access = list(ACCESS_COMMAND)
		TEST_ASSERT(stowaway.put_in_hands(card), "The test could not hand the stowaway a command ID.")
		TEST_ASSERT(!amas_is_trespassing(stowaway), "Command crew on the flight deck counted as trespassing.")
		amas_test_reset_wanted()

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

/// A minute or so before the shuttle lands, units drop what can wait and walk to the departure lounge, and miners stop setting out
/datum/unit_test/amas_evac_gather

/datum/unit_test/amas_evac_gather/Run()
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	var/list/lounge = amas_departure_floor()
	if(isnull(shuttle) || !length(lounge))
		TEST_NOTICE(src, "This map has no emergency shuttle or no departure lounge.")
		return
	var/turf/start
	for(var/i in 1 to 20)
		var/turf/candidate = get_safe_random_station_turf()
		if(candidate && !istype(get_area(candidate), /area/station/hallway/secondary/exit/departure_lounge))
			start = candidate
			break
	TEST_ASSERT_NOTNULL(start, "No station floor outside departures to start from.")
	var/old_mode = shuttle.mode
	var/old_timer = shuttle.timer
	var/old_timer_length = shuttle.last_timer_length
	shuttle.mode = SHUTTLE_CALL
	shuttle.setTimer(5 MINUTES)
	TEST_ASSERT(amas_evac_called(), "A called shuttle does not count as an evacuation.")
	TEST_ASSERT(!amas_evac_gathering(), "Units head for departures five minutes before the shuttle lands.")
	shuttle.setTimer(60 SECONDS)
	TEST_ASSERT(amas_evac_gathering(), "Units do not head for departures a minute before the shuttle lands.")

	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor_body = create_amas_automaton(start, janitor_job)
	allocated += janitor_body
	var/datum/amas_brain/janitor/janitor = new(janitor_body, start, null, janitor_job)
	STOP_PROCESSING(SSprocessing, janitor)
	janitor.current_task = new /datum/amas_task/patrol(janitor)
	janitor.check_evac()
	TEST_ASSERT(istype(janitor.current_task, /datum/amas_task/gather_for_evac), "The janitor kept patrolling a minute before the shuttle lands: [janitor.current_task?.type].")
	TEST_ASSERT(istype(get_area(janitor.current_task.target), /area/station/hallway/secondary/exit/departure_lounge), "The janitor is not heading for the departure lounge.")
	TEST_ASSERT_EQUAL(janitor.path_length_cap(), AMAS_EVAC_PATH_LENGTH, "The walk to departures is held to the everyday route length.")
	janitor.end_task()

	// Cut off for minutes, a unit tries again soon while the shuttle waits
	var/came_from = amas_test_dock_evac()
	if(came_from)
		janitor.stranded_until = world.time + 2 MINUTES
		janitor.think()
		TEST_ASSERT(janitor.stranded_until <= world.time + AMAS_EVAC_STRANDED_RETRY, "A unit cut off from its route waits minutes while the shuttle is docked.")
		amas_test_undock_evac(came_from)
	qdel(janitor)
	// Put the shuttle's clock back as it was, so a later test that docks it does not find it overdue to leave
	shuttle.mode = old_mode
	shuttle.timer = old_timer
	shuttle.last_timer_length = old_timer_length
