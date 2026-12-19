/// How long a head's order to their units lasts before it lapses on its own
#define AMAS_HEAD_ORDER_TIME (30 MINUTES)
/// How long a stood down department keeps AMAS out
#define AMAS_STAND_DOWN_TIME (30 MINUTES)
/// How often a unit checks whether a head wants a job done first
#define AMAS_HEAD_ORDER_CHECK (5 SECONDS)

/**
 * AMAS Commander: the heads of staff's say over their department's units.
 *
 * A head opens the app on their PDA and sees their department's AMAS units and what each is doing. They can tell
 * them to do one kind of job first ("get on the supermatter now"), to keep their hands off one kind of job because
 * the head is doing it ("I've got the supermatter"), or to stand down and leave the department to the crew for a
 * while. The Captain and the Head of Personnel can do this for any department.
 *
 * Orders are kept per department, lapse after half an hour, and can be lifted from the app at any time.
 */
/datum/amas_head_order
	/// AMAS_HEAD_ORDER_FIRST or AMAS_HEAD_ORDER_HANDS_OFF
	var/kind
	/// The task type the order is about
	var/datum/amas_task/task_type
	/// Who gave it, by name
	var/given_by
	/// When it lapses
	var/expires_at

/datum/controller/subsystem/amas
	/// Orders from heads of staff, by department name: lists of /datum/amas_head_order
	var/list/head_orders = list()
	/// Departments a head stood down, and until when
	var/list/stood_down_until = list()

/// The live orders a department's units are under
/datum/controller/subsystem/amas/proc/orders_for(department)
	var/list/orders = head_orders[department]
	if(!length(orders))
		return list()
	for(var/datum/amas_head_order/order as anything in orders.Copy())
		if(world.time >= order.expires_at)
			orders -= order
	return orders

/// Whether a head told this department's units to keep their hands off a kind of job
/datum/controller/subsystem/amas/proc/hands_off(department, task_type)
	for(var/datum/amas_head_order/order as anything in orders_for(department))
		if(order.kind == AMAS_HEAD_ORDER_HANDS_OFF && ispath(task_type, order.task_type))
			return order
	return null

/// The kinds of job a head told this department to do first, newest first
/datum/controller/subsystem/amas/proc/jobs_first(department)
	var/list/first = list()
	for(var/datum/amas_head_order/order as anything in orders_for(department))
		if(order.kind == AMAS_HEAD_ORDER_FIRST)
			first.Insert(1, order.task_type)
	return first

/// Whether a department is stood down
/datum/controller/subsystem/amas/proc/is_stood_down(department)
	return world.time < stood_down_until[department]

/// Gives a department's units an order, replacing any order about the same job
/datum/controller/subsystem/amas/proc/give_head_order(department, kind, datum/amas_task/task_type, given_by)
	var/list/orders = head_orders[department]
	if(isnull(orders))
		orders = list()
		head_orders[department] = orders
	for(var/datum/amas_head_order/old as anything in orders.Copy())
		if(old.task_type == task_type)
			orders -= old
	var/datum/amas_head_order/order = new
	order.kind = kind
	order.task_type = task_type
	order.given_by = given_by
	order.expires_at = world.time + AMAS_HEAD_ORDER_TIME
	orders += order
	log_game("AMAS: [given_by] told [department] units [kind == AMAS_HEAD_ORDER_FIRST ? "to do first" : "to keep their hands off"]: [initial(task_type.name)].")
	// The units nearest the job hear it right away
	for(var/datum/amas_brain/brain as anything in all_brains())
		if(brain.department == department && !brain.leaving)
			brain.next_head_order_check = 0
	return order

/// Lifts an order about a job
/datum/controller/subsystem/amas/proc/lift_head_order(department, datum/amas_task/task_type, lifted_by)
	var/list/orders = head_orders[department]
	for(var/datum/amas_head_order/old as anything in orders?.Copy())
		if(old.task_type == task_type)
			orders -= old
			log_game("AMAS: [lifted_by] lifted the order on [department] units about [initial(task_type.name)].")

/// Stands a department's units down: they leave, and none come back until the time is up or a head calls them back
/datum/controller/subsystem/amas/proc/stand_down(department, given_by)
	stood_down_until[department] = world.time + AMAS_STAND_DOWN_TIME
	for(var/datum/amas_brain/brain as anything in all_brains())
		if(brain.department == department && !brain.leaving && !brain.current_task?.ordered)
			brain.recall("[given_by] stood [LOWER_TEXT(department)] units down")
	log_game("AMAS: [given_by] stood [department] units down.")

/// Calls a stood down department's units back in
/datum/controller/subsystem/amas/proc/call_back(department, given_by)
	stood_down_until -= department
	log_game("AMAS: [given_by] called [department] units back in.")

/datum/amas_brain
	/// When this unit next checks whether a head wants another job done first
	var/next_head_order_check = 0

/**
 * Follows the heads' orders. A job a head has their hands on is dropped. A job a head wants done first is taken up
 * in place of anything else, unless it is already what we are doing. Returns TRUE if we changed what we do.
 */
/datum/amas_brain/proc/check_head_orders()
	if(world.time < next_head_order_check)
		return FALSE
	next_head_order_check = world.time + AMAS_HEAD_ORDER_CHECK
	if(current_task && !current_task.ordered)
		var/datum/amas_head_order/hands = SSamas.hands_off(department, current_task.type)
		if(hands)
			log_activity("Left [current_task.describe()] to [hands.given_by], who has it.")
			body.say("Understood, [first_name(hands.given_by)]. [capitalize(current_task.name)] is yours.")
			end_task()
			return TRUE
	var/list/first = SSamas.jobs_first(department)
	if(!length(first) || current_task?.ordered)
		return FALSE
	for(var/task_type in first)
		if(istype(current_task, task_type))
			return FALSE
		if(!(task_type in task_types))
			continue
		var/datum/amas_task/task = new task_type(src)
		if(task.pick_target() && (isnull(task.target) || is_reachable(task.target)))
			end_task()
			current_task = task
			reported_idle = FALSE
			took_task(task)
			log_activity("Put [task.describe()] first, on a head of staff's order.")
			set_doing("[capitalize(task.describe())] (ordered first by a head of staff)")
			return TRUE
		qdel(task)
	return FALSE

/// The jobs a department's units know how to do, by task type to its name, for the app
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

/// The departments an ID's holder may give orders to, by their head's access
/proc/amas_commanded_departments(list/access)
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
	extended_desc = "Lets heads of staff give orders to their department's AMAS units: what to do first, what to leave to the crew, and when to stand down."
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	download_access = list(ACCESS_COMMAND)
	size = 3
	tgui_id = "NtosAmasCommander"
	program_icon = "robot"
	/// The department shown
	var/selected_department

/// The name on the inserted ID, and the departments it may command
/datum/computer_file/program/amas_commander/proc/get_commander()
	var/obj/item/card/id/card = computer.GetID()
	if(isnull(card))
		return null
	return list(card.registered_name || "Unknown", amas_commanded_departments(card.GetAccess()))

/datum/computer_file/program/amas_commander/ui_data(mob/user)
	var/list/data = list()
	var/list/commander = get_commander()
	var/list/departments = commander ? commander[2] : list()
	data["commander"] = commander ? commander[1] : null
	data["departments"] = departments
	if(!(selected_department in departments))
		selected_department = length(departments) ? departments[1] : null
	data["department"] = selected_department
	if(isnull(selected_department))
		return data
	var/list/units = list()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.department != selected_department || QDELETED(brain.body))
			continue
		units += list(list(
			"name" = brain.body.real_name,
			"kind" = iscyborg(brain.body) ? "Cyborg" : "Automaton",
			"doing" = brain.leaving ? "Leaving the station" : brain.doing_text,
			"area" = get_area_name(brain.body, TRUE),
			"down" = brain.body.stat == DEAD,
		))
	data["units"] = units
	var/list/jobs = list()
	var/list/department_jobs = amas_department_jobs(selected_department)
	for(var/datum/amas_task/task_type as anything in department_jobs)
		var/order_kind = null
		var/given_by = null
		for(var/datum/amas_head_order/order as anything in SSamas.orders_for(selected_department))
			if(order.task_type == task_type)
				order_kind = order.kind
				given_by = order.given_by
		jobs += list(list("path" = "[task_type]", "name" = department_jobs[task_type], "order" = order_kind, "given_by" = given_by))
	data["jobs"] = jobs
	data["stood_down"] = SSamas.is_stood_down(selected_department)
	data["stood_down_left"] = SSamas.is_stood_down(selected_department) ? DisplayTimeText(SSamas.stood_down_until[selected_department] - world.time) : null
	return data

/datum/computer_file/program/amas_commander/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/list/commander = get_commander()
	if(isnull(commander))
		return FALSE
	var/name = commander[1]
	var/list/departments = commander[2]
	if(action == "select")
		if(params["department"] in departments)
			selected_department = params["department"]
		return TRUE
	if(!(selected_department in departments))
		return FALSE
	switch(action)
		if("first", "hands_off", "lift")
			var/datum/amas_task/task_type = text2path(params["path"])
			if(!ispath(task_type, /datum/amas_task) || !(task_type in amas_department_jobs(selected_department)))
				return FALSE
			if(action == "lift")
				SSamas.lift_head_order(selected_department, task_type, name)
			else
				SSamas.give_head_order(selected_department, action == "first" ? AMAS_HEAD_ORDER_FIRST : AMAS_HEAD_ORDER_HANDS_OFF, task_type, name)
			return TRUE
		if("stand_down")
			SSamas.stand_down(selected_department, name)
			return TRUE
		if("call_back")
			SSamas.call_back(selected_department, name)
			return TRUE
	return FALSE

/// Every head of staff's PDA comes with the app
/obj/item/modular_computer/pda/crew/heads/Initialize(mapload)
	. = ..()
	store_file(new /datum/computer_file/program/amas_commander)

#undef AMAS_HEAD_ORDER_TIME
#undef AMAS_STAND_DOWN_TIME
#undef AMAS_HEAD_ORDER_CHECK
