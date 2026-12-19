/**
 * Departmental orders, placed by AMAS when nobody else does.
 *
 * Every department has an order console that gets one free crate from cargo, then a cooldown. If the console has sat
 * ready for a long while and no one has used it, an automaton from that department walks over and orders something
 * off its department's wishlist, the way a crew member would. Cyborgs carry no ID, so the console turns them away.
 *
 * The wishlists are in GLOB.amas.order_wishlists below. Change them there.
 */

/// What each department orders when it is AMAS's turn, by department name. One is picked at random each time.
/datum/amas_globals/var/list/order_wishlists = list(
	DEPARTMENT_SECURITY = list(
		/datum/supply_pack/security/supplies,
		/datum/supply_pack/security/disabler,
		/datum/supply_pack/security/armor,
	),
	DEPARTMENT_MEDICAL = list(
		/datum/supply_pack/medical/supplies,
		/datum/supply_pack/medical/medipen_variety,
		/datum/supply_pack/medical/bloodpacks,
	),
	DEPARTMENT_ENGINEERING = list(
		/datum/supply_pack/engineering/power,
		/datum/supply_pack/engineering/tools,
		/datum/supply_pack/engineering/inducers,
	),
	DEPARTMENT_SCIENCE = list(
		/datum/supply_pack/science/robotics,
		/datum/supply_pack/science/rped,
	),
	DEPARTMENT_SERVICE = list(
		/datum/supply_pack/service/janitor,
		/datum/supply_pack/service/lightbulbs,
	),
)

/datum/amas_brain
	/// world.time we next look at the department's order console
	var/next_order_check = 0

/datum/computer_file/program/department_order
	/// When this console last became free to order from with nobody using it, or null while it waits on a cooldown or an order
	var/amas_idle_since

/// The name of the department this console orders for, or null if it is not linked
/datum/computer_file/program/department_order/proc/amas_department_name()
	return linked_department ? initial(linked_department.department_name) : null

/// How long this console has sat ready with no order placed. 0 while it cannot order.
/datum/computer_file/program/department_order/proc/amas_idle_time()
	if(isnull(linked_department) || department_order || department_cooldowns[linked_department] > world.time)
		amas_idle_since = null
		return 0
	if(isnull(amas_idle_since))
		amas_idle_since = world.time
	return world.time - amas_idle_since

/// Places an order for the first pack on the wishlist this console can order. Returns the pack's name, or null.
/datum/computer_file/program/department_order/proc/amas_order(mob/living/orderer)
	var/list/wishlist = GLOB.amas.order_wishlists[amas_department_name()]
	var/datum/job_department/department = SSjob.get_department_type(linked_department)
	if(!length(wishlist) || isnull(department))
		return null
	for(var/pack_type in shuffle(wishlist.Copy()))
		var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_type]
		if(isnull(pack) || !can_see_pack(pack) || !(pack.group in department.associated_cargo_groups))
			continue
		if(SSshuttle.supply.get_order_count(pack) == OVER_ORDER_LIMIT)
			continue
		submit_order(orderer, "[pack_type]")
		if(isnull(department_order))
			return null
		amas_idle_since = null
		return pack.name
	return null

/// The departmental order program on a console, or null
/proc/amas_order_program(obj/machinery/modular_computer/console)
	if(!istype(console) || isnull(console.cpu) || (console.machine_stat & (NOPOWER|BROKEN)))
		return null
	return locate(/datum/computer_file/program/department_order) in console.cpu.stored_files

/// Walks to the department's order console and orders a crate, when it has sat unused for long enough
/datum/amas_task/department_order
	name = "Placing a departmental order"
	work_time = 4 SECONDS

/datum/amas_task/department_order/get_candidates()
	if(!ishuman(brain.body) || !GLOB.amas.order_wishlists[brain.department])
		return list()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer)

/datum/amas_task/department_order/needs_job(atom/candidate)
	var/datum/computer_file/program/department_order/program = amas_order_program(candidate)
	if(isnull(program) || program.amas_department_name() != brain.department)
		return FALSE
	return program.amas_idle_time() >= SSamas.order_idle_time

/datum/amas_task/department_order/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] taps through the departmental order console."))

/datum/amas_task/department_order/do_job(mob/living/worker)
	var/datum/computer_file/program/department_order/program = amas_order_program(target)
	var/ordered = program?.amas_order(worker)
	if(ordered)
		brain.log_activity("Ordered [ordered] for [brain.department].")
		log_game("AMAS: [worker.real_name] placed a departmental order for [ordered] at [AREACOORD(target)].")
	else
		brain.log_activity("Could not place a departmental order at [target].")

/datum/amas_task/department_order/describe()
	return "placing a departmental order in [get_area_name(target, TRUE)]"

/datum/controller/subsystem/amas
	/// How long a department's order console has to sit unused before an automaton orders from it
	var/order_idle_time = 20 MINUTES
