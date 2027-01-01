/**
 * Engineering units split the department's work between them (Aeri, Jan 1: "Borg A goes for solars, borg B goes for
 * SM, borg C does extra stuff like deploying extra machines, linking those machines"). Each unit takes the focus its
 * colleagues lack and asks its focus's jobs first, right after the hull and the APCs. Everything else stays on its
 * list, so a unit with nothing left in its focus helps with the rest.
 */
#define ENGINEERING_FOCUS_POWER "power"
#define ENGINEERING_FOCUS_ENGINE "engine"
#define ENGINEERING_FOCUS_MACHINES "machines"

/datum/amas_brain/engineering
	/// What this unit does first: an ENGINEERING_FOCUS_ define, picked on its first look for work
	var/focus

/datum/amas_globals
	/// Each engineering focus and its jobs, in the order a unit with that focus asks them
	var/list/engineering_focus_tasks = list(
		ENGINEERING_FOCUS_POWER = list(
			/datum/amas_task/run_pacman,
			/datum/amas_task/wire_solars/grid_tie/smes_bypass,
			/datum/amas_task/wire_solars/grid_tie,
			/datum/amas_task/array_trip/upgrade_solars,
			/datum/amas_task/array_trip/build_wind_turbines,
			/datum/amas_task/array_trip/expand_solars,
			/datum/amas_task/wire_solars,
			/datum/amas_task/solar_tracking,
			/datum/amas_task/smes_setup,
		),
		ENGINEERING_FOCUS_ENGINE = list(
			/datum/amas_task/fix_blast_pipes,
			/datum/amas_task/order_shard,
			/datum/amas_task/set_shard,
			/datum/amas_task/choose_engine,
			/datum/amas_task/start_engine,
		),
		ENGINEERING_FOCUS_MACHINES = list(
			/datum/amas_task/deploy_rcf,
			/datum/amas_task/link_silo,
			/datum/amas_task/rebuild_machine,
			/datum/amas_task/deploy_flatpack,
			/datum/amas_task/storage_autolathe,
			/datum/amas_task/deploy_shield_sat,
		),
	)

/datum/amas_brain/engineering/find_task(stop_at_type)
	if(isnull(focus))
		pick_focus()
	return ..()

/// Takes the focus fewest colleagues have, power first, and moves its jobs up the list to just after the APC job
/datum/amas_brain/engineering/proc/pick_focus()
	var/list/taken = list(ENGINEERING_FOCUS_POWER = 0, ENGINEERING_FOCUS_ENGINE = 0, ENGINEERING_FOCUS_MACHINES = 0)
	for(var/datum/amas_brain/engineering/other in SSamas.all_brains())
		if(other != src && other.focus && !other.leaving)
			taken[other.focus]++
	var/least = INFINITY
	for(var/candidate in taken)
		if(taken[candidate] < least)
			least = taken[candidate]
			focus = candidate
	task_types = amas_focus_order(task_types, GLOB.amas.engineering_focus_tasks[focus], /datum/amas_task/fix_apc)

/**
 * A task list with the focus jobs moved up to just after the anchor job, in the focus's order. Jobs the list does not
 * have are skipped, and the rest keep their places.
 */
/proc/amas_focus_order(list/task_list, list/focus_jobs, anchor)
	var/list/moved = list()
	for(var/job in focus_jobs)
		if(job in task_list)
			moved += job
	var/list/ordered = list()
	for(var/job in task_list)
		if(job in moved)
			continue
		ordered += job
		if(job == anchor)
			ordered += moved
	if(!(anchor in task_list))
		ordered = moved + ordered
	return ordered

#undef ENGINEERING_FOCUS_POWER
#undef ENGINEERING_FOCUS_ENGINE
#undef ENGINEERING_FOCUS_MACHINES
