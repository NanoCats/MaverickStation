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
	emitter.active = TRUE
	emitter.powered = TRUE
	var/list/live = amas_live_beam_tiles()
	TEST_ASSERT(live[in_line], "A live emitter's beam was not traced along its line.")
	TEST_ASSERT(!live[beside], "A tile beside the beam was marked as in it.")
	SSamas.watch_beams()
	TEST_ASSERT(amas_in_beam(in_line), "The beam's line was not marked for units to keep out of.")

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

	// Once the emitter goes off, the marks go too
	emitter.active = FALSE
	SSamas.watch_beams()
	TEST_ASSERT(!amas_in_beam(in_line), "A beam was still marked after its emitter went off.")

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
