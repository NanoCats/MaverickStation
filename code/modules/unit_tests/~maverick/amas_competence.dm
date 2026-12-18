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
	brain.last_progress_at = 0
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
