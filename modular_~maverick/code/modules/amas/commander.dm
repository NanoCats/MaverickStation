/// How often a unit looks at the orders its department's heads gave
#define AMAS_HEAD_ORDER_CHECK (5 SECONDS)
/// How long a unit leaves a reserved machine before it looks at it again, so it picks other work in the meantime
#define AMAS_RESERVED_SKIP (30 SECONDS)
/// How long a finished or cancelled directive stays on the panel, so the head sees how it ended
#define AMAS_DIRECTIVE_SHOWN (3 MINUTES)
/// How long a directive reads as having no path after the unit gave up on reaching something it needs
#define AMAS_DIRECTIVE_NO_PATH_SHOWN (30 SECONDS)
/// How often an objective that is costly to check, like every solar array, is looked at again
#define AMAS_OBJECTIVE_CHECK (10 SECONDS)

/**
 * AMAS Commander: the heads of staff's say over their department's AMAS work.
 *
 * A head opens the app on their PDA and sees each of their department's units: its occupation, its objective, what it
 * is doing right now, what is holding it up and the last real progress it made. They direct a unit with a short list
 * of directives that make sense for that unit on this station, like "Start Supermatter" or "Deploy Solar Arrays",
 * not with the units' internal jobs. The jobs a unit does on its own, like fetching a coil, stay its own business.
 *
 * - A directive stays on the unit until it is done, the head cancels it, gives another, or it can no longer be done.
 *   The unit does what the objective needs first on its own: an engine nobody ordered gets ordered, then started.
 * - A directive goes ahead of the unit's routine, and ahead of choices the unit makes on its own, like waiting for
 *   the solars before the engine or stepping back for a player. It still runs from danger, boards the shuttle at the
 *   evacuation, never breaks off a timed step halfway, and leaves alone what the crew reserved.
 * - While a directive is held up, the unit says exactly what holds it up, and does its routine work until it can go
 *   on. Every few seconds it tries the directive again, so routine work never keeps it waiting for good.
 * - A reservation leaves an objective, like the supermatter, or one machine to the crew. No unit in the department
 *   touches it, a unit on it lets go once its step is done, and it holds for units sent later too.
 *
 * The server checks the head's ID for each order, so nobody commands a department that is not theirs.
 */

/**
 * A directive a head of staff can give a unit. One instance of each, kept by SSamas.
 * The jobs it covers are listed in order: what the objective needs first comes first.
 */
/datum/amas_directive
	/// What the head sees on the button
	var/name
	/// One line on what the unit does, for the panel
	var/desc
	/// The department whose units take it. Null for every department.
	var/department
	/// The unit's own jobs that work toward it, prerequisites first
	var/list/task_types = list()
	/// The unit stops its routine and waits where it is
	var/standby = FALSE
	/// It has no end: the unit answers its work whenever there is some, until the head cancels it
	var/ongoing = FALSE
	/// It is done once the unit has nothing of its kind left to do
	var/done_when_no_work = FALSE
	/// What the crew reserves when they reserve this objective, like "The supermatter". Null if it cannot be reserved.
	var/objective

/// Whether a unit can take this directive on this station
/datum/amas_directive/proc/available(datum/amas_brain/brain)
	if(department && brain.department != department)
		return FALSE
	if(standby)
		return TRUE
	for(var/task_type in task_types)
		if(task_type in brain.task_types)
			return on_this_station()
	return FALSE

/// Whether the station has what this directive works on
/datum/amas_directive/proc/on_this_station()
	return TRUE

/// What the head is told when the station no longer has what it works on
/datum/amas_directive/proc/gone_text()
	return "There is nothing left on this station for it to work on."

/// Whether the objective is met. Called every few seconds per unit, so a costly check keeps its answer for a while.
/datum/amas_directive/proc/completed(datum/amas_head_order/order)
	return FALSE

/// What the head is told once it is done
/datum/amas_directive/proc/done_text()
	return "Done."

/// Whether a job works toward this directive
/datum/amas_directive/proc/covers(datum/amas_task/task)
	return is_type_in_list(task, task_types)

/**
 * Why a unit cannot work toward this directive right now, as list(state, what holds it up). Called once none of its
 * jobs could start. Unreachable is the work it found but has no path to, if any. The words name the real thing in the
 * way: a damaged crystal, thin chamber air, an engineer already on it, never the name of a job.
 */
/datum/amas_directive/proc/blocker(datum/amas_brain/brain, atom/unreachable)
	if(unreachable)
		return list(AMAS_DIRECTIVE_NO_PATH, "No way through to [unreachable] in [get_area_name(unreachable, TRUE)] from [get_area_name(brain.body, TRUE)]. It tries again shortly.")
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other != brain && other.current_task && covers(other.current_task))
			return list(AMAS_DIRECTIVE_WAITING_UNIT, "[other.body.real_name] is already on it.")
	return list(AMAS_DIRECTIVE_IN_PROGRESS, "Nothing of this kind needs doing right now. It is watching for more.")

/datum/amas_directive/stand_by
	name = "Stand by"
	desc = "Stops its routine work and waits where it is. It still runs from danger and boards the evacuation shuttle."
	standby = TRUE

/datum/amas_directive/start_supermatter
	name = "Start the supermatter"
	desc = "Orders the supermatter if nobody has, sets the chamber up and turns the emitters on."
	department = DEPARTMENT_ENGINEERING
	task_types = list(/datum/amas_task/choose_engine, /datum/amas_task/start_engine)
	objective = "The supermatter"

/datum/amas_directive/start_supermatter/on_this_station()
	return !isnull(GLOB.main_supermatter_engine) || !isnull(amas_station_engine_beacon())

/datum/amas_directive/start_supermatter/gone_text()
	return "The station has no supermatter, and no engine beacon to order one."

/datum/amas_directive/start_supermatter/completed(datum/amas_head_order/order)
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(isnull(crystal) || crystal.internal_energy <= 0)
		return FALSE
	for(var/obj/machinery/power/emitter/emitter as anything in amas_aimed_emitters(crystal))
		if(emitter.active)
			return TRUE
	return FALSE

/datum/amas_directive/start_supermatter/done_text()
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	return "The supermatter is running, at [round(crystal?.internal_energy)] MeV."

/datum/amas_directive/start_supermatter/blocker(datum/amas_brain/brain, atom/unreachable)
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(isnull(crystal))
		var/obj/machinery/engine_choice/beacon = amas_station_engine_beacon()
		if(beacon?.deployment_timer_id)
			return list(AMAS_DIRECTIVE_WAITING_EQUIPMENT, "The supermatter is on its way down at the engine beacon.")
		return ..()
	if(!SSamas.engine_may_start(crystal))
		if(SSamas.engine_trips >= AMAS_ENGINE_MAX_TRIPS)
			return list(AMAS_DIRECTIVE_UNSAFE, "The engine has been shut down for running hot [SSamas.engine_trips] times. It needs a person to look at it.")
		return list(AMAS_DIRECTIVE_UNSAFE, "The engine was shut down for running hot. It waits for the chamber to settle before trying again.")
	if(crystal.damage > 0)
		return list(AMAS_DIRECTIVE_UNSAFE, "The crystal is damaged, at [round(crystal.get_integrity_percent())]% integrity.")
	if(crystal.get_status() > SUPERMATTER_NORMAL)
		return list(AMAS_DIRECTIVE_UNSAFE, "The crystal is not stable.")
	if(unreachable)
		return ..()
	var/chamber = amas_chamber_problem(crystal)
	if(chamber)
		return list(AMAS_DIRECTIVE_UNSAFE, "[chamber] It waits for that before the first emitter goes on.")
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other != brain && istype(other.current_task, /datum/amas_task/start_engine))
			return list(AMAS_DIRECTIVE_WAITING_UNIT, "[other.body.real_name] is already starting the supermatter.")
	if(SSamas.engine_workspace_unknown_at)
		return list(AMAS_DIRECTIVE_WAITING_EQUIPMENT, "It cannot work out where emitters can go around the crystal. A person needs to set them up.")
	if(!length(amas_aimed_emitters(crystal)))
		return list(AMAS_DIRECTIVE_WAITING_EQUIPMENT, "There is no emitter it can reach or print for the supermatter.")
	return list(AMAS_DIRECTIVE_WAITING_EQUIPMENT, "The emitters are not ready to fire at the crystal yet.")

/datum/amas_directive/deploy_solars
	name = "Set up the solar arrays"
	desc = "Wires every solar array it can reach to its console and sets the console tracking the sun."
	department = DEPARTMENT_ENGINEERING
	task_types = list(/datum/amas_task/wire_solars, /datum/amas_task/solar_tracking)
	objective = "The solar arrays"
	/// The last answer, and when it was worked out
	var/last_done = FALSE
	var/checked_at = -INFINITY

/datum/amas_directive/deploy_solars/on_this_station()
	return length(amas_station_solar_consoles()) > 0

/datum/amas_directive/deploy_solars/gone_text()
	return "The station has no solar consoles left."

/// Done once no array has a run of cable left to lay and every console with panels is tracking
/datum/amas_directive/deploy_solars/completed(datum/amas_head_order/order)
	if(world.time < checked_at + AMAS_OBJECTIVE_CHECK)
		return last_done
	checked_at = world.time
	last_done = TRUE
	for(var/obj/machinery/power/solar_control/console as anything in amas_station_solar_consoles())
		if(isnull(console.powernet))
			continue
		if(length(console.connected_panels) && console.track == SOLAR_TRACK_OFF)
			last_done = FALSE
			break
		var/list/loose = amas_loose_solar_nets(console)
		if(length(loose) && length(amas_find_cable_gap(console.powernet, loose, eva = TRUE, bridge = TRUE)))
			last_done = FALSE
			break
	return last_done

/datum/amas_directive/deploy_solars/done_text()
	var/list/solars = amas_solar_progress()
	return "[solars[1]] of [solars[2]] solar arrays are wired and making power."

/datum/amas_directive/deploy_solars/blocker(datum/amas_brain/brain, atom/unreachable)
	if(unreachable)
		return ..()
	for(var/datum/amas_brain/other as anything in SSamas.all_brains())
		if(other != brain && istype(other.current_task, /datum/amas_task/wire_solars))
			return list(AMAS_DIRECTIVE_WAITING_UNIT, "[other.body.real_name] is wiring the only array left to wire.")
	return list(AMAS_DIRECTIVE_NO_PATH, "The arrays left unwired have no stretch of cable it can get to.")

/datum/amas_directive/restore_power
	name = "Restore station power"
	desc = "Gets power from the SMES units out to the station: charges and outputs set, broken APCs and cables fixed."
	department = DEPARTMENT_ENGINEERING
	task_types = list(/datum/amas_task/smes_setup, /datum/amas_task/fix_apc, /datum/amas_task/fix_cable, /datum/amas_task/solar_tracking)

/datum/amas_directive/restore_power/completed(datum/amas_head_order/order)
	var/datum/amas_watchdog/power/watchdog = SSamas.watchdogs[/datum/amas_watchdog/power]
	return watchdog?.health >= 1

/datum/amas_directive/restore_power/done_text()
	var/datum/amas_watchdog/power/watchdog = SSamas.watchdogs[/datum/amas_watchdog/power]
	return "Power is back: [watchdog?.status_text]."

/datum/amas_directive/restore_power/blocker(datum/amas_brain/brain, atom/unreachable)
	if(unreachable)
		return ..()
	var/datum/amas_watchdog/power/watchdog = SSamas.watchdogs[/datum/amas_watchdog/power]
	return list(AMAS_DIRECTIVE_WAITING_EQUIPMENT, "Nothing it can fix is left, but power is still short: [watchdog?.status_text]. The station may need an engine or more solars.")

/datum/amas_directive/repair_damage
	name = "Repair station damage"
	desc = "Seals hull breaches, refits the hull, fixes broken APCs and cut cables, and clears blast wreckage."
	department = DEPARTMENT_ENGINEERING
	task_types = list(/datum/amas_task/seal_hull, /datum/amas_task/refit_hull, /datum/amas_task/fix_floor/blast, /datum/amas_task/fix_apc, /datum/amas_task/fix_cable, /datum/amas_task/clear_wreckage)
	done_when_no_work = TRUE

/datum/amas_directive/repair_damage/done_text()
	return "I found no further repairs in the areas I checked."

/datum/amas_directive/atmos_emergencies
	name = "Handle fires and air leaks"
	desc = "Answers fires, hull breaches and air alarms ahead of anything else, for as long as the order stands."
	department = DEPARTMENT_ENGINEERING
	task_types = list(/datum/amas_task/fight_fire, /datum/amas_task/seal_hull, /datum/amas_task/fix_air_alarm, /datum/amas_task/reset_fire_alarm, /datum/amas_task/refill_extinguisher)
	ongoing = TRUE

/datum/amas_directive/atmos_emergencies/blocker(datum/amas_brain/brain, atom/unreachable)
	if(unreachable)
		return ..()
	return list(AMAS_DIRECTIVE_IN_PROGRESS, "No atmospheric emergency right now. It answers the next one first.")

/// The station's engine beacon, if it has one left
/proc/amas_station_engine_beacon()
	for(var/obj/machinery/engine_choice/beacon as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice))
		if(is_station_level(beacon.z))
			return beacon
	return null

/// The station's working solar consoles
/proc/amas_station_solar_consoles()
	var/list/consoles = list()
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(is_station_level(console.z) && !(console.machine_stat & BROKEN))
			consoles += console
	return consoles

/// The station's solars: list(arrays making power, arrays in all, power they make)
/proc/amas_solar_progress()
	var/working = 0
	var/total = 0
	var/output = 0
	for(var/obj/machinery/power/solar_control/console as anything in amas_station_solar_consoles())
		total++
		if(length(console.connected_panels) && console.track != SOLAR_TRACK_OFF && console.lastgen > 0)
			working++
			output += console.lastgen
	return list(working, total, output)

/// What keeps the chamber from being safe to start the crystal in, in plain words, or null if it is safe
/proc/amas_chamber_problem(obj/machinery/power/supermatter_crystal/crystal)
	var/turf/crystal_turf = get_turf(crystal)
	var/datum/gas_mixture/air = crystal_turf?.return_air()
	if(isnull(air))
		return "The chamber has no air at all."
	var/total = air.total_moles()
	if(total < AMAS_ENGINE_MIN_MOLES)
		return "The chamber air is too thin: [round(total)] moles, and it needs [AMAS_ENGINE_MIN_MOLES]."
	if(air.temperature > AMAS_ENGINE_MAX_START_TEMP)
		return "The chamber is too hot: [round(air.temperature - T0C)] C, and it needs [round(AMAS_ENGINE_MAX_START_TEMP - T0C)] C or less."
	var/nitrogen = (air.moles[/datum/gas/nitrogen] || 0) / total
	if(nitrogen < AMAS_ENGINE_MIN_NITROGEN)
		return "The chamber air is [round(nitrogen * 100)]% nitrogen, and it needs [AMAS_ENGINE_MIN_NITROGEN * 100]%."
	return null

/**
 * An order from a head of staff: a directive for one unit, or a reservation for the department.
 */
/datum/amas_head_order
	/// AMAS_HEAD_ORDER_DIRECTIVE or AMAS_HEAD_ORDER_RESERVE
	var/kind
	/// The department it applies to
	var/department
	/// The directive given, or for a reservation of an objective, the directive whose objective is reserved
	var/datum/amas_directive/directive
	/// For a reservation of one machine, that machine
	var/datum/weakref/machine_ref
	/// The machine's name, kept for when it is gone
	var/machine_name
	/// For a directive, the unit it is for, and its name for when it is gone
	var/datum/weakref/unit_ref
	var/unit_name
	/// Who gave it, by name and job
	var/given_by
	/// When
	var/given_at
	/// Where the directive stands: an AMAS_DIRECTIVE_ define
	var/state = AMAS_DIRECTIVE_ACKNOWLEDGED
	/// What holds it up, or how it ended
	var/blocker
	/// The last real step the unit made on it, and when
	var/progress
	var/progress_at
	/// When it was completed or cancelled. Null while it stands.
	var/ended_at
	/// The last thing the unit could not reach for this directive, and when
	var/unreachable_text
	var/unreachable_at
	/// For a reservation, the things units left alone because of it, so they go back to them as soon as it is released
	var/list/left_alone = list()

/datum/amas_head_order/Destroy()
	directive = null
	return ..()

/// What the order says, in a few words
/datum/amas_head_order/proc/describe()
	if(kind == AMAS_HEAD_ORDER_DIRECTIVE)
		return directive.name
	if(machine_ref)
		return "[machine_name] reserved for the crew"
	return "[directive.objective] reserved for the crew"

/// Whether a task falls under this reservation: the objective it works toward, or the machine it works on
/datum/amas_head_order/proc/covers(datum/amas_task/task)
	if(kind != AMAS_HEAD_ORDER_RESERVE)
		return FALSE
	if(machine_ref)
		var/atom/machine = machine_ref.resolve()
		return machine && (task.target == machine || task.claim_key() == machine)
	return directive.covers(task)

/// Notes that the unit gave up on reaching something this directive needs
/datum/amas_head_order/proc/note_unreachable(text)
	unreachable_text = text
	unreachable_at = world.time
	state = AMAS_DIRECTIVE_NO_PATH
	blocker = text

/// Marks the directive under way, unless the unit just failed to get where it needs to be
/datum/amas_head_order/proc/mark_in_progress()
	if(unreachable_at && world.time < unreachable_at + AMAS_DIRECTIVE_NO_PATH_SHOWN)
		state = AMAS_DIRECTIVE_NO_PATH
		blocker = unreachable_text
		return
	state = AMAS_DIRECTIVE_IN_PROGRESS
	blocker = null

/// Notes a real step made on this directive
/datum/amas_head_order/proc/note_progress(text)
	progress = text
	progress_at = world.time

/// Ends this directive, completed or cancelled, with why
/datum/amas_head_order/proc/finish(new_state, why)
	if(ended_at)
		return
	state = new_state
	blocker = why
	ended_at = world.time
	var/mob/living/body = unit_ref?.resolve()
	var/datum/amas_brain/brain = body ? SSamas.brain_of(body) : null
	if(brain?.directive_order == src)
		brain.directive_order = null
		brain.next_head_order_check = 0
	log_game("AMAS: [unit_name]'s directive \"[directive.name]\" from [given_by] ended: [new_state]. [why]")

/datum/controller/subsystem/amas
	/// Every order from a head of staff, live or recently ended
	var/list/datum/amas_head_order/head_orders = list()
	/// The directives heads can give, one of each, keyed by type
	var/list/datum/amas_directive/directives

/// The directive of a type, made the first time it is asked for
/datum/controller/subsystem/amas/proc/get_directive(directive_type)
	if(isnull(directives))
		directives = list()
		for(var/datum/amas_directive/each as anything in subtypesof(/datum/amas_directive))
			directives[each] = new each
	return directives[directive_type]

/// Every directive, in the order the app lists them
/datum/controller/subsystem/amas/proc/all_directives()
	get_directive(/datum/amas_directive/stand_by)
	var/list/found = list()
	for(var/directive_type in directives)
		found += directives[directive_type]
	return found

/// The orders in a department, ended ones still shown included
/datum/controller/subsystem/amas/proc/orders_for(department)
	prune_head_orders()
	var/list/found = list()
	for(var/datum/amas_head_order/order as anything in head_orders)
		if(order.department == department)
			found += order
	return found

/// Drops directives that ended a while ago, and ends those whose unit is gone
/datum/controller/subsystem/amas/proc/prune_head_orders()
	for(var/datum/amas_head_order/order as anything in head_orders)
		if(order.kind != AMAS_HEAD_ORDER_DIRECTIVE)
			continue
		var/mob/living/body = order.unit_ref?.resolve()
		if(isnull(order.ended_at) && QDELETED(body))
			order.finish(AMAS_DIRECTIVE_CANCELLED, "The unit is gone.")
		else if(isnull(order.ended_at) && body.stat == DEAD)
			order.finish(AMAS_DIRECTIVE_CANCELLED, "The unit was destroyed in [get_area_name(body, TRUE)].")
		if(order.ended_at && world.time > order.ended_at + AMAS_DIRECTIVE_SHOWN)
			head_orders -= order
			qdel(order)

/// The reservation a task falls under, if any
/datum/controller/subsystem/amas/proc/reservation_over(department, datum/amas_task/task)
	for(var/datum/amas_head_order/order as anything in head_orders)
		if(order.department == department && order.covers(task))
			return order
	return null

/// The reservation of an objective, if the crew has one on it
/datum/controller/subsystem/amas/proc/objective_reservation(department, datum/amas_directive/directive)
	for(var/datum/amas_head_order/order as anything in head_orders)
		if(order.kind == AMAS_HEAD_ORDER_RESERVE && order.department == department && isnull(order.machine_ref) && order.directive == directive)
			return order
	return null

/**
 * Gives a unit a directive, after checking the head may command its department and the unit can do it here.
 * Returns the order, or null when refused. A new directive supersedes the unit's old one.
 */
/datum/controller/subsystem/amas/proc/issue_directive(list/access, given_by, datum/amas_brain/unit, directive_type)
	var/datum/amas_directive/directive = get_directive(directive_type)
	if(isnull(unit) || isnull(directive))
		return null
	if(!(unit.department in amas_commanded_departments(access)))
		log_game("AMAS: [given_by] tried to give [unit.department] units an order without the authority.")
		return null
	if(!directive.available(unit))
		return null
	unit.directive_order?.finish(AMAS_DIRECTIVE_CANCELLED, "Superseded by \"[directive.name]\" from [given_by].")
	var/datum/amas_head_order/order = new
	order.kind = AMAS_HEAD_ORDER_DIRECTIVE
	order.department = unit.department
	order.directive = directive
	order.unit_ref = WEAKREF(unit.body)
	order.unit_name = unit.body.real_name
	order.given_by = given_by
	order.given_at = world.time
	head_orders += order
	unit.directive_order = order
	unit.next_head_order_check = 0
	unit.wake_up()
	if(!unit.body.client)
		unit.body.say("Acknowledged: [LOWER_TEXT(directive.name)].")
	log_game("AMAS: [given_by] gave [unit.body.real_name] the directive \"[directive.name]\".")
	return order

/**
 * Reserves an objective or one machine for the crew, after checking the head may command that department.
 * Returns the order, or null when refused. Reserving what is already reserved replaces that reservation.
 */
/datum/controller/subsystem/amas/proc/reserve_for_crew(list/access, given_by, department, directive_type, atom/machine)
	if(!(department in amas_commanded_departments(access)))
		log_game("AMAS: [given_by] tried to reserve [department] work without the authority.")
		return null
	var/datum/amas_directive/directive = directive_type ? get_directive(directive_type) : null
	if(isnull(machine) && (isnull(directive?.objective) || (directive.department && directive.department != department)))
		return null
	for(var/datum/amas_head_order/old as anything in orders_for(department))
		if(old.kind != AMAS_HEAD_ORDER_RESERVE)
			continue
		if(machine ? old.machine_ref?.resolve() == machine : (isnull(old.machine_ref) && old.directive == directive))
			head_orders -= old
			qdel(old)
	var/datum/amas_head_order/order = new
	order.kind = AMAS_HEAD_ORDER_RESERVE
	order.department = department
	order.directive = directive
	if(machine)
		order.machine_ref = WEAKREF(machine)
		order.machine_name = "[machine]"
	order.given_by = given_by
	order.given_at = world.time
	head_orders += order
	log_game("AMAS: [given_by] reserved for the crew: [order.describe()].")
	// Units hear it straight away
	for(var/datum/amas_brain/brain as anything in all_brains())
		if(brain.department == department)
			brain.next_head_order_check = 0
	return order

/// Lifts an order: a reservation ends, a directive is cancelled and the unit goes back to its own duties. Returns TRUE if it was lifted.
/datum/controller/subsystem/amas/proc/release_head_order(list/access, given_by, datum/amas_head_order/order)
	if(!(order in head_orders) || !(order.department in amas_commanded_departments(access)))
		return FALSE
	if(order.kind == AMAS_HEAD_ORDER_DIRECTIVE)
		if(order.ended_at)
			return FALSE
		order.finish(AMAS_DIRECTIVE_CANCELLED, "Cancelled by [given_by]. Back on automatic duties.")
		var/mob/living/body = order.unit_ref?.resolve()
		var/datum/amas_brain/brain = body ? brain_of(body) : null
		if(brain && !body.client)
			if(brain.current_task?.head_order == order)
				brain.end_task()
			body.say("Understood. Back to my usual duties.")
		return TRUE
	head_orders -= order
	log_game("AMAS: [given_by] released the reservation: [order.describe()].")
	// What it covered is free again at once, not after the units' wait on it runs out
	var/atom/machine = order.machine_ref?.resolve()
	if(machine)
		order.left_alone |= REF(machine)
	for(var/datum/amas_brain/brain as anything in all_brains())
		if(brain.department == order.department)
			brain.next_head_order_check = 0
			brain.skip_until -= order.left_alone
	qdel(order)
	return TRUE

/datum/amas_brain
	/// When this unit next looks at its orders
	var/next_head_order_check = 0
	/// The directive this unit is under, if any
	var/datum/amas_head_order/directive_order

/datum/amas_brain/Destroy()
	directive_order?.finish(AMAS_DIRECTIVE_CANCELLED, "The unit is gone.")
	directive_order = null
	return ..()

/// Whether a head of staff has this unit under a directive
/datum/amas_brain/proc/has_head_order()
	return !isnull(directive_order)

/// Whether this unit is under a directive that covers this job
/datum/amas_brain/proc/directed_to(datum/amas_task/task)
	return directive_order?.directive.covers(task)

/// Whether this unit was told to stand by
/datum/amas_brain/proc/standing_by()
	return directive_order?.directive.standby

/datum/amas_task
	/// The directive this task is being done for, if any
	var/datum/amas_head_order/head_order

/datum/amas_task/Destroy()
	head_order = null
	return ..()

/// Whether a head of staff told our unit to do this kind of job, which goes ahead of choices it makes on its own
/datum/amas_task/proc/directed()
	return !isnull(head_order) || brain?.directed_to(src)

/**
 * Follows the heads' orders, at most every few seconds. Called once danger, the evacuation and any timed step have
 * had their turn, so none of those is broken off for an order. Returns TRUE if we changed what we do.
 * - A task under a reservation is let go, and its machine left alone for a while so another job gets picked.
 * - A directive is taken up in place of routine work whenever it has work we can start, and otherwise says what
 *   holds it up. It ends once its objective is met, or once it can no longer be done here.
 */
/datum/amas_brain/proc/check_head_orders()
	AMAS_CREW_ONLY
	if(world.time < next_head_order_check || body.client)
		return FALSE
	next_head_order_check = world.time + AMAS_HEAD_ORDER_CHECK
	if(current_task && !current_task.ordered)
		var/datum/amas_head_order/reserved = SSamas.reservation_over(department, current_task)
		if(reserved)
			var/atom/work = current_task.claim_key() || current_task.target
			if(isatom(work))
				skip_until[REF(work)] = world.time + AMAS_RESERVED_SKIP
				reserved.left_alone |= REF(work)
			log_activity("Let go of [current_task.describe()]: [reserved.describe()] by [reserved.given_by].")
			body.say("Understood. Leaving [LOWER_TEXT(current_task.name)] to the crew.")
			if(body.pulling)
				body.stop_pulling()
			end_task()
			return TRUE
	var/datum/amas_head_order/order = directive_order
	if(isnull(order) || current_task?.ordered)
		return FALSE
	var/datum/amas_directive/directive = order.directive
	if(!directive.available(src))
		order.finish(AMAS_DIRECTIVE_CANCELLED, directive.gone_text())
		return FALSE
	if(directive.standby)
		order.state = AMAS_DIRECTIVE_IN_PROGRESS
		order.blocker = null
		// Running from danger, the evacuation and a flat cell are not routine work, and carry on
		if(current_task && (current_task.type in task_types) && !istype(current_task, /datum/amas_task/recharge))
			log_activity("Stopped [current_task.describe()] to stand by, on [order.given_by]'s order.")
			end_task()
			stop_moving()
			set_doing("Standing by in [get_area_name(body, TRUE)] (directive from [order.given_by])")
			return TRUE
		return FALSE
	var/datum/amas_head_order/reserved = directive.objective ? SSamas.objective_reservation(department, directive) : null
	if(reserved)
		order.state = AMAS_DIRECTIVE_RESERVED
		order.blocker = "[reserved.describe()] by [reserved.given_by]. It waits until they release it."
		return FALSE
	if(current_task && directive.covers(current_task))
		order.mark_in_progress()
		current_task.head_order = order
		return FALSE
	if(directive.completed(order))
		finish_directive(order, directive.done_text())
		return FALSE
	var/atom/unreachable
	var/found_work = FALSE
	for(var/task_type in directive.task_types)
		if(!(task_type in task_types))
			continue
		var/datum/amas_task/task = new task_type(src)
		if(!task.pick_target())
			// Work it gave up on reaching a moment ago is still work: it is held up by the way there, not idle
			if(isnull(unreachable))
				for(var/atom/candidate as anything in task.get_candidates())
					if(skip_until[REF(candidate)] > world.time && task.needs_job(candidate))
						unreachable = candidate
						found_work = TRUE
						break
			qdel(task)
			continue
		found_work = TRUE
		if(task.target && !is_reachable(task.target))
			unreachable ||= task.target
			qdel(task)
			continue
		var/datum/amas_head_order/machine_reserved = SSamas.reservation_over(department, task)
		if(machine_reserved)
			order.state = AMAS_DIRECTIVE_RESERVED
			order.blocker = "[machine_reserved.describe()] by [machine_reserved.given_by]. It waits until they release it."
			qdel(task)
			return FALSE
		order.mark_in_progress()
		task.head_order = order
		if(body.pulling)
			body.stop_pulling()
		end_task()
		current_task = task
		reported_idle = FALSE
		took_task(task)
		log_activity("Took up [task.describe()] for \"[directive.name]\", on [order.given_by]'s order.")
		set_doing("[capitalize(task.describe())] ([get_reason()])")
		return TRUE
	if(!found_work && directive.done_when_no_work)
		if(istype(directive, /datum/amas_directive/repair_damage))
			var/list/faults = SSamas.hull_faults(refit = TRUE)
			if(length(faults))
				order.state = AMAS_DIRECTIVE_IN_PROGRESS
				order.blocker = hull_holdups() || "[length(faults)] damaged tile(s) still need attention. Checking again shortly."
				return FALSE
		finish_directive(order, directive.done_text())
		return FALSE
	var/list/why = directive.blocker(src, unreachable)
	order.state = why[1]
	order.blocker = why[2]
	return FALSE

/// Ends a directive as done, and says so
/datum/amas_brain/proc/finish_directive(datum/amas_head_order/order, why)
	order.note_progress(why)
	order.finish(AMAS_DIRECTIVE_COMPLETED, why)
	log_activity("Finished \"[order.directive.name]\" for [order.given_by]: [why]")
	var/channel = amas_department_channel(department)
	if(channel)
		SSamas.dispatch_radio(body, "[order.directive.name]: done. [why]", channel)
	else
		body.say("[order.directive.name]: done.")

/// The directives a unit can take here, for the app
/proc/amas_unit_directives(datum/amas_brain/brain)
	var/list/found = list()
	for(var/datum/amas_directive/directive as anything in SSamas.all_directives())
		if(directive.available(brain))
			found += directive
	return found

/// The objectives a department's crew may reserve on this station
/proc/amas_department_objectives(department)
	var/list/found = list()
	for(var/datum/amas_directive/directive as anything in SSamas.all_directives())
		if(directive.objective && directive.department == department && directive.on_this_station())
			found += directive
	return found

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

/// How long ago something happened, in plain words
/proc/amas_time_ago(when)
	var/seconds = round((world.time - when) / (1 SECONDS))
	if(seconds < 60)
		return "[seconds] s ago"
	return "[round(seconds / 60)] min ago"

/**
 * The Chief Engineer's view of the department as a whole: who is free, the engine, the solars, power across the
 * station, and what the crew has reserved. Read from the machines themselves, like an engineer walking the floor.
 */
/proc/amas_engineering_overview()
	var/list/overview = list()
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(isnull(crystal))
		var/obj/machinery/engine_choice/beacon = amas_station_engine_beacon()
		if(beacon?.deployment_timer_id)
			overview["engine"] = "The supermatter is on its way down at the engine beacon."
		else if(beacon)
			overview["engine"] = "No engine yet. Nobody has ordered one at the engine beacon."
		else
			overview["engine"] = "No supermatter on this station."
		overview["engine_good"] = FALSE
	else
		var/firing = 0
		var/list/aimed = amas_aimed_emitters(crystal)
		for(var/obj/machinery/power/emitter/emitter as anything in aimed)
			if(emitter.active)
				firing++
		var/integrity = round(crystal.get_integrity_percent())
		if(firing && crystal.internal_energy > 0)
			overview["engine"] = "Running: [firing] of [length(aimed)] emitters firing, [round(crystal.internal_energy)] MeV, [integrity]% integrity."
		else
			overview["engine"] = "Not running: [length(aimed)] emitters aimed, [integrity]% integrity."
		overview["engine_good"] = firing > 0 && crystal.damage <= 0
	var/list/solars = amas_solar_progress()
	overview["solars"] = "[solars[1]] of [solars[2]] arrays making power ([display_power(solars[3])])."
	overview["solars_good"] = solars[2] > 0 && solars[1] >= solars[2]
	var/datum/amas_watchdog/power/watchdog = SSamas.watchdogs[/datum/amas_watchdog/power]
	overview["power"] = watchdog ? "[round(watchdog.health * 100)]%: [watchdog.status_text]." : "Not measured yet."
	overview["power_good"] = watchdog?.health >= 1
	return overview

/datum/computer_file/program/amas_commander
	filename = "amascommand"
	filedesc = "AMAS Commander"
	downloader_category = PROGRAM_CATEGORY_DEVICE
	program_open_overlay = "generic"
	extended_desc = "Lets heads of staff direct their department's AMAS units, see what holds them up, and leave work to the crew."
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
	SSamas.prune_head_orders()
	var/list/units = list()
	var/free = 0
	var/directed = 0
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.department != selected_department || QDELETED(brain.body))
			continue
		var/down = brain.body.stat == DEAD
		var/datum/amas_head_order/order = brain.directive_order
		if(!down && !brain.leaving)
			if(order)
				directed++
			else if(isnull(brain.current_task) || istype(brain.current_task, /datum/amas_task/patrol))
				free++
		var/list/directive_rows = list()
		for(var/datum/amas_directive/directive as anything in amas_unit_directives(brain))
			directive_rows += list(list("path" = "[directive.type]", "name" = directive.name, "desc" = directive.desc))
		// The last directive that ended, while it is still shown, so the head sees how it went
		var/datum/amas_head_order/ended
		if(isnull(order))
			for(var/datum/amas_head_order/old as anything in SSamas.head_orders)
				if(old.kind == AMAS_HEAD_ORDER_DIRECTIVE && old.ended_at && old.unit_ref?.resolve() == brain.body && (isnull(ended) || old.ended_at > ended.ended_at))
					ended = old
		var/datum/amas_head_order/shown = order || ended
		units += list(list(
			"ref" = REF(brain.body),
			"name" = brain.body.real_name,
			"occupation" = brain.occupation(),
			"area" = get_area_name(brain.body, TRUE),
			"activity" = brain.leaving ? "Leaving the station" : brain.doing_now(),
			"status" = brain.status_words(),
			"objective" = order ? order.directive.name : "Automatic duties",
			"given_by" = order?.given_by,
			"state" = shown?.state,
			"blocker" = shown ? shown.blocker : brain.status_reason,
			"ended" = ended ? "[ended.directive.name]: [ended.state]" : null,
			"progress" = shown?.progress ? "[shown.progress] ([amas_time_ago(shown.progress_at)])" : null,
			"order_ref" = order ? REF(order) : null,
			"directives" = directive_rows,
			"down" = down,
		))
	data["units"] = units
	var/list/overview = selected_department == DEPARTMENT_ENGINEERING ? amas_engineering_overview() : list()
	overview["personnel"] = "[length(units)] units: [free] free for orders, [directed] under directives."
	data["overview"] = overview
	var/list/objective_rows = list()
	for(var/datum/amas_directive/directive as anything in amas_department_objectives(selected_department))
		objective_rows += list(list("path" = "[directive.type]", "name" = directive.objective, "reserved" = !isnull(SSamas.objective_reservation(selected_department, directive))))
	data["objectives"] = objective_rows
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
	return handle_action(action, params)

/// Carries out a press in the app, checking the ID in the PDA for each one. Returns TRUE if the app should refresh.
/datum/computer_file/program/amas_commander/proc/handle_action(action, list/params)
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
		if("direct")
			var/mob/living/body = locate(params["unit"]) in (SSamas.units + SSamas.automatons)
			var/datum/amas_brain/brain = body ? SSamas.brain_of(body) : null
			var/directive_type = text2path(params["path"])
			if(isnull(brain) || !ispath(directive_type, /datum/amas_directive))
				return FALSE
			SSamas.issue_directive(access, name, brain, directive_type)
			return TRUE
		if("automatic")
			var/mob/living/body = locate(params["unit"]) in (SSamas.units + SSamas.automatons)
			var/datum/amas_brain/brain = body ? SSamas.brain_of(body) : null
			if(isnull(brain?.directive_order))
				return FALSE
			SSamas.release_head_order(access, name, brain.directive_order)
			return TRUE
		if("reserve_objective")
			var/directive_type = text2path(params["path"])
			if(!ispath(directive_type, /datum/amas_directive))
				return FALSE
			SSamas.reserve_for_crew(access, name, selected_department, directive_type)
			return TRUE
		if("reserve_machine")
			var/atom/machine = locate(params["ref"]) in amas_department_machines(selected_department)
			if(isnull(machine))
				return FALSE
			SSamas.reserve_for_crew(access, name, selected_department, null, machine)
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
#undef AMAS_DIRECTIVE_SHOWN
#undef AMAS_OBJECTIVE_CHECK
#undef AMAS_DIRECTIVE_NO_PATH_SHOWN
