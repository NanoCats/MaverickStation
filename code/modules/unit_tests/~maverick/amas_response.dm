/// Makes a wanted entry look like it went unanswered for longer than AMAS allows
/proc/amas_test_age_entry(datum/amas_wanted/entry)
	entry.active_since = world.time - AMAS_UNANSWERED_TIME - 1
	entry.answered_at = 0

/// A test player in a job, counted as a player for AMAS
/proc/amas_test_player(turf/spot, new_name, job_type)
	var/mob/living/carbon/human/person = amas_test_crew(spot, new_name)
	person.mind.set_assigned_role(SSjob.get_job_type(job_type))
	GLOB.player_list += person
	return person

/// Trouble nobody from security comes near counts as security failing, sends AMAS backup and stops the handover
/datum/unit_test/amas_security_failing
	var/list/players = list()

/datum/unit_test/amas_security_failing/Run()
	amas_test_reset_wanted()
	var/turf/corner = run_loc_floor_bottom_left
	var/datum/amas_watchdog/security/watchdog = SSamas.watchdogs[/datum/amas_watchdog/security]

	var/mob/living/carbon/human/thief = amas_test_crew(corner, "Thief Test")
	allocated += thief
	var/datum/amas_wanted/thief_entry = SSamas.get_or_make_wanted(thief)
	thief_entry.add_charge("Test theft", 2, "test")
	TEST_ASSERT(thief_entry.active_since, "A new wanted entry has no start time.")
	amas_test_age_entry(thief_entry)
	SSamas.track_security_response()
	TEST_ASSERT(thief_entry.unanswered(), "A two-star thief nobody came near is not unanswered.")
	TEST_ASSERT(!SSamas.security_failing(), "One unanswered two-star thief made security fail.")

	var/mob/living/carbon/human/vandal = amas_test_crew(locate(corner.x + 1, corner.y, corner.z), "Vandal Test")
	allocated += vandal
	var/datum/amas_wanted/vandal_entry = SSamas.get_or_make_wanted(vandal)
	vandal_entry.add_charge("Test vandalism", 2, "test")
	amas_test_age_entry(vandal_entry)
	SSamas.track_security_response()
	TEST_ASSERT(SSamas.security_failing(), "Two unanswered wanted people did not make security fail.")

	// Player security aboard but failing counts as short, so AMAS sends backup
	var/mob/living/carbon/human/officer = amas_test_player(corner, "Lazy Officer", /datum/job/security_officer)
	players += officer
	allocated += officer
	officer.moveToNullspace()
	SSamas.track_security_response()
	TEST_ASSERT(SSamas.security_failing(), "A player officer nowhere near answered the trouble.")
	TEST_ASSERT_EQUAL(watchdog.measure(), 0, "With player security failing, the security watchdog did not ask for backup.")

	// An AMAS officer does not hand over to player security that is failing
	var/datum/amas_brain/security/amas_officer = amas_test_responder(corner, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += amas_officer.body
	amas_officer.body.moveToNullspace()
	amas_officer.assignment = watchdog
	var/old_delay = SSamas.security_handoff_delay
	SSamas.security_handoff_delay = 0
	amas_officer.check_recall()
	TEST_ASSERT(!amas_officer.handing_off, "An AMAS officer handed over to player security that is failing.")

	// The player officer shows up, and security is answering again
	officer.forceMove(locate(corner.x + 1, corner.y + 1, corner.z))
	SSamas.track_security_response()
	TEST_ASSERT(!thief_entry.unanswered(), "An officer standing by the thief did not answer them.")
	TEST_ASSERT(!SSamas.security_failing(), "Security still fails with an officer on the scene.")
	TEST_ASSERT_EQUAL(watchdog.measure(), 1, "With player security answering, the watchdog still asked for backup.")
	amas_officer.body.forceMove(run_loc_floor_top_right)
	amas_officer.check_recall()
	amas_officer.body.moveToNullspace()
	TEST_ASSERT(amas_officer.handing_off || amas_officer.going_off_duty, "An AMAS officer did not hand over to player security that answers trouble.")
	SSamas.security_handoff_delay = old_delay

	// Three stars nobody answers is enough on its own
	amas_test_reset_wanted()
	officer.moveToNullspace()
	var/mob/living/carbon/human/brawler = amas_test_crew(corner, "Brawler Test")
	allocated += brawler
	var/datum/amas_wanted/brawler_entry = SSamas.get_or_make_wanted(brawler)
	brawler_entry.add_charge("Test assault", 3, "test")
	amas_test_age_entry(brawler_entry)
	SSamas.track_security_response()
	TEST_ASSERT(SSamas.security_failing(), "An unanswered three-star brawler did not make security fail.")
	amas_test_reset_wanted()

/datum/unit_test/amas_security_failing/Destroy()
	GLOB.player_list -= players
	players = null
	SSamas.security_failing_now = FALSE
	SSamas.unanswered_names.Cut()
	return ..()

/// The AMAS core leaves the alert to heads who can call it, steps in when they let trouble go, respects a manual change, and calls red at once on a nukie
/datum/unit_test/amas_alert_override
	var/obj/machinery/amas_ai_core/old_core
	var/list/players = list()

/datum/unit_test/amas_alert_override/Run()
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.clear_pending_alert()
	SSamas.security_failing_now = FALSE

	// With a captain aboard, the heads get their chance first
	var/mob/living/carbon/human/captain = amas_test_player(run_loc_floor_bottom_left, "Captain Test", /datum/job/captain)
	players += captain
	allocated += captain
	TEST_ASSERT(SSamas.heads_can_call_alert(), "A captain aboard cannot call the alert.")
	TEST_ASSERT(!SSamas.runs_the_station(), "AMAS runs the station with a captain aboard and security fine.")
	TEST_ASSERT(!SSamas.request_alert(SEC_LEVEL_RED, "test trouble"), "The AMAS core raised the alert over the captain's head.")
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_GREEN, "The alert went up with a captain aboard.")
	TEST_ASSERT_EQUAL(SSamas.pending_alert_level, SEC_LEVEL_RED, "The AMAS core is not holding red alert for the captain.")
	SSamas.check_pending_alert()
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_GREEN, "The AMAS core did not give the captain time to call it.")

	// The captain lets it go too long
	SSamas.pending_alert_since = world.time - AMAS_ALERT_HEADS_GRACE
	SSamas.check_pending_alert()
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_RED, "The AMAS core did not step in once the captain let the nukie go.")
	TEST_ASSERT(isnull(SSamas.pending_alert_level), "The AMAS core still holds an alert it raised.")
	TEST_ASSERT(isnull(SSamas.manual_alert_at), "The AMAS core's own alert change counted as a manual one.")

	// Someone turns it back down by hand, and AMAS leaves it alone
	SSsecurity_level.set_level(SEC_LEVEL_BLUE, FALSE)
	TEST_ASSERT(SSamas.alert_overridden(), "A manual alert change did not override AMAS.")
	GLOB.player_list -= captain
	TEST_ASSERT(SSamas.runs_the_station(), "AMAS does not run the station with nobody to call the alert.")
	TEST_ASSERT(!SSamas.threat_called_in("NUKIE", run_loc_floor_bottom_left), "The AMAS core raised the alert again right after a manual change.")
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_BLUE, "The alert went up during a manual override.")

	// A manual change drops an alert AMAS was holding for the heads
	GLOB.player_list += captain
	SSamas.manual_alert_at = null
	TEST_ASSERT(!SSamas.request_alert(SEC_LEVEL_RED, "test trouble"), "The AMAS core raised the alert over the captain's head.")
	TEST_ASSERT_EQUAL(SSamas.pending_alert_level, SEC_LEVEL_RED, "The AMAS core is not holding red alert for the captain.")
	SSsecurity_level.set_level(SEC_LEVEL_AMBER, FALSE)
	TEST_ASSERT(isnull(SSamas.pending_alert_level), "A manual change did not drop the alert AMAS was holding.")

	// Heads who let security fail lose the call too
	SSamas.manual_alert_at = null
	SSamas.security_failing_now = TRUE
	TEST_ASSERT(SSamas.runs_the_station(), "AMAS does not step in when security is failing.")
	TEST_ASSERT(SSamas.request_alert(SEC_LEVEL_RED, "test trouble"), "The AMAS core did not raise the alert with security failing.")

	// A nukie sighting goes to red at once, captain or not
	SSamas.security_failing_now = FALSE
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	TEST_ASSERT(SSamas.heads_can_call_alert(), "The captain left the test early.")
	TEST_ASSERT(SSamas.threat_called_in("NUKIE", run_loc_floor_bottom_left), "A nukie sighting did not raise the alert at once.")
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_RED, "A nukie sighting did not go straight to red.")

/datum/unit_test/amas_alert_override/Destroy()
	GLOB.player_list -= players
	players = null
	SSamas.security_failing_now = FALSE
	SSamas.clear_pending_alert()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.ai_core = old_core
	old_core = null
	return ..()

/// At red alert anyone may carry weapons. Below it, officers take unattended contraband to evidence.
/datum/unit_test/amas_contraband
	var/list/old_areas = list()

/datum/unit_test/amas_contraband/Run()
	amas_test_reset_wanted()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	var/turf/corner = run_loc_floor_bottom_left
	for(var/obj/item/thing in corner)
		qdel(thing)

	// Weapons are free at red alert
	var/mob/living/carbon/human/carrier = amas_test_crew(corner, "Carrier Test")
	allocated += carrier
	var/obj/item/gun/ballistic/automatic/pistol/pistol = allocate(/obj/item/gun/ballistic/automatic/pistol)
	carrier.put_in_hands(pistol)
	TEST_ASSERT_EQUAL(amas_illegal_weapon_on(carrier), pistol, "A pistol without a permit was not flagged on green.")
	SSsecurity_level.set_level(SEC_LEVEL_RED, FALSE)
	TEST_ASSERT_NULL(amas_illegal_weapon_on(carrier), "A pistol was flagged at red alert.")
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	qdel(carrier)

	// An evidence locker in a security room
	var/turf/locker_turf = locate(corner.x + 4, corner.y, corner.z)
	var/area/station/security/evidence/evidence_room = new
	old_areas[locker_turf] = locker_turf.loc
	set_turfs_to_area(list(locker_turf), evidence_room)
	var/obj/structure/closet/secure_closet/evidence/locker = allocate(/obj/structure/closet/secure_closet/evidence, locker_turf)
	locker.locked = FALSE

	var/turf/item_turf = locate(corner.x + 2, corner.y + 2, corner.z)
	var/obj/item/card/emag/emag = allocate(/obj/item/card/emag, item_turf)
	TEST_ASSERT(amas_is_loose_contraband(emag), "An emag on the floor is not loose contraband.")

	var/datum/amas_brain/security/officer = amas_test_responder(corner, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body

	// Someone standing over it means it is theirs
	var/mob/living/carbon/human/owner = amas_test_crew(locate(corner.x + 2, corner.y + 3, corner.z), "Owner Test")
	allocated += owner
	var/datum/amas_task/seize_contraband/task = new(officer)
	TEST_ASSERT(!task.pick_target(), "An officer took contraband someone was standing by.")
	qdel(task)
	qdel(owner)

	// At red alert it is left alone
	SSsecurity_level.set_level(SEC_LEVEL_RED, FALSE)
	task = new(officer)
	TEST_ASSERT(!task.pick_target(), "An officer took contraband at red alert.")
	qdel(task)
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)

	// Unattended, it goes to evidence
	task = new(officer)
	TEST_ASSERT(task.pick_target(), "An officer ignored unattended contraband.")
	TEST_ASSERT_EQUAL(task.target, emag, "The officer went for the wrong item.")
	officer.give_task(task)
	task.do_job(officer.body)
	TEST_ASSERT(emag in officer.seized_items(), "The officer did not pick up the emag.")
	TEST_ASSERT(task.carrying, "With the emag in hand, the officer is not taking it to evidence.")
	TEST_ASSERT_EQUAL(task.target, locker, "The officer is not heading for the evidence locker.")
	task.do_job(officer.body)
	TEST_ASSERT_EQUAL(emag.loc, locker, "The emag did not end up in the evidence locker.")
	TEST_ASSERT(!locker.opened, "The officer left the evidence locker open.")
	TEST_ASSERT(!length(officer.seized_items()), "The officer still carries seized contraband.")
	officer.end_task()

	// Guns go in wherever they lie, unless they belong there
	var/turf/gun_turf = locate(corner.x + 2, corner.y + 2, corner.z)
	var/area/station/medical/medbay/central/medbay = new
	old_areas[gun_turf] = gun_turf.loc
	set_turfs_to_area(list(gun_turf), medbay)
	var/obj/item/gun/ballistic/automatic/pistol/loose_pistol = allocate(/obj/item/gun/ballistic/automatic/pistol, gun_turf)
	var/obj/item/gun/syringe/syringe_gun = allocate(/obj/item/gun/syringe, gun_turf)
	var/obj/item/gun/energy/laser/redtag/tag_gun = allocate(/obj/item/gun/energy/laser/redtag, gun_turf)
	TEST_ASSERT(amas_is_loose_contraband(loose_pistol), "A pistol left in medbay is not taken in.")
	TEST_ASSERT(!amas_is_loose_contraband(syringe_gun), "A syringe gun in medbay was treated as contraband.")
	TEST_ASSERT(!amas_is_loose_contraband(tag_gun), "A laser tag gun was treated as contraband.")
	qdel(loose_pistol)
	qdel(syringe_gun)
	qdel(tag_gun)

	// Mining tools stay in mining and on the mining shuttle, and get taken in anywhere else
	var/obj/item/gun/energy/recharge/kinetic_accelerator/pka = allocate(/obj/item/gun/energy/recharge/kinetic_accelerator, gun_turf)
	var/obj/item/kinetic_crusher/crusher = allocate(/obj/item/kinetic_crusher, gun_turf)
	var/obj/item/gun/energy/plasmacutter/cutter = allocate(/obj/item/gun/energy/plasmacutter, gun_turf)
	TEST_ASSERT(amas_is_loose_contraband(pka), "A PKA left in medbay is not taken in.")
	for(var/mining_area in list(/area/station/cargo/miningoffice, /area/mine/production, /area/shuttle/mining))
		var/area/place = new mining_area
		set_turf_to_area(gun_turf, place)
		for(var/obj/item/tool as anything in list(pka, crusher, cutter))
			TEST_ASSERT(!amas_is_loose_contraband(tool), "\The [tool] in [mining_area] was treated as contraband.")
	set_turf_to_area(gun_turf, medbay)
	qdel(pka)
	qdel(crusher)
	qdel(cutter)

	// A tank bomb is disarmed before it is taken, but science may keep one
	var/area/station/science/ordnance/ordnance = new
	set_turfs_to_area(list(gun_turf), ordnance)
	var/obj/item/transfer_valve/valve = allocate(/obj/item/transfer_valve, gun_turf)
	TEST_ASSERT(!amas_is_loose_contraband(valve), "A tank bomb in science was treated as contraband.")
	set_turf_to_area(gun_turf, medbay)
	TEST_ASSERT(amas_is_loose_contraband(valve), "A tank bomb outside science is not taken in.")
	var/obj/item/tank/internals/plasma/tank_one = allocate(/obj/item/tank/internals/plasma, valve)
	var/obj/item/tank/internals/oxygen/tank_two = allocate(/obj/item/tank/internals/oxygen, valve)
	var/obj/item/assembly/signaler/trigger = allocate(/obj/item/assembly/signaler, valve)
	valve.tank_one = tank_one
	valve.tank_two = tank_two
	valve.attached_device = trigger
	trigger.holder = valve
	task = new(officer)
	task.target = valve
	officer.give_task(task)
	task.do_job(officer.body)
	TEST_ASSERT_NULL(valve.attached_device, "The tank bomb still has its trigger.")
	TEST_ASSERT(isnull(valve.tank_one) && isnull(valve.tank_two), "The tank bomb still has its tanks.")
	TEST_ASSERT_EQUAL(tank_one.loc, gun_turf, "A tank did not come off onto the floor.")
	TEST_ASSERT(valve in officer.seized_items(), "The officer did not take the disarmed valve.")
	TEST_ASSERT(trigger in officer.seized_items(), "The officer did not take the bomb's trigger.")
	officer.end_task()

/datum/unit_test/amas_contraband/Destroy()
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	old_areas = null
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	return ..()

/// A lesser crime gets a fine on the crew record, not an arrest
/datum/unit_test/amas_lesser_crime_fine
	var/datum/record/crew/record

/datum/unit_test/amas_lesser_crime_fine/Run()
	amas_test_reset_wanted()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	var/turf/corner = run_loc_floor_bottom_left
	var/mob/living/carbon/human/carrier = amas_test_crew(locate(corner.x + 1, corner.y, corner.z), "Fined Test")
	allocated += carrier
	record = new /datum/record/crew(name = "Fined Test")
	var/datum/amas_brain/security/officer = amas_test_responder(corner, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/obj/item/gun/ballistic/automatic/pistol/pistol = allocate(/obj/item/gun/ballistic/automatic/pistol)
	carrier.put_in_hands(pistol)

	var/datum/amas_task/weapon_check/check = new(officer)
	TEST_ASSERT(check.pick_target(), "The officer did not notice the pistol.")
	officer.give_task(check)
	check.do_job(officer.body)
	TEST_ASSERT_EQUAL(SSamas.stars_on(carrier), 1, "Carrying without a permit did not give one star.")
	carrier.dropItemToGround(pistol)
	pistol.forceMove(carrier.loc)
	TEST_ASSERT(!check.still_needed(), "The check went on after the pistol was put away.")
	TEST_ASSERT_EQUAL(SSamas.stars_on(carrier), 0, "Putting the pistol away did not clear the star.")
	TEST_ASSERT_EQUAL(length(record.citations), 1, "Putting the pistol away did not get a fine.")
	var/datum/crime/citation/citation = record.citations[1]
	TEST_ASSERT_EQUAL(citation.fine, AMAS_PERMIT_FINE, "The fine is the wrong amount.")
	TEST_ASSERT_NOTEQUAL(record.wanted_status, WANTED_ARREST, "A fine set arrest status.")
	officer.end_task()
	amas_test_reset_wanted()

/datum/unit_test/amas_lesser_crime_fine/Destroy()
	QDEL_NULL(record)
	return ..()
