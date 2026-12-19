/// How often a unit looks at the orders its department's heads gave
#define AMAS_HEAD_ORDER_CHECK (5 SECONDS)
/// How long a unit leaves a reserved machine before it looks at it again, so it picks other work in the meantime
#define AMAS_RESERVED_SKIP (30 SECONDS)

/**
 * AMAS Commander: the heads of staff's say over their department's AMAS work.
 *
 * A head opens the app on their PDA and sees each of their department's units: what it is assigned to, where it is,
 * what it is doing, what is holding it up, and the order it is under. They have three orders:
 * - Priority: one unit does one kind of job first, whenever there is work of that kind. "You, start the supermatter."
 * - Reserve: a kind of job, or one machine, is left to the crew. No unit in the department touches it, and a unit
 *   working on it lets it go once the step it is on is done. "Get off the supermatter, I'm doing it."
 * - Release: the order is lifted and the units go back to working on their own.
 *
 * Orders go through the units' normal job picking: a unit still runs from danger, still boards the shuttle at the
 * evacuation, never breaks off a timed step halfway, and leaves a body a player has taken over alone. An order a unit
 * cannot follow yet says why, and the unit tries again as things change.
 *
 * Reservations belong to the department, not to a unit, so they hold for whoever works there, units sent later
 * included, until a head releases them or the shift ends. Priorities belong to one unit, and go with it.
 * The server checks the head's ID for each order, so nobody commands a department that is not theirs.
 */
/datum/amas_head_order
	/// AMAS_HEAD_ORDER_PRIORITY or AMAS_HEAD_ORDER_RESERVE
	var/kind
	/// The department it applies to
	var/department
	/// The kind of job it is about
	var/datum/amas_task/task_type
	/// For a reservation of one machine rather than a kind of job, that machine
	var/datum/weakref/machine_ref
	/// The machine's name, kept for when it is gone
	var/machine_name
	/// For a priority, the unit it is for
	var/datum/weakref/unit_ref
	/// Who gave it, by name and job
	var/given_by
	/// When
	var/given_at
	/// Why the unit cannot follow it right now, or null
	var/blocker

/// What the order says, in a few words
/datum/amas_head_order/proc/describe()
	if(kind == AMAS_HEAD_ORDER_PRIORITY)
		return "[initial(task_type.name)] first"
	if(machine_ref)
		return "[machine_name] reserved for the crew"
	return "[initial(task_type.name)] reserved for the crew"

/// Whether a task falls under this reservation: its kind of job, or the machine it works on
/datum/amas_head_order/proc/covers(datum/amas_task/task)
	if(kind != AMAS_HEAD_ORDER_RESERVE)
		return FALSE
	if(machine_ref)
		var/atom/machine = machine_ref.resolve()
		return machine && (task.target == machine || task.claim_key() == machine)
	return istype(task, task_type)

/datum/controller/subsystem/amas
	/// Every live order from a head of staff
	var/list/datum/amas_head_order/head_orders = list()

/// The orders in force in a department
/datum/controller/subsystem/amas/proc/orders_for(department)
	var/list/found = list()
	for(var/datum/amas_head_order/order as anything in head_orders)
		if(order.department == department)
			found += order
	return found

/// The reservation a task falls under, if any
/datum/controller/subsystem/amas/proc/reservation_over(department, datum/amas_task/task)
	for(var/datum/amas_head_order/order as anything in head_orders)
		if(order.department == department && order.covers(task))
			return order
	return null

/// The priority a unit is under, if any
/datum/controller/subsystem/amas/proc/priority_for(datum/amas_brain/brain)
	for(var/datum/amas_head_order/order as anything in head_orders)
		if(order.kind == AMAS_HEAD_ORDER_PRIORITY && order.unit_ref?.resolve() == brain.body)
			return order
	return null

/**
 * Gives an order, after checking the head may command that department. Returns the order, or null when refused.
 * A unit has one priority at a time, so a new one replaces the old. A reservation of something already reserved
 * replaces that reservation.
 */
/datum/controller/subsystem/amas/proc/issue_head_order(list/access, given_by, department, kind, datum/amas_task/task_type, atom/machine, datum/amas_brain/unit)
	if(!(department in amas_commanded_departments(access)))
		log_game("AMAS: [given_by] tried to give [department] units an order without the authority.")
		return null
	if(kind == AMAS_HEAD_ORDER_PRIORITY)
		if(isnull(unit) || unit.department != department || !(task_type in unit.task_types))
			return null
	else if(kind != AMAS_HEAD_ORDER_RESERVE || (isnull(task_type) && isnull(machine)))
		return null
	for(var/datum/amas_head_order/old as anything in orders_for(department))
		if(old.kind != kind)
			continue
		var/same
		if(kind == AMAS_HEAD_ORDER_PRIORITY)
			same = old.unit_ref?.resolve() == unit.body
		else if(machine)
			same = old.machine_ref?.resolve() == machine
		else
			same = isnull(old.machine_ref) && old.task_type == task_type
		if(same)
			head_orders -= old
	var/datum/amas_head_order/order = new
	order.kind = kind
	order.department = department
	order.task_type = task_type
	if(machine)
		order.machine_ref = WEAKREF(machine)
		order.machine_name = "[machine]"
	if(unit)
		order.unit_ref = WEAKREF(unit.body)
	order.given_by = given_by
	order.given_at = world.time
	head_orders += order
	log_game("AMAS: [given_by] ordered [department] units: [order.describe()][unit ? " ([unit.body.real_name])" : ""].")
	// Units hear a new order straight away
	for(var/datum/amas_brain/brain as anything in all_brains())
		if(brain.department == department)
			brain.next_head_order_check = 0
	return order

/// Releases an order, after checking the head may command its department. Returns TRUE if it was released.
/datum/controller/subsystem/amas/proc/release_head_order(list/access, given_by, datum/amas_head_order/order)
	if(!(order in head_orders) || !(order.department in amas_commanded_departments(access)))
		return FALSE
	head_orders -= order
	log_game("AMAS: [given_by] released the order on [order.department] units: [order.describe()].")
	// The machine is free again at once, not after the units' wait on it runs out
	var/atom/machine = order.machine_ref?.resolve()
	for(var/datum/amas_brain/brain as anything in all_brains())
		if(brain.department == order.department)
			brain.next_head_order_check = 0
			if(machine)
				brain.skip_until -= REF(machine)
	return TRUE

/datum/amas_brain
	/// When this unit next looks at its department's orders
	var/next_head_order_check = 0

/datum/amas_task
	/// The head's priority this task is being done for, if any
	var/datum/amas_head_order/head_order

/datum/amas_task/Destroy()
	head_order = null
	return ..()

/**
 * Follows the heads' orders, at most every few seconds. Called once danger, the evacuation and any timed step have
 * had their turn, so none of those is broken off for an order. Returns TRUE if we changed what we do.
 * - A task under a reservation is let go, and its machine left alone for a while so another job gets picked.
 * - A priority is taken up in place of anything else whenever there is work of that kind we can reach.
 */
/datum/amas_brain/proc/check_head_orders()
	if(world.time < next_head_order_check || body.client)
		return FALSE
	next_head_order_check = world.time + AMAS_HEAD_ORDER_CHECK
	if(current_task && !current_task.ordered)
		var/datum/amas_head_order/reserved = SSamas.reservation_over(department, current_task)
		if(reserved)
			var/atom/work = current_task.claim_key() || current_task.target
			if(isatom(work))
				skip_until[REF(work)] = world.time + AMAS_RESERVED_SKIP
			log_activity("Let go of [current_task.describe()]: [reserved.describe()] by [reserved.given_by].")
			body.say("Understood. Leaving [LOWER_TEXT(current_task.name)] to the crew.")
			if(body.pulling)
				body.stop_pulling()
			end_task()
			return TRUE
	var/datum/amas_head_order/priority = SSamas.priority_for(src)
	if(isnull(priority) || current_task?.ordered)
		return FALSE
	if(istype(current_task, priority.task_type))
		priority.blocker = null
		return FALSE
	var/datum/amas_task/task = new priority.task_type(src)
	if(!task.pick_target() || (task.target && !is_reachable(task.target)))
		priority.blocker = held_back_by(task) || "No [LOWER_TEXT(task.name)] work it can reach right now. It keeps checking."
		qdel(task)
		return FALSE
	var/datum/amas_head_order/reserved = SSamas.reservation_over(department, task)
	if(reserved)
		priority.blocker = "Held back: [reserved.describe()] by [reserved.given_by]."
		qdel(task)
		return FALSE
	priority.blocker = null
	task.head_order = priority
	end_task()
	current_task = task
	reported_idle = FALSE
	took_task(task)
	log_activity("Took up [task.describe()] first, on [priority.given_by]'s order.")
	set_doing("[capitalize(task.describe())] ([get_reason()])")
	return TRUE

/// Why a job this unit was told to do first is held back by a reservation, or null if none holds it back
/datum/amas_brain/proc/held_back_by(datum/amas_task/task)
	for(var/datum/amas_head_order/order as anything in SSamas.orders_for(department))
		if(order.kind != AMAS_HEAD_ORDER_RESERVE)
			continue
		var/atom/machine = order.machine_ref?.resolve()
		// A reserved machine we let go of, or a reserved kind of job
		if((machine && skip_until[REF(machine)] > world.time) || (!order.machine_ref && istype(task, order.task_type)))
			return "Held back: [order.describe()] by [order.given_by]."
	return null

/// The jobs a department's units do, by task type to its name, for the app
/proc/amas_department_jobs(department)
	var/list/jobs = list()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.department != department)
			continue
		for(var/datum/amas_task/task_type as anything in brain.task_types)
			if(ispath(task_type, /datum/amas_task/patrol) || ispath(task_type, /datum/amas_task/recharge))
				continue
			jobs[task_type] = initial(task_type.name)
	return jobs

/// The machines a department's units are working on right now, which a head may reserve
/proc/amas_department_machines(department)
	var/list/machines = list()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.department != department || isnull(brain.current_task))
			continue
		var/atom/work = brain.current_task.claim_key()
		if(isobj(work))
			machines |= work
	for(var/datum/amas_head_order/order as anything in SSamas.orders_for(department))
		var/atom/reserved = order.machine_ref?.resolve()
		if(reserved)
			machines |= reserved
	return machines

/// The departments an ID's holder may command: their own as a head, every one as Captain or Head of Personnel
/proc/amas_commanded_departments(list/access)
	if(!length(access))
		return list()
	if((ACCESS_CAPTAIN in access) || (ACCESS_HOP in access))
		return list(DEPARTMENT_ENGINEERING, DEPARTMENT_MEDICAL, DEPARTMENT_SECURITY, DEPARTMENT_SCIENCE, DEPARTMENT_CARGO, DEPARTMENT_SERVICE)
	var/list/departments = list()
	if(ACCESS_CE in access)
		departments += DEPARTMENT_ENGINEERING
	if(ACCESS_CMO in access)
		departments += DEPARTMENT_MEDICAL
	if(ACCESS_HOS in access)
		departments += DEPARTMENT_SECURITY
	if(ACCESS_RD in access)
		departments += DEPARTMENT_SCIENCE
	if(ACCESS_QM in access)
		departments += DEPARTMENT_CARGO
	return departments

/datum/computer_file/program/amas_commander
	filename = "amascommand"
	filedesc = "AMAS Commander"
	downloader_category = PROGRAM_CATEGORY_DEVICE
	program_open_overlay = "generic"
	extended_desc = "Lets heads of staff direct their department's AMAS units: what a unit does first, what is left to the crew, and when they go back to working on their own."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	download_access = list(ACCESS_COMMAND)
	size = 3
	tgui_id = "NtosAmasCommander"
	program_icon = "robot"
	/// The department shown
	var/selected_department

/// The inserted ID: its holder's name and job, and its access. Null with no ID.
/datum/computer_file/program/amas_commander/proc/get_commander()
	var/obj/item/card/id/card = computer.GetID()
	if(isnull(card))
		return null
	var/name = card.registered_name || "Unknown"
	if(card.assignment)
		name += " ([card.assignment])"
	return list(name, card.GetAccess())

/datum/computer_file/program/amas_commander/ui_data(mob/user)
	var/list/data = list()
	var/list/commander = get_commander()
	var/list/departments = commander ? amas_commanded_departments(commander[2]) : list()
	data["commander"] = commander ? commander[1] : null
	data["departments"] = departments
	if(!(selected_department in departments))
		selected_department = length(departments) ? departments[1] : null
	data["department"] = selected_department
	if(isnull(selected_department))
		return data
	var/list/jobs = amas_department_jobs(selected_department)
	var/list/units = list()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.department != selected_department || QDELETED(brain.body))
			continue
		var/list/unit_jobs = list()
		for(var/datum/amas_task/task_type as anything in brain.task_types)
			if(jobs[task_type])
				unit_jobs += list(list("path" = "[task_type]", "name" = jobs[task_type]))
		var/datum/amas_head_order/priority = SSamas.priority_for(brain)
		units += list(list(
			"ref" = REF(brain.body),
			"name" = brain.body.real_name,
			"kind" = iscyborg(brain.body) ? "Cyborg" : "Automaton",
			"assignment" = brain.standing_key ? "Standing [brain.standing_key] unit" : (brain.assignment ? brain.assignment.name : "No assignment"),
			"area" = get_area_name(brain.body, TRUE),
			"doing" = brain.leaving ? "Leaving the station" : brain.doing_now(),
			"status" = brain.status_words(),
			"blocker" = priority?.blocker || brain.status_reason,
			"order" = priority ? "[priority.describe()], by [priority.given_by]" : null,
			"order_ref" = priority ? REF(priority) : null,
			"jobs" = unit_jobs,
			"down" = brain.body.stat == DEAD,
		))
	data["units"] = units
	var/list/job_rows = list()
	for(var/datum/amas_task/task_type as anything in jobs)
		job_rows += list(list("path" = "[task_type]", "name" = jobs[task_type]))
	data["jobs"] = job_rows
	var/list/machine_rows = list()
	for(var/atom/machine as anything in amas_department_machines(selected_department))
		machine_rows += list(list("ref" = REF(machine), "name" = "[machine] ([get_area_name(machine, TRUE)])"))
	data["machines"] = machine_rows
	var/list/reservations = list()
	for(var/datum/amas_head_order/order as anything in SSamas.orders_for(selected_department))
		if(order.kind == AMAS_HEAD_ORDER_RESERVE)
			reservations += list(list("ref" = REF(order), "what" = order.describe(), "given_by" = order.given_by))
	data["reservations"] = reservations
	return data

/datum/computer_file/program/amas_commander/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/list/commander = get_commander()
	if(isnull(commander))
		return FALSE
	var/name = commander[1]
	var/list/access = commander[2]
	switch(action)
		if("select")
			if(params["department"] in amas_commanded_departments(access))
				selected_department = params["department"]
			return TRUE
		if("prioritise")
			var/mob/living/body = locate(params["unit"]) in (SSamas.units + SSamas.automatons)
			var/datum/amas_brain/brain = body ? SSamas.brain_of(body) : null
			var/datum/amas_task/task_type = text2path(params["path"])
			if(isnull(brain) || !ispath(task_type, /datum/amas_task))
				return FALSE
			SSamas.issue_head_order(access, name, brain.department, AMAS_HEAD_ORDER_PRIORITY, task_type, null, brain)
			return TRUE
		if("reserve_job")
			var/datum/amas_task/task_type = text2path(params["path"])
			if(!ispath(task_type, /datum/amas_task) || !(task_type in amas_department_jobs(selected_department)))
				return FALSE
			SSamas.issue_head_order(access, name, selected_department, AMAS_HEAD_ORDER_RESERVE, task_type)
			return TRUE
		if("reserve_machine")
			var/atom/machine = locate(params["ref"]) in amas_department_machines(selected_department)
			if(isnull(machine))
				return FALSE
			SSamas.issue_head_order(access, name, selected_department, AMAS_HEAD_ORDER_RESERVE, null, machine)
			return TRUE
		if("release")
			var/datum/amas_head_order/order = locate(params["ref"]) in SSamas.head_orders
			if(isnull(order))
				return FALSE
			SSamas.release_head_order(access, name, order)
			return TRUE
	return FALSE

/// Every head of staff's PDA comes with the app
/obj/item/modular_computer/pda/crew/heads/Initialize(mapload)
	. = ..()
	store_file(new /datum/computer_file/program/amas_commander)

#undef AMAS_HEAD_ORDER_CHECK
#undef AMAS_RESERVED_SKIP
