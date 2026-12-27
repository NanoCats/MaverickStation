/**
 * Backup and failed approaches, from Codex's snapshot 80 handoff: a call the first officer cannot reach goes to the
 * next one, an officer under attack calls for backup, and a report one officer could not reach stays open for others.
 */
/datum/unit_test/amas_snap80_backup
	abstract_type = /datum/unit_test/amas_snap80_backup

/datum/unit_test/amas_snap80_backup/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// SEC-418 took the Vault alarm and could not get there. The call goes to the next free officer instead of dying.
/datum/unit_test/amas_snap80_backup/call_handoff

/datum/unit_test/amas_snap80_backup/call_handoff/Run()
	var/datum/amas_brain/security/first = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	var/datum/amas_brain/security/second = amas_test_responder(tile(3, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += list(first.body, second.body)
	var/turf/alarm = tile(4, 4)
	var/datum/amas_incident/incident = new(AMAS_INCIDENT_VIOLENCE, alarm, null)
	var/datum/amas_task/respond/first_call = incident.make_task(first)
	first.give_task(first_call)
	qdel(incident)
	first_call.on_unreachable(first.body)
	var/datum/amas_task/respond/handoff = second.current_task
	TEST_ASSERT(istype(handoff), "The second officer did not take over the call the first could not reach.")
	TEST_ASSERT_EQUAL(handoff.origin, alarm, "The second officer was sent somewhere other than the call.")
	TEST_ASSERT(first in handoff.tried_by, "The officer who could not get there could be handed the call again.")
	// The second officer cannot reach it either: with nobody else free, the call is not bounced back to the first
	first.end_task()
	handoff.on_unreachable(second.body)
	TEST_ASSERT(!istype(first.current_task, /datum/amas_task/respond), "A call was handed back to an officer who already could not reach it.")
	second.end_task()

/// An officer someone is really fighting calls the closest free officer in, before any stars climb
/datum/unit_test/amas_snap80_backup/backup_on_attack

/datum/unit_test/amas_snap80_backup/backup_on_attack/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	var/datum/amas_brain/security/partner = amas_test_responder(tile(4, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += list(officer.body, partner.body)
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	officer.hostile_until[WEAKREF(attacker)] = world.time + 1 MINUTES
	officer.handle_attack(attacker, NONE)
	var/datum/amas_task/respond/backup = partner.current_task
	TEST_ASSERT(istype(backup), "The officer under attack did not get backup.")
	TEST_ASSERT_EQUAL(backup.origin, get_turf(officer.body), "Backup was sent somewhere other than the officer under attack.")
	partner.end_task()
	officer.handle_attack(attacker, NONE)
	TEST_ASSERT(isnull(partner.current_task), "The officer called for backup again straight away.")

/// A report one officer could not reach stays open for the next officer, instead of going quiet for everyone
/datum/unit_test/amas_snap80_backup/report_stays_open

/datum/unit_test/amas_snap80_backup/report_stays_open/Run()
	var/datum/amas_brain/security/first = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	var/datum/amas_brain/security/second = amas_test_responder(tile(3, 0), /datum/job/security_officer, /datum/amas_brain/security)
	var/datum/amas_brain/janitor/witness = amas_test_responder(tile(0, 4), /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += list(first.body, second.body, witness.body)
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, tile(5, 5))
	var/datum/amas_hazard_report/report = SSamas.report_hazard(witness, carp)
	TEST_ASSERT_NOTNULL(report, "The carp could not be reported.")
	first.next_report_check = 0
	TEST_ASSERT(first.take_hazard_report(), "The first officer did not take the report.")
	var/datum/amas_task/check_hazard_report/check = first.current_task
	check.on_unreachable(first.body)
	first.end_task()
	TEST_ASSERT(report.is_open(), "The report closed when one officer could not reach it.")
	TEST_ASSERT_NULL(first.hazard_report_to_check(), "The officer who could not reach the report took it straight back.")
	TEST_ASSERT_EQUAL(second.hazard_report_to_check(), report, "A second officer skipped a report the first could not reach.")
	SSamas.hazard_reports -= report

/// A give-up somewhere else, from inside a room the unit cannot walk out of, makes it ask to be let out at once,
/// even when it has not failed several times in a row (soak 7: a roboticist stuck in Security Medical for 13 minutes)
/datum/unit_test/amas_snap80_backup/trapped_on_give_up

/datum/unit_test/amas_snap80_backup/trapped_on_give_up/Run()
	var/obj/machinery/amas_ai_core/old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	var/datum/amas_brain/generic/assistant = amas_test_responder(tile(0, 0), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += assistant.body
	assistant.paused = TRUE
	var/list/old_public = SSamas.public_areas
	SSamas.public_areas = list()
	if(isnull(amas_trapped_exits(assistant.body)))
		TEST_NOTICE(src, "The test room is open to more than [AMAS_TRAPPED_SEARCH_TILES] tiles, so the shut in check was not run.")
	else
		var/turf/elsewhere = locate(1, 1, assistant.body.z)
		var/obj/item/toy/crayon/target = allocate(/obj/item/toy/crayon, elsewhere)
		TEST_ASSERT(get_area(target) != get_area(assistant.body), "The test target is in the same room as the unit.")
		assistant.give_up(target, hopeless = TRUE)
		TEST_ASSERT(assistant.trapped_since, "A unit shut in a room gave up on a job elsewhere without noticing it was shut in.")
	SSamas.public_areas = old_public
	SSamas.ai_core = old_core

/// The core lets someone out of a restricted room into the public halls (leadership's playtest, Dec 27), but keeps a
/// cuffed person behind a door that holds prisoners
/datum/unit_test/amas_snap80_backup/core_lets_out

/datum/unit_test/amas_snap80_backup/core_lets_out/Run()
	var/obj/machinery/amas_ai_core/old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	amas_test_reset_wanted()
	var/turf/inside = tile(1, 1)
	var/area/hall = get_area(inside)
	var/area/restricted = GLOB.areas_by_type[/area/station/medical/chemistry] || new /area/station/medical/chemistry
	inside.change_area(hall, restricted)
	var/list/old_public = SSamas.public_areas
	SSamas.public_areas = list()
	SSamas.public_areas[hall] = TRUE
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(2, 1))
	door.req_access = list(ACCESS_PLUMBING)
	allocate(/obj/machinery/camera, tile(1, 2))
	var/mob/living/carbon/human/visitor = amas_test_person(inside, "Shut In Visitor")
	allocated += visitor
	TEST_ASSERT(amas_door_releases(door, visitor), "Walking out of a restricted room into a public hall did not count as being let out.")
	TEST_ASSERT_NULL(SSamas.door_request_refusal(door, visitor), "The core refused to let someone out of a restricted room into a public hall.")
	// A cuffed person stays behind a door that holds prisoners
	door.req_access = list(ACCESS_SECURITY)
	visitor.set_handcuffed(new /obj/item/restraints/handcuffs(visitor))
	TEST_ASSERT_NOTNULL(SSamas.door_request_refusal(door, visitor), "The core let a cuffed person out through a security door.")
	inside.change_area(restricted, hall)
	SSamas.public_areas = old_public
	SSamas.ai_core = old_core

/// Snapshot 81: the roboticist chased cyborgs around the station, got shut in the brig and rode a shuttle to lavaland.
/// A working cyborg comes to Robotics. Only a dead one gets a visit, and never on a shuttle.
/datum/unit_test/amas_snap80_backup/borgs_come_to_robotics

/datum/unit_test/amas_snap80_backup/borgs_come_to_robotics/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, tile(1, 1))
	borg.adjust_brute_loss(borg.maxHealth * 0.4)
	TEST_ASSERT(borg.stat != DEAD, "The dented test cyborg died.")
	TEST_ASSERT(!amas_cyborg_needs_repair(borg), "The roboticist went out to a working cyborg instead of letting it come in.")
	borg.death()
	if(!amas_can_reboot(borg))
		TEST_NOTICE(src, "The test cyborg has no brain to reboot, so the dead cyborg part was not run.")
		return
	TEST_ASSERT(amas_cyborg_needs_repair(borg), "A dead cyborg out on the station got no visit from the roboticist.")
	var/turf/spot = get_turf(borg)
	var/area/hall = get_area(spot)
	var/area/shuttle = GLOB.areas_by_type[/area/shuttle/mining] || new /area/shuttle/mining
	spot.change_area(hall, shuttle)
	var/needed_on_shuttle = amas_cyborg_needs_repair(borg)
	spot.change_area(shuttle, hall)
	TEST_ASSERT(!needed_on_shuttle, "The roboticist went out to a dead cyborg on a shuttle that can leave with it.")

/// Snapshot 81: the core would not open a brig infirmary's secure windoor for a roboticist shut in behind it, as if it
/// were a cell door.
/datum/unit_test/amas_snap80_backup/infirmary_windoor

/datum/unit_test/amas_snap80_backup/infirmary_windoor/Run()
	var/obj/machinery/door/window/brigdoor/desk = allocate(/obj/machinery/door/window/brigdoor, tile(1, 1))
	TEST_ASSERT(!amas_is_cell_door(desk), "A secure windoor with no cell timer counted as a cell door.")
	desk.id = "Cell 1"
	TEST_ASSERT(amas_is_cell_door(desk), "A secure windoor a cell timer works did not count as a cell door.")
	var/obj/machinery/door/window/brigdoor/security/cell/cell = allocate(/obj/machinery/door/window/brigdoor/security/cell, tile(2, 1))
	TEST_ASSERT(amas_is_cell_door(cell), "A cell door did not count as a cell door.")

/// Snapshot 81: a janitor cyborg tried to mop the supermatter chamber.
/datum/unit_test/amas_snap80_backup/no_mopping_the_engine

/datum/unit_test/amas_snap80_backup/no_mopping_the_engine/Run()
	var/area/chamber = GLOB.areas_by_type[/area/station/engineering/supermatter] || new /area/station/engineering/supermatter
	var/area/engine_room = GLOB.areas_by_type[/area/station/engineering/supermatter/room] || new /area/station/engineering/supermatter/room
	TEST_ASSERT(!amas_is_kept_area(chamber), "The supermatter chamber counted as a room to clean.")
	TEST_ASSERT(amas_is_kept_area(engine_room), "The engine room around the chamber stopped counting as a room to clean.")

/// Snapshot 81: the botanist worked the public garden while its own hydroponics bay had trays.
/datum/unit_test/amas_snap80_backup/botanist_keeps_to_hydroponics

/datum/unit_test/amas_snap80_backup/botanist_keeps_to_hydroponics/Run()
	var/obj/machinery/hydroponics/constructable/own_tray = allocate(/obj/machinery/hydroponics/constructable, tile(1, 1))
	var/obj/machinery/hydroponics/constructable/garden_tray = allocate(/obj/machinery/hydroponics/constructable, tile(3, 1))
	var/area/hall = get_area(tile(1, 1))
	var/area/bay = GLOB.areas_by_type[/area/station/service/hydroponics] || new /area/station/service/hydroponics
	var/area/garden = GLOB.areas_by_type[/area/station/service/hydroponics/garden] || new /area/station/service/hydroponics/garden
	var/turf/own_spot = tile(1, 1)
	var/turf/garden_spot = tile(3, 1)
	own_spot.change_area(hall, bay)
	garden_spot.change_area(hall, garden)
	var/list/trays = amas_own_bay_first(list(own_tray, garden_tray))
	own_spot.change_area(bay, hall)
	garden_spot.change_area(garden, hall)
	TEST_ASSERT(own_tray in trays, "The hydroponics bay's own tray was not on the botanists' list.")
	TEST_ASSERT(!(garden_tray in trays), "The public garden's tray was on the botanists' list while the bay had trays.")

/// Snapshot 81: units with laser guns did not know their shots go through glass.
/datum/unit_test/amas_snap80_backup/laser_through_glass

/datum/unit_test/amas_snap80_backup/laser_through_glass/Run()
	var/mob/living/carbon/human/shooter = allocate(/mob/living/carbon/human/consistent, tile(0, 1))
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human/consistent, tile(3, 1))
	allocate(/obj/structure/window/fulltile, tile(2, 1))
	TEST_ASSERT(!amas_clear_shot(shooter, target), "An empty-handed shooter saw a clear shot through a window.")
	var/obj/item/gun/energy/laser/laser = allocate(/obj/item/gun/energy/laser)
	shooter.put_in_active_hand(laser)
	TEST_ASSERT(amas_clear_shot(shooter, target), "A laser in hand did not count as shooting through a window.")

/// Soak 11: an officer spent 40 shots on a hunter spider in its webs. Webs on the line mean closing in instead.
/datum/unit_test/amas_snap80_backup/webs_catch_shots

/datum/unit_test/amas_snap80_backup/webs_catch_shots/Run()
	var/mob/living/carbon/human/shooter = allocate(/mob/living/carbon/human/consistent, tile(0, 1))
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human/consistent, tile(3, 1))
	TEST_ASSERT(!amas_webs_on_shot(shooter, target), "An open line counted as having webs on it.")
	allocate(/obj/structure/spider/stickyweb, tile(3, 1))
	TEST_ASSERT(amas_webs_on_shot(shooter, target), "A web under the target did not count as catching the shot.")
