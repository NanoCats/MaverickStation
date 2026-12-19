/**
 * Departmental orders, placed by AMAS when nobody else does.
 *
 * Every department has an order console that gets one free crate from cargo, then a cooldown. If the console has sat
 * ready for a long while and no one has used it, an automaton from that department walks over and orders something
 * off its department's wishlist, the way a crew member would. Cyborgs carry no ID, so the console turns them away.
 *
 * Some things a department buys on purpose, as soon as its console is free: the acquisitions below, like engineering's
 * colonization kit for its rapid construction fabricator. Each says when it is still worth buying. Only when nothing
 * on that list is wanted does a long idle console fall back to the wishlist.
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

/**
 * Something a department buys on purpose. The first wanted one on its department's list is ordered as soon as the
 * order console is free, before anything off the wishlist.
 */
/datum/amas_acquisition
	/// The supply pack it buys
	var/pack_type
	/// The department that buys it, by name
	var/department
	/// Bought once a shift at most
	var/once_per_shift = TRUE

/// Whether it is still worth buying
/datum/amas_acquisition/proc/wanted()
	if(once_per_shift && SSamas.acquired[pack_type])
		return FALSE
	var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_type]
	return pack && !SSshuttle.supply.get_order_count(pack)

/// Engineering's colonization kit, for its rapid construction fabricator, when the station has none
/datum/amas_acquisition/colony_kit
	pack_type = /datum/supply_pack/engineering/colony_starter
	department = DEPARTMENT_ENGINEERING

/datum/amas_acquisition/colony_kit/wanted()
	if(!..())
		return FALSE
	for(var/obj/machinery/rnd/production/colony_lathe/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/colony_lathe))
		if(is_station_level(lathe.z))
			return FALSE
	for(var/obj/item/flatpacked_machine/pack in SSamas.flatpacked_rcfs)
		if(is_station_level(pack.z))
			return FALSE
	return TRUE

/// Security puts heavier guns by for later
/datum/amas_acquisition/battle_rifles
	pack_type = /datum/supply_pack/security/armory/battle_rifle
	department = DEPARTMENT_SECURITY

/datum/amas_acquisition/combat_shotguns
	pack_type = /datum/supply_pack/security/armory/ballistic
	department = DEPARTMENT_SECURITY

/// What each department buys on purpose, most important first
/datum/amas_globals/var/list/acquisition_types = list(
	/datum/amas_acquisition/colony_kit,
	/datum/amas_acquisition/battle_rifles,
	/datum/amas_acquisition/combat_shotguns,
)

/datum/controller/subsystem/amas
	/// The acquisitions, made the first time a console asks
	var/list/datum/amas_acquisition/acquisitions
	/// Supply packs a department bought on purpose this shift, by type
	var/list/acquired = list()

/// The acquisitions for a department that are still worth buying, most important first
/datum/controller/subsystem/amas/proc/wanted_acquisitions(department_name)
	if(isnull(acquisitions))
		acquisitions = list()
		for(var/acquisition_type in GLOB.amas.acquisition_types)
			acquisitions += new acquisition_type
	. = list()
	for(var/datum/amas_acquisition/acquisition as anything in acquisitions)
		if(acquisition.department == department_name && acquisition.wanted())
			. += acquisition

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

/// Whether this console can place an order right now
/datum/computer_file/program/department_order/proc/amas_can_order()
	return linked_department && !department_order && department_cooldowns[linked_department] <= world.time

/**
 * Places an order: the department's first wanted acquisition this console can order, or else the first pack on the
 * wishlist it can, once the console has sat idle long enough. Returns the pack's name, or null.
 */
/datum/computer_file/program/department_order/proc/amas_order(mob/living/orderer)
	var/datum/job_department/department = SSjob.get_department_type(linked_department)
	if(isnull(department))
		return null
	for(var/datum/amas_acquisition/acquisition as anything in SSamas.wanted_acquisitions(amas_department_name()))
		var/datum/supply_pack/pack = SSshuttle.supply_packs[acquisition.pack_type]
		if(isnull(pack) || !can_see_pack(pack) || !(pack.group in department.associated_cargo_groups))
			continue
		submit_order(orderer, "[acquisition.pack_type]")
		if(isnull(department_order))
			continue
		SSamas.acquired[acquisition.pack_type] = TRUE
		amas_idle_since = null
		return pack.name
	if(amas_idle_time() < SSamas.order_idle_time)
		return null
	var/list/wishlist = GLOB.amas.order_wishlists[amas_department_name()]
	if(!length(wishlist))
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
	if(!ishuman(brain.body) || (!GLOB.amas.order_wishlists[brain.department] && !length(SSamas.wanted_acquisitions(brain.department))))
		return list()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer)

/datum/amas_task/department_order/needs_job(atom/candidate)
	var/datum/computer_file/program/department_order/program = amas_order_program(candidate)
	if(isnull(program) || program.amas_department_name() != brain.department || !program.amas_can_order())
		return FALSE
	// Something the department buys on purpose goes in as soon as the console is free
	if(length(SSamas.wanted_acquisitions(brain.department)))
		return TRUE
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
