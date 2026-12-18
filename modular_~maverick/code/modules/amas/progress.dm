/**
 * Meaningful progress, and what a unit does when it stops making any.
 *
 * Walking is not progress. A rock drilled, ore handed in, a wall put back, an emitter set in place is. Each job notes
 * its own with note_progress(). A unit that holds a job for AMAS_STALL_TIME without one, and is not simply waiting
 * for something that takes time (a shuttle, a charger, a storm), is stuck in a loop it cannot see from inside.
 * It then steps back further each time it happens:
 *
 * 1. Drop the job and leave that target alone for a while, so it picks other work.
 * 2. Forget its failed routes and give-ups, so it plans from scratch, and leave the target alone longer.
 * 3. Head back to its post and tell the admins it keeps getting stuck, with what it was trying to do.
 *
 * Any real progress puts it back at the first step.
 *
 * Some things look like no progress but are not a loop, and do not count against the unit:
 * - Waiting on something that takes time: a shuttle, a charger, a storm (the task's is_waiting()).
 * - Being moved: riding a transit tube or a moving shuttle, being carried, dragged or buckled.
 * - A long walk: getting closer to the work than it has been yet on this job holds the clock, so a walk across the
 *   station is never cut off. A loop cannot keep doing that, so a real loop is still caught.
 * - Not thinking: a stun, a pause or a lag spike. Time it spent not thinking is taken off.
 *
 * A job dropped this way is only left alone by this unit, for a while. Its claim goes with it, so any other unit can
 * take it at once, and this one can take it again once the wait is over.
 */

/datum/amas_brain
	/// Whether this unit watches its own progress and steps back when stuck. On for jobs that build, fix and haul,
	/// where a job that runs long has gone wrong. Off for chases and patrols, where a long job is the job.
	var/watch_progress = FALSE
	/// When this unit last did something that counts as getting its job done
	var/last_progress_at = 0
	/// What that was, in plain words
	var/last_progress_text
	/// How many times it made progress this round
	var/progress_count = 0
	/// When the current task was taken
	var/task_started_at = 0
	/// How far the unit has stepped back from getting stuck: 0 while things go well, up to AMAS_STALL_REPORT
	var/stall_stage = 0
	/// When it last stepped back, so a stage wears off after a while of things going well
	var/last_stall_at = 0
	/// The last time it was stuck, in plain words, for the panel
	var/last_stall_text
	/// The closest it has been to each target of the current job, by ref, and when it last got closer to any of
	/// them: a long walk is not a stall. Kept per target, so a job that flips between two targets cannot keep
	/// earning time by walking back and forth.
	var/list/stall_bests = list()
	var/stall_best_at = 0
	/// The task the closest distances are for
	var/stall_best_for
	/// When it last looked at its progress, to take off time it spent not thinking
	var/stall_checked_at = 0
	/// Time taken off the clock since the job last moved forward
	var/stall_credit = 0
	/// What the clock was counting from at the last look, so credit is only kept for the same stretch
	var/stall_clock_from = 0

/// Notes that the unit got something done that counts toward its job
/datum/amas_brain/proc/note_progress(text)
	last_progress_at = world.time
	last_progress_text = text
	progress_count++
	stall_stage = 0

/**
 * Whether a task's lack of progress is worth watching. Most jobs end once done, so a job still on after
 * AMAS_STALL_TIME with nothing to show for it is stuck. Jobs that are about being somewhere, like patrolling
 * or sitting in a charger, are left out unless they say otherwise.
 */
/datum/amas_task/proc/watches_progress()
	return !continuous && !istype(src, /datum/amas_task/patrol)

/datum/amas_task
	/// Set for a job made of different stages, like starting the engine, where finishing one stage and planning the next counts as progress
	var/steps_count_as_progress = FALSE

/// Whether the task is waiting on something that takes time and is not its fault, like a shuttle in flight
/datum/amas_task/proc/is_waiting()
	return FALSE

/// Whether the body is being moved, or held where it is, by something other than its own feet
/datum/amas_brain/proc/being_moved()
	if(!isturf(body.loc) || body.buckled || body.pulledby || body.throwing)
		return TRUE
	if(tube_trip?.boarded_at)
		return TRUE
	// Transit space, where a shuttle in flight sits
	return is_reserved_level(body.z)

/**
 * Notes how close the body is to its job's target. Returns TRUE when it is closer to that target than it has been yet
 * on this job, or nearer its level, which counts as getting somewhere.
 */
/datum/amas_brain/proc/note_travel(datum/amas_task/task)
	var/atom/target = task.target
	var/turf/there = get_turf(target)
	if(isnull(there))
		return FALSE
	// Another level counts as far away, a little closer with each level change
	var/distance = there.z == body.z ? get_dist(body, there) : 1000 + abs(there.z - body.z)
	if(stall_best_for != REF(task))
		stall_best_for = REF(task)
		stall_bests = list()
		stall_best_at = 0
	// A target new to this job, like the next leg of a trip, starts its own count
	var/key = REF(target)
	var/best = stall_bests[key]
	if(isnull(best))
		stall_bests[key] = distance
		return FALSE
	if(distance >= best)
		return FALSE
	stall_bests[key] = distance
	stall_best_at = world.time
	return TRUE

/**
 * Called each think with a current task. Returns TRUE if the unit stepped back from a stuck task this tick.
 */
/datum/amas_brain/proc/check_stall()
	var/datum/amas_task/task = current_task
	if(!watch_progress || isnull(task) || working || task.ordered || !task.watches_progress())
		stall_checked_at = 0
		return FALSE
	// Time spent not thinking, stunned or paused or lagged out, comes off the clock
	if(stall_checked_at && world.time - stall_checked_at > AMAS_STALL_GAP)
		stall_credit += world.time - stall_checked_at
	stall_checked_at = world.time
	// A step back wears off after a long while of nothing going wrong
	if(stall_stage && world.time > last_stall_at + AMAS_STALL_FORGIVE_TIME)
		stall_stage = 0
	note_travel(task)
	if(task.is_waiting() || being_moved())
		// Waiting, riding or being carried does not count against it
		task_started_at = max(task_started_at, world.time - AMAS_STALL_TIME / 2)
		return FALSE
	var/since = max(last_progress_at, task_started_at)
	if(stall_best_at)
		since = max(since, stall_best_at)
	if(since != stall_clock_from)
		stall_clock_from = since
		stall_credit = 0
	if(world.time - since - stall_credit < AMAS_STALL_TIME)
		return FALSE
	stall_stage = min(stall_stage + 1, AMAS_STALL_REPORT)
	last_stall_at = world.time
	var/what = task.describe()
	var/atom/stuck_on = task.target
	last_stall_text = "No progress for [DisplayTimeText(world.time - since)] while [what]"
	log_activity("Stuck: [last_stall_text]. Stepping back (stage [stall_stage]).")
	log_game("AMAS: [body.real_name] made no progress for [DisplayTimeText(world.time - since)] while [what] at [AREACOORD(body)], stepping back to stage [stall_stage].")
	var/skip = stall_stage == 1 ? AMAS_STALL_SKIP_TIME : AMAS_STALL_SKIP_TIME * 4
	// Turfs too, like a rock or a hole in the hull, which an ordinary cancel leaves free to pick again at once
	if(stuck_on)
		skip_until[REF(stuck_on)] = max(skip_until[REF(stuck_on)], world.time + skip)
	if(stall_stage >= 2)
		unreachable.Cut()
		give_ups_in_a_row = 0
		QDEL_NULL(tube_trip)
	cancel_task(skip)
	if(stall_stage >= AMAS_STALL_REPORT)
		message_admins("AMAS: [ADMIN_LOOKUPFLW(body)] keeps getting stuck, most recently while [what][stuck_on ? " ([AREACOORD(stuck_on)])" : ""]. It is heading back to its post. The AMAS control panel has its log.")
		if(!QDELETED(home))
			head_to(home)
	return TRUE

/datum/amas_brain/engineering
	watch_progress = TRUE

/datum/amas_brain/mining
	watch_progress = TRUE

/datum/amas_brain/robotics
	watch_progress = TRUE

/datum/amas_brain/janitor
	watch_progress = TRUE

/datum/amas_task/start_engine
	steps_count_as_progress = TRUE

/datum/amas_task/start_engine/watches_progress()
	return TRUE
