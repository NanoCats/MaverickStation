/**
 * Runs an AMAS body: a cyborg built at an AMAS factory, or an automaton that came in on the arrivals shuttle.
 *
 * The brain keeps a list of task types. Each tick it works the current task, or asks the task types for the next job.
 * It walks with the move manager's JPS loop and does the job once it stands next to the target.
 * A job with a work time takes that long, the way it would for a person, and can be interrupted.
 * A player taking control of the body pauses the brain.
 *
 * Admins steer a brain from the AMAS control panel: orders, pausing, recall and resets all go through procs here,
 * and every decision lands in the activity log so the panel can show what the body is doing and why.
 */
/datum/amas_brain
	/// Shown in the control panel
	var/name = "AMAS unit"
	/// The body this brain runs, a cyborg or an automaton
	var/mob/living/body
	/// Where we came from: an AMAS factory, or the arrivals spot an automaton spawned on. We go back there when there is nothing to do.
	var/atom/home
	/// Task types this unit knows, in order of priority
	var/list/task_types = list()
	/// The job we are on now
	var/datum/amas_task/current_task
	/// How often we failed to reach each target, keyed by REF() so we hold no hard references
	var/list/unreachable = list()
	/// Targets we were told to leave alone, keyed by REF(), with the world.time we may look at them again
	var/list/skip_until = list()
	/// When we may call each job out on the radio again, by task type and claim
	var/list/called_out = list()
	/// A job taken from far off, whose callout waits until we get there
	var/datum/amas_task/pending_callout
	/// What the current walk is for, when it heads to a tile beside it rather than to the thing itself
	var/atom/path_for
	/// The move loop walking us to the current target
	var/datum/move_loop/has_target/jps/move_loop
	/// Set once we reported that there is nothing left to do, so the radio is not spammed
	var/reported_idle = FALSE
	/// Known work this unit cannot get on with, in plain words, as of hold_checked_at. Shown on standby and in the panel.
	var/hold_reason
	/// When hold_reason was last worked out
	var/hold_checked_at = 0
	/// Set while a timed job is in progress, so the next tick does not start another one
	var/working = FALSE
	/// The watchdog this body was sent for. Null for bodies an admin hired by hand.
	var/datum/amas_watchdog/assignment
	/// world.time since the assignment has been healthy, or null while it still needs us
	var/assignment_healthy_since
	/// Set once we are heading home to leave the station
	var/leaving = FALSE
	/// The seat we are taking to leave from, if there is one near where we arrived
	var/obj/structure/chair/departure_seat
	/// Jobs given up on since we last went idle because we could not reach them
	var/abandoned_tasks = 0
	/// Shift tallies, for the debugger and test runs: tasks taken, jobs worked, targets given up on, tasks given up on
	var/tasks_taken = 0
	var/jobs_done = 0
	var/give_ups_total = 0
	var/tasks_abandoned_total = 0
	/// The department this body works for, by name. Used for department pauses and the panel filter.
	var/department = DEPARTMENT_UNASSIGNED
	/// Area types this body keeps to between jobs, like a doctor staying in medbay. Null roams the halls and its department.
	var/list/work_site_roots
	/// Set by an admin to stop this one body
	var/paused = FALSE
	/// Whether the body was paused on the last tick, so a pause is logged once
	var/was_paused = FALSE
	/// Recent decisions, newest last, for the control panel
	var/list/activity_log = list()
	/// The last line logged, when, and how many times in a row, so repeats collapse into one line
	var/last_activity_text
	var/last_activity_at = 0
	var/activity_repeats = 0
	/// How many times each target was given up on, by ref. Each give up waits twice as long before trying again.
	var/list/give_ups = list()
	/// Give ups in a row with no finished task between them
	var/give_ups_in_a_row = 0
	/// When we last gave up on something, newest last, for spotting a unit stuck in a loop
	var/list/give_up_times = list()
	/// The last job finished, as task type and target, when, and how many times in a row
	var/last_finished_key
	var/last_finished_at = 0
	var/last_finished_count = 0
	/// The health of the last finished job's target, when it was a living thing. Healing it counts as progress.
	var/last_finished_health
	/// world.time until which a unit that could reach nothing waits where it is instead of trying paths
	var/stranded_until = 0
	/// How many times in a row the unit has been stranded
	var/times_stranded = 0
	/// Text only so we never keep the failed target alive.
	var/last_route_failure
	/// What the body is doing right now, in plain words, for the panel and for ghosts who examine it
	var/doing_text = "Starting up"
	/// The crew job this body stands in for, if any. Shown to ghosts, and sets its department.
	var/datum/job/job
	/// world.time we next look for real work while on patrol
	var/next_better_task_check = 0
	/// A transit tube ride planned to reach a target we cannot walk to
	var/datum/amas_tube_trip/tube_trip
	/// How many tube trips we took toward each target, keyed by REF(), so a target past the tubes is not chased forever
	var/list/tube_trips_tried = list()
	/// Whether this body stands still on standby when nobody is near enough to see it, to spare the server. Dispatchers and strike teams never do.
	var/can_doze = TRUE
	/// How often we look for real work while on standby
	var/doze_search_time = AMAS_DOZE_SEARCH_TIME
	/// Set while on standby: nobody near, no real work
	var/dozing = FALSE
	/// world.time since nobody has been near us, or 0 while someone is
	var/alone_since = 0
	/// world.time we next look for real work while on standby
	var/next_doze_search = 0
	/// Server time this brain has used thinking, in milliseconds, for the panel
	var/think_ms = 0

/datum/amas_brain/New(mob/living/new_body, atom/new_home, datum/amas_watchdog/new_assignment, datum/job/new_job)
	body = new_body
	home = new_home
	assignment = new_assignment
	job = new_job || SSjob.get_job_type(assignment?.dispatch_job)
	if(job)
		department = amas_job_department(job)
	register_body()
	RegisterSignal(body, COMSIG_QDELETING, PROC_REF(on_body_deleted))
	RegisterSignal(body, COMSIG_ATOM_EXAMINE, PROC_REF(on_body_examined))
	RegisterSignal(body, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(avoid_live_vines))
	START_PROCESSING(SSprocessing, src)
	give_body_hud()
	if(built_in_suit && ishuman(body) && amas_give_built_in_suit(body, built_in_suit))
		RegisterSignal(body, COMSIG_MOVABLE_MOVED, PROC_REF(check_suit_on_move))
	setup_body()
	log_activity("Online. [assignment ? "Assigned to [LOWER_TEXT(assignment.name)]." : "No assignment."]")

/datum/amas_brain/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	stop_moving()
	end_task()
	QDEL_NULL(calling_in)
	QDEL_NULL(tube_trip)
	SSamas.unregister_brain(src)
	body = null
	home = null
	departure_seat = null
	pending_callout = null
	path_for = null
	way_in = null
	obstruction = null
	obstruction_for = null
	assignment = null
	return ..()

/**
 * Takes a tool in hand for the job: a cyborg activates the module, an automaton takes it out of its bag.
 * Returns TRUE if the tool is in hand. A body without that tool works without it.
 */
/datum/amas_brain/proc/hold_tool(tool_type)
	if(locate(tool_type) in body.held_items)
		return TRUE
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return amas_hold_module(unit, locate(tool_type) in unit.model?.modules)
	var/obj/item/tool = locate(tool_type) in body.get_all_contents()
	if(isnull(tool) || !free_a_hand())
		return FALSE
	return body.put_in_hands(tool)

/// Makes sure an automaton has a hand free, putting what it holds away in its bag or on its belt. Only drops something if it has nowhere to put it.
/datum/amas_brain/proc/free_a_hand()
	if(has_free_hand())
		return TRUE
	var/mob/living/carbon/human/person = body
	var/obj/item/pack = istype(person) ? person.back : null
	for(var/obj/item/held in body.held_items)
		if(pack?.atom_storage?.attempt_insert(held, body, messages = FALSE))
			return TRUE
	// Too big for the bag, like a trash bag: clip it to the belt or wherever else it goes on the body
	for(var/obj/item/held in body.held_items)
		if(body.equip_to_appropriate_slot(held, indirect_action = TRUE))
			return TRUE
	for(var/obj/item/held in body.held_items)
		if(keeps_in_hand(held))
			continue
		if(body.dropItemToGround(held))
			return TRUE
	return FALSE

/// Whether we have an empty hand we can use. A lost or disabled arm leaves its hand slot empty, but nothing can go in it.
/datum/amas_brain/proc/has_free_hand()
	for(var/index in body.get_empty_held_indexes())
		if(body.has_hand_for_held_index(index))
			return TRUE
	return FALSE

/// Whether free_a_hand() should never drop this on the floor, because the job cannot go on without it
/datum/amas_brain/proc/keeps_in_hand(obj/item/held)
	return FALSE

/**
 * A mob only gets its screen HUD when a player logs into it, and no player ever logs into an AMAS body.
 * Without one, a ghost observing the body sees none of its inventory or modules, and the observe call never
 * finishes, so its z-level signal is left behind and the next observe throws a runtime. Build the HUD up front.
 */
/datum/amas_brain/proc/give_body_hud()
	amas_give_hud(body)

/// Gives a mob with no player a HUD of its own, the one a player would get on login
/proc/amas_give_hud(mob/living/body)
	if(body.hud_used || !body.hud_type)
		return
	body.set_hud_used(new body.hud_type(body))
	body.update_sight()
	SEND_SIGNAL(body, COMSIG_MOB_HUD_CREATED)

/// Called once the brain takes over its body. Give it the tools its tasks need here.
/datum/amas_brain/proc/setup_body()
	return

/// Puts the body on the right AMAS roster
/datum/amas_brain/proc/register_body()
	if(iscyborg(body))
		SSamas.register_unit(body, src)
	else
		SSamas.register_automaton(body, src)
	watch_attacks()

/datum/amas_brain/proc/on_body_deleted()
	SIGNAL_HANDLER
	qdel(src)

/// Anyone who looks at the body can tell a program runs it, not a person. Its health, charge and task are in the observe menu.
/datum/amas_brain/proc/on_body_examined(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	wake_up()
	if(body.stat == DEAD)
		return
	if(body.client)
		examine_list += span_notice("[body.p_Their()] status light shows the teal of a remote link. A Central Command technician is driving [body.p_them()] from afar.")
		return
	examine_list += span_notice(examine_line())
	examine_list += span_notice("[body.p_They()] [body.p_are()] the station's <b>[occupation()]</b>.")
	if(reads_diagnostics(user))
		examine_list += span_notice("<b>Diagnostic readout:</b> [doing_now()].<br>[status_report_text("<br>")]")
		// A cyborg shows its laws the usual way. An automaton has them in its readout.
		if(!iscyborg(body))
			var/datum/ai_laws/laws = amas_lawset()
			var/list/numbered = list()
			for(var/index in 1 to length(laws.inherent))
				numbered += "[index]. [laws.inherent[index]]"
			examine_list += span_notice("<b>Laws:</b><br>[jointext(numbered, "<br>")]")

/// Whether someone examining the body can read what its program is doing: a diagnostic HUD, a silicon, or an observer
/datum/amas_brain/proc/reads_diagnostics(mob/user)
	return HAS_TRAIT(user, TRAIT_DIAGNOSTIC_HUD) || issilicon(user) || isobserver(user)

/**
 * What this unit is, in the crew's words: the job it does and what kind of body does it, like "Station Engineer
 * cyborg" or "Atmospheric Technician automaton". The same words show on examine, in the Commander app, on the
 * control panel and in the observe menu, so nobody has to work out which unit is which.
 */
/datum/amas_brain/proc/occupation()
	var/title = job?.title
	if(isnull(title) && standing_key)
		var/list/entry = GLOB.amas.standing_units[standing_key]
		var/list/jobs = entry?[3]
		if(length(jobs))
			var/datum/job/post_job = jobs[1]
			title = initial(post_job.title)
	if(isnull(title) && assignment?.dispatch_job)
		var/datum/job/dispatch_job = assignment.dispatch_job
		title = initial(dispatch_job.title)
	if(isnull(title))
		title = replacetext(replacetext(name, " unit", ""), " automaton", "")
	return "[title] [iscyborg(body) ? "cyborg" : "automaton"]"

/// The line examine shows in place of "catatonic" or "stand-by mode"
/datum/amas_brain/proc/examine_line()
	if(iscyborg(body))
		return "[body.p_Their()] status light pulses a steady AMAS blue. A control program is driving this unit."
	return "[body.p_They()] move[body.p_s()] with the even, unhurried focus of a machine. An AMAS control program is behind those eyes, not a person."

/// What the body is doing in a few words, like "Patrolling (Bar)", for the panel and the observe menu
/datum/amas_brain/proc/brief_status()
	if(body.stat == DEAD)
		return "Destroyed"
	if(current_task)
		return travelling() ? "On the way: [current_task.brief()]" : current_task.brief()
	var/reason_at = findtext(doing_text, " (")
	return reason_at ? copytext(doing_text, 1, reason_at) : doing_text

/// Whether the body is still walking to its task's target in another room
/datum/amas_brain/proc/travelling()
	var/atom/target = current_task?.target
	if(!isatom(target) || QDELETED(body) || body.stat == DEAD)
		return FALSE
	var/turf/there = get_turf(target)
	if(!there || get_dist(body, there) <= 1)
		return FALSE
	return get_area(body) != get_area(there)

/// What the body is doing right now, for panels and logs. Says so when it is still on its way to the work.
/datum/amas_brain/proc/doing_now()
	if(!travelling())
		return doing_text
	return "On the way to [get_area_name(current_task.target, TRUE)], now in [get_area_name(body, TRUE)]: [doing_text]"

/**
 * Adds a line to the activity log. The same line again within a minute is counted on the last line, "(x5)", instead of
 * written again. Returns TRUE for a new line, and the count at 10, 100 and 1000 repeats so the telemetry can note them.
 */
/datum/amas_brain/proc/log_activity(text)
	// A real event on a directive's work counts as progress on it. The line saying what we are doing now does not.
	if(directive_order && current_task?.head_order == directive_order && text != doing_text)
		directive_order.note_progress(text)
	if(text == last_activity_text && world.time < last_activity_at + AMAS_LOG_REPEAT_WINDOW && length(activity_log))
		last_activity_at = world.time
		activity_repeats++
		activity_log[length(activity_log)] = "[round_timestamp()] [text] (x[activity_repeats])"
		if(activity_repeats == 10 || activity_repeats == 100 || activity_repeats == 1000)
			return activity_repeats
		return FALSE
	last_activity_text = text
	last_activity_at = world.time
	activity_repeats = 1
	activity_log += "[round_timestamp()] [text]"
	if(length(activity_log) > AMAS_ACTIVITY_LOG_LENGTH)
		activity_log.Cut(1, length(activity_log) - AMAS_ACTIVITY_LOG_LENGTH + 1)
	return TRUE

/// Sets what the body is doing, and logs it when it changes
/datum/amas_brain/proc/set_doing(text)
	if(doing_text == text)
		return
	doing_text = text
	log_activity(text)

/// Why the body is doing what it does, in plain words
/datum/amas_brain/proc/get_reason()
	if(current_task?.ordered)
		return "admin order"
	if(current_task?.head_order)
		return "directive from [current_task.head_order.given_by]"
	if(leaving)
		return "recalled"
	if(istype(current_task, /datum/amas_task/board_evac))
		return "evacuation"
	if(assignment)
		var/reason = "[assignment.name] at [round(assignment.health * 100)]%: [assignment.status_text]"
		if(assignment.health < 1 && (isnull(current_task) || istype(current_task, /datum/amas_task/patrol)))
			reason += ". [shortfall_owner()]"
		return reason
	return "standing duty"

/**
 * Who is working the rest of a shortfall while this body patrols, in plain words.
 * A unit that patrols with work left says so, rather than looking like it walked away from the job.
 */
/datum/amas_brain/proc/shortfall_owner()
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other == src || other.assignment != assignment || isnull(other.current_task))
			continue
		if(istype(other.current_task, /datum/amas_task/patrol))
			continue
		return "[other.body.real_name] is on it: [LOWER_TEXT(other.current_task.name)]"
	return "Nothing left that I can fix"


/// Whether the body can work right now. Cyborgs need charge in their cell.
/datum/amas_brain/proc/can_work()
	if(body.stat != STABLE || body.client || body.incapacitated)
		return FALSE
	// Carried over someone's shoulder or on their back: our steps would walk them around (round 70). Ride it out.
	if(ismob(body.buckled))
		return FALSE
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return !!unit.cell?.charge
	return TRUE

/// Whether an admin switch has stopped this body: its own pause, its department's, or all of AMAS
/datum/amas_brain/proc/is_paused()
	return paused || SSamas.paused || SSamas.paused_departments[department]

/// The access we path with. Cyborgs open every station door, automatons only the ones on their ID.
/datum/amas_brain/proc/get_path_access()
	if(iscyborg(body))
		return SSid_access.get_region_access_list(list(REGION_ALL_STATION))
	var/obj/item/card/id/card = body.get_idcard(hand_first = FALSE)
	return card ? card.GetAccess() : list()

/// The body's cell charge from 0 to 100, or null for bodies without one
/datum/amas_brain/proc/get_charge_percent()
	if(!iscyborg(body))
		return null
	var/mob/living/silicon/robot/unit = body
	return unit.cell ? round(unit.cell.percent()) : 0

/datum/amas_brain/process(seconds_per_tick)
	update_combat_indicator()
	if(working)
		// A live beam is no place to finish a job: stepping out breaks off the work, as it would for anyone
		if(SSamas.beam_hazards[get_turf(body)])
			check_beam()
		return
	if(move_loop)
		if(waiting_on_path())
			SSamas.path_stalled_seen++
		else
			SSamas.path_walking_seen++
	if(!can_work())
		stop_moving()
		// Destroyed or taken over: let go of the job, so its claim does not keep other units off it
		if(current_task && (body.stat == DEAD || body.client))
			end_task()
		set_doing(body.stat == DEAD ? "Destroyed" : (body.client ? "Under player control" : "Out of action"))
		return
	if(is_paused())
		if(!was_paused)
			was_paused = TRUE
			stop_moving()
			end_task()
			set_doing("Paused by an admin")
		return
	was_paused = FALSE
	var/started_at = TICK_USAGE_REAL
	think()
	var/spent = TICK_USAGE_TO_MS(started_at)
	think_ms += spent
	SSamas.think_ms += spent
	if(dozing)
		SSamas.dozing_ticks++

/**
 * One tick of the brain's work, once we know the body can work.
 *
 * Most steps are body skills every side uses. A step that is a crew decision runs only for crew brains (is_crew()), so
 * an NPC antagonist never picks it up by inheriting this loop. See allegiance.dm before adding a step.
 */
/datum/amas_brain/proc/think()
	// Still riding a drop pod in: nothing to do until it opens. Work picked from inside one ran on z 0 (soak 9).
	if(istype(body.loc, /obj/structure/closet/supplypod))
		return
	// Riding the Interlink shuttle in, or out for good
	if(is_crew() && ride_interlink())
		return
	// Lying down with working legs and nothing holding us: get up. Snapshot 189: units crawled about on their stomachs.
	if(body.resting && body.stat == STABLE && !body.buckled && !amas_legs_out(body) && !HAS_TRAIT(body, TRAIT_FLOORED))
		body.set_resting(FALSE)
		log_activity("Got back up off the floor.")
	manage_built_in_suit()
	// Growth can catch a stationary worker even if the path was clear when planned.
	if(SSamas.active_vines && isturf(body.loc) && (locate(/obj/structure/spacevine) in body.loc))
		if(istype(body.buckled, /obj/structure/spacevine))
			body.buckled.user_unbuckle_mob(body, body)
			return
		if(step_aside(list()))
			return
	if(ride_tube())
		return

	// Crew: sent home once the department is healthy
	if(is_crew() && check_recall())
		return

	// Crew: a look around CentCom once the shuttle lands there
	if(is_crew() && check_centcom_arrival())
		return

	check_flashlight()

	// Step off an airlock before going idle. Never interrupt travel, an order or a drag.
	if(!current_task && !move_loop && !body.pulling && !standing_by() && (locate(/obj/machinery/door/airlock) in get_turf(body)) && step_aside(list()))
		return

	if(waiting_door)
		check_route_door()
	// Crew: vines get called in on the radio
	if(is_crew() && SSamas.active_vines && world.time >= next_vine_survey)
		next_vine_survey = world.time + 5 SECONDS
		survey_vines()
	// Fauna off the station sleeps until someone comes near. We count as someone.
	wake_nearby_wildlife()
	if(check_doze())
		return

	if(check_adrift())
		return

	if(put_out_fire())
		return

	if(check_beam())
		return

	if(is_crew() && hold_still_for_repairs())
		return

	// Clothes taken off us on the operating table go back on before any job: Aeri, Dec 31, a rebooted atmos tech
	// went straight to a fire and left its jumpsuit on the floor of Robotics
	if(is_crew() && check_regear(urgent = TRUE))
		return

	if(climb_in())
		return

	if(work_obstruction())
		return

	// The evacuation is worth trying a path again soon, cut off or not
	if(stranded_until > world.time + AMAS_EVAC_STRANDED_RETRY && evac_shuttle())
		stranded_until = world.time + AMAS_EVAC_STRANDED_RETRY
	// Cut off: still fight back, but try no paths until the wait is over
	if(world.time < stranded_until)
		if(!check_knocked_loose() && is_crew())
			check_danger()
		if(isnull(current_task))
			return
		stranded_until = 0 // A fight came to us

	// Grabbing a gun that was knocked out of our hands comes before anything else
	if(!check_knocked_loose())
		// Crew: running from danger and telling security about it. An NPC antagonist fights in check_urgent().
		if(is_crew())
			check_danger()
		check_urgent()

	// The emergency shuttle is docked: get aboard
	check_evac()

	// Clothes taken off us on the operating table go back on before we find work
	if(isnull(current_task) || istype(current_task, /datum/amas_task/patrol))
		check_regear()

	// Crew: a head's directive goes ahead of routine work, so it is looked at before we pick any
	if(is_crew() && check_head_orders())
		return

	if(isnull(current_task))
		// Told to stand by: wait here
		if(standing_by())
			stop_moving()
			return
		current_task = find_task()
		if(isnull(current_task))
			go_home()
			return
		reported_idle = FALSE
		took_task(current_task)
		set_doing("[capitalize(current_task.describe())] ([get_reason()])")

	if(!current_task.still_needed())
		finish_task()
		return

	if(check_stall())
		return

	// Crew: leaving work that turned dangerous, and reporting what made it so
	if(is_crew() && check_workplace())
		return

	check_pending_callout()

	if(check_better_task())
		return

	// Some jobs are done from where we stand, like shooting
	if(current_task.act_from_range(body))
		return

	if(!body.Adjacent(current_task.target) && !reach_boxed_in(current_task.target))
		if(get_dist(body, current_task.target) == 1 && request_route_door(current_task.target))
			return
		if(boxed_target?.resolve() == current_task.target && boxed_stand)
			if(get_turf(body) != boxed_stand)
				head_to(boxed_stand)
			return
		head_to(current_task.target)
		return

	stop_moving()
	// Someone right next to us can still step away: watch for it. See chase.dm.
	if(isliving(current_task.target))
		watch_quarry(current_task.target)
	if(current_task.target != body.loc)
		body.face_atom(current_task.target)
	if(current_task.tool_type)
		hold_tool(current_task.tool_type)
	if(current_task.work_time)
		INVOKE_ASYNC(src, PROC_REF(do_timed_job), current_task)
		return
	var/datum/amas_head_order/directive_step = current_task.head_order
	var/step_done = directive_step ? capitalize(current_task.describe()) : null
	current_task.do_job(body)
	// Unless the job logged something better as it went
	if(directive_step && directive_step.progress_at != world.time)
		directive_step.note_progress("Done: [step_done]")
	jobs_done++
	// The job can end the task itself, like a reset
	if(current_task && !current_task.continuous)
		finish_task()

/// Drops the current task for one that cannot wait, like a cyborg with a flat cell heading for a charger
/datum/amas_brain/proc/check_urgent()
	return

/// Works a job that takes time. A person walking off, a shove or a stun cuts it short and the task is tried again later.
/datum/amas_brain/proc/do_timed_job(datum/amas_task/task)
	working = TRUE
	// What this wait is for. Checking the task afterwards can plan its next step, and that step gets its own wait.
	var/action = task.action_key()
	task.start_job(body)
	var/finished = do_after(body, task.work_time, task.target, timed_action_flags = IGNORE_HELD_ITEM, extra_checks = CALLBACK(task, TYPE_PROC_REF(/datum/amas_task, can_keep_working)))
	working = FALSE
	if(QDELETED(src) || QDELETED(task) || task != current_task)
		return
	if(finished && task.still_needed())
		if(task.action_key() != action)
			log_activity("Plan changed while working: now [task.describe()].")
			return
		var/step_done = task.head_order ? capitalize(task.describe()) : null
		task.do_job(body)
		if(task.head_order && task.head_order.progress_at != world.time)
			task.head_order.note_progress("Done: [step_done]")
		jobs_done++
		// A job in stages, like carrying a body, keeps going until it is no longer needed
		if(task.continuous && task.still_needed())
			// Moving on to a new stage is progress for a job made of different stages, never the same stage again
			if(task.steps_count_as_progress && task.action_key() != action)
				note_progress("[capitalize(task.describe())]")
			return
	finish_task()

/**
 * Sends the body home once the function it was sent for has been healthy for a while.
 * Real crew doing the work counts: that is what keeps the function healthy.
 * Returns TRUE while we are on our way out.
 */
/datum/amas_brain/proc/check_recall()
	AMAS_CREW_ONLY
	if(leaving)
		leave_station()
		return TRUE
	if(isnull(assignment) || iscyborg(body))
		return FALSE
	// Nothing is measured during warmup, so an automaton sent early by an admin stays until there is a real reading
	if(STATION_TIME_PASSED() < assignment.warmup)
		return FALSE
	// A department kept at a set headcount keeps its people
	if(SSamas.headcount_targets[assignment.dispatch_job])
		return FALSE
	// Nobody goes home in an emergency, or while the department keeps losing
	if(SSamas.recall_held(amas_setback_key(job)))
		assignment_healthy_since = null
		return FALSE
	// With no player in its department, the body keeps the department going so the station feels crewed
	if(job && !SSamas.department_has_players(job.departments_bitflags))
		assignment_healthy_since = null
		return FALSE
	// Nobody leaves halfway through cleaning up after a bomb (Aeri's engineering standard)
	if(assignment.health < assignment.shortfall_threshold || needed_for_cleanup())
		assignment_healthy_since = null
		return FALSE
	if(isnull(assignment_healthy_since))
		assignment_healthy_since = world.time
		return FALSE
	if(world.time - assignment_healthy_since < AMAS_RECALL_DELAY)
		return FALSE
	recall("[assignment.name] has been healthy for [DisplayTimeText(AMAS_RECALL_DELAY)]")
	return TRUE

/// Sends the body home: back to arrivals for an automaton, back to its factory for a cyborg
/datum/amas_brain/proc/recall(reason)
	if(leaving)
		return
	leaving = TRUE
	end_task()
	// Everyone leaves by the Interlink shuttle where there is one, cyborgs too (Aeri, Dec 31)
	var/by_shuttle = !isnull(amas_interlink_shuttle())
	if(by_shuttle)
		home = SSamas.arrivals_home_turf() || home
	if(iscyborg(body))
		body.say(by_shuttle ? "Recall order received. Leaving on the arrivals shuttle." : "Recall order received. Returning to the AMAS factory.")
	else
		body.say(amas_line("recall_done"))
	log_activity("Recalled: [reason].")
	log_game("AMAS: [body.real_name] was recalled: [reason].")
	leave_station()

/// Walks back to where we arrived and leaves once nobody is watching
/datum/amas_brain/proc/leave_station()
	if(QDELETED(home))
		home = get_turf(body)
	if(leave_by_interlink())
		return
	// A person waits for the shuttle in a seat, not in the doorway
	if(ishuman(body) && !istype(body.buckled, /obj/structure/chair))
		var/obj/structure/chair/seat = find_departure_seat()
		if(seat)
			set_doing("Taking a seat in [get_area_name(seat, TRUE)] to leave ([get_reason()])")
			if(get_turf(body) != get_turf(seat))
				if(get_dist(body, seat) <= 1)
					stop_moving()
					body.Move(get_turf(seat), get_dir(body, seat))
				else
					head_to(seat)
				return
			stop_moving()
			seat.buckle_mob(body)
			return
	if(istype(body.buckled, /obj/structure/chair))
		stop_moving()
		if(amas_is_observed(body))
			set_doing("Waiting in a seat to leave until nobody is looking")
			return
		body.buckled.unbuckle_mob(body)
		log_game("AMAS: [body.real_name] left the station from [AREACOORD(body)].")
		if(ishuman(body))
			GLOB.manifest.remove(body.real_name)
		amas_remove_body(body)
		return
	// No way home after giving up on it twice: leave from here once nobody is looking. Round 176: three recalled
	// security cyborgs spent 80 minutes failing to walk back to a factory they could not reach.
	if(get_turf(body) != get_turf(home) && give_ups[REF(home)] >= AMAS_LEAVE_GIVE_UPS)
		home = get_turf(body)
		log_activity("No way back to leave by. Leaving from here instead.")
	if(get_turf(body) != get_turf(home))
		set_doing("Heading [(iscyborg(body) && !amas_interlink_shuttle()) ? "back to the AMAS factory" : "back to arrivals"] to leave ([get_reason()])")
		if(get_dist(body, home) <= 1)
			stop_moving()
			body.Move(get_turf(home), get_dir(body, home))
		else
			head_to(home)
		return
	stop_moving()
	if(amas_is_observed(body))
		set_doing("Waiting to leave until nobody is looking")
		return
	log_game("AMAS: [body.real_name] left the station from [AREACOORD(body)].")
	// Off the manifest, like crew who go to cryo
	if(ishuman(body))
		GLOB.manifest.remove(body.real_name)
	amas_remove_body(body)

/// The free seat near where we arrived that is closest to us, kept once picked so we do not dither between two
/datum/amas_brain/proc/find_departure_seat()
	if(!QDELETED(departure_seat) && !departure_seat.has_buckled_mobs() && get_dist(departure_seat, home) <= AMAS_DEPARTURE_SEAT_RANGE)
		return departure_seat
	departure_seat = null
	var/best_distance = INFINITY
	for(var/obj/structure/chair/seat in range(AMAS_DEPARTURE_SEAT_RANGE, get_turf(home)))
		if(!seat.can_buckle || seat.has_buckled_mobs() || !isturf(seat.loc))
			continue
		var/turf/seat_turf = seat.loc
		if(locate(/mob/living) in seat_turf)
			continue
		var/distance = get_dist(body, seat)
		if(distance < best_distance && is_reachable(seat))
			best_distance = distance
			departure_seat = seat
	return departure_seat

/// Asks each task type, in priority order, for a job. Returns a new task or null.
/// With stop_at_type, only the task types listed before that one are asked.
/datum/amas_brain/proc/find_task(stop_at_type)
	// Crew only: an NPC antagonist never volunteers for vine control
	var/check_vines = is_crew() && (length(SSamas.vine_reports) || SSamas.vine_outbreak_live()) && world.time >= next_vine_response && (!stop_at_type || stop_at_type == /datum/amas_task/patrol)
	// Janitors and botanists, and everyone with a tool once the vines overrun the station, put them ahead of routine work
	if(check_vines && vines_come_first())
		check_vines = FALSE
		next_vine_response = world.time + 4 SECONDS
		var/datum/amas_task/vine_work = vine_response()
		if(vine_work)
			return vine_work
	for(var/task_type in task_types)
		// Other responders finish their normal work before volunteering.
		if(check_vines && ispath(task_type, /datum/amas_task/patrol))
			next_vine_response = world.time + 4 SECONDS
			var/datum/amas_task/support = vine_response()
			if(support)
				return support
		// Between real work and a patrol, see whether the department's free order is going to waste
		if(is_crew() && ispath(task_type, /datum/amas_task/patrol) && world.time >= next_order_check)
			next_order_check = world.time + AMAS_ORDER_CHECK_TIME
			var/datum/amas_task/department_order/order = new(src)
			if(order.pick_target())
				return order
			qdel(order)
		if(stop_at_type && ispath(task_type, stop_at_type))
			return null
		var/datum/amas_task/task = new task_type(src)
		// A task that picked a target we gave up on lately waits its turn, so a retry loop cannot spin every second
		if(task.pick_target() && (isnull(task.target) || is_reachable(task.target)))
			// A head of staff reserved this job or its machine for the crew. Only the crew answers to the heads.
			var/datum/amas_head_order/reserved = is_crew() ? SSamas.reservation_over(department, task) : null
			if(!reserved)
				return task
			var/atom/work = task.claim_key() || task.target
			if(isatom(work))
				skip_until[REF(work)] = world.time + 30 SECONDS
				reserved.left_alone |= REF(work)
		qdel(task)
	return null

/**
 * A patrol is what we do when there is nothing better to do, so it never holds us back from real work.
 * Every few seconds on patrol we look for a job again, and drop the patrol for the first one we find.
 * This is how a janitor stops for the mess it walks past, and a paramedic goes for a body it learned about mid-walk.
 * Returns TRUE if we switched.
 */
/datum/amas_brain/proc/check_better_task()
	if(!istype(current_task, /datum/amas_task/patrol) || current_task.ordered || world.time < next_better_task_check)
		return FALSE
	next_better_task_check = world.time + AMAS_BETTER_TASK_CHECK_TIME
	var/datum/amas_task/better = find_task(/datum/amas_task/patrol)
	if(isnull(better))
		return FALSE
	end_task()
	current_task = better
	reported_idle = FALSE
	took_task(better)
	set_doing("[capitalize(better.describe())] ([get_reason()])")
	return TRUE

/// Gives the body a task right now, dropping whatever it was doing
/datum/amas_brain/proc/give_task(datum/amas_task/task, ordered = FALSE)
	wake_up()
	end_task()
	task.ordered = ordered
	current_task = task
	task_started_at = world.time
	reported_idle = FALSE
	set_doing("[capitalize(task.describe())] ([get_reason()])")

/// Drops the current task and leaves its target alone for a while
/datum/amas_brain/proc/cancel_task(skip_time = AMAS_CANCEL_SKIP_TIME)
	if(isnull(current_task))
		return
	if(current_task.target && !isturf(current_task.target))
		skip_until[REF(current_task.target)] = world.time + skip_time
	log_activity("Task cancelled: [current_task.describe()].")
	end_task()

/// Clears everything that can leave a body stuck: the current task, the path, give-ups and skips. Optionally puts it back home.
/datum/amas_brain/proc/reset(send_home = FALSE)
	end_task()
	working = FALSE
	unreachable.Cut()
	skip_until.Cut()
	give_ups.Cut()
	give_ups_in_a_row = 0
	times_stranded = 0
	stranded_until = 0
	tube_trips_tried.Cut()
	QDEL_NULL(tube_trip)
	abandoned_tasks = 0
	reported_idle = FALSE
	if(send_home && !QDELETED(home))
		body.forceMove(get_turf(home))
	log_activity("Reset by an admin[send_home ? " and moved home" : ""].")

/datum/amas_brain/proc/finish_task()
	if(current_task)
		// A task that ended some other way than the way it was meant to says how, so the log does not call it done
		var/outcome = current_task.outcome()
		log_activity(outcome ? "[outcome]." : "Done: [current_task.describe()].")
		if(current_task.watches_progress())
			note_progress(outcome || "Done: [current_task.describe()]")
		give_ups_in_a_row = 0
		times_stranded = 0
		note_finished(current_task)
	end_task()

/**
 * A job finished on the same target again and again in a short time did nothing: a patient the medic's tools cannot
 * heal, a mess the mop does not lift. Leave that target alone for a while, longer each time, instead of looping on it.
 */
/datum/amas_brain/proc/note_finished(datum/amas_task/task)
	if(isnull(task.target) || task.continuous || istype(task, /datum/amas_task/patrol))
		return
	var/key = "[task.type]:[REF(task.target)]"
	if(key != last_finished_key || world.time > last_finished_at + AMAS_REPEAT_JOB_WINDOW)
		last_finished_key = key
		last_finished_count = 0
		last_finished_health = null
	last_finished_at = world.time
	// Patching up a patient takes several rounds. Each one that healed them was real work, not a loop.
	// The soak caught the brig physician leaving a half-welded officer for ten minutes over this.
	var/mob/living/patient = task.target
	if(isliving(patient))
		var/healed = !isnull(last_finished_health) && patient.health > last_finished_health
		last_finished_health = patient.health
		if(healed)
			last_finished_count = 0
	else
		last_finished_health = null
	last_finished_count++
	if(last_finished_count < AMAS_REPEAT_JOB_LIMIT)
		return
	var/target_key = REF(task.target)
	give_ups[target_key] += 1
	var/wait = min(AMAS_GIVE_UP_BACKOFF * (2 ** (give_ups[target_key] - 1)), AMAS_GIVE_UP_BACKOFF_MAX)
	skip_until[target_key] = max(skip_until[target_key], world.time + wait)
	last_finished_count = 0
	log_activity("[capitalize(task.describe())] keeps needing the same job: leaving it for [DisplayTimeText(wait)].")

/// Stops and deletes the current task without logging it as done
/datum/amas_brain/proc/end_task()
	stop_moving()
	if(current_task)
		current_task.on_end(body)
	QDEL_NULL(current_task)

/// Heads for the target: on foot, or by transit tube when a tube trip was planned for it
/datum/amas_brain/proc/head_to(atom/target)
	if(tube_trip)
		// Already off the tube, or the trip was for something else
		if(tube_trip.boarded_at || tube_trip.target_key != REF(target))
			QDEL_NULL(tube_trip)
		else
			work_tube_trip()
			return
	path_to(target)

/// Starts walking to the target, or counts a failure if we are stuck
/datum/amas_brain/proc/path_to(atom/target)
	// Stepped aside to let another unit by
	if(world.time < hold_until || (waiting_door && waiting_target?.resolve() == target))
		return
	// Someone on the move: watch their steps, so our route does not go stale behind them. See chase.dm.
	if(isliving(target))
		watch_quarry(target)
	if(move_loop && (move_loop.target == target || path_for == target))
		check_stuck(target)
		return
	stop_moving()
	if(suit_needed_for_route(target))
		return
	// A machine behind a window or a desk: walk to a side we can work it from, not just any tile next to it
	var/turf/reach_from = current_task?.interaction_spot(target) || amas_reach_spot(target, body)
	path_for = target
	move_loop = GLOB.move_manager.jps_move(body,
		reach_from || target,
		delay = max(body.cached_multiplicative_slowdown, 1.5),
		repath_delay = 2 SECONDS,
		max_path_length = path_length_cap(),
		minimum_distance = reach_from ? 0 : 1,
		access = get_path_access(),
		simulated_only = !may_cross_space(target),
		avoid = current_avoid_turf(),
		subsystem = SSai_movement,
		diagonal_handling = DIAGONAL_REMOVE_CLUNKY,
	)
	if(isnull(move_loop))
		give_up(target)
		return
	RegisterSignal(move_loop, COMSIG_MOVELOOP_JPS_FINISHED_PATHING, PROC_REF(on_path_finished))
	RegisterSignal(move_loop, COMSIG_MOVELOOP_JPS_REPATH, PROC_REF(on_repath))
	RegisterSignal(move_loop, COMSIG_QDELETING, PROC_REF(on_loop_deleted))
	path_asked_at = world.time

/**
 * How long a route the pathfinder may look for. Everyday jobs stay close, but getting to the evacuation shuttle can
 * mean crossing the whole station, which on a big map runs past the usual limit and left far-off units cut off.
 */
/datum/amas_brain/proc/path_length_cap()
	if(istype(current_task, /datum/amas_task/board_evac) || istype(current_task, /datum/amas_task/gather_for_evac))
		return AMAS_EVAC_PATH_LENGTH
	return AMAS_MAX_PATH_LENGTH

/datum/amas_brain/proc/on_path_finished(datum/move_loop/has_target/jps/source, list/path)
	SIGNAL_HANDLER
	var/atom/target = path_for || source.target
	SSamas.note_path_wait(world.time - path_asked_at)
	if(!length(path))
		if(current_avoid_turf())
			INVOKE_ASYNC(src, PROC_REF(detour_failed))
			return
		INVOKE_ASYNC(src, PROC_REF(path_failed), target)
		return
	// The pathfinder walks straight over lava and chasms, so a path through one is no path at all
	for(var/turf/step as anything in path)
		if(!amas_turf_is_safe(step, body) && !cuts_through(step))
			INVOKE_ASYNC(src, PROC_REF(give_up), target, TRUE)
			return

/datum/amas_brain/proc/on_loop_deleted(datum/move_loop/has_target/jps/source)
	SIGNAL_HANDLER
	move_loop = null
	path_for = null
	// The loop empties its callback list only after this signal, so drop its search a moment later
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(amas_cancel_pathfinds), source.on_finish_callbacks), 0)

/// Counts a failed attempt to reach the target. Past AMAS_MAX_PATH_FAILURES we drop the job. A hopeless target, like one past lava, is dropped at once.
/datum/amas_brain/proc/give_up(atom/target, hopeless = FALSE)
	if(isnull(target))
		return
	// Something in the way is a problem to solve before it is a reason to give up
	if(!hopeless && target != obstruction && notice_obstruction(target))
		return
	// Work boxed in on every side by machines or walls is done from as close as we can get, once nobody is watching
	if(!hopeless && plan_boxed_in(target))
		return
	if(hopeless)
		stop_moving()
		unreachable[REF(target)] = AMAS_MAX_PATH_FAILURES
	else
		unreachable[REF(target)] += 1
	if(unreachable[REF(target)] < AMAS_MAX_PATH_FAILURES)
		return
	// Out on a catwalk with no route anywhere: climb back in first, then try again
	if(plan_way_in())
		unreachable -= REF(target)
		end_task()
		return
	// Leave it alone for a while, twice as long each time, then try again from scratch, transit tube and all
	var/key = REF(target)
	give_ups[key] += 1
	var/wait = min(AMAS_GIVE_UP_BACKOFF * (2 ** (give_ups[key] - 1)), AMAS_GIVE_UP_BACKOFF_MAX)
	skip_until[key] = max(skip_until[key], world.time + wait)
	unreachable -= key
	tube_trips_tried -= key
	log_game("AMAS: [body.real_name] could not reach [target] at [AREACOORD(target)] and gave up on it for [DisplayTimeText(wait)].")
	var/fenced = note_area_give_up(target, wait)
	last_route_failure = "[target] at [AREACOORD(target)]"
	log_activity("Gave up: could not reach [target] at [get_area_name(target, TRUE)]. Trying again in [DisplayTimeText(wait)].")
	// A directive held up by the way there says so, rather than reading as in progress
	if(directive_order && current_task?.head_order == directive_order)
		directive_order.note_unreachable("No way through to [target] in [get_area_name(target, TRUE)] from [get_area_name(body, TRUE)]. It tries again in [DisplayTimeText(wait)].")
	give_up_times += world.time
	if(length(give_up_times) > 20)
		give_up_times.Cut(1, 2)
	give_ups_total++
	if(current_task?.target == target)
		abandoned_tasks++
		tasks_abandoned_total++
		current_task.on_unreachable(body)
		end_task()
	// Targets fenced off from us, like a stage behind its railings, say nothing about whether we are cut off
	if(!fenced)
		give_ups_in_a_row++
	if(give_ups_in_a_row >= AMAS_STRANDED_GIVE_UPS)
		become_stranded()
		return
	// A give-up somewhere else from inside a closed-off department is a sign we are shut in, even when small jobs
	// in here keep working and the give-ups never come in a row. Soak 7: a roboticist who went into the brig to
	// repair an officer stayed shut in Security Medical for 13 minutes, failing its way back to Robotics.
	if(world.time >= next_trapped_look && get_area(target) != get_area(body))
		next_trapped_look = world.time + AMAS_TRAPPED_LOOK_INTERVAL
		if(check_trapped())
			stop_moving()
			stranded_until = world.time + AMAS_TRAPPED_RETRY

/datum/amas_brain
	/// Rooms skipped whole for now, by area, with when that ends
	var/list/unreachable_areas = list()
	/// Recent give-ups by area: a list of the count and when the last one was
	var/list/area_give_ups = list()
	/// For a room skipped because every way in is shut: its ways in, as list(outside, inside) pairs, by area
	var/list/shut_room_entrances = list()
	/// When to look at a shut room's ways in again, by area
	var/list/shut_room_recheck_at = list()
	/// Tiles of the room we are in that we found fenced off from us, like a stage, with when to try them again
	var/list/fenced_turfs = list()

/**
 * Giving up on a second target in the same room soon after the first asks why. The answer decides what we skip:
 * - The room has a way in we can use: the targets were the problem, like things behind a window or in a machine, or
 *   something was in the way for a moment. Only those targets are skipped, as they already are.
 * - Every way in is shut to us, like bolted, welded, barricaded or out of our access: the room is skipped until one of
 *   them opens, which we look at every so often.
 * - The room has no way in at all: it is skipped for as long as the target was.
 */
/datum/amas_brain/proc/note_area_give_up(atom/target, wait)
	var/area/place = get_area(target)
	if(isnull(place))
		return FALSE
	if(get_area(body) == place)
		return note_fenced_give_up(target, wait)
	var/list/entry = area_give_ups[place]
	var/count = (entry && world.time - entry[2] <= AMAS_AREA_GIVE_UP_WINDOW) ? entry[1] + 1 : 1
	area_give_ups[place] = list(count, world.time)
	if(count < AMAS_AREA_GIVE_UPS)
		return
	var/turf/target_turf = get_turf(target)
	var/list/entrances = amas_room_entrances(place, target_turf.z)
	if(!length(entrances))
		unreachable_areas[place] = max(unreachable_areas[place], world.time + wait)
		log_activity("[get_area_name(place, TRUE)] has no way in. Leaving the whole room for [DisplayTimeText(wait)].")
		log_game("AMAS: [body.real_name] found no way into [place] at [AREACOORD(target)] and leaves it for [DisplayTimeText(wait)].")
		return
	if(room_open_to_us(entrances))
		log_activity("Gave up on two things in [get_area_name(place, TRUE)], but the room has a way in. Skipping only those.")
		return
	unreachable_areas[place] = INFINITY
	shut_room_entrances[place] = entrances
	shut_room_recheck_at[place] = world.time + AMAS_SHUT_ROOM_RECHECK
	log_activity("Every way into [get_area_name(place, TRUE)] is shut to me. Leaving the room until one opens.")
	log_game("AMAS: [body.real_name] found every way into [place] shut at [AREACOORD(target)] and leaves it until one opens.")

/**
 * Giving up on a second target in the room we stand in asks whether that part of the room is fenced off from us, like
 * a stage behind railings and closed curtains or the far side of a counter. If it is, the whole fenced part is left for
 * a while, and the give-ups do not count toward being cut off. Soak 16: a janitor in Delta's theater kept trying the
 * stage's floors and stood still for minutes at a time, waiting out route failures that were never about it.
 * Returns TRUE when the target is in a fenced part.
 */
/datum/amas_brain/proc/note_fenced_give_up(atom/target, wait)
	var/area/place = get_area(target)
	var/key = "inside [REF(place)]"
	var/list/entry = area_give_ups[key]
	var/count = (entry && world.time - entry[2] <= AMAS_AREA_GIVE_UP_WINDOW) ? entry[1] + 1 : 1
	area_give_ups[key] = list(count, world.time)
	if(count < AMAS_AREA_GIVE_UPS)
		return FALSE
	var/list/region = amas_fenced_part(get_turf(target), get_turf(body), new /datum/can_pass_info(body, get_path_access()))
	if(!length(region))
		return FALSE
	var/until = world.time + max(wait, AMAS_FENCED_SKIP)
	for(var/turf/spot as anything in region)
		fenced_turfs[spot] = until
	area_give_ups -= key
	log_activity("Part of [get_area_name(place, TRUE)] is fenced off from me. Leaving those [length(region)] tiles for [DisplayTimeText(until - world.time)].")
	return TRUE

/**
 * The tiles of a room that can be walked to from a starting tile without leaving the room, by the route finder's rules.
 * Null when that part of the room holds our own tile, or is too big to be a fenced corner of it.
 */
/proc/amas_fenced_part(turf/start, turf/ours, datum/can_pass_info/pass_info)
	if(isnull(start) || isnull(ours) || start == ours)
		return null
	var/area/place = start.loc
	var/list/seen = list()
	seen[start] = TRUE
	var/list/queue = list(start)
	var/index = 1
	while(index <= length(queue))
		if(length(queue) > AMAS_FENCED_PART_TILES)
			return null
		var/turf/spot = queue[index]
		index++
		for(var/dir in GLOB.cardinals)
			var/turf/next = get_step(spot, dir)
			if(isnull(next) || seen[next] || next.loc != place || next.density)
				continue
			if(spot.LinkBlockedWithAccess(next, pass_info))
				continue
			if(next == ours)
				return null
			seen[next] = TRUE
			queue += next
	return queue

/// Whether we could walk into a room through at least one of its ways in, by the route finder's own rules
/datum/amas_brain/proc/room_open_to_us(list/entrances)
	var/datum/can_pass_info/pass_info = new(body, get_path_access())
	for(var/list/entrance as anything in entrances)
		var/turf/outside = entrance[1]
		var/turf/inside = entrance[2]
		if(outside.density || inside.density || outside.LinkBlockedWithAccess(inside, pass_info))
			continue
		// A door on the outside tile has to let us onto that tile too
		for(var/direction in GLOB.cardinals)
			var/turf/before = get_step(outside, direction)
			if(before && before != inside && get_area(before) != get_area(inside) && !before.density && !before.LinkBlockedWithAccess(outside, pass_info))
				return TRUE
	return FALSE

/// Whether a skipped room is still skipped. A room skipped because its ways in were shut opens again once one is open.
/datum/amas_brain/proc/area_still_skipped(area/place)
	if(unreachable_areas[place] <= world.time)
		unreachable_areas -= place
		return FALSE
	var/list/entrances = shut_room_entrances[place]
	if(isnull(entrances) || world.time < shut_room_recheck_at[place])
		return TRUE
	if(!room_open_to_us(entrances))
		shut_room_recheck_at[place] = world.time + AMAS_SHUT_ROOM_RECHECK
		return TRUE
	unreachable_areas -= place
	shut_room_entrances -= place
	shut_room_recheck_at -= place
	area_give_ups -= place
	log_activity("A way into [get_area_name(place, TRUE)] is open again.")
	return FALSE

/// The ways into a room on a level: each pair of a floor tile outside the room and the room tile next to it
/proc/amas_room_entrances(area/place, z_level)
	. = list()
	for(var/turf/inside as anything in place.get_turfs_by_zlevel(z_level))
		if(inside.density)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/outside = get_step(inside, direction)
			if(outside && !outside.density && get_area(outside) != place)
				. += list(list(outside, inside))

/**
 * An emergency wipes the slate: an evacuation is no time to keep skipping rooms and things because of a few failed
 * routes earlier in the shift. Whatever really is out of reach fails again and is skipped again.
 */
/datum/amas_brain/proc/forget_routine_skips()
	unreachable.Cut()
	skip_until.Cut()
	unreachable_areas.Cut()
	area_give_ups.Cut()
	shut_room_entrances.Cut()
	shut_room_recheck_at.Cut()
	fenced_turfs.Cut()
	give_ups_in_a_row = 0
	stranded_until = 0

/// How many times we gave up on something in the last 30 seconds
/datum/amas_brain/proc/recent_give_ups()
	. = 0
	for(var/when in give_up_times)
		if(world.time - when <= 30 SECONDS)
			.++

/**
 * Too many targets in a row could not be reached: the unit is cut off, as a miner far out in the wastes or a cyborg
 * behind a bolted door. It stays put and waits instead of trying a path every second, longer each time it happens.
 */
/datum/amas_brain/proc/become_stranded()
	give_ups_in_a_row = 0
	// Shut in a room is not bad luck with routes: ask to be let out, and look again soon
	if(check_trapped())
		end_task()
		stop_moving()
		stranded_until = world.time + AMAS_TRAPPED_RETRY
		return
	times_stranded++
	var/wait = min(AMAS_GIVE_UP_BACKOFF * (2 ** (times_stranded - 1)), AMAS_GIVE_UP_BACKOFF_MAX)
	stranded_until = world.time + wait
	end_task()
	stop_moving()
	set_doing("Repeated route failures. Last target: [last_route_failure]. Waiting [DisplayTimeText(wait)] before trying again")
	log_game("AMAS: [body.real_name] is retrying routes from [AREACOORD(body)] and waits [DisplayTimeText(wait)].")

/datum/amas_brain/proc/is_reachable(atom/target)
	if(unreachable[REF(target)] >= AMAS_MAX_PATH_FAILURES)
		return FALSE
	// A room whose way in we could not get through, like one barricaded shut, is skipped whole for a while
	if(length(unreachable_areas))
		var/area/place = get_area(target)
		if(place && unreachable_areas[place] && area_still_skipped(place))
			return FALSE
	if(length(fenced_turfs))
		var/turf/target_turf = get_turf(target)
		var/fenced_until = fenced_turfs[target_turf]
		if(fenced_until)
			if(fenced_until > world.time)
				return FALSE
			fenced_turfs -= target_turf
	var/skip_time = skip_until[REF(target)]
	return isnull(skip_time) || world.time >= skip_time

/datum/amas_brain/proc/stop_moving()
	if(move_loop)
		var/list/waiting = move_loop.on_finish_callbacks
		qdel(move_loop)
		amas_cancel_pathfinds(waiting)
	move_loop = null

/// Takes a unit's body out of the round. Someone playing it, like an admin who took it over, goes to ghost first instead of being deleted along with it.
/proc/amas_remove_body(mob/living/body)
	if(QDELETED(body))
		return
	// Leaving alive puts it out of reach, so objectives aimed at it look for someone else
	if(ishuman(body) && body.stat != DEAD)
		SSamas.objective_target_left(body)
	if(body.key)
		body.ghostize(FALSE)
	qdel(body)

/// Walks back home and parks there. Only the crew reports standing by and keeps track of work on hold.
/datum/amas_brain/proc/go_home()
	if(!is_crew())
		abandoned_tasks = 0
	else if(!reported_idle)
		reported_idle = TRUE
		hold_code = null
		hold_reason = work_on_hold()
		hold_checked_at = world.time
		if(abandoned_tasks)
			body.say("[abandoned_tasks] assigned [abandoned_tasks == 1 ? "task" : "tasks"] unreachable. Returning to standby.")
		else if(hold_reason)
			body.say("Known work on hold. Returning to standby.")
			log_activity("Standing by with work on hold: [hold_reason].")
		else
			body.say("All assigned tasks complete. Returning to standby.")
		abandoned_tasks = 0
	else if(world.time > hold_checked_at + AMAS_HOLD_RECHECK_TIME)
		hold_code = null
		hold_reason = work_on_hold()
		hold_checked_at = world.time
	if(iscyborg(body) || in_work_site() || QDELETED(home) || get_turf(body) == get_turf(home))
		stop_moving()
		set_doing(hold_reason ? "On standby, [hold_reason]" : "On standby")
		return
	// Home is out of reach for now: stand by where we are and try the way back later
	if(!is_reachable(home))
		stop_moving()
		set_doing("On standby at [get_area_name(body, TRUE)], no way back to [get_area_name(home, TRUE)] for now")
		return
	set_doing("Returning to standby")
	if(get_dist(body, home) <= 1)
		stop_moving()
		body.Move(get_turf(home), get_dir(body, home))
		return
	head_to(home)

/**
 * One job for an AMAS unit: a target, and something to do to it once we stand next to it.
 */
/datum/amas_task
	/// Shown in the control panel's task list
	var/name = "Task"
	/// The brain doing this task
	var/datum/amas_brain/brain
	/// What we walk to and work on
	var/atom/target
	/// How long the job takes once we stand next to the target. 0 means it is done at once.
	var/work_time = 0
	/// A continuous job is done again every tick until it is no longer needed, like sitting in a charger
	var/continuous = FALSE
	/// Set when an admin gave this task by hand
	var/ordered = FALSE
	/// Whether several bodies may work the same target at once. Most jobs need one pair of hands: two engineers on one break only get in each other's way.
	var/shared_target = FALSE
	/// The tool the body takes in hand for the job, so anyone watching sees a mop in a janitor's hands. Null for jobs done bare handed.
	var/tool_type

/datum/amas_task/New(datum/amas_brain/new_brain)
	brain = new_brain

/datum/amas_task/Destroy()
	brain = null
	target = null
	return ..()

/// Finds the closest target that needs this job, leaving alone any another body is already on. Returns TRUE if one was found.
/datum/amas_task/proc/pick_target()
	var/closest_distance = INFINITY
	var/list/claimed = shared_target ? list() : SSamas.claimed_targets(type, brain)
	for(var/atom/candidate as anything in get_candidates())
		if(claimed[candidate] || !is_station_level(candidate.z) || candidate.z != brain.body.z || !brain.is_reachable(candidate) || brain.in_danger_zone(candidate) || !needs_job(candidate))
			continue
		var/distance = candidate_cost(candidate)
		if(distance < closest_distance)
			closest_distance = distance
			target = candidate
	return !isnull(target)

/// Jobs with priority classes can prefer more valuable work before breaking ties by distance.
/datum/amas_task/proc/candidate_cost(atom/candidate)
	return get_dist(brain.body, candidate)

/// Everything this task could work on
/datum/amas_task/proc/get_candidates()
	return list()

/// Whether this candidate needs the job done
/datum/amas_task/proc/needs_job(atom/candidate)
	return FALSE

/// How the task ended, when it ended some other way than finishing, like a prisoner dying on the way to a cell. Null if it finished.
/datum/amas_task/proc/outcome()
	return null

/datum/amas_task/proc/still_needed()
	return !QDELETED(target) && needs_job(target)

/// What the body is doing, as a lower case phrase: "mopping a mess in the Bar"
/datum/amas_task/proc/describe()
	return "[LOWER_TEXT(name)] at [target ? get_area_name(target, TRUE) : "nowhere"]"

/// What the body is doing in a few words for examine and the observe menu: "Patrolling (Bar)"
/datum/amas_task/proc/brief()
	return capitalize(describe())

/// Called when a timed job starts, for the flavour message. The worker is standing next to the target.
/datum/amas_task/proc/start_job(mob/living/worker)
	return

/// Does the job. The worker is standing next to the target.
/datum/amas_task/proc/do_job(mob/living/worker)
	return

/// Called when the task ends for any reason, done or not
/datum/amas_task/proc/on_end(mob/living/worker)
	return

/// Called when we give up on the task because we cannot reach its target, just before it ends
/datum/amas_task/proc/on_unreachable(mob/living/worker)
	return

/// Checked all through a timed job. Return FALSE to stop it early.
/datum/amas_task/proc/can_keep_working()
	return TRUE

/**
 * What the body is about to do, as a key: the target, plus the step for a task in stages.
 * A timed job is done only if this is the same after the wait as before it, so a task that plans a new step while
 * it checks itself never finishes that new step on the old step's wait.
 */
/datum/amas_task/proc/action_key()
	return REF(target)

/// The tile the body should stand on to work this target, when the job cares which side it works from. Null lets the path pick.
/datum/amas_task/proc/interaction_spot(atom/thing)
	return null

/// Called every tick before the body walks to the target. Return TRUE if the task acted from where the body stands, so it does not walk this tick.
/datum/amas_task/proc/act_from_range(mob/living/worker)
	return FALSE

/**
 * The thing this job is about as a whole, which no other body should start on while we have it.
 * Usually the target, but a job in many steps walks to many targets: the engine startup goes from pump to emitter,
 * and is still about one crystal the whole time. Without this a second engineer would see the crystal free and start the same job.
 */
/datum/amas_task/proc/claim_key()
	return target

/// What the body says on its department radio when it takes this job, so the crew and the other units know it is taken. Null to say nothing.
/datum/amas_task/proc/callout_line()
	return null

/// The jobs other bodies have taken with this kind of task right now, as an assoc list of claim keys
/datum/controller/subsystem/amas/proc/claimed_targets(task_type, datum/amas_brain/asking)
	var/list/claimed = list()
	var/datum/amas_task/asking_type = task_type
	var/caring = initial(asking_type.care_task)
	for(var/datum/amas_brain/other as anything in all_brains())
		if(other == asking || isnull(other.current_task))
			continue
		// A patient in one unit's care is nobody else's to take, whatever kind of medic they are. Snapshot 191: a
		// paramedic and a brig physician took the warden off each other three times on the way to treatment.
		if(caring && other.current_task.care_task)
			var/mob/living/patient = other.current_task.patient_key()
			if(!isnull(patient))
				claimed[patient] = TRUE
		if(!istype(other.current_task, task_type))
			continue
		var/key = other.current_task.claim_key()
		if(!isnull(key))
			claimed[key] = TRUE
	return claimed

/// The person this task is caring for, for care tasks. Other medics leave them alone while we have them.
/datum/amas_task/proc/patient_key()
	return care_task ? target : null

/datum/amas_task
	/// Whether this task treats or carries a person. Medics of every kind share claims on their patients.
	var/care_task = FALSE

/// The radio channel each department's units call their jobs out on
/proc/amas_department_channel(department)
	switch(department)
		if(DEPARTMENT_ENGINEERING)
			return RADIO_CHANNEL_ENGINEERING
		if(DEPARTMENT_MEDICAL)
			return RADIO_CHANNEL_MEDICAL
		if(DEPARTMENT_SECURITY)
			return RADIO_CHANNEL_SECURITY
	return null

/// Called when we take a job on our own. A big job is called out on the department radio, once per job, the way an engineer says "I've got the SM".
/datum/amas_brain/proc/took_task(datum/amas_task/task)
	tasks_taken++
	hold_reason = null
	hold_code = null
	pending_callout = null
	task_started_at = world.time
	// Crew: big jobs are called out on the department radio
	if(!is_crew() || isnull(task.callout_line()))
		return
	// Said on arrival, not from across the station, so the radio call means someone is actually there
	var/atom/job = task.claim_key() || task.target
	if(isatom(job) && (job.z != body.z || get_dist(body, job) > AMAS_CALLOUT_RANGE))
		pending_callout = task
		return
	call_out_task(task)

/// Says a job's callout once the body is close to it
/datum/amas_brain/proc/check_pending_callout()
	if(isnull(pending_callout))
		return
	if(pending_callout != current_task)
		pending_callout = null
		return
	var/atom/job = current_task.claim_key() || current_task.target
	if(!isatom(job) || (job.z == body.z && get_dist(body, job) <= AMAS_CALLOUT_RANGE))
		pending_callout = null
		call_out_task(current_task)

/// Puts a job's callout on the department radio, once per job
/datum/amas_brain/proc/call_out_task(datum/amas_task/task)
	AMAS_CREW_ONLY
	var/line = task.callout_line()
	var/channel = amas_department_channel(department)
	if(isnull(line) || isnull(channel))
		return
	var/key = "[task.type]-[REF(task.claim_key())]"
	if(world.time < called_out[key])
		return
	if(istype(task, /datum/amas_task/seal_hull))
		SSamas.hull_callouts[get_area(task.target)] = world.time + AMAS_CALLOUT_REPEAT
	called_out[key] = world.time + AMAS_CALLOUT_REPEAT
	SSamas.dispatch_radio(body, line, channel)

/**
 * The tile beside a thing that a body can actually reach over to it from, when some tiles next to it cannot,
 * as with an ore machine set in a windoor that opens onto the hall. Null when any side will do, or when no side will.
 * The nearest such tile to the body wins.
 */
/proc/amas_reach_spot(atom/target, mob/living/body)
	if(!ismovable(target) || !isturf(target.loc))
		return null
	var/turf/target_turf = target.loc
	var/list/turf/good = list()
	var/blocked_side = FALSE
	for(var/turf/spot as anything in RANGE_TURFS(1, target_turf))
		if(spot == target_turf || !isopenturf(spot) || spot.is_blocked_turf(exclude_mobs = TRUE))
			continue
		// Nobody stands in a live emitter beam to work
		if(SSamas.beam_hazards[spot])
			blocked_side = TRUE
			continue
		if(spot.Adjacent(target))
			good += spot
		else
			blocked_side = TRUE
	if(!blocked_side || !length(good))
		return null
	var/turf/here = get_turf(body)
	if(here in good)
		return here
	return get_closest_atom(/turf, good, body)

/datum/amas_brain
	/// world.time we may try to stop, drop and roll again
	var/next_fire_roll = 0
	/// world.time we first noticed we were burning, so the roll waits on our reflexes like a player's would
	var/burning_since = 0

/**
 * Stop, drop and roll when we catch fire, as a player would. Returns TRUE while we are putting ourselves out,
 * so no job, path or fight moves us off the floor and cancels the roll.
 */
/datum/amas_brain/proc/put_out_fire()
	if(!iscarbon(body) || !body.on_fire)
		burning_since = 0
		return FALSE
	var/mob/living/carbon/person = body
	// In a fire suit and helmet, a little fire is part of the job. Rolling on the floor in the middle of the blaze only
	// catches again and gets no work done (round 70: atmos techs rolling forever). Roll once it starts to hurt.
	var/mob/living/carbon/human/suited = person
	if(istype(suited) && suited.get_thermal_protection() >= FIRE_SUIT_MAX_TEMP_PROTECT && person.health > person.maxHealth * 0.6)
		burning_since = 0
		return FALSE
	if(person.has_status_effect(/datum/status_effect/stop_drop_roll))
		stop_moving()
		return TRUE
	if(!burning_since)
		burning_since = world.time
	if(world.time < burning_since + reaction_time() || world.time < next_fire_roll)
		return FALSE
	next_fire_roll = world.time + AMAS_FIRE_ROLL_RETRY
	stop_moving()
	if(!person.resist_fire())
		return FALSE
	set_doing("Stopping, dropping and rolling")
	log_activity("Caught fire at [amas_note_where(body)]. Stopping, dropping and rolling.")
	return TRUE

/// Whether a task is one where a unit means to fight someone or something
/proc/amas_is_combat_task(datum/amas_task/task)
	return istype(task, /datum/amas_task/defend) || istype(task, /datum/amas_task/defend_self) || istype(task, /datum/amas_task/cull_wildlife) || istype(task, /datum/amas_task/hunt) || istype(task, /datum/amas_task/arrest)

/datum/amas_brain
	/// When we were last in a fight, so the combat indicator stays up a little after it
	var/last_fight_at = -INFINITY

/**
 * Shows the combat indicator while we fight, the way a player shows it: it says we mean to beat someone's ass.
 * It comes up when we take a fight and goes down a little after the last one.
 */
/datum/amas_brain/proc/update_combat_indicator()
	if(body.stat != STABLE || body.client)
		return
	if(amas_is_combat_task(current_task))
		last_fight_at = world.time
	var/want = world.time - last_fight_at < AMAS_COMBAT_INDICATOR_LINGER
	if(body.combat_indicator != want)
		body.set_combat_indicator(want)
