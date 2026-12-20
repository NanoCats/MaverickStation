/// A unit says it is leaving unsafe work once per hazard, and units near each other do not all say it in turn
/datum/unit_test/amas_hazard_announce

/datum/unit_test/amas_hazard_announce/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/trouble = locate(start.x + 3, start.y, start.z)
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/first_body = create_amas_automaton(start, janitor_job)
	allocated += first_body
	var/datum/amas_brain/janitor/first = new(first_body, start, null, janitor_job)
	first.paused = TRUE
	var/mob/living/carbon/human/second_body = create_amas_automaton(locate(start.x + 1, start.y, start.z), janitor_job)
	allocated += second_body
	var/datum/amas_brain/janitor/second = new(second_body, start, null, janitor_job)
	second.paused = TRUE
	SSamas.hazard_calls.Cut()

	TEST_ASSERT(first.announce_hazard(AMAS_REASON_TOO_DANGEROUS, "carp one", trouble, "the carp"), "A unit did not say it was leaving unsafe work.")
	first.next_danger_say = 0
	TEST_ASSERT(!first.announce_hazard(AMAS_REASON_TOO_DANGEROUS, "carp one", trouble, "the carp"), "A unit said it again about the same carp.")
	TEST_ASSERT(!second.announce_hazard(AMAS_REASON_TOO_DANGEROUS, "carp two", trouble, "the carp"), "A second unit nearby repeated the same warning.")
	TEST_ASSERT(second.announce_hazard(AMAS_REASON_FIRE, "fire", trouble), "Another kind of trouble nearby was kept quiet.")

	// Once the nearby call is old, a new hazard gets its own word
	SSamas.hazard_calls.Cut()
	first.next_danger_say = 0
	TEST_ASSERT(first.announce_hazard(AMAS_REASON_TOO_DANGEROUS, "carp three", trouble, "the carp"), "A new hazard was kept quiet.")

	for(var/key in list("unsafe_creature", "unsafe_fire", "unsafe_heat"))
		var/line = first.amas_line(key, list("%place%" = "the bar", "%what%" = "the carp", "%What%" = "The carp"))
		TEST_ASSERT(length(line), "There is no line for [key].")
		TEST_ASSERT(!findtext(line, "%"), "A [key] line was left with a blank in it: [line]")
	SSamas.hazard_calls.Cut()

/// Medics take more risk for a life at stake, going by the patient, and still look after themselves
/datum/unit_test/amas_medic_tolerance

/datum/unit_test/amas_medic_tolerance/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/patient_spot = locate(start.x + 2, start.y, start.z)
	var/turf/creature_spot = locate(start.x + 4, start.y, start.z)
	var/datum/job/paramedic_job = SSjob.get_job_type(/datum/job/paramedic)
	var/mob/living/carbon/human/medic_body = create_amas_automaton(start, paramedic_job)
	allocated += medic_body
	var/datum/amas_brain/paramedic/medic = new(medic_body, start, null, paramedic_job)
	medic.paused = TRUE
	TEST_ASSERT(medic.urgent_medic, "Paramedics do not take more risk for a patient.")

	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, patient_spot)
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, creature_spot)
	carp.ai_controller?.set_ai_status(AI_STATUS_OFF)

	// Someone dying in front of it: it keeps working next to the creature
	patient.set_stat(SOFT_CRIT)
	TEST_ASSERT_EQUAL(amas_patient_urgency(patient), AMAS_URGENCY_CRITICAL, "A patient in critical condition is not urgent.")
	var/datum/amas_task/treat_patient/treat = new(medic)
	treat.target = patient
	medic.give_task(treat)
	TEST_ASSERT_EQUAL(medic.medical_urgency(), AMAS_URGENCY_CRITICAL, "The medic does not see its patient as critical.")
	TEST_ASSERT(medic.current_hazard_tolerance() & AMAS_HAZARD_CREATURES, "A medic with a critical patient still minds creatures.")
	TEST_ASSERT(!(medic.current_hazard_tolerance() & AMAS_HAZARD_HEAT), "A medic will stand in air hot enough to hurt it.")
	TEST_ASSERT_EQUAL(medic.danger_flee_range(), AMAS_URGENT_FLEE_RANGE, "A medic with a critical patient runs from creatures as early as ever.")
	medic.hazard_checked_at = 0
	TEST_ASSERT(!medic.check_workplace(), "A medic left a critical patient for an idle carp.")
	TEST_ASSERT_EQUAL(medic.current_task, treat, "A medic dropped a critical patient.")

	// Badly hurt itself, it goes back to ordinary caution
	var/old_health = medic_body.health
	for(var/i in 1 to 20)
		if(medic_body.health < medic_body.maxHealth * 0.45)
			break
		medic_body.adjust_brute_loss(10)
	TEST_ASSERT_EQUAL(medic.medical_urgency(), AMAS_URGENCY_ROUTINE, "A badly hurt medic kept taking risks for a patient ([medic_body.health] of [old_health]).")
	medic_body.fully_heal()

	// Driven off the same patient twice, it stops walking back into it
	medic.note_driven_off(patient)
	TEST_ASSERT_EQUAL(medic.medical_urgency(), AMAS_URGENCY_CRITICAL, "One retreat was enough to stop the medic.")
	medic.note_driven_off(patient)
	TEST_ASSERT_EQUAL(medic.medical_urgency(), AMAS_URGENCY_ROUTINE, "A medic driven off twice kept going back.")
	medic.driven_off.Cut()

	// Someone awake and only a little hurt is routine work, and routine work defers
	patient.set_stat(STABLE)
	TEST_ASSERT_EQUAL(amas_patient_urgency(patient), AMAS_URGENCY_ROUTINE, "A conscious patient counts as urgent.")
	medic.hazard_checked_at = 0
	TEST_ASSERT(medic.check_workplace(), "A medic kept routine work next to a carp.")
	TEST_ASSERT_NULL(medic.current_task, "Routine medical work was not dropped.")
	TEST_ASSERT(!medic.is_reachable(patient), "The patient was picked again at once.")
	var/wait = medic.note_driven_off(patient)
	TEST_ASSERT_EQUAL(wait, AMAS_HAZARD_DEFER_TIME * 2, "The second retreat from the same work did not wait longer.")
	medic.driven_off.Cut()
	medic.skip_until.Cut()
	medic.danger_until = 0

	// A call for a medic is a medic's job like any other, and goes back on the board when it is left
	var/datum/amas_task/respond/answering = new(medic)
	answering.kind = AMAS_INCIDENT_CALL_FOR_MEDIC
	answering.target = patient_spot
	answering.call_expires_at = world.time + 5 MINUTES
	TEST_ASSERT(!answering.exempt_from_hazards(), "A call for a medic ignores danger like a security call.")
	TEST_ASSERT_EQUAL(answering.patient_urgency(), AMAS_URGENCY_REVIVABLE, "A call for a medic nobody has seen yet is not taken seriously.")
	var/datum/amas_task/respond/violence = new(medic)
	TEST_ASSERT(violence.exempt_from_hazards(), "A report of violence is dropped for danger.")
	qdel(violence)
	medic.give_task(answering)
	TEST_ASSERT(medic.current_hazard_tolerance() & AMAS_HAZARD_WILDLIFE, "A call for a medic does not put up with idle wildlife.")
	medic.hazard_checked_at = 0
	TEST_ASSERT(!medic.check_workplace(), "A medic left a call for an idle carp.")
	var/list/before = GLOB.amas.medical_watch.incidents.Copy()
	for(var/i in 1 to 20)
		if(medic_body.health < medic_body.maxHealth * 0.45)
			break
		medic_body.adjust_brute_loss(10)
	medic.hazard_checked_at = 0
	TEST_ASSERT(medic.check_workplace(), "A badly hurt medic kept answering a call next to a carp.")
	var/datum/amas_incident/requeued
	for(var/datum/amas_incident/incident as anything in GLOB.amas.medical_watch.incidents - before)
		requeued = incident
	TEST_ASSERT_NOTNULL(requeued, "A call left for danger was lost.")
	TEST_ASSERT_EQUAL(requeued.kind, AMAS_INCIDENT_CALL_FOR_MEDIC, "A call left for danger came back as something else.")
	TEST_ASSERT(requeued.held_until > world.time, "A call left for danger is handed out again at once.")
	TEST_ASSERT_EQUAL(requeued.expires_at, answering.call_expires_at, "A call left for danger got a new deadline.")
	GLOB.amas.medical_watch.incidents -= requeued
	qdel(requeued)
	medic_body.fully_heal()

/// A failed emitter room is only worked out again when the emitters near the crystal change
/datum/unit_test/amas_emitter_room_recheck

/datum/unit_test/amas_emitter_room_recheck/Run()
	var/datum/amas_emitter_room/room = new(null)
	TEST_ASSERT_EQUAL(room.status, AMAS_EMITTER_ROOM_FAILED, "A room with no chamber was not failed.")
	TEST_ASSERT_EQUAL(room.signature, "none", "A room with no crystal got a layout.")
	room.noted_at = 0
	TEST_ASSERT(!room.recheck(), "Nothing changed and the room was found anyway.")
	TEST_ASSERT_EQUAL(room.noted_at, world.time, "Looking again did not reset the time to the next look.")
	room.signature = "something else"
	room.recheck()
	TEST_ASSERT_EQUAL(room.signature, "none", "A changed layout was not noted.")
	TEST_ASSERT_EQUAL(room.status, AMAS_EMITTER_ROOM_FAILED, "A second look with nothing to go by found a room.")
	qdel(room)

	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(run_loc_floor_bottom_left, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, run_loc_floor_bottom_left, null, engineer_job)
	brain.paused = TRUE
	var/was_unknown = SSamas.engine_workspace_unknown_at
	SSamas.engine_workspace_unknown_at = 0
	TEST_ASSERT_NULL(brain.engine_holdup(), "The engine was put on hold with nothing wrong.")
	SSamas.engine_workspace_unknown_at = was_unknown

/// The no-progress clock does not run while the unit is carried, held, or not thinking, but going round in circles still counts
/datum/unit_test/amas_stall_exclusions

/datum/unit_test/amas_stall_exclusions/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(start, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, start, null, miner_job)
	brain.paused = TRUE
	var/obj/item/stack/sheet/iron/thing = allocate(/obj/item/stack/sheet/iron, locate(start.x + 5, start.y, start.z))
	var/datum/amas_task/test_stall/task = new(brain)
	task.target = thing
	brain.give_task(task)
	brain.last_progress_at = world.time - AMAS_STALL_TIME * 10

	// Pulled along by someone, it is not stuck
	var/mob/living/carbon/human/puller = allocate(/mob/living/carbon/human/consistent, locate(start.x, start.y + 1, start.z))
	puller.start_pulling(automaton)
	TEST_ASSERT(brain.being_moved(), "Being pulled does not count as being moved.")
	brain.task_started_at = world.time - AMAS_STALL_TIME * 2
	TEST_ASSERT(!brain.check_stall(), "A unit being pulled was called stuck.")
	puller.stop_pulling()
	TEST_ASSERT(!brain.check_stall(), "A unit let go after being pulled was called stuck at once.")

	// Time it was not thinking comes off the clock
	brain.task_started_at = world.time - AMAS_STALL_TIME - 1
	brain.stall_clock_from = brain.task_started_at
	brain.stall_checked_at = world.time - AMAS_STALL_TIME
	TEST_ASSERT(!brain.check_stall(), "Time spent not thinking counted against the unit.")
	brain.stall_credit = 0
	brain.stall_clock_from = 0

	// Getting closer to the work counts as getting somewhere
	brain.task_started_at = world.time - AMAS_STALL_TIME - 1
	automaton.forceMove(locate(start.x + 2, start.y, start.z))
	TEST_ASSERT(!brain.check_stall(), "A unit walking up to its work was called stuck.")

	// Walking away and back to the same spot is not progress
	automaton.forceMove(start)
	brain.check_stall()
	automaton.forceMove(locate(start.x + 2, start.y, start.z))
	brain.stall_best_at = world.time - AMAS_STALL_TIME - 1
	brain.stall_checked_at = world.time
	TEST_ASSERT(brain.check_stall(), "Going back and forth kept a unit from being called stuck.")
	TEST_ASSERT_NULL(brain.current_task, "A unit going in circles kept its job.")

	// The job it left is free for another unit at once
	var/mob/living/carbon/human/other_body = create_amas_automaton(start, miner_job)
	allocated += other_body
	var/datum/amas_brain/mining/other = new(other_body, start, null, miner_job)
	other.paused = TRUE
	var/list/claimed = SSamas.claimed_targets(/datum/amas_task/test_stall, other)
	TEST_ASSERT(!claimed[thing], "A job a unit gave up on is still claimed.")
	TEST_ASSERT(other.is_reachable(thing), "Another unit may not pick up a job one unit gave up on.")
