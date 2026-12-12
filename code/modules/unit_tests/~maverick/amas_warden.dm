/// A crew member for the warden tests: a mind, and a jumpsuit with sensors on the given setting
/proc/amas_test_crew(turf/spot, new_name, sensor_mode = SENSOR_COORDS)
	var/mob/living/carbon/human/person = amas_test_person(spot, new_name)
	person.mind_initialize()
	if(sensor_mode != SENSOR_OFF)
		var/obj/item/clothing/under/sensor_test/under = new(spot)
		person.equip_to_slot_or_del(under, ITEM_SLOT_ICLOTHING)
		under.set_sensor_mode(sensor_mode)
	return person

/// An AMAS automaton for a job, with its brain driven by hand
/proc/amas_test_responder(turf/spot, job_type, brain_type)
	var/datum/job/job = SSjob.get_job_type(job_type)
	var/mob/living/carbon/human/body = create_amas_automaton(spot, job)
	var/datum/amas_brain/brain = new brain_type(body, spot, null, job)
	STOP_PROCESSING(SSprocessing, brain)
	return brain

/// The warden reads the crew monitor, calls in crew who go down, and sends the right AMAS body to each
/datum/unit_test/amas_warden_sensors

/datum/unit_test/amas_warden_sensors/Run()
	amas_test_reset_wanted()
	TEST_ASSERT_EQUAL(GLOB.amas_job_brains[/datum/job/warden], /datum/amas_brain/security/warden, "Wardens do not get the warden brain.")
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/warden/warden = amas_test_responder(start, /datum/job/warden, /datum/amas_brain/security/warden)
	var/datum/amas_brain/medical/doctor = amas_test_responder(locate(start.x + 1, start.y + 2, start.z), /datum/job/doctor, /datum/amas_brain/medical)
	var/datum/amas_brain/paramedic/paramedic = amas_test_responder(locate(start.x + 2, start.y + 2, start.z), /datum/job/paramedic, /datum/amas_brain/paramedic)
	var/datum/amas_brain/security/officer = amas_test_responder(locate(start.x + 3, start.y + 2, start.z), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += list(warden.body, doctor.body, paramedic.body, officer.body)
	TEST_ASSERT(warden.has_crew_monitor(), "The warden came without a handheld crew monitor.")

	var/datum/amas_watchdog/dispatch/watchdog = SSamas.watchdogs[/datum/amas_watchdog/dispatch]
	TEST_ASSERT_EQUAL(watchdog.measure(), 0, "Dispatch did not ask for a warden with AMAS responders aboard. [watchdog.status_text]")

	var/obj/machinery/computer/crew/console = allocate(/obj/machinery/computer/crew, locate(start.x + 1, start.y, start.z))
	TEST_ASSERT_NOTNULL(console, "No crew monitor for the test.")
	TEST_ASSERT_NOTNULL(warden.find_post(), "The warden found no crew monitor to work from.")

	var/mob/living/carbon/human/patient = amas_test_crew(locate(start.x + 5, start.y, start.z), "Patient Test")
	var/mob/living/carbon/human/quiet = amas_test_crew(locate(start.x + 6, start.y, start.z), "Quiet Test", SENSOR_OFF)
	allocated += list(patient, quiet)
	warden.watch_sensors()
	TEST_ASSERT_EQUAL(warden.sensor_states[WEAKREF(patient)], AMAS_SENSOR_ALIVE, "The warden did not read a healthy crew member as alive.")
	TEST_ASSERT_NULL(warden.sensor_states[WEAKREF(quiet)], "The warden read someone with their sensors off.")
	TEST_ASSERT(!length(warden.incidents), "The warden called in healthy crew.")

	// A beating drops the patient into crit: medical and security both hear about it
	patient.adjust_brute_loss(90)
	patient.adjust_oxy_loss(30)
	quiet.adjust_brute_loss(90)
	quiet.adjust_oxy_loss(30)
	TEST_ASSERT(patient.stat >= SOFT_CRIT, "The patient did not go critical. Health [patient.health].")
	warden.watch_sensors()
	var/list/kinds = list()
	for(var/datum/amas_incident/incident as anything in warden.incidents)
		kinds += incident.kind
		TEST_ASSERT_NOTEQUAL(incident.person_ref?.resolve(), quiet, "The warden called in someone whose sensors are off.")
	TEST_ASSERT(AMAS_INCIDENT_MEDICAL in kinds, "The warden did not call in a crew member who went critical.")
	TEST_ASSERT(AMAS_INCIDENT_VIOLENCE in kinds, "Brute injuries did not count as a possible assault.")
	TEST_ASSERT_EQUAL(length(kinds), 2, "The warden opened the wrong incidents: [english_list(kinds)].")

	warden.work_incidents()
	TEST_ASSERT(!length(warden.incidents), "The warden kept incidents it had someone free for.")
	var/datum/amas_brain/medic = amas_someone_on(patient)
	TEST_ASSERT(istype(medic, /datum/amas_brain/medical) || istype(medic, /datum/amas_brain/paramedic), "No medic was sent to the patient.")
	TEST_ASSERT(istype(medic.current_task, /datum/amas_task/treat_patient), "The medic was not sent to treat the patient.")
	var/datum/amas_task/respond/response = officer.current_task
	TEST_ASSERT(istype(response), "No officer was sent to the possible assault.")
	TEST_ASSERT_EQUAL(response.kind, AMAS_INCIDENT_VIOLENCE, "The officer went to the wrong kind of call.")
	TEST_ASSERT(get_dist(response.target, patient) <= 1, "The officer was not sent to where the patient went down.")

	// Dying is a body for the paramedic, and no second assault call since they were already down
	doctor.end_task()
	paramedic.end_task()
	officer.end_task()
	patient.death()
	warden.watch_sensors()
	TEST_ASSERT_EQUAL(length(warden.incidents), 1, "Dying after going critical did not open exactly one incident.")
	warden.work_incidents()
	var/datum/amas_task/recover_body/recovery = paramedic.current_task
	TEST_ASSERT(istype(recovery), "The paramedic was not sent for the body.")
	TEST_ASSERT_EQUAL(recovery.patient, patient, "The paramedic was sent for the wrong body.")
	TEST_ASSERT_NULL(doctor.current_task, "A doctor was sent for a body.")
	TEST_ASSERT_NULL(officer.current_task, "An officer was sent to someone who was already down.")

	// No crew monitor, at the post or in hand: the warden sees nothing
	var/mob/living/carbon/human/blind_test = amas_test_crew(locate(start.x + 5, start.y + 1, start.z), "Unseen Test")
	allocated += blind_test
	qdel(locate(/obj/item/sensor_device) in warden.body.get_all_contents())
	TEST_ASSERT(!warden.has_crew_monitor(), "The handheld crew monitor was not removed.")
	warden.next_scan = 0
	warden.check_urgent()
	TEST_ASSERT_NULL(warden.sensor_states[WEAKREF(blind_test)], "The warden read sensors away from its post with no handheld.")
	amas_test_reset_wanted()

/// Calls for help over the radio send an officer or a medic to the room named, or to the caller's sensors
/datum/unit_test/amas_warden_calls

/datum/unit_test/amas_warden_calls/Run()
	amas_test_reset_wanted()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/warden/warden = amas_test_responder(start, /datum/job/warden, /datum/amas_brain/security/warden)
	allocated += warden.body

	// A station room the warden can pick out of a message
	var/area/room
	var/turf/room_spot
	for(var/area_type in GLOB.the_station_areas)
		var/area/place = GLOB.areas_by_type[area_type]
		if(isnull(place) || amas_area_named_in("help, someone is attacking me in the [place.name]!") != place)
			continue
		// A room called something like "Security Office" would trip the call words by itself
		if(length(amas_message_words(place.name) & (GLOB.amas_address_words | GLOB.amas_trouble_words | GLOB.amas_medic_words)))
			continue
		room_spot = amas_spot_in_area(place, start.z)
		if(room_spot)
			room = place
			break
	TEST_ASSERT_NOTNULL(room, "No station room could be named in a message.")
	TEST_ASSERT_NULL(amas_area_named_in("help, something is wrong"), "A message with no room in it matched a room.")

	// The responders stand in that room, so it is on their level
	var/datum/amas_brain/medical/doctor = amas_test_responder(room_spot, /datum/job/doctor, /datum/amas_brain/medical)
	var/datum/amas_brain/security/officer = amas_test_responder(room_spot, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += list(doctor.body, officer.body)

	var/mob/living/carbon/human/caller_one = amas_test_crew(locate(start.x + 5, start.y, start.z), "Caller One", SENSOR_OFF)
	var/mob/living/carbon/human/caller_two = amas_test_crew(locate(start.x + 6, start.y, start.z), "Caller Two", SENSOR_COORDS)
	var/mob/living/carbon/human/caller_three = amas_test_crew(locate(start.x + 7, start.y, start.z), "Caller Three", SENSOR_OFF)
	allocated += list(caller_one, caller_two, caller_three)

	// Chatter on the common channel without asking for anyone is left alone
	TEST_ASSERT(!warden.take_call(caller_one, "there was a fight in the [room.name] earlier", FREQ_COMMON), "Common channel chatter about a fight was taken as a call.")
	// Other channels are not the warden's business
	TEST_ASSERT(!warden.take_call(caller_one, "help, fight in the [room.name]", FREQ_SCIENCE), "A call on the science channel was taken.")

	TEST_ASSERT(warden.take_call(caller_one, "help, someone is attacking me in the [room.name]!", FREQ_SECURITY), "A call for help on the security channel was ignored.")
	var/datum/amas_task/respond/response = officer.current_task
	TEST_ASSERT(istype(response), "No officer was sent to the call for help.")
	TEST_ASSERT_EQUAL(get_area(response.target), room, "The officer was sent to the wrong room.")
	TEST_ASSERT(!warden.take_call(caller_one, "help, they're still here in the [room.name]!", FREQ_SECURITY), "The same caller got a second call through right away.")

	// No room named: the caller's sensors say where they are
	officer.end_task()
	officer.body.forceMove(locate(start.x + 3, start.y + 2, start.z))
	TEST_ASSERT(warden.take_call(caller_two, "help security, changeling!", FREQ_SECURITY), "A call with sensors on was ignored.")
	response = officer.current_task
	TEST_ASSERT(istype(response), "No officer was sent to a caller with tracking sensors.")
	TEST_ASSERT_EQUAL(response.target, get_turf(caller_two), "The officer was not sent to the caller's sensor location.")

	// Asking for a medic on the common channel sends a medic, who patches up a hurt person there
	TEST_ASSERT(warden.take_call(caller_three, "I need a medic in the [room.name], I'm bleeding", FREQ_COMMON), "A call for a medic was ignored.")
	var/datum/amas_task/respond/medic_call = doctor.current_task
	TEST_ASSERT(istype(medic_call), "No medic was sent to the call for a medic.")
	TEST_ASSERT_EQUAL(medic_call.kind, AMAS_INCIDENT_CALL_FOR_MEDIC, "The medic was sent on the wrong kind of call.")
	caller_three.adjust_brute_loss(AMAS_MEDBAY_TREATMENT_DAMAGE + 10)
	caller_three.forceMove(get_step(doctor.body, EAST))
	medic_call.target = get_turf(doctor.body)
	TEST_ASSERT_EQUAL(medic_call.find_patient(doctor.body), caller_three, "The medic did not spot the hurt caller.")
	medic_call.do_job(doctor.body)
	TEST_ASSERT_EQUAL(medic_call.patient, caller_three, "The medic did not take the hurt caller as its patient.")
	var/damage_before = caller_three.get_brute_loss()
	medic_call.do_job(doctor.body)
	TEST_ASSERT(caller_three.get_brute_loss() < damage_before, "The medic did not patch up the caller.")
	amas_test_reset_wanted()

/// A wanted suspect's suit sensors move their last known spot, without counting as being seen
/datum/unit_test/amas_warden_leads

/datum/unit_test/amas_warden_leads/Run()
	amas_test_reset_wanted()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/warden/warden = amas_test_responder(start, /datum/job/warden, /datum/amas_brain/security/warden)
	allocated += warden.body
	var/mob/living/carbon/human/suspect = amas_test_crew(locate(start.x + 8, start.y + 4, start.z), "Lead Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Assault", 2, "a test")
	entry.last_seen_turf = start
	entry.last_seen_at = world.time - AMAS_PURSUIT_MEMORY - 1
	var/seen_at = entry.last_seen_at
	TEST_ASSERT(!entry.in_pursuit(), "The suspect still counted as in pursuit.")
	warden.pass_on_leads()
	TEST_ASSERT_EQUAL(entry.last_seen_turf, get_turf(suspect), "The suspect's sensors did not move their last known spot.")
	TEST_ASSERT_EQUAL(entry.last_seen_at, seen_at, "A sensor lead counted as being seen.")

	// Sensors off: no lead
	var/obj/item/clothing/under/sensor_test/under = suspect.w_uniform
	under.set_sensor_mode(SENSOR_OFF)
	entry.last_seen_turf = start
	warden.pass_on_leads()
	TEST_ASSERT_EQUAL(entry.last_seen_turf, start, "The warden tracked a suspect with their sensors off.")
	amas_test_reset_wanted()
