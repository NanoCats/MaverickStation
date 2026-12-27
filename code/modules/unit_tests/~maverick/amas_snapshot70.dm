/**
 * Regression tests for leadership's notes from the snapshot 70 round on Delta.
 * Each test names the note it guards. The soak round (amas_soak.dm) covers the long-running breakdowns.
 */

/// Shared helpers for this file's tests: turfs relative to the test room, and walls put back afterwards
/datum/unit_test/amas_snap70
	abstract_type = /datum/unit_test/amas_snap70
	/// Turfs the test changed, with what they were, to put back
	var/list/changed = list()

/datum/unit_test/amas_snap70/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/datum/unit_test/amas_snap70/proc/wall(dx, dy)
	var/turf/spot = tile(dx, dy)
	if(isnull(changed[spot]))
		changed[spot] = spot.type
	spot.ChangeTurf(/turf/closed/wall)

/datum/unit_test/amas_snap70/Destroy()
	for(var/turf/spot as anything in changed)
		spot.ChangeTurf(changed[spot])
	changed = null
	return ..()

/// Note 17 and 25: nobody shoots through a window, a wall or a shut door. Shots over a table still go.
/datum/unit_test/amas_snap70/clear_shot

/datum/unit_test/amas_snap70/clear_shot/Run()
	var/turf/from = tile(0, 0)
	var/turf/to_turf = tile(4, 0)
	TEST_ASSERT(amas_clear_shot(from, to_turf), "An open line of fire counted as blocked.")
	var/obj/structure/table/table = allocate(/obj/structure/table, tile(2, 0))
	TEST_ASSERT(amas_clear_shot(from, to_turf), "A table counted as blocking a shot.")
	qdel(table)
	var/obj/structure/window/fulltile/glass = allocate(/obj/structure/window/fulltile, tile(2, 0))
	TEST_ASSERT(!amas_clear_shot(from, to_turf), "A full window let a shot through.")
	qdel(glass)
	var/obj/structure/window/pane = allocate(/obj/structure/window, tile(2, 0))
	pane.setDir(WEST)
	TEST_ASSERT(!amas_clear_shot(from, to_turf), "A window pane facing the shooter let a shot through.")
	pane.setDir(NORTH)
	TEST_ASSERT(amas_clear_shot(from, to_turf), "A window pane along the line of fire blocked it.")
	qdel(pane)
	wall(2, 0)
	TEST_ASSERT(!amas_clear_shot(from, to_turf), "A wall let a shot through.")

/// Notes 10 and 24: the tile past an airlock, seen from someone on this side of it, is across the door's own axis
/datum/unit_test/amas_snap70/far_side

/datum/unit_test/amas_snap70/far_side/Run()
	wall(1, 1)
	wall(1, -1)
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(1, 0))
	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	TEST_ASSERT_EQUAL(amas_far_side_of(door, walker), tile(2, 0), "The far side of an east-west airlock was not the tile past it.")
	walker.forceMove(tile(2, 0))
	TEST_ASSERT_EQUAL(amas_far_side_of(door, walker), tile(0, 0), "The far side from the other side was not the tile past it.")
	// From a corner, the door's own axis still decides
	walker.forceMove(tile(0, 1))
	TEST_ASSERT_EQUAL(amas_far_side_of(door, walker), tile(2, 0), "From a corner, the far side was not across the door.")

/// Note 24: a unit the core let out walks through the door before it takes any work
/datum/unit_test/amas_snap70/walk_out

/datum/unit_test/amas_snap70/walk_out/Run()
	wall(1, 1)
	wall(1, -1)
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(1, 0))
	var/datum/amas_brain/brain = amas_test_responder(tile(0, 0), /datum/job/janitor, /datum/amas_brain)
	allocated += brain.body
	door.open()
	sleep(1 SECONDS)
	var/datum/amas_task/walk_out/walk = new(brain, door, tile(2, 0))
	brain.give_task(walk)
	TEST_ASSERT(walk.still_needed(), "The walk out ended before the unit got through.")
	for(var/i in 1 to 10)
		if(brain.current_task != walk || !walk.still_needed())
			break
		if(brain.body.Adjacent(walk.target))
			walk.do_job(brain.body)
		else
			brain.body.Move(get_step_towards(brain.body, walk.target), get_dir(brain.body, walk.target))
		sleep(2)
	TEST_ASSERT_EQUAL(get_turf(brain.body), tile(2, 0), "The unit did not walk through the door it was let out by.")
	TEST_ASSERT(!walk.still_needed(), "The walk out did not end on the far side.")

/// Note 9: the empty crate goes on the supply shuttle's floor, never on a tile of space inside its bounding box
/datum/unit_test/amas_snap70/supply_spot

/datum/unit_test/amas_snap70/supply_spot/Run()
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	if(isnull(shuttle))
		TEST_NOTICE(src, "No supply shuttle on this map, skipping.")
		return
	var/turf/spot = amas_supply_shuttle_spot(shuttle)
	if(isnull(spot))
		TEST_NOTICE(src, "The supply shuttle has no free floor, skipping.")
		return
	TEST_ASSERT(!isspaceturf(spot), "The crate spot aboard the supply shuttle was a space tile.")
	TEST_ASSERT(istype(spot.loc, /area/shuttle/supply), "The crate spot was not aboard the supply shuttle.")

/// Note 15: a unit carried on someone's back does not walk them around
/datum/unit_test/amas_snap70/carried

/datum/unit_test/amas_snap70/carried/Run()
	var/datum/amas_brain/brain = amas_test_responder(tile(0, 0), /datum/job/janitor, /datum/amas_brain)
	allocated += brain.body
	var/mob/living/carbon/human/carrier = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	TEST_ASSERT(brain.can_work(), "A healthy unit could not work.")
	carrier.buckle_mob(brain.body, force = TRUE)
	TEST_ASSERT_EQUAL(brain.body.buckled, carrier, "The test could not put the unit on the carrier.")
	TEST_ASSERT(!brain.can_work(), "A carried unit still thought it could work and walk.")
	carrier.unbuckle_mob(brain.body, force = TRUE)

/// Note 4: a suspect who climbs into a locker in front of an officer is not lost. The officer opens it.
/datum/unit_test/amas_snap70/locker_hide

/datum/unit_test/amas_snap70/locker_hide/Run()
	amas_test_reset_wanted()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/mob/living/carbon/human/suspect = amas_test_person(tile(3, 0), "Locker Suspect")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Locker test", 2, "test", suspect)
	var/datum/amas_task/arrest/arrest = new(officer)
	arrest.set_suspect(suspect)
	officer.give_task(arrest)
	var/obj/structure/closet/locker = allocate(/obj/structure/closet, tile(4, 0))
	locker.open()
	suspect.forceMove(locker)
	locker.close()
	TEST_ASSERT(suspect.loc == locker, "The test could not shut the suspect in the locker.")
	arrest.last_seen_at = world.time
	TEST_ASSERT(arrest.still_needed(), "The officer gave up on a suspect who hid in a locker in plain sight.")
	TEST_ASSERT_EQUAL(arrest.target, locker, "The officer did not go for the locker the suspect hid in.")
	officer.body.forceMove(tile(3, 0))
	arrest.do_job(officer.body)
	TEST_ASSERT(locker.opened, "The officer did not open the locker.")
	TEST_ASSERT_EQUAL(arrest.target, suspect, "The officer did not go back to the suspect once the locker was open.")
	amas_test_reset_wanted()

/// Note 6: a security cyborg does not swallow evidence it has no hands to carry. It stays noted on the charges.
/datum/unit_test/amas_snap70/borg_evidence

/datum/unit_test/amas_snap70/borg_evidence/Run()
	amas_test_reset_wanted()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, tile(0, 0))
	var/datum/amas_brain/security/officer = new /datum/amas_brain/security(unit, tile(0, 0))
	STOP_PROCESSING(SSprocessing, officer)
	var/mob/living/carbon/human/suspect = amas_test_person(tile(1, 0), "Evidence Suspect")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Evidence test", 2, "test", suspect)
	var/obj/item/gun/ballistic/automatic/pistol/gun = allocate(/obj/item/gun/ballistic/automatic/pistol, tile(1, 0))
	entry.dropped_evidence[WEAKREF(gun)] = TRUE
	var/datum/amas_task/arrest/arrest = new(officer)
	arrest.set_suspect(suspect)
	arrest.collect_evidence(unit, suspect)
	TEST_ASSERT_EQUAL(gun.loc, tile(1, 0), "The cyborg took the gun into its chassis.")
	TEST_ASSERT(entry.dropped_evidence[WEAKREF(gun)], "The gun the cyborg left was not kept on the charges for an officer to bag.")
	qdel(arrest)
	qdel(officer)
	amas_test_reset_wanted()

/// Note 11: someone who sees a violent fugitive security lost track of calls it in, once in a while, not every tick
/datum/unit_test/amas_snap70/sighting

/datum/unit_test/amas_snap70/sighting/Run()
	amas_test_reset_wanted()
	var/datum/amas_brain/witness = amas_test_responder(tile(0, 0), /datum/job/janitor, /datum/amas_brain)
	allocated += witness.body
	SSamas.automatons[witness.body] = witness
	var/mob/living/carbon/human/fugitive = amas_test_person(tile(3, 0), "Violent Fugitive")
	allocated += fugitive
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(fugitive)
	entry.add_charge("Murder test", AMAS_SIGHTING_STARS, "test", fugitive)
	entry.seen(fugitive)
	entry.last_seen_at = world.time - AMAS_SIGHTING_STALE - 1
	SSamas.check_fugitive_sightings()
	TEST_ASSERT(world.time - entry.last_sighting_at < 1 SECONDS, "Nobody called in a violent fugitive in plain sight.")
	TEST_ASSERT(world.time - entry.last_seen_at < 1 SECONDS, "The sighting did not update where security last saw them.")
	var/called_at = entry.last_sighting_at
	entry.last_seen_at = world.time - AMAS_SIGHTING_STALE - 1
	SSamas.check_fugitive_sightings()
	TEST_ASSERT_EQUAL(entry.last_sighting_at, called_at, "A second sighting went out before the cooldown.")
	SSamas.automatons -= witness.body
	amas_test_reset_wanted()

/// Note 7: a peacekeeper cyborg knows who is wanted and keeps an eye on them
/datum/unit_test/amas_snap70/peacekeeper

/datum/unit_test/amas_snap70/peacekeeper/Run()
	amas_test_reset_wanted()
	TEST_ASSERT_EQUAL(GLOB.amas.standing_units["peacekeeper"][2], /datum/amas_brain/patrol_unit/peacekeeper, "Standing peacekeepers do not get the peacekeeper brain.")
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, tile(0, 0))
	var/datum/amas_brain/patrol_unit/peacekeeper/brain = new(unit, tile(0, 0))
	STOP_PROCESSING(SSprocessing, brain)
	TEST_ASSERT_EQUAL(brain.department, DEPARTMENT_SECURITY, "A peacekeeper is not part of security.")
	var/mob/living/carbon/human/suspect = amas_test_person(tile(3, 0), "Peacekeeper Suspect")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Peacekeeper test", 2, "test", suspect)
	var/datum/amas_task/keep_eyes_on_wanted/watch = new(brain)
	TEST_ASSERT(watch.pick_target(), "The peacekeeper did not notice a wanted person in sight.")
	TEST_ASSERT_EQUAL(watch.target, suspect, "The peacekeeper watched the wrong person.")
	TEST_ASSERT(watch.still_needed(), "The peacekeeper stopped watching a wanted person in sight.")
	TEST_ASSERT(watch.called_in, "The peacekeeper did not call the wanted person in.")
	qdel(watch)
	qdel(brain)
	amas_test_reset_wanted()

/// Note 28: a fire alarm that keeps tripping right after a reset is left alone for longer each time
/datum/unit_test/amas_snap70/fire_alarm_backoff

/datum/unit_test/amas_snap70/fire_alarm_backoff/Run()
	var/area/room = get_area(tile(0, 0))
	SSamas.fire_alarm_resets -= room
	SSamas.fire_alarm_retry_at -= room
	SSamas.note_fire_alarm_reset(room)
	TEST_ASSERT(SSamas.fire_alarm_retry_at[room] > world.time, "Another unit could immediately reset the same room.")
	SSamas.note_fire_alarm_reset(room)
	var/first_wait = SSamas.fire_alarm_retry_at[room] - world.time
	TEST_ASSERT(first_wait > 0, "A fire alarm tripping again right after a reset did not hold the next reset back.")
	SSamas.note_fire_alarm_reset(room)
	TEST_ASSERT(SSamas.fire_alarm_retry_at[room] - world.time > first_wait, "The wait did not grow when the alarm kept tripping.")
	SSamas.fire_alarm_resets -= room
	SSamas.fire_alarm_retry_at -= room

/// Notes 14 and 31: a floor tile that burns or breaks is noted for the engineers, and they put it right
/datum/unit_test/amas_snap70/damaged_floor

/datum/unit_test/amas_snap70/damaged_floor/Run()
	var/turf/open/floor/spot = tile(2, 2)
	if(!isfloorturf(spot) || isnull(spot.damaged_dmi))
		TEST_NOTICE(src, "The test room's floor cannot burn, skipping.")
		return
	SSamas.damaged_floors -= spot
	spot.burn_tile()
	if(!istype(spot.loc, /area/station))
		TEST_ASSERT(!SSamas.damaged_floors[spot], "A floor outside the station was noted for repair.")
		spot.burnt = FALSE
		spot.update_appearance()
		return
	TEST_ASSERT(SSamas.damaged_floors[spot], "A burnt floor tile was not noted for the engineers.")
	TEST_ASSERT(amas_floor_damaged(spot), "A burnt tile did not count as damaged.")
	spot.burnt = FALSE
	spot.update_appearance()
	TEST_ASSERT(!amas_floor_damaged(spot), "A mended tile still counted as damaged.")
	SSamas.damaged_floors -= spot

/// Note 3: botanists leave the trays in an abandoned garden alone
/datum/unit_test/amas_snap70/abandoned_trays

/datum/unit_test/amas_snap70/abandoned_trays/Run()
	var/obj/machinery/hydroponics/constructable/tray = allocate(/obj/machinery/hydroponics/constructable, tile(1, 1))
	var/area/station/service/hydroponics/garden/abandoned/garden = GLOB.areas_by_type[/area/station/service/hydroponics/garden/abandoned]
	if(isnull(garden))
		garden = new
	var/area/old_area = get_area(tile(1, 1))
	var/turf/spot = tile(1, 1)
	spot.change_area(old_area, garden)
	TEST_ASSERT(amas_tray_abandoned(tray), "A tray in the abandoned garden did not count as abandoned.")
	TEST_ASSERT(!(tray in amas_farm_trays()), "A tray in the abandoned garden was still on the botanists' list.")
	spot.change_area(garden, old_area)

/// Note 26: an officer who cannot reach a reported creature lets the report rest, instead of taking it again at once
/datum/unit_test/amas_snap70/hazard_report_rest

/datum/unit_test/amas_snap70/hazard_report_rest/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/datum/amas_hazard_report/report = new(null, tile(4, 4), officer.body)
	report.what = "a test creature"
	report.state = AMAS_HAZARD_REPORT_ACKNOWLEDGED
	report.officer_ref = WEAKREF(officer.body)
	var/datum/amas_task/check_hazard_report/check = new(officer)
	check.report = report
	check.target = report.last_seen
	check.on_end(officer.body)
	TEST_ASSERT_NULL(report.officer_ref, "The report stayed with an officer who could not reach it.")
	TEST_ASSERT(report.next_look_at > world.time, "The report was free to take straight back.")
	qdel(check)
	qdel(report)

/// Note 23 and the soak: an automaton knocked into soft crit sits there disabled for good, so it gets fetched like a hard crit one
/datum/unit_test/amas_snap70/soft_crit_automaton

/datum/unit_test/amas_snap70/soft_crit_automaton/Run()
	var/turf/station_spot = get_safe_random_station_turf_equal_weight()
	if(isnull(station_spot))
		TEST_NOTICE(src, "Skipped: this map has no safe station floor.")
		return
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/downed = create_amas_automaton(station_spot, janitor)
	allocated += downed
	var/datum/amas_brain/janitor_brain = new /datum/amas_brain/janitor(downed, run_loc_floor_bottom_left, null, janitor)
	janitor_brain.paused = TRUE
	downed.set_stat(SOFT_CRIT)
	TEST_ASSERT(amas_needs_recovery(downed), "An automaton in soft crit was left lying out.")
	downed.set_stat(STABLE)

/// Soak: treating the same patient several times is progress while it heals them, and only a loop when it does not
/datum/unit_test/amas_snap70/repeat_treatment

/datum/unit_test/amas_snap70/repeat_treatment/Run()
	var/datum/amas_brain/generic/medic = amas_test_responder(tile(0, 0), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += medic.body
	medic.paused = TRUE
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	patient.adjust_brute_loss(80)
	var/datum/amas_task/treat_patient/task = new(medic)
	task.target = patient
	for(var/round in 1 to AMAS_REPEAT_JOB_LIMIT + 1)
		patient.heal_overall_damage(brute = 10)
		medic.note_finished(task)
	TEST_ASSERT(medic.skip_until[REF(patient)] <= world.time, "A patient who healed every round got left alone as a loop.")
	for(var/round in 1 to AMAS_REPEAT_JOB_LIMIT)
		medic.note_finished(task)
	TEST_ASSERT(medic.skip_until[REF(patient)] > world.time, "Treating a patient who never healed was not caught as a loop.")
	qdel(task)

/// Note 26: a cargo borg does not run from a clown bug, and nobody runs from a goldgrub. A person still steps back from a clown bug, and a borg still from real wildlife.
/datum/unit_test/amas_snap70/weak_pest

/datum/unit_test/amas_snap70/weak_pest/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, tile(0, 0))
	var/datum/amas_brain/generic/borg_brain = new /datum/amas_brain/generic(borg, run_loc_floor_bottom_left)
	borg_brain.paused = TRUE
	var/mob/living/basic/clown_bug/pest = allocate(/mob/living/basic/clown_bug, tile(2, 0))
	TEST_ASSERT(borg_brain.shrugs_off(pest), "A cyborg treated a clown bug as worth running from.")
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, tile(2, 1))
	TEST_ASSERT(!borg_brain.shrugs_off(carp), "A cyborg shrugged off a space carp.")
	var/datum/amas_brain/generic/person = amas_test_responder(tile(0, 2), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += person.body
	person.paused = TRUE
	TEST_ASSERT(!person.shrugs_off(pest), "A person shrugged off a clown bug that knocks people down.")
	var/mob/living/basic/mining/goldgrub/grub = allocate(/mob/living/basic/mining/goldgrub, tile(3, 2))
	TEST_ASSERT(person.shrugs_off(grub), "A person treated a goldgrub, which cannot bite, as worth running from.")
	TEST_ASSERT(borg_brain.shrugs_off(grub), "A cyborg treated a goldgrub as worth running from.")

/// Note 25 and leadership's follow-up: off the station, wildlife wakes for an AMAS unit like it does for a player
/datum/unit_test/amas_snap70/wildlife_wakes

/datum/unit_test/amas_snap70/wildlife_wakes/Run()
	var/mob/living/basic/mining/goliath/goliath = allocate(/mob/living/basic/mining/goliath, tile(4, 0))
	var/datum/ai_controller/controller = goliath.ai_controller
	TEST_ASSERT_NOTNULL(controller, "The goliath has no AI.")
	TEST_ASSERT(!controller.has_nearby_client(), "The goliath counted someone nearby with nobody there.")
	var/datum/amas_brain/generic/miner = amas_test_responder(tile(0, 0), /datum/job/shaft_miner, /datum/amas_brain/generic)
	allocated += miner.body
	miner.paused = TRUE
	TEST_ASSERT(controller.has_nearby_client(), "The goliath did not count an AMAS unit next to it as someone nearby.")
	controller.set_ai_status(AI_STATUS_OFF)
	miner.next_wildlife_wake = 0
	miner.wake_nearby_wildlife()
	TEST_ASSERT(controller.ai_status != AI_STATUS_OFF, "An AMAS unit off the station did not wake the goliath next to it.")

/// Leadership's follow-up: a satellite near a strategic place counts as guarding it, so the next one goes elsewhere
/datum/unit_test/amas_snap70/shield_strategic

/datum/unit_test/amas_snap70/shield_strategic/Run()
	var/obj/machinery/satellite/meteor_shield/sat = allocate(/obj/machinery/satellite/meteor_shield, tile(0, 0))
	TEST_ASSERT(!amas_shield_place_covered(tile(3, 0), null), "A place counted as guarded with no satellite switched on.")
	sat.active = TRUE
	TEST_ASSERT(amas_shield_place_covered(tile(3, 0), null), "A place next to a working satellite did not count as guarded.")
	var/turf/far = locate(min(sat.x + AMAS_SHIELD_SAT_STRATEGIC_REACH + 5, world.maxx), sat.y, sat.z)
	TEST_ASSERT(!amas_shield_place_covered(far, null), "A place far from the only satellite counted as guarded.")
	TEST_ASSERT(amas_shield_gap(far, null, null) > amas_shield_gap(tile(3, 0), null, null), "The spread check did not rate a far spot over one next to a satellite.")
	sat.active = FALSE
	var/list/places = amas_shield_strategic_places(sat.z)
	for(var/turf/place as anything in places)
		TEST_ASSERT(isturf(place), "A strategic place was not a turf.")

/// Round 70: a miner holding its ground against a creature that never comes and never gets hurt gives up after a while
/datum/unit_test/amas_snap70/miner_standoff

/datum/unit_test/amas_snap70/miner_standoff/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, tile(0, 0))
	unit.model.transform_to(/obj/item/robot_model/miner, forced = TRUE, transform = FALSE)
	var/datum/amas_brain/mining/miner = new(unit, run_loc_floor_bottom_left, null, SSjob.get_job_type(/datum/job/shaft_miner))
	miner.paused = TRUE
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, tile(4, 0))
	TEST_ASSERT(!miner.standoff_going_nowhere(carp), "The miner gave up a standoff the moment it started.")
	miner.standoff_since = world.time - AMAS_MINER_STANDOFF_TIME - 1
	TEST_ASSERT(miner.standoff_going_nowhere(carp), "The miner kept holding off a creature that never came or got hurt.")
	TEST_ASSERT(miner.standoff_ignore[WEAKREF(carp)] > world.time, "The miner did not leave the creature alone after giving up.")
	TEST_ASSERT(!miner.standoff_going_nowhere(carp), "A fresh standoff was given up at once.")
	carp.adjust_brute_loss(5)
	miner.standoff_since = world.time - AMAS_MINER_STANDOFF_TIME - 1
	TEST_ASSERT(!miner.standoff_going_nowhere(carp), "The miner gave up on a creature it was hurting.")

/// Leadership's follow-up on weak response to mayhem: someone violent needs more officers, a downed officer does not count, and an unanswered killer brings backup
/datum/unit_test/amas_snap70/violent_response

/datum/unit_test/amas_snap70/violent_response/Run()
	amas_test_reset_wanted()
	TEST_ASSERT_EQUAL(amas_officers_needed(), 1, "A quiet station wanted more than one officer.")
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	TEST_ASSERT_EQUAL(amas_officers_on_duty(), 1, "An officer on its feet did not count as on duty.")
	officer.body.set_stat(SOFT_CRIT)
	TEST_ASSERT_EQUAL(amas_officers_on_duty(), 0, "An officer down in crit counted as on duty.")
	officer.body.set_stat(STABLE)

	var/mob/living/carbon/human/killer = amas_test_crew(tile(2, 0), "Killer Test")
	allocated += killer
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(killer)
	entry.add_charge("Murder", AMAS_ASSAULT_STARS_MAX, "test")
	TEST_ASSERT(amas_violent_threat() >= AMAS_ASSAULT_STARS_MAX, "A killer at large did not count as a violent threat.")
	TEST_ASSERT(amas_officers_needed() > 1, "Security wanted only one officer with a killer at large.")
	var/datum/amas_watchdog/security/watchdog = SSamas.watchdogs[/datum/amas_watchdog/security]
	watchdog.evaluate()
	TEST_ASSERT_EQUAL(watchdog.grace_period, AMAS_SECURITY_VIOLENT_GRACE, "Security did not hurry its call for officers with a killer at large.")

	// Nobody reached the killer for too long: backup is called before five stars
	killer.moveToNullspace()
	officer.body.moveToNullspace()
	amas_test_age_entry(entry)
	var/old_instant = SSamas.instant_response
	SSamas.instant_response = FALSE
	SSamas.track_security_response()
	TEST_ASSERT(entry.reinforcements_sent, "Nobody answered a killer for minutes and no backup was called.")
	SSamas.instant_response = old_instant
	amas_test_reset_wanted()
	watchdog.evaluate()
	TEST_ASSERT_EQUAL(watchdog.grace_period, initial(watchdog.grace_period), "Security kept hurrying after the killer was gone.")

/// Note 28: a fire alarm traced to somewhere nobody keeps breathable is left alone, not reset in a loop
/datum/unit_test/amas_snap70/fire_fault_trace

/datum/unit_test/amas_snap70/fire_fault_trace/Run()
	var/area/room = get_area(tile(0, 0))
	TEST_ASSERT(!SSamas.fire_fault_unfixable(room, null), "A room with nothing tripped counted as an unfixable fault.")
	var/obj/machinery/door/firedoor/firelock = allocate(/obj/machinery/door/firedoor, tile(1, 1))
	var/turf/open/space_side = tile(1, 2)
	var/old_type = space_side.type
	space_side.ChangeTurf(/turf/open/space)
	LAZYOR(room.active_firelocks, firelock)
	TEST_ASSERT(amas_open_breach(room, space_side.z), "A hole outside a recorded blast zone went unnoticed.")
	TEST_ASSERT(!amas_tripped_firelocks_clear(room), "An active firelock facing space was safe to reset.")
	var/list/sides = amas_fire_fault_sides(room)
	TEST_ASSERT(length(sides), "A tripped firelock facing space traced to no fault.")
	TEST_ASSERT(SSamas.fire_fault_unfixable(room, null), "A trip facing only space was not left alone.")
	TEST_ASSERT(SSamas.fire_alarm_retry_at[room] > world.time, "An unfixable trip was not given a long rest.")
	LAZYREMOVE(room.active_firelocks, firelock)
	SSamas.fire_alarm_retry_at -= room
	SSamas.fire_faults_noted -= room
	space_side.ChangeTurf(old_type)

/// The temporary Debug-Paramedic verb makes each kind of patient it promises
/datum/unit_test/amas_snap70/debug_paramedic

/datum/unit_test/amas_snap70/debug_paramedic/Run()
	for(var/state in GLOB.debug_paramedic_states)
		var/mob/living/carbon/human/patient = debug_paramedic_spawn(tile(2, 2), state)
		allocated += patient
		switch(state)
			if("dead, fresh", "dead a while")
				TEST_ASSERT_EQUAL(patient.stat, DEAD, "The [state] patient is not dead.")
			if("soft crit", "hard crit", "suffocating", "poisoned", "automaton down")
				TEST_ASSERT(patient.stat >= SOFT_CRIT && patient.stat != DEAD, "The [state] patient is not down in crit (stat [patient.stat], health [patient.health]).")
			if("bleeding")
				TEST_ASSERT(patient.is_bleeding(), "The bleeding patient is not bleeding.")
			if("broken leg")
				TEST_ASSERT(length(patient.all_wounds), "The broken leg patient has no wound.")
		if(state != "automaton down")
			var/obj/item/clothing/under/uniform = patient.w_uniform
			TEST_ASSERT(istype(uniform) && uniform.sensor_mode == SENSOR_COORDS, "The [state] patient's suit sensors do not show where they are.")

/// Leadership's direction: severe meteors get shield satellites authorized, goal or not; the lavaland machines get upgraded from a camera console
/datum/unit_test/amas_snap70/meteor_authorization

/datum/unit_test/amas_snap70/meteor_authorization/Run()
	var/was = SSamas.meteor_shields_authorized
	SSamas.meteor_shields_authorized = FALSE
	if(isnull(amas_shield_goal()))
		TEST_ASSERT(!amas_shields_wanted(0), "Shield satellites were wanted with no goal and no meteors.")
	SSamas.meteor_shields_authorized = TRUE
	TEST_ASSERT(amas_shields_wanted(), "Severe meteors did not get shield satellites wanted.")
	SSamas.meteor_shields_authorized = was

	// A station machine is upgraded where it stands. The lavaland check is for the mining level only.
	var/obj/machinery/bouldertech/refinery/refinery = allocate(/obj/machinery/bouldertech/refinery, tile(3, 3))
	TEST_ASSERT(!amas_remote_upgrade_machine(refinery), "A refinery in the test room counted as a lavaland machine.")
	var/datum/amas_brain/generic/scientist = amas_test_responder(tile(0, 3), /datum/job/scientist, /datum/amas_brain/generic)
	allocated += scientist.body
	scientist.paused = TRUE
	TEST_ASSERT_EQUAL(scientist.upgrade_spot(refinery), refinery, "A station machine was not upgraded where it stands.")
	var/obj/item/storage/part_replacer/ordinary = allocate(/obj/item/storage/part_replacer, scientist.body)
	var/obj/item/storage/part_replacer/bluespace/remote = allocate(/obj/item/storage/part_replacer/bluespace, scientist.body)
	TEST_ASSERT_EQUAL(scientist.part_replacer(), remote, "The ordinary RPED hid the bluespace one and caused repeated printing.")
	qdel(remote)
	TEST_ASSERT_EQUAL(scientist.part_replacer(), ordinary, "The scientist lost access to the remaining RPED.")
