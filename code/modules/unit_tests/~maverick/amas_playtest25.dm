/**
 * Snapshot 25: no unit boarded the VARS-7 Provodnik. That shuttle lands where it likes and hands the station's
 * emergency dock back once it is down, so the shuttle no longer sat on the dock AMAS looked for. A landed shuttle
 * counts wherever it stands on the station.
 */
/datum/unit_test/amas_evac_moved_dock

/datum/unit_test/amas_evac_moved_dock/Run()
	var/obj/docking_port/stationary/home = SSshuttle.getDock("emergency_home")
	if(isnull(SSshuttle.emergency) || isnull(home))
		return // This map has no emergency shuttle run
	var/came_from = amas_test_dock_evac()
	TEST_ASSERT_NOTNULL(came_from, "The emergency shuttle could not dock at the station for the test.")
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	TEST_ASSERT_EQUAL(amas_evac_shuttle(), shuttle, "AMAS did not see the docked shuttle as an evacuation.")
	// The dock goes back where it came from while the shuttle stays where it landed
	var/turf/home_spot = get_turf(home)
	var/home_dir = home.dir
	home.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT_NULL(shuttle.get_docked(), "The test could not take the dock out from under the shuttle.")
	TEST_ASSERT_EQUAL(amas_evac_shuttle(), shuttle, "A shuttle that landed away from the station's dock was not seen as an evacuation.")
	home.forceMove(home_spot)
	home.setDir(home_dir)
	amas_test_undock_evac(came_from)
	TEST_ASSERT_NULL(amas_evac_shuttle(), "AMAS saw an evacuation with the shuttle away.")

/**
 * Snapshot 25: two engineers stood in a live emitter beam at the supermatter, one of them for four shots in a row.
 * Units now route around live beams, never stop in one to work, and step out of one at once, even mid-job.
 */
/datum/unit_test/amas_beam_hazard

/datum/unit_test/amas_beam_hazard/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/in_line = locate(start.x + 2, start.y, start.z)
	var/turf/beside = locate(start.x + 2, start.y + 1, start.z)
	var/obj/machinery/power/emitter/emitter = allocate(/obj/machinery/power/emitter, start)
	emitter.setDir(EAST)
	emitter.set_anchored(TRUE)
	emitter.welded = TRUE
	// Switched on and powered the way the emitter itself does it: set, then update_appearance()
	emitter.active = TRUE
	emitter.powered = TRUE
	emitter.update_appearance()
	var/list/live = amas_live_beam_tiles()
	TEST_ASSERT(live[in_line], "A live emitter's beam was not traced along its line.")
	TEST_ASSERT(!live[beside], "A tile beside the beam was marked as in it.")
	TEST_ASSERT(amas_in_beam(in_line), "The beam's line was not marked the moment the emitter came on.")

	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(in_line, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, beside, null, engineer_job)
	brain.paused = TRUE
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human/consistent, beside)
	var/obj/effect/abstract/amas_beam_hazard/mark = SSamas.beam_hazards[in_line]
	TEST_ASSERT(!mark.CanAStarPass(EAST, new /datum/can_pass_info(engineer)), "A unit's route may cross a live beam.")
	TEST_ASSERT(mark.CanAStarPass(EAST, new /datum/can_pass_info(bystander)), "The beam mark changes anyone else's routes.")

	// Standing in the beam, it steps out at once
	qdel(bystander)
	TEST_ASSERT(brain.check_beam(), "A unit standing in a live beam did not step out of it.")
	TEST_ASSERT(!amas_in_beam(engineer), "A unit stepped out of a live beam into it again.")

	// Turned, the marks follow the beam at once
	emitter.setDir(NORTH)
	TEST_ASSERT(!amas_in_beam(in_line), "A beam's old line stayed marked after the emitter turned.")
	TEST_ASSERT(amas_in_beam(locate(start.x, start.y + 2, start.z)), "A turned emitter's new line was not marked.")

	// Once the emitter goes off, the marks go too
	emitter.active = FALSE
	emitter.update_appearance()
	TEST_ASSERT(!amas_in_beam(locate(start.x, start.y + 2, start.z)), "A beam was still marked after its emitter went off.")

/// Snapshot 30 review: the beam marks are only traced again when a beam really changes, not every time an emitter is dragged or updates its look
/datum/unit_test/amas_beam_refresh_cost

/datum/unit_test/amas_beam_refresh_cost/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/obj/machinery/power/emitter/emitter = allocate(/obj/machinery/power/emitter, start)
	var/refreshes = SSamas.beam_refreshes
	// A loose emitter updates its look every machine tick, and gets dragged around the room
	for(var/i in 1 to 10)
		emitter.update_appearance()
	var/turf/next = locate(start.x + 1, start.y, start.z)
	emitter.forceMove(next)
	emitter.forceMove(start)
	emitter.setDir(NORTH)
	TEST_ASSERT_EQUAL(SSamas.beam_refreshes, refreshes, "The beam marks were traced again for an emitter with no beam.")
	emitter.setDir(EAST)
	emitter.set_anchored(TRUE)
	emitter.welded = TRUE
	emitter.active = TRUE
	emitter.powered = TRUE
	emitter.update_appearance()
	TEST_ASSERT_EQUAL(SSamas.beam_refreshes, refreshes + 1, "Switching an emitter on did not trace its beam once.")
	for(var/i in 1 to 10)
		emitter.update_appearance()
	TEST_ASSERT_EQUAL(SSamas.beam_refreshes, refreshes + 1, "A firing emitter that changed nothing had its beam traced again.")
	TEST_NOTICE(src, "Beam refreshes this shift: [SSamas.beam_refreshes], [round(SSamas.beam_refresh_ms, 0.01)] ms in all. Emitter changes: [SSamas.beam_change_calls], [SSamas.beam_change_skipped] skipped.")
	emitter.active = FALSE
	emitter.update_appearance()

/// Snapshot 25: a janitor left its work for an ordinary frog. Only creatures that can do real harm count.
/datum/unit_test/amas_frog_not_hazard

/datum/unit_test/amas_frog_not_hazard/Run()
	var/mob/living/basic/frog/frog = allocate(/mob/living/basic/frog, run_loc_floor_bottom_left)
	frog.ai_controller?.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(!amas_is_workplace_hazard(frog), "An idle frog counts as a danger at work.")
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, run_loc_floor_bottom_left)
	carp.ai_controller?.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(amas_is_workplace_hazard(carp), "An idle carp no longer counts as a danger at work.")

/**
 * Snapshot 25: miners were cut off aboard the docked mining shuttle. The dock's airlocks are bolted until someone walks
 * up and their pump cycles the air, and units planned no route through a bolted door. A cycling airlock now counts as
 * a way through for a unit with access. A door bolted by hand still does not.
 */
/datum/unit_test/amas_cycling_airlock_route

/datum/unit_test/amas_cycling_airlock_route/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/obj/machinery/door/airlock/cycling = allocate(/obj/machinery/door/airlock/public, locate(start.x + 1, start.y, start.z))
	var/obj/machinery/door/airlock/hand_bolted = allocate(/obj/machinery/door/airlock/public, locate(start.x + 1, start.y + 1, start.z))
	if(!cycling.hasPower())
		TEST_NOTICE(src, "The test room has no power for airlocks, so cycling airlocks cannot be checked here.")
		return
	var/obj/machinery/atmospherics/components/unary/airlock_pump/pump = allocate(/obj/machinery/atmospherics/components/unary/airlock_pump, locate(start.x + 3, start.y, start.z))
	cycling.set_cycle_pump(pump)
	pump.cycling_set_up = TRUE
	cycling.bolt()
	hand_bolted.bolt()
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(start, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, start, null, miner_job)
	brain.paused = TRUE
	var/datum/can_pass_info/unit_pass = new(automaton, brain.get_path_access())
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human/consistent, start)
	var/datum/can_pass_info/crew_pass = new(bystander, list())
	if(pump.is_operational)
		TEST_ASSERT(cycling.CanAStarPass(EAST, unit_pass), "A unit sees no way through an airlock that cycles when walked up to.")
	TEST_ASSERT(!hand_bolted.CanAStarPass(EAST, unit_pass), "A unit plans a route through a door bolted by hand.")
	TEST_ASSERT(!cycling.CanAStarPass(EAST, crew_pass), "Routes for anyone else changed at cycling airlocks.")
	cycling.unbolt()
	hand_bolted.unbolt()
	hand_bolted.req_access = list(ACCESS_CAPTAIN)
	hand_bolted.unres_sides = WEST
	TEST_ASSERT(hand_bolted.CanAStarPass(WEST, unit_pass), "An AMAS miner cannot plan a free exit.")
	TEST_ASSERT(!hand_bolted.CanAStarPass(EAST, unit_pass), "A free exit granted entry as well.")
	TEST_ASSERT(!hand_bolted.amas_miner_may_unbolt(automaton), "A human miner can override an unrelated door.")
	// The pump goes first, so the airlock lets go of it. Deleted the other way round, the airlock still held the pump
	// while both waited to be cleaned up, and create_and_destroy reported the pump as a hard delete.
	qdel(pump)

/// Snapshot 25: a carp paid an automaton botanist no mind. Hostile wildlife sees AMAS crew as crew to go after.
/datum/unit_test/amas_wildlife_targets_units

/datum/unit_test/amas_wildlife_targets_units/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/job/botanist_job = SSjob.get_job_type(/datum/job/botanist)
	var/mob/living/carbon/human/automaton = create_amas_automaton(locate(start.x + 2, start.y, start.z), botanist_job)
	allocated += automaton
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, start)
	var/datum/targeting_strategy/strategy = GET_TARGETING_STRATEGY(carp.ai_controller.blackboard[BB_TARGETING_STRATEGY])
	TEST_ASSERT_NOTNULL(strategy, "The carp has no way of picking targets.")
	TEST_ASSERT(strategy.is_valid_target(carp, automaton, 9), "A carp does not see an automaton as something to attack.")

/**
 * Snapshot 25: a botanist and a janitor both left their work over a carp in Fore Primary Hallway, and security,
 * though free, never heard of it. A worker now reports the creature, once however many see it, a free officer takes
 * it, and workers keep away until it is dealt with.
 */
/datum/unit_test/amas_hazard_report

/datum/unit_test/amas_hazard_report/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/work_spot = locate(start.x + 2, start.y, start.z)
	var/turf/creature_spot = locate(start.x + 4, start.y, start.z)
	SSamas.hazard_reports.Cut()
	var/datum/job/botanist_job = SSjob.get_job_type(/datum/job/botanist)
	var/mob/living/carbon/human/botanist_body = create_amas_automaton(start, botanist_job)
	allocated += botanist_body
	var/datum/amas_brain/botany/botanist = new(botanist_body, start, null, botanist_job)
	botanist.paused = TRUE
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, creature_spot)
	carp.ai_controller?.set_ai_status(AI_STATUS_OFF)

	// The botanist's own radio has no security channel, so the report goes out on the common one
	var/obj/item/radio/headset = amas_own_radio(botanist_body)
	if(headset)
		TEST_ASSERT(!headset.channels[RADIO_CHANNEL_SECURITY], "A botanist's headset carries the security channel.")

	var/obj/item/stack/sheet/iron/thing = allocate(/obj/item/stack/sheet/iron, work_spot)
	var/datum/amas_task/test_stall/task = new(botanist)
	task.target = thing
	botanist.give_task(task)
	TEST_ASSERT(botanist.check_workplace(), "The botanist kept working next to the carp.")
	TEST_ASSERT_EQUAL(length(SSamas.hazard_reports), 1, "Leaving work over a carp did not report it to security.")
	var/datum/amas_hazard_report/report = SSamas.hazard_reports[1]
	TEST_ASSERT_EQUAL(report.state, AMAS_HAZARD_REPORT_UNASSIGNED, "A new report is not waiting for an officer.")

	// A second witness adds to the report, it does not make another
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor_body = create_amas_automaton(start, janitor_job)
	allocated += janitor_body
	var/datum/amas_brain/janitor/janitor = new(janitor_body, start, null, janitor_job)
	janitor.paused = TRUE
	SSamas.report_hazard(janitor, carp)
	TEST_ASSERT_EQUAL(length(SSamas.hazard_reports), 1, "A second witness made a second report.")
	TEST_ASSERT_EQUAL(length(report.witnesses), 2, "The second witness was not noted on the report.")

	// The work stays off limits after the first wait, while the carp is still about
	botanist.danger_until = 0
	TEST_ASSERT(botanist.in_danger_zone(work_spot), "The botanist forgot the carp once its wait was over.")

	// A free officer takes it
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(locate(start.x, start.y + 2, start.z), officer_job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, start, null, officer_job)
	officer.paused = TRUE
	TEST_ASSERT(!officer.in_danger_zone(work_spot), "Security keeps away from a reported creature.")
	TEST_ASSERT(officer.take_hazard_report(), "A free officer did not take the report.")
	TEST_ASSERT(istype(officer.current_task, /datum/amas_task/check_hazard_report), "The officer was not sent to check the report.")
	TEST_ASSERT_EQUAL(report.state, AMAS_HAZARD_REPORT_ACKNOWLEDGED, "The report was not marked as taken.")
	TEST_ASSERT_EQUAL(officer.reported_creature_in_sight(), carp, "The officer does not go after a reported carp in sight.")

	// Once the carp is dead the report clears and work resumes
	carp.death()
	SSamas.prune_hazard_reports()
	TEST_ASSERT_EQUAL(report.state, AMAS_HAZARD_REPORT_CLEARED, "A report on a dead carp did not clear.")
	TEST_ASSERT(!botanist.in_danger_zone(work_spot), "The botanist still keeps away after the carp was dealt with.")
	SSamas.hazard_reports.Cut()

/// AMAS units and the AMAS core work under the AMAS laws, worded as the director gave them
/datum/unit_test/amas_unit_laws

/datum/unit_test/amas_unit_laws/Run()
	var/datum/ai_laws/laws = amas_lawset()
	TEST_ASSERT_EQUAL(length(laws.inherent), 4, "The AMAS laws are not four laws.")
	TEST_ASSERT_EQUAL(laws.inherent[1], "Maintain the continued operation and productivity of the station.", "The first AMAS law reads wrong.")
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot/model/engineering, /datum/amas_brain/engineering, null, run_loc_floor_bottom_left)
	allocated += unit
	TEST_ASSERT_NOTNULL(engineer_job, "No engineer job to check against.")
	TEST_ASSERT_NOTNULL(unit.laws, "A new AMAS unit has no laws.")
	TEST_ASSERT_EQUAL(length(unit.laws.inherent), 4, "A new AMAS unit does not have the AMAS laws.")
	TEST_ASSERT_EQUAL(unit.laws.inherent[4], laws.inherent[4], "A new AMAS unit's last law reads wrong.")

/// The AMAS core sets turrets to lethal for a person in a guarded room who is not allowed there, never for a unit
/datum/unit_test/amas_turret_intruder

/datum/unit_test/amas_turret_intruder/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/obj/machinery/porta_turret/turret = allocate(/obj/machinery/porta_turret, locate(start.x + 3, start.y + 3, start.z))
	var/obj/machinery/turretid/control = allocate(/obj/machinery/turretid, locate(start.x + 4, start.y + 3, start.z))
	control.req_access = list(ACCESS_AI_UPLOAD)
	control.turrets |= WEAKREF(turret)
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(start, janitor_job)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, start, null, janitor_job)
	brain.paused = TRUE
	TEST_ASSERT_NULL(amas_turret_intruder(control), "An AMAS unit counts as an intruder for the turrets.")
	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human/consistent, locate(start.x + 1, start.y, start.z))
	TEST_ASSERT_EQUAL(amas_turret_intruder(control), stranger, "A person with no access in a guarded room was not seen as an intruder.")
	stranger.death()
	TEST_ASSERT_NULL(amas_turret_intruder(control), "A dead body counts as an intruder.")

/// Only jobs that take a unit around the station walk the halls between jobs. Two failures in one room leave the room.
/datum/unit_test/amas_geofence

/datum/unit_test/amas_geofence/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/job/botanist_job = SSjob.get_job_type(/datum/job/botanist)
	var/mob/living/carbon/human/botanist_body = create_amas_automaton(start, botanist_job)
	allocated += botanist_body
	var/datum/amas_brain/botany/botanist = new(botanist_body, start, null, botanist_job)
	botanist.paused = TRUE
	for(var/area_type in botanist.get_patrol_area_types())
		TEST_ASSERT(!ispath(area_type, /area/station/hallway), "A botanist walks the halls between jobs ([area_type]).")
		var/area/room = GLOB.areas_by_type[area_type]
		TEST_ASSERT(!room || !findtext(room.name, "abandoned"), "A botanist walks through an abandoned room ([area_type]).")
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(start, officer_job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, start, null, officer_job)
	officer.paused = TRUE
	// Minimal Runtime Station has no halls. Supply a hallway type for both brains.
	var/list/saved_areas = GLOB.the_station_areas
	GLOB.the_station_areas = saved_areas | list(/area/station/hallway)
	var/list/security_routes = officer.get_patrol_area_types()
	var/list/botany_routes = botanist.get_patrol_area_types()
	GLOB.the_station_areas = saved_areas
	TEST_ASSERT(!(/area/station/hallway in botany_routes), "Botany included the test hallway.")
	var/hallways = FALSE
	for(var/area_type in security_routes)
		if(ispath(area_type, /area/station/hallway))
			hallways = TRUE
			break
	TEST_ASSERT(hallways, "Security no longer walks the halls.")

	var/obj/item/stack/sheet/iron/first = allocate(/obj/item/stack/sheet/iron, locate(start.x + 1, start.y, start.z))
	var/obj/item/stack/sheet/iron/second = allocate(/obj/item/stack/sheet/iron, locate(start.x + 2, start.y, start.z))
	var/obj/item/stack/sheet/iron/third = allocate(/obj/item/stack/sheet/iron, locate(start.x + 3, start.y, start.z))
	botanist.note_area_give_up(first, 30 SECONDS)
	TEST_ASSERT(botanist.is_reachable(third), "One failure left a whole room.")
	botanist.note_area_give_up(second, 30 SECONDS)
	TEST_ASSERT(botanist.is_reachable(third), "Two failures in the room the unit stands in left the whole room.")
	botanist.unreachable_areas.Cut()

/// Janitors brush down cobwebs, mapped or not
/datum/unit_test/amas_cobwebs

/datum/unit_test/amas_cobwebs/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(start, janitor_job)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, start, null, janitor_job)
	brain.paused = TRUE
	var/obj/effect/decal/cleanable/cobweb/web = allocate(/obj/effect/decal/cleanable/cobweb, locate(start.x + 1, start.y, start.z))
	var/datum/amas_task/clear_cobweb/task = new(brain)
	if(!amas_is_kept_area(get_area(web)))
		TEST_NOTICE(src, "The test room is not a room janitors keep, so cobweb spotting cannot be checked here.")
	else
		TEST_ASSERT(web in task.get_candidates(), "A janitor does not notice a cobweb in plain sight.")
	task.target = web
	task.do_job(automaton)
	TEST_ASSERT(QDELETED(web), "A janitor did not clear the cobweb.")
	qdel(task)

/datum/unit_test/amas_vine_control/Run()
	var/datum/amas_brain/janitor/cleaner = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += cleaner.body
	var/obj/structure/spacevine/vine = allocate(/obj/structure/spacevine, get_step(cleaner.body, EAST))
	TEST_ASSERT(!vine.CanAStarPass(EAST, new /datum/can_pass_info(cleaner.body)), "A janitor planned a path through a vine.")
	TEST_ASSERT(!cleaner.body.Move(get_turf(vine), EAST), "The janitor walked onto a newly grown vine.")
	SSamas.vine_reports |= vine
	var/obj/item/scythe/tool = allocate(/obj/item/scythe, run_loc_floor_bottom_left)
	var/datum/amas_task/fetch_vine_tool/fetch = new(cleaner)
	TEST_ASSERT(fetch.needs_job(tool), "The janitor ignored an available scythe.")
	fetch.target = tool
	fetch.do_job(cleaner.body)
	qdel(fetch)
	TEST_ASSERT_EQUAL(cleaner.vine_tool_for(vine, cleaner.vine_kit()), tool, "The janitor did not collect the scythe.")
	var/datum/amas_task/cut_vines/cut = new(cleaner)
	cut.target = vine
	TEST_ASSERT(cut.needs_job(vine), "The janitor cannot target an ordinary vine.")
	for(var/swing in 1 to 8)
		if(!cut.still_needed())
			break
		cut.do_job(cleaner.body)
	TEST_ASSERT(QDELETED(vine), "The janitor could not clear ordinary growth in eight swings.")
	TEST_ASSERT(!(vine in SSamas.vine_reports), "A cleared vine is still reported.")
	qdel(cut)
	qdel(cleaner)

/datum/unit_test/amas_windoor_exit/Run()
	var/turf/here = run_loc_floor_bottom_left
	var/turf/beyond = get_step(here, EAST)
	var/datum/amas_brain/generic/worker = amas_test_responder(here, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += worker.body
	var/obj/machinery/door/window/door = allocate(/obj/machinery/door/window, here)
	door.setDir(EAST)
	door.req_access = list(ACCESS_CAPTAIN)
	door.unres_sides = WEST
	var/datum/can_pass_info/pass = new(worker.body, worker.get_path_access())
	if(door.hasPower())
		TEST_ASSERT(!here.LinkBlockedWithAccess(beyond, pass), "AMAS cannot leave through a one-way windoor.")
		TEST_ASSERT(beyond.LinkBlockedWithAccess(here, pass), "AMAS could enter through an exit.")
		TEST_ASSERT(!door.amas_route_assistance(worker.body), "The core would grant captain access.")
		worker.waiting_door = WEAKREF(door)
		worker.waiting_target = WEAKREF(beyond)
		worker.door_retry_at = world.time + 5 SECONDS
		worker.skip_until[REF(beyond)] = world.time + 1 MINUTES
		door.density = FALSE
		worker.check_route_door()
		TEST_ASSERT_NULL(worker.skip_until[REF(beyond)], "Opening the windoor did not release the blocked goal.")
	qdel(worker)

/datum/unit_test/amas_officer_post/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/key = REF(officer.body)
	if(length(amas_station_areas_under(list(/area/station/science, /area/station/medical, /area/station/engineering, /area/station/cargo))))
		TEST_ASSERT(officer.patrol_post, "An officer has no department.")
		TEST_ASSERT_EQUAL(GLOB.security_officer_distribution[key], officer.patrol_post, "The officer is not counted with player assignments.")
		var/obj/item/card/id/card = officer.body.get_idcard(hand_first = FALSE)
		TEST_ASSERT(findtext(card.assignment, officer.patrol_post), "The ID does not reflect the patrol post.")
		for(var/path in officer.get_patrol_area_types())
			TEST_ASSERT(ispath(path, officer.work_site_roots[1]), "An officer patrols outside their assignment.")
	qdel(officer)
	TEST_ASSERT_NULL(GLOB.security_officer_distribution[key], "A deleted officer still takes a post.")
