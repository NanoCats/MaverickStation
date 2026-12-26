/// A test job whose plan changes the first time it is checked after the wait, the way a re-planning task can swap its action
/datum/amas_task/test_replan
	name = "Test replanning"
	work_time = 1
	/// How many times still_needed() was asked
	var/checks = 0
	/// Whether the plan changes on the next check
	var/changes_plan = TRUE
	/// The plan we are on, which is all action_key() looks at
	var/plan = 1
	/// How many times the job itself was done
	var/jobs_done = 0

/datum/amas_task/test_replan/still_needed()
	checks++
	if(changes_plan)
		plan++
	return TRUE

/datum/amas_task/test_replan/action_key()
	return "[plan]"

/datum/amas_task/test_replan/do_job(mob/living/worker)
	jobs_done++

/// A job that takes the time it takes and never finishes by itself, for the stuck-unit test
/datum/amas_task/test_stall
	name = "Test stalling"
	/// Set while it says it is waiting on something
	var/waiting = FALSE

/datum/amas_task/test_stall/is_waiting()
	return waiting

/// After the wait for a job, the job is only done if the plan it waited for is still the plan
/datum/unit_test/amas_plan_change_guard

/datum/unit_test/amas_plan_change_guard/Run()
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, run_loc_floor_bottom_left, null, miner_job)
	brain.paused = TRUE // Driven by hand below

	var/datum/amas_task/test_replan/task = new(brain)
	task.target = get_step(automaton, EAST)
	brain.give_task(task)
	brain.do_timed_job(task)
	TEST_ASSERT_EQUAL(task.jobs_done, 0, "A job ran even though the plan changed while the unit was working on it.")
	TEST_ASSERT_EQUAL(brain.current_task, task, "A job whose plan changed was dropped instead of being worked on again.")
	TEST_ASSERT(findtext(brain.last_activity_text, "Plan changed"), "Changing the plan mid-job was not logged: [brain.last_activity_text]")

	task.changes_plan = FALSE
	brain.do_timed_job(task)
	TEST_ASSERT_EQUAL(task.jobs_done, 1, "A job did not run once the plan held steady through the wait.")
	TEST_ASSERT_NULL(brain.current_task, "A finished job was not ended.")
	TEST_ASSERT(brain.progress_count >= 1, "Finishing a watched job did not count as progress.")

/// A unit that holds a job with nothing to show for it steps back further each time, and real progress resets that
/datum/unit_test/amas_stall_recovery

/datum/unit_test/amas_stall_recovery/Run()
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, run_loc_floor_bottom_left, null, miner_job)
	brain.paused = TRUE // Driven by hand below
	TEST_ASSERT(brain.watch_progress, "Miners do not watch their own progress.")
	var/obj/item/stack/sheet/iron/thing = allocate(/obj/item/stack/sheet/iron, get_step(automaton, EAST))

	// A fresh job is not stuck
	var/datum/amas_task/test_stall/task = new(brain)
	task.target = thing
	brain.give_task(task)
	TEST_ASSERT(!brain.check_stall(), "A unit called a job stuck the moment it took it.")

	// Waiting on something that takes time does not count against it
	task.waiting = TRUE
	brain.task_started_at = world.time - AMAS_STALL_TIME * 2
	// The test round may be younger than the stall time, so the last progress goes back before it began
	brain.last_progress_at = world.time - AMAS_STALL_TIME * 10
	TEST_ASSERT(!brain.check_stall(), "A unit called a job stuck while it was only waiting.")
	TEST_ASSERT_EQUAL(brain.current_task, task, "Waiting dropped the job.")

	// Long enough with nothing done, it drops the job and leaves the target alone
	task.waiting = FALSE
	brain.task_started_at = world.time - AMAS_STALL_TIME - 1
	TEST_ASSERT(brain.check_stall(), "A unit did not notice it had made no progress for a long time.")
	TEST_ASSERT_EQUAL(brain.stall_stage, 1, "The first time stuck was not the first step back.")
	TEST_ASSERT_NULL(brain.current_task, "A stuck job was not dropped.")
	TEST_ASSERT(brain.skip_until[REF(thing)] > world.time, "A stuck job's target was free to pick again at once.")
	TEST_ASSERT_NOTNULL(brain.last_stall_text, "Getting stuck left nothing for the panel to show.")

	// The second time it also forgets its failed routes
	brain.unreachable[REF(thing)] = AMAS_MAX_PATH_FAILURES
	brain.give_ups_in_a_row = 3
	var/datum/amas_task/test_stall/second = new(brain)
	second.target = thing
	brain.give_task(second)
	brain.task_started_at = world.time - AMAS_STALL_TIME - 1
	TEST_ASSERT(brain.check_stall(), "A unit did not notice it was stuck a second time.")
	TEST_ASSERT_EQUAL(brain.stall_stage, 2, "Being stuck again did not step the unit back further.")
	TEST_ASSERT(!length(brain.unreachable), "The second step back kept the unit's failed routes.")
	TEST_ASSERT_EQUAL(brain.give_ups_in_a_row, 0, "The second step back kept the unit's give-ups.")

	// An admin's order is never second-guessed
	var/datum/amas_task/test_stall/ordered = new(brain)
	ordered.target = thing
	brain.give_task(ordered, ordered = TRUE)
	brain.task_started_at = world.time - AMAS_STALL_TIME * 4
	TEST_ASSERT(!brain.check_stall(), "A unit dropped a job an admin ordered.")
	brain.end_task()

	// Real progress puts it back at the start
	brain.note_progress("Drilled a rock")
	TEST_ASSERT_EQUAL(brain.stall_stage, 0, "Progress did not reset the unit's step back.")
	TEST_ASSERT_EQUAL(brain.last_progress_text, "Drilled a rock", "The panel would not show the unit's last progress.")

/**
 * The mining frontier on the real lavaland: every rock on it has a floor tile beside it that a miner can walk to from the
 * outpost, a miner picks one of them, and drilling it opens up the rock behind it.
 */
/datum/unit_test/amas_mining_frontier

/datum/unit_test/amas_mining_frontier/Run()
	var/obj/docking_port/stationary/outpost = amas_find_dock("mining_away")
	if(isnull(outpost) || !is_mining_level(outpost.z))
		return // This map has no lavaland outpost
	var/turf/dock_turf = get_turf(outpost)
	var/datum/amas_mining_frontier/frontier = SSamas.mining_frontier(dock_turf.z, dock_turf)
	TEST_ASSERT_NOTNULL(frontier, "The outpost has no mining frontier.")
	TEST_ASSERT_EQUAL(SSamas.mining_frontier(dock_turf.z, dock_turf), frontier, "The mining frontier was worked out again instead of kept.")
	TEST_ASSERT(length(frontier.rocks), "No rock is in reach of the lavaland outpost.")
	for(var/turf/rock as anything in frontier.rocks)
		var/turf/stand = frontier.rocks[rock]
		TEST_ASSERT(amas_miner_can_drill(rock), "The frontier holds [rock] at [AREACOORD(rock)], which no miner should drill.")
		TEST_ASSERT(!isnull(frontier.reach[stand]), "The frontier holds rock at [AREACOORD(rock)] whose stand tile no miner can reach.")
		TEST_ASSERT_EQUAL(get_dist(stand, rock), 1, "The frontier holds rock at [AREACOORD(rock)] whose stand tile is not beside it.")
		TEST_ASSERT(frontier.rock_steps[rock] <= AMAS_MINER_FRONTIER_STEPS + 1, "The frontier holds rock past its step limit at [AREACOORD(rock)].")

	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(dock_turf, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, dock_turf, null, miner_job)
	brain.paused = TRUE // Driven by hand below
	var/list/choice = frontier.pick_for(brain, list())
	TEST_ASSERT_NOTNULL(choice, "A miner at the outpost picked no rock.")
	var/turf/closed/mineral/rock = choice[1]
	var/turf/stand = choice[2]
	TEST_ASSERT(amas_miner_can_walk(stand), "The miner was sent to stand on a tile it cannot walk on.")

	// Rock a miner gave up on is left alone
	brain.skip_until[REF(rock)] = world.time + 1 MINUTES
	var/list/other_choice = frontier.pick_for(brain, list())
	if(other_choice)
		TEST_ASSERT(other_choice[1] != rock, "A miner picked rock it had given up on.")
	brain.skip_until -= REF(rock)

	// Rock close to another miner is theirs
	var/list/crowded_choice = frontier.pick_for(brain, list(rock))
	if(crowded_choice)
		TEST_ASSERT(get_dist(crowded_choice[1], rock) > AMAS_MINER_SPACING, "A miner picked rock right next to another miner.")

	// Drilling it opens it up: it leaves the rock list and joins the floor a miner can reach
	var/turf/rock_turf = rock
	var/steps = frontier.rock_steps[rock_turf]
	rock.gets_drilled()
	frontier.opened(rock_turf)
	TEST_ASSERT(!(rock_turf in frontier.rocks), "Drilled rock stayed on the frontier.")
	if(amas_miner_can_walk(rock_turf))
		TEST_ASSERT_EQUAL(frontier.reach[rock_turf], steps, "The drilled tile did not join the reachable floor at its distance from the dock.")
	qdel(frontier)
	SSamas.mining_frontiers -= "[dock_turf.z]"

/**
 * A meteor strike with no explosion still leaves the engineers a damage zone to check, the zone is kept until the damage
 * has had time to land, and an engineer that knows of hull work it cannot pay for says so instead of "all tasks complete".
 */
/datum/unit_test/amas_meteor_damage_memory
	priority = TEST_LONGER

/datum/unit_test/amas_meteor_damage_memory/Run()
	SSamas.note_blueprints()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(silo) || !length(SSamas.blueprint_walls))
		TEST_NOTICE(src, "This map has no station walls or ore silo for hull repairs.")
		return
	var/list/old_zones = SSamas.blast_zones.Copy()
	SSamas.blast_zones.Cut()

	// A plain hallway wall with clear floor beside it
	var/turf/closed/wall/wall_spot
	var/turf/open/floor/floor_spot
	for(var/turf/closed/wall/candidate as anything in SSamas.blueprint_walls)
		if(SSamas.blueprint_walls[candidate] != /turf/closed/wall || candidate.type != /turf/closed/wall || !istype(candidate.loc, /area/station/hallway))
			continue
		// Nothing already broken or alarmed around it, left by an earlier test
		if(length(amas_blast_alarms(candidate, AMAS_METEOR_DAMAGE_REACH)))
			continue
		var/already_damaged = FALSE
		for(var/turf/near as anything in RANGE_TURFS(AMAS_METEOR_DAMAGE_REACH, candidate))
			if(amas_hull_fault(near, refit = TRUE))
				already_damaged = TRUE
				break
		if(already_damaged)
			continue
		for(var/turf/open/floor/next in get_adjacent_open_turfs(candidate))
			if(istype(next.loc, /area/station/hallway) && !next.is_blocked_turf())
				floor_spot = next
				break
		if(floor_spot)
			wall_spot = candidate
			break
	if(isnull(wall_spot))
		TEST_NOTICE(src, "No plain hallway wall with clear floor beside it on this map.")
		return
	var/turf/wall_place = wall_spot
	var/turf/floor_place = floor_spot

	// A meteor slams into the wall: no explosion, but the engineers get a zone to check
	var/obj/effect/meteor/dust/rock = allocate(/obj/effect/meteor/dust, floor_place)
	rock.hitpwr = 0 // Only the hook is under test, not the damage itself
	rock.ram_turf(wall_place)
	TEST_ASSERT(!isnull(SSamas.blast_zones[wall_place]), "A meteor strike on the station left the engineers nothing to check.")

	// Before the damage lands the zone holds nothing, and it is kept anyway
	TEST_ASSERT(isnull(SSamas.hull_faults()[wall_place]), "An untouched wall counted as hull work.")
	TEST_ASSERT(!isnull(SSamas.blast_zones[wall_place]), "A fresh damage zone was dropped before its damage could land.")
	// Once the grace is over, an empty zone goes
	SSamas.blast_zone_times[wall_place] = world.time - AMAS_BLAST_ZONE_GRACE - 1
	SSamas.hull_fault_cache.Cut()
	SSamas.hull_fault_cache_at = -1
	SSamas.hull_faults()
	TEST_ASSERT(isnull(SSamas.blast_zones[wall_place]), "A damage zone with nothing in it was kept long after the strike.")

	// The wall comes down, with no air leaking to give it away, and the silo has no iron
	wall_spot.ChangeTurf(/turf/open/floor/plating)
	SSamas.note_blast_zone(wall_place, 0, 0, 1)
	var/datum/material/iron = SSmaterials.get_material(/datum/material/iron)
	var/iron_held = silo.materials.get_material_amount(iron)
	if(iron_held)
		silo.materials.use_amount_mat(iron_held, iron)

	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(floor_place, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, floor_place, null, engineer_job)
	brain.paused = TRUE
	SSamas.hull_fault_cache.Cut()
	SSamas.hull_fault_cache_at = -1
	TEST_ASSERT_EQUAL(SSamas.hull_faults()[wall_place], AMAS_HULL_WALL, "The wall a meteor knocked down was not on the hull work list.")
	var/datum/amas_task/seal_hull/repair = new(brain)
	TEST_ASSERT(!repair.pick_target(), "An engineer took on a wall with no iron in the silo to build it.")
	qdel(repair)
	var/reason = brain.work_on_hold()
	TEST_ASSERT_NOTNULL(reason, "An engineer with known hull work it cannot pay for saw nothing on hold.")
	TEST_ASSERT(findtext(reason, "ore silo"), "The engineer did not say the ore silo is what holds the work up: [reason]")
	brain.go_home()
	TEST_ASSERT(findtext(brain.doing_text, "on hold"), "An engineer with work on hold stood by as if all its tasks were done: [brain.doing_text]")

	// Leave the station as we found it
	if(iron_held)
		silo.materials.insert_amount_mat(iron_held, iron)
	wall_place.ChangeTurf(/turf/closed/wall)
	SSamas.blast_zones = old_zones
	SSamas.hull_fault_cache.Cut()
	SSamas.hull_fault_cache_at = -1

/// Every unit has one status, worked out from what its brain knows, shown on its diagnostic HUD light and in examine
/datum/unit_test/amas_status_model

/datum/unit_test/amas_status_model/Run()
	var/datum/atom_hud/diagnostic = GLOB.huds[DATA_HUD_DIAGNOSTIC]
	TEST_ASSERT(AMAS_STATUS_HUD in diagnostic.hud_icons, "The diagnostic HUD does not carry the AMAS status light.")
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor_job)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left, null, janitor_job)
	TEST_ASSERT_NOTNULL(brain.status_image, "A new unit got no status light.")
	TEST_ASSERT(automaton.active_hud_list?[AMAS_STATUS_HUD], "The status light is not switched on.")

	brain.paused = TRUE
	brain.refresh_status()
	TEST_ASSERT_EQUAL(brain.status_state, AMAS_STATUS_DISABLED, "A paused unit does not show as disabled.")
	TEST_ASSERT_EQUAL(brain.status_reason, AMAS_REASON_PAUSED, "A paused unit does not say it was paused by an admin.")
	TEST_ASSERT_EQUAL(brain.status_image.icon_state, "amas_disabled", "The status light did not turn grey.")

	brain.paused = FALSE
	var/was_all_paused = SSamas.paused
	SSamas.paused = FALSE
	brain.refresh_status()
	TEST_ASSERT_EQUAL(brain.status_state, AMAS_STATUS_STANDBY, "A unit with nothing to do is not on standby.")
	TEST_ASSERT_NULL(brain.status_image.maptext, "A unit on standby shows words under its light.")

	var/obj/item/stack/sheet/iron/thing = allocate(/obj/item/stack/sheet/iron, get_step(automaton, EAST))
	var/datum/amas_task/test_stall/task = new(brain)
	task.target = thing
	brain.give_task(task)
	brain.refresh_status()
	TEST_ASSERT_EQUAL(brain.status_state, AMAS_STATUS_WORKING, "A unit at its work does not show as working.")
	var/since = brain.status_since

	task.waiting = TRUE
	brain.refresh_status()
	TEST_ASSERT_EQUAL(brain.status_state, AMAS_STATUS_WAITING, "A unit waiting on its job does not show as waiting.")
	TEST_ASSERT_NOTNULL(brain.status_reason, "A waiting unit does not say what it waits for.")
	brain.end_task()

	// Known work that cannot be done yet is never plain standby
	brain.hold_reason = "3 hull repairs known, on hold: 3 not enough iron in the ore silo"
	brain.hold_code = AMAS_REASON_NO_MATERIALS
	brain.hold_checked_at = world.time
	brain.refresh_status()
	TEST_ASSERT_EQUAL(brain.status_state, AMAS_STATUS_BLOCKED, "A unit with work on hold shows as idle.")
	TEST_ASSERT_EQUAL(brain.status_reason, AMAS_REASON_NO_MATERIALS, "A blocked unit does not say why.")
	TEST_ASSERT_NOTNULL(brain.status_image.maptext, "A blocked unit shows no words under its light.")
	TEST_ASSERT(brain.status_since != since || brain.status_since == world.time, "The time the status began did not move with the status.")

	// The same status again changes nothing
	var/logged = length(brain.activity_log)
	brain.refresh_status()
	TEST_ASSERT_EQUAL(length(brain.activity_log), logged, "The same status logged again.")

	var/mob/living/carbon/human/consistent/viewer = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	ADD_TRAIT(viewer, TRAIT_DIAGNOSTIC_HUD, TRAIT_SOURCE_UNIT_TESTS)
	var/list/examined = list()
	brain.on_body_examined(automaton, viewer, examined)
	TEST_ASSERT(findtext(jointext(examined, ""), "Reason: [AMAS_REASON_NO_MATERIALS]"), "Examine with diagnostic sight does not give the reason: [jointext(examined, " | ")]")
	TEST_ASSERT(length(brain.debug_lines()), "The behaviour debugger has nothing to say about the unit.")
	TEST_ASSERT(findtext(brain.behaviour_report(), automaton.real_name), "The behaviour report does not name its unit.")

	SSamas.set_status_hud_expanded(TRUE)
	brain.hold_reason = null
	brain.refresh_status()
	TEST_ASSERT_NOTNULL(brain.status_image.maptext, "Expanded status words do not show over a unit on standby.")
	SSamas.set_status_hud_expanded(FALSE)
	SSamas.paused = was_all_paused

/// A unit leaves work near a dangerous creature or in heat it cannot stand, keeps away for a while, and looks again
/datum/unit_test/amas_workplace_safety

/datum/unit_test/amas_workplace_safety/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/work_spot = locate(start.x + 2, start.y, start.z)
	var/turf/creature_spot = locate(start.x + 4, start.y, start.z)
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(start, janitor_job)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, start, null, janitor_job)
	brain.paused = TRUE // Driven by hand below

	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, creature_spot)
	carp.ai_controller?.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(amas_is_workplace_hazard(carp), "A carp is not counted as a danger at work.")

	var/obj/item/stack/sheet/iron/thing = allocate(/obj/item/stack/sheet/iron, work_spot)
	var/datum/amas_task/test_stall/task = new(brain)
	task.target = thing
	brain.give_task(task)
	TEST_ASSERT(brain.check_workplace(), "A janitor kept working with a carp next to the work.")
	TEST_ASSERT_NULL(brain.current_task, "Unsafe work was not dropped.")
	TEST_ASSERT_EQUAL(brain.danger_reason, AMAS_REASON_TOO_DANGEROUS, "Unsafe work was not called too dangerous.")
	TEST_ASSERT(!brain.is_reachable(thing), "Unsafe work was picked again at once.")
	TEST_ASSERT(brain.in_danger_zone(work_spot), "The unit does not keep away from the dangerous spot.")
	brain.paused = FALSE
	var/was_all_paused = SSamas.paused
	SSamas.paused = FALSE
	brain.refresh_status()
	brain.paused = TRUE
	SSamas.paused = was_all_paused
	TEST_ASSERT_EQUAL(brain.status_state, AMAS_STATUS_DANGER, "A unit that left unsafe work does not show red.")

	// Once the wait is over, and security has closed the report on the carp, it looks again
	brain.danger_until = world.time - 1
	brain.skip_until.Cut()
	TEST_ASSERT(brain.in_danger_zone(work_spot), "The janitor forgot a carp nobody had dealt with yet.")
	SSamas.hazard_reports.Cut()
	TEST_ASSERT(!brain.in_danger_zone(work_spot), "The danger was remembered past its time.")

	// Security puts up with creatures
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(start, officer_job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, start, null, officer_job)
	officer.paused = TRUE
	var/datum/amas_task/test_stall/officer_task = new(officer)
	officer_task.target = thing
	officer.give_task(officer_task)
	TEST_ASSERT(!officer.check_workplace(), "Security dropped work over a creature it is meant to deal with.")
	officer.end_task()

	// Running from a creature leaves the work behind too
	var/datum/amas_task/test_stall/again = new(brain)
	again.target = thing
	brain.give_task(again)
	var/datum/amas_task/flee/flee = new(brain)
	flee.threat_ref = WEAKREF(carp)
	flee.target = start
	brain.give_task(flee)
	TEST_ASSERT(brain.danger_until > world.time, "Running from a creature did not mark the place as dangerous.")
	TEST_ASSERT(!brain.is_reachable(thing), "The work the unit ran from was not left alone.")
	brain.end_task()
	qdel(carp)

	// Air too hot to stand in, which only automatons mind
	brain.danger_until = 0
	brain.skip_until.Cut()
	var/datum/gas_mixture/air = start.return_air()
	var/old_temperature = air.temperature
	air.temperature = AMAS_HAZARD_HEAT_LIMIT + 100
	var/datum/amas_task/test_stall/hot = new(brain)
	hot.target = thing
	brain.give_task(hot)
	brain.hazard_checked_at = 0
	TEST_ASSERT(brain.check_workplace(), "An automaton kept working in air hot enough to hurt it.")
	TEST_ASSERT_EQUAL(brain.danger_reason, AMAS_REASON_HEAT, "Heat was not given as the reason.")
	air.temperature = old_temperature

/datum/unit_test/amas_factory_science_janitor/Run()
	for(var/model_path in list(/obj/item/robot_model/sci, /obj/item/robot_model/janitor))
		var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
		unit.model.transform_to(model_path, forced = TRUE, transform = FALSE)
		amas_fit_factory_skin(unit)
		TEST_ASSERT(istype(unit.model, model_path), "Factory skin replaced the job module.")
		TEST_ASSERT(unit.icon_state in icon_states(unit.icon), "Invisible [model_path] chassis.")
		if(model_path == /obj/item/robot_model/sci)
			TEST_ASSERT_EQUAL(unit.model.cyborg_base_icon, "haydeesci", "AMAS Science did not get the Haydee chassis.")
		else
			TEST_ASSERT(unit.model.cyborg_base_icon in list("janitor", "zoomba_jani"), "Unexpected Janitor chassis.")

/// Service units come in one of leadership's three picks: Bootyborg, Haydee or Bundee (snapshot 74)
/datum/unit_test/amas_factory_service_skin

/datum/unit_test/amas_factory_service_skin/Run()
	for(var/i in 1 to 4)
		var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
		unit.model.transform_to(/obj/item/robot_model/service, forced = TRUE, transform = FALSE)
		amas_fit_factory_skin(unit)
		TEST_ASSERT(istype(unit.model, /obj/item/robot_model/service), "The factory skin replaced the service module.")
		TEST_ASSERT(unit.model.cyborg_base_icon in list("bootyservice", "HaydeeSlutviceClassic", "HaydeeBunviceClassic"), "A service unit got a chassis other than Bootyborg, Haydee or Bundee ([unit.model.cyborg_base_icon]).")
		TEST_ASSERT(unit.icon_state in icon_states(unit.icon), "Invisible service chassis.")

/datum/unit_test/amas_cargo_appearance/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	unit.model.transform_to(/obj/item/robot_model/cargo, forced = TRUE, transform = FALSE)
	amas_fit_factory_skin(unit)
	TEST_ASSERT(istype(unit.model, /obj/item/robot_model/cargo), "Changing the chassis changed the Cargo module.")
	TEST_ASSERT_EQUAL(unit.model.cyborg_base_icon, "cargo-tread", "AMAS Cargo did not get the brown treaded chassis.")
	TEST_ASSERT_EQUAL(unit.icon, 'modular_~maverick/icons/mob/silicon/amas_cargo_borg.dmi', "AMAS Cargo is using the wrong icon sheet.")
	TEST_ASSERT(unit.icon_state in icon_states(unit.icon), "The Cargo unit has no visible base sprite.")
	var/list/sheet_states = icon_states(unit.icon)
	for(var/overlay_state in list("engineer_e", "engineer_l", "ov-opencover +c"))
		TEST_ASSERT(overlay_state in sheet_states, "The brown Cargo sheet is missing the [overlay_state] overlay.")
	var/turf/floor = run_loc_floor_bottom_left
	var/mutable_appearance/mark = mutable_appearance('icons/turf/decals.dmi', "delivery")
	floor.add_overlay(mark)
	floor.update_appearance(UPDATE_OVERLAYS)
	var/priority = amas_bay_marking(floor)
	floor.cut_overlay(mark)
	TEST_ASSERT_EQUAL(priority, 1, "Cargo did not recognise a delivery square.")

/datum/unit_test/amas_sensor_recovery/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	patient.death()
	TEST_ASSERT(!amas_needs_recovery(patient), "Untracked mindless body requested recovery.")
	GLOB.nanite_sensors_list |= patient
	var/eligible = amas_needs_recovery(patient)
	GLOB.nanite_sensors_list -= patient
	TEST_ASSERT(eligible, "A body on sensors was ignored.")

/datum/unit_test/amas_mining_limits/Run()
	var/datum/amas_mining_frontier/frontier = new(run_loc_floor_bottom_left)
	frontier.capped = TRUE
	frontier.rocks = list()
	frontier.boundary[run_loc_floor_bottom_left] = TRUE
	TEST_ASSERT(frontier.widen_search(), "Miners could not widen a capped search.")
	TEST_ASSERT(frontier.step_limit > AMAS_MINER_FRONTIER_STEPS, "Miners still search the same area.")
	frontier.step_limit = AMAS_MINER_FRONTIER_STEPS * 2
	frontier.capped = TRUE
	TEST_ASSERT(!frontier.widen_search(), "Mining search grew without a bound.")
	qdel(frontier)

/datum/unit_test/amas_trespass_identity/Run()
	var/mob/living/carbon/human/person = amas_test_person(run_loc_floor_bottom_left, "Twin Test")
	var/mob/living/carbon/human/copy = amas_test_person(run_loc_floor_bottom_left, "Twin Test")
	allocated += person
	allocated += copy
	person.mind_initialize()
	TEST_ASSERT(amas_can_answer_warning(person), "A conscious crew member cannot answer a warning.")
	TEST_ASSERT(!amas_can_answer_warning(copy), "A mindless copy could be billed.")
	var/area/room = GLOB.areas_by_type[/area/station/medical/treatment_center]
	if(room)
		TEST_ASSERT(SSamas.is_never_restricted(room), "The treatment center bills patients for trespassing.")
	TEST_ASSERT(SSamas.claim_trespass_fine(WEAKREF(person)), "First bill was blocked.")
	TEST_ASSERT(!SSamas.claim_trespass_fine(WEAKREF(person)), "Second officer billed the same account.")
	SSamas.trespass_fined_until -= WEAKREF(person)

/datum/unit_test/amas_miner_appearance/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/miner, run_loc_floor_bottom_left)
	var/list/choices = unit.model.borg_skins
	TEST_ASSERT(!("Corrupt" in choices) && !("Corrupt Alt" in choices), "Corrupt skins returned to the miner selector.")
	TEST_ASSERT(("Lavaland" in choices) && ("Asteroid" in choices), "Missing normal miner skins.")
