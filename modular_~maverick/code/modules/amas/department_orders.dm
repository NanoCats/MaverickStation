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

/// What each department orders when it is AMAS's turn, by department name. Prefer the pack with the largest share of missing supplies.
/datum/amas_globals/var/list/order_wishlists = list(
	DEPARTMENT_SECURITY = list(
		/datum/supply_pack/security/armory/infanterie_pack,
		/datum/supply_pack/security/armory/sindano_pack,
		/datum/supply_pack/security/armory/swat,
		/datum/supply_pack/security/secmed_technician,
		/datum/supply_pack/security/armory/laser,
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
	// Service prints routine supplies. Only an incident can justify a crate.
	DEPARTMENT_SERVICE = list(),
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

// Service can order tools without the Hydroponics lock or chemical grenades.
/datum/supply_pack/service/amas_scythes
	name = "Invasive Vine Tools Crate"
	desc = "Two scythes for cutting invasive vines."
	crate_name = "vine control tools"
	cost = CARGO_CRATE_VALUE * 2.5
	contains = list(/obj/item/scythe, /obj/item/scythe)

/datum/amas_acquisition/vine_tools
	department = DEPARTMENT_SERVICE
	pack_type = /datum/supply_pack/service/amas_scythes
	var/next_decision = 0
	var/request_tools = FALSE

/datum/amas_acquisition/vine_tools/wanted()
	if(!length(SSamas.vine_reports) || SSamas.loose_scythe() || !..())
		return FALSE
	// One shared decision per minute. Rechecking an announced order must not reroll it.
	if(world.time >= next_decision && !SSamas.order_proposals[department])
		next_decision = world.time + 1 MINUTES
		request_tools = prob(min(90, 35 + length(SSamas.vine_reports)))
	return request_tools

// Weed killer kills a vine whatever it is hardened or fireproof against, unless it is toxic
/datum/supply_pack/service/amas_weed_killer
	name = "Weed Killer Crate"
	desc = "Three Plant-B-Gone sprays for invasive vines."
	crate_name = "weed killer crate"
	cost = CARGO_CRATE_VALUE * 2
	contains = list(/obj/item/reagent_containers/spray/plantbgone = 3)

/// Weed killer for vines our blades and welders do badly on, the way a crew that knows vines would send for it
/datum/amas_acquisition/weed_killer
	department = DEPARTMENT_SERVICE
	pack_type = /datum/supply_pack/service/amas_weed_killer

/datum/amas_acquisition/weed_killer/wanted()
	if(length(SSamas.vine_reports) < 15 || SSamas.loose_weed_killer() || !..())
		return FALSE
	return amas_vine_edge_wants_spray()

/datum/amas_globals/var/list/acquisition_types = list(
	/datum/amas_acquisition/vine_tools,
	/datum/amas_acquisition/weed_killer,
	/datum/amas_acquisition/colony_kit,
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
	if(isnull(amas_idle_since) || amas_idle_since < department_cooldowns[linked_department])
		amas_idle_since = world.time
	return world.time - amas_idle_since

/// Only one worker announces a proposal per department, even if there are several consoles.
/datum/controller/subsystem/amas
	var/list/order_proposals = list()

/datum/computer_file/program/department_order/proc/amas_can_order()
	return linked_department && !department_order && department_cooldowns[linked_department] <= world.time

/// Preview without spending the free order. Repeat at the deadline so a changed need never silently substitutes another pack.
/datum/computer_file/program/department_order/proc/amas_choice(mob/living/orderer)
	var/datum/job_department/department = SSjob.get_department_type(linked_department)
	if(isnull(department) || !amas_can_order() || !amas_authorized(orderer) || SSamas.awaiting_delivery(amas_department_name()))
		return null
	for(var/datum/amas_acquisition/acquisition as anything in SSamas.wanted_acquisitions(amas_department_name()))
		if(istype(acquisition, /datum/amas_acquisition/vine_tools) && !istype(SSamas.brain_of(orderer), /datum/amas_brain/janitor))
			continue
		var/datum/supply_pack/pack = SSshuttle.supply_packs[acquisition.pack_type]
		if(pack && can_see_pack(pack) && (pack.group in department.associated_cargo_groups))
			return pack
	if(amas_department_name() == DEPARTMENT_SECURITY || amas_idle_time() >= SSamas.order_idle_time)
		return amas_restock_choice(orderer)

/datum/computer_file/program/department_order/proc/amas_order(mob/living/orderer, datum/supply_pack/advertised)
	if(!advertised || amas_choice(orderer) != advertised)
		return null
	submit_order(orderer, "[advertised.type]")
	if(!department_order)
		return null
	remember_purchase()
	for(var/datum/amas_acquisition/acquisition as anything in SSamas.acquisitions)
		if(acquisition.department == amas_department_name() && acquisition.pack_type == advertised.type)
			SSamas.acquired[advertised.type] = TRUE
			break
	amas_idle_since = null
	return advertised.name

/// A remote Engineering order uses the same pack filter, destination, cooldown and override as a crew order.
/datum/computer_file/program/department_order/proc/amas_order_shields()
	return amas_core_order(/datum/supply_pack/engineering/shield_sat)

/// The AMAS core orders a pack through this Engineering console, the way an AI places a department order remotely
/datum/computer_file/program/department_order/proc/amas_core_order(pack_type, stale_after = 0)
	if(!SSshuttle.supply || !SSamas.core_online() || !SSamas.ai_core.is_operational || amas_department_name() != DEPARTMENT_ENGINEERING || !amas_can_order())
		return FALSE
	if(SSamas.order_proposals[DEPARTMENT_ENGINEERING] || SSamas.awaiting_delivery(DEPARTMENT_ENGINEERING, stale_after))
		return FALSE
	var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_type]
	if(!pack || !can_see_pack(pack))
		return FALSE
	submit_identified_order("[pack.type]", SSamas.ai_core.name, "AMAS Core", null, require_destination = TRUE)
	if(!department_order)
		return FALSE
	remember_purchase()
	amas_idle_since = null
	log_game("AMAS: [SSamas.ai_core] ordered [pack.name] through Engineering.")
	return TRUE

/// Use the worker's own credentials. Never borrow a card left in the console.
/datum/computer_file/program/department_order/proc/amas_authorized(mob/living/worker)
	if(!ishuman(worker))
		return FALSE
	var/obj/item/card/id/card = worker.get_idcard(hand_first = FALSE)
	return card && length(use_access & card.GetAccess())

/datum/computer_file/program/department_order/proc/remember_purchase()
	department_order.amas_department = amas_department_name()
	SSamas.pending_supply[amas_department_name()] = WEAKREF(department_order)

/// One crate's worth of each item is the restocking target. Do not count personal inventories.
/proc/amas_supply_need(list/contents_needed, list/stock)
	var/total = 0
	var/missing = 0
	for(var/path in contents_needed)
		if(!ispath(path, /obj/item))
			continue
		var/amount = max(1, contents_needed[path])
		total += amount
		missing += max(0, amount - stock[path])
	return total ? missing / total : 0

/// A shortage is measured in usable sets. A rifle in its permit case counts as one set.
/proc/amas_security_need(pack_type, rifles, automatic_weapons, suits, kits, lasers, alert, vines)
	var/reserve = alert ? 6 : 3
	switch(pack_type)
		if(/datum/supply_pack/security/armory/infanterie_pack)
			return !rifles ? 100 : 0
		if(/datum/supply_pack/security/armory/sindano_pack)
			return automatic_weapons < reserve ? (alert ? 85 : 40) : 0
		if(/datum/supply_pack/security/armory/swat)
			return suits < 2 ? (alert ? 90 : 65) : 0
		if(/datum/supply_pack/security/secmed_technician)
			return !kits ? 65 : 0
		if(/datum/supply_pack/security/armory/laser)
			return vines && !lasers ? 110 : 0
	return 0

/// Stable variation for similarly useful purchases, including the 30 second recheck.
/datum/computer_file/program/department_order/var/list/amas_preferences = list()

/datum/computer_file/program/department_order/proc/amas_security_choice(mob/living/worker, list/wishlist, datum/job_department/department)
	var/rifles = 0
	var/automatics = 0
	var/suits = 0
	var/kits = 0
	var/lasers = 0
	var/armory_space = 0
	var/medical_space = 0
	for(var/medical in list(FALSE, TRUE))
		for(var/turf/spot as anything in amas_supply_shelves(DEPARTMENT_SECURITY, worker.z, medical))
			var/free = AMAS_ARMORY_SHELF_SPACE
			for(var/obj/item/item in spot)
				free--
				if(medical)
					if(istype(item, /obj/item/storage/backpack/duffelbag/deforest_paramedic))
						kits++
					continue
				if(istype(item, /obj/item/gun/ballistic/automatic/sol_rifle) || (istype(item, /obj/item/storage/toolbox/guncase) && (locate(/obj/item/gun/ballistic/automatic/sol_rifle) in item)))
					rifles++
					automatics++
				else if(istype(item, /obj/item/gun/ballistic/automatic) || (istype(item, /obj/item/storage/toolbox/guncase) && (locate(/obj/item/gun/ballistic/automatic) in item)))
					automatics++
				else if(istype(item, /obj/item/clothing/suit/armor/swat))
					suits++
				else if(istype(item, /obj/item/gun/energy/laser) || istype(item, /obj/item/gun/energy/e_gun))
					var/obj/item/gun/energy/gun = item
					if(amas_gun_has_mode(gun, TRUE) && gun.can_shoot())
						lasers++
			if(medical)
				medical_space += max(0, free)
			else
				armory_space += max(0, free)
	var/best_score = 0
	var/datum/supply_pack/best
	for(var/path in wishlist)
		var/datum/supply_pack/pack = SSshuttle.supply_packs[path]
		if(!pack || !can_see_pack(pack) || !(pack.group in department.associated_cargo_groups) || SSshuttle.supply.get_order_count(pack))
			continue
		var/size = 0
		for(var/item_type in pack.contains)
			size += max(1, pack.contains[item_type])
		if(size > (path == /datum/supply_pack/security/secmed_technician ? medical_space : armory_space))
			continue
		var/score = amas_security_need(path, rifles, automatics, suits, kits, lasers, amas_armory_should_open(), length(SSamas.vine_reports))
		if(!score)
			continue
		amas_preferences[path] ||= rand(1, 8)
		score += amas_preferences[path]
		if(score > best_score)
			best = pack
			best_score = score
	return best

/datum/computer_file/program/department_order/proc/amas_restock_choice(mob/living/worker)
	var/datum/job_department/department = SSjob.get_department_type(linked_department)
	var/list/wishlist = GLOB.amas.order_wishlists[amas_department_name()]
	if(!department || !length(wishlist))
		return
	if(amas_department_name() == DEPARTMENT_SECURITY)
		return amas_security_choice(worker, wishlist, department)
	var/list/stock = list()
	// Blood is shipped refrigerated. Count intact freezers in Medical as stock.
	if(amas_department_name() == DEPARTMENT_MEDICAL)
		for(var/area/station/medical/room in GLOB.areas)
			if(istype(room, /area/station/medical/virology))
				continue
			for(var/turf/spot as anything in room.get_turfs_by_zlevel(worker.z))
				for(var/obj/structure/closet/crate/freezer/cold in spot)
					for(var/obj/item/reagent_containers/blood/bag in cold)
						stock[bag.type]++
	var/space = 0
	for(var/turf/spot as anything in amas_supply_shelves(amas_department_name(), worker.z))
		var/count = 0
		for(var/obj/item/item in spot)
			stock[item.type]++
			count++
		space += max(0, AMAS_ARMORY_SHELF_SPACE - count)
	var/best_need = 0
	var/datum/supply_pack/best
	for(var/path in wishlist)
		var/datum/supply_pack/pack = SSshuttle.supply_packs[path]
		if(!pack || !can_see_pack(pack) || !(pack.group in department.associated_cargo_groups) || SSshuttle.supply.get_order_count(pack))
			continue
		var/size = 0
		for(var/item_type in pack.contains)
			size += max(1, pack.contains[item_type])
		if(size > space && path != /datum/supply_pack/medical/bloodpacks)
			continue
		var/need = amas_supply_need(pack.contains, stock)
		// Never buy a whole assortment just to replace a single item or the blood type leaflet.
		if(need < 0.5 && path == /datum/supply_pack/medical/bloodpacks)
			continue
		if(need > best_need)
			best = pack
			best_need = need
	return best

/// The departmental order program on a console, or null
/proc/amas_order_program(obj/machinery/modular_computer/console)
	if(!istype(console) || isnull(console.cpu) || (console.machine_stat & (NOPOWER|BROKEN)))
		return null
	return locate(/datum/computer_file/program/department_order) in console.cpu.stored_files

/// Walks to the department's order console and orders a crate, when it has sat unused for long enough
/datum/amas_task/department_order
	name = "Placing a departmental order"
	work_time = 30 SECONDS
	var/datum/supply_pack/proposed
	var/department_name
	var/deadline

/datum/amas_task/department_order/get_candidates()
	if(!ishuman(brain.body) || (!GLOB.amas.order_wishlists[brain.department] && !length(SSamas.wanted_acquisitions(brain.department))))
		return list()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer)

/datum/amas_task/department_order/needs_job(atom/candidate)
	var/datum/computer_file/program/department_order/program = amas_order_program(candidate)
	if(!program || program.amas_department_name() != brain.department || SSamas.order_proposals[brain.department])
		return FALSE
	return !isnull(program.amas_choice(brain.body))

/datum/computer_file/program/department_order/proc/amas_announce(mob/living/worker, datum/supply_pack/pack)
	var/message = "I'll order [pack.name] in 30 seconds unless someone places a department order first."
	var/obj/item/radio/radio = amas_own_radio(worker)
	if(radio_channel && radio && radio.channels[radio_channel])
		radio.talk_into(worker, message, radio_channel)
	else
		worker.say(message, forced = "AMAS order")

/datum/amas_task/department_order/start_job(mob/living/worker)
	var/datum/computer_file/program/department_order/program = amas_order_program(target)
	if(!program || program.amas_department_name() != brain.department || SSamas.order_proposals[brain.department])
		return
	proposed = program.amas_choice(worker)
	if(!proposed)
		return
	department_name = brain.department
	SSamas.order_proposals[department_name] = src
	deadline = world.time + 30 SECONDS
	// Timed jobs apply action speed. This countdown is in station seconds.
	work_time = ceil((30 SECONDS) / max(0.01, worker.cached_multiplicative_actions_slowdown))
	program.amas_announce(worker, proposed)
	brain.log_activity("Proposed [proposed.name] for [department_name]. Waiting 30 seconds for crew.")

/datum/amas_task/department_order/can_keep_working()
	var/datum/computer_file/program/department_order/program = amas_order_program(target)
	return proposed && program && program.amas_department_name() == department_name && program.amas_can_order() && SSamas.order_proposals[department_name] == src

/datum/amas_task/department_order/still_needed()
	return proposed ? can_keep_working() : ..()

/datum/amas_task/department_order/do_job(mob/living/worker)
	if(!can_keep_working() || world.time < deadline)
		return
	var/datum/computer_file/program/department_order/program = amas_order_program(target)
	var/ordered = program.amas_order(worker, proposed)
	if(ordered)
		brain.log_activity("Ordered [ordered] for [department_name].")
		log_game("AMAS: [worker.real_name] placed a departmental order for [ordered] at [AREACOORD(target)].")
		proposed = null
	else
		brain.log_activity("Skipped [proposed.name] after rechecking the order.")

/datum/amas_task/department_order/Destroy()
	if(department_name && SSamas && SSamas.order_proposals[department_name] == src)
		SSamas.order_proposals -= department_name
	return ..()

/datum/amas_task/department_order/describe()
	if(proposed)
		return "waiting for crew before ordering [proposed.name]"
	return "checking departmental orders in [get_area_name(target, TRUE)]"

/datum/controller/subsystem/amas
	/// How long a department's order console has to sit unused before an automaton orders from it
	var/order_idle_time = 5 MINUTES

/// Only orders submitted by AMAS enter the receiving queue. The original order generates the real shipment.
/datum/supply_order/var/amas_department

/// Access the AMAS core keyed a locked crate to when it bought it with no head on duty to open it
/datum/supply_order/var/list/amas_crate_access

/datum/supply_order/generate(atom/destination)
	. = ..()
	var/obj/structure/closet/crate/crate = .
	if(istype(crate) && length(amas_crate_access))
		crate.req_access = amas_crate_access.Copy()
	if(!amas_department || !istype(crate) || !department_destination)
		return
	SSamas.pending_supply -= amas_department
	amas_note_shipped(crate)
	SSamas.receiving[WEAKREF(crate)] = new /datum/amas_receipt(crate, amas_department, department_destination)

/datum/controller/subsystem/amas
	/// Department name to order. A cancelled order falls out of the shopping list.
	var/list/pending_supply = list()
	/// Weak crate reference to receiving ticket, retained until the empty crate is staged.
	var/list/receiving = list()

/// Whether a department still waits on an order. With stale_after, a delivered crate left unpacked longer than that no longer counts.
/datum/controller/subsystem/amas/proc/awaiting_delivery(department, stale_after = 0)
	var/datum/weakref/pending = pending_supply[department]
	if(pending)
		var/datum/supply_order/order = pending.resolve()
		if(order && (order in SSshuttle.shopping_list))
			return TRUE
		pending_supply -= department
	for(var/datum/weakref/key as anything in receiving.Copy())
		var/datum/amas_receipt/receipt = receiving[key]
		if(!key.resolve())
			receiving -= key
			continue
		if(receipt.department != department)
			continue
		// A crate left unpacked in the department for a long while stops holding up new orders. One still in cargo or
		// on its way has not been delivered yet, so it still counts, however long ago it shipped.
		if(stale_after && world.time - receipt.arrived_at > stale_after && amas_in_department_area(key.resolve(), department))
			continue
		return TRUE
	return FALSE

/// Whether a thing stands in one of a department's own rooms
/proc/amas_in_department_area(atom/thing, department)
	var/area/place = get_area(thing)
	if(isnull(place))
		return FALSE
	for(var/root in amas_department_area_roots(department))
		if(istype(place, root))
			return TRUE
	return FALSE

/// Only actual items from the shipment can be put away. Store no strong references to cargo.
/datum/amas_receipt
	var/department
	var/goal
	var/list/items = list()
	var/turf/unpacked_at
	var/staging_since = 0
	var/next_report = 0
	/// When the crate came in
	var/arrived_at = 0

/datum/amas_receipt/New(obj/structure/closet/crate/crate, owner, destination)
	department = owner
	arrived_at = world.time
	goal = destination
	for(var/obj/item/item in crate)
		if(!item.anchored && !istype(item, /obj/item/paper/fluff/jobs/cargo/manifest))
			items[WEAKREF(item)] = TRUE

/// Do not merge a delivered stack with a worker's supplies, or drop the package on failed pickup.
/datum/amas_brain/proc/take_supply(obj/item/item)
	if(!isturf(item.loc) || item.anchored || item.pulledby)
		return FALSE
	if(iscyborg(body))
		return item.forceMove(body)
	if(!free_a_hand())
		supply_hold = "No free hand for [item]"
		return FALSE
	for(var/index in body.get_empty_held_indexes())
		if(body.has_hand_for_held_index(index) && body.put_in_hand(item, index))
			return TRUE
	supply_hold = "Could not pick up [item]"
	return FALSE

/// Choose storage rooms and receiving areas over work surfaces elsewhere in the department.
/proc/amas_supply_shelves(department, z_level, brig_medical = FALSE, obj/item/delivery)
	var/list/rooms
	switch(department)
		if(DEPARTMENT_ENGINEERING)
			rooms = list(/area/station/engineering/storage_shared, /area/station/engineering/main, /area/station/engineering/lobby)
		if(DEPARTMENT_MEDICAL)
			rooms = list(/area/station/medical/storage)
		if(DEPARTMENT_SERVICE)
			rooms = list(/area/station/service/janitor)
		if(DEPARTMENT_SCIENCE)
			if(!delivery)
				rooms = list(/area/station/science/robotics, /area/station/science/research, /area/station/science/lab)
			else if(istype(delivery, /obj/item/storage/part_replacer))
				rooms = list(/area/station/science/research, /area/station/science/lab)
			else
				rooms = list(/area/station/science/robotics/storage, /area/station/science/robotics)
		if(DEPARTMENT_SECURITY)
			rooms = brig_medical ? list(/area/station/security/medical) : list(/area/station/security/armory)
		else
			return list()
	var/list/shelves = list()
	var/list/department_rooms = amas_department_area_roots(department)
	for(var/area/place as anything in GLOB.areas)
		var/preferred = is_type_in_list(place, rooms)
		if(!preferred && (!delivery || !is_type_in_list(place, department_rooms) || amas_abandoned_area(place.type) || istype(place, /area/station/medical/virology) || istype(place, /area/station/security/prison)))
			continue
		for(var/turf/spot as anything in place.get_turfs_by_zlevel(z_level))
			if(!preferred && !(locate(/obj/structure/table) in spot))
				continue
			if(amas_shelf_on(spot) && !(locate(/obj/machinery) in spot) && !(locate(/obj/structure/closet) in spot))
				shelves[spot] = preferred ? (istype(place, rooms[1]) ? 0 : 1) : 2
	return shelves

/datum/amas_brain
	/// Visible in the behaviour report when there is nowhere to store or return a shipment.
	var/supply_hold
	var/next_receiving_check = 0

/datum/amas_brain/proc/supply_shelf(obj/item/item, list/reserved)
	var/list/shelves = amas_supply_shelves(department, body.z, istype(item, /obj/item/storage/backpack/duffelbag/deforest_paramedic), item)
	var/turf/best
	var/best_score = INFINITY
	for(var/turf/spot as anything in shelves)
		if(department == DEPARTMENT_SECURITY && length(amas_armory_items_on(spot)))
			continue
		if(!is_reachable(spot) || in_danger_zone(spot))
			continue
		var/count = reserved?[spot] || 0
		var/matching = FALSE
		for(var/obj/item/other in spot)
			count++
			if(other.type == item.type)
				matching = TRUE
		if(count >= AMAS_ARMORY_SHELF_SPACE)
			continue
		var/score = get_dist(body, spot) + 1000 * shelves[spot] + (matching ? -200 : (count ? 60 : 0))
		if(score < best_score)
			best = spot
			best_score = score
	return best

/// Choose a clear hallway edge just outside a department, never the doorway or delivery tile.
/proc/amas_return_square(turf/spot, mob/living/worker, cold_storage = FALSE)
	if(!istype(spot, /turf/open/floor) || !(cold_storage ? istype(get_area(spot), /area/station/medical) : istype(get_area(spot), /area/station/hallway)) || spot.is_blocked_turf() || !amas_turf_is_safe(spot, worker))
		return FALSE
	if((locate(/obj/machinery/door) in range(1, spot)) || (locate(/obj/machinery) in spot) || (locate(/obj/structure) in spot) || (locate(/mob/living) in spot) || amas_bay_marking(spot))
		return FALSE
	var/edge = FALSE
	var/open = 0
	for(var/direction in GLOB.cardinals)
		var/turf/nearby = get_step(spot, direction)
		if(isclosedturf(nearby))
			edge = TRUE
		else if(isopenturf(nearby) && !nearby.is_blocked_turf(TRUE))
			open++
	return edge && open >= 3

/datum/amas_brain/proc/return_square(obj/structure/closet/crate/crate, cold_storage = FALSE)
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/open/floor/spot in range(14, crate))
		var/dist = get_dist(spot, crate)
		if(dist >= best_dist || !amas_return_square(spot, body, cold_storage) || !is_reachable(spot) || in_danger_zone(spot))
			continue
		best = spot
		best_dist = dist
	return best

/// Receiving is a normal job just ahead of patrol. Leave unrelated roles and shared task lists alone.
/datum/amas_brain/New(mob/living/new_body, atom/new_home, datum/amas_watchdog/new_assignment, datum/job/new_job)
	. = ..()
	if(!GLOB.amas.order_wishlists[department] || (department == DEPARTMENT_SECURITY && !istype(src, /datum/amas_brain/security/warden)))
		return
	task_types = task_types.Copy()
	for(var/i in 1 to length(task_types))
		if(ispath(task_types[i], /datum/amas_task/patrol))
			task_types.Insert(i, /datum/amas_task/receive_supply)
			return
	// Departments with no patrol still need to put away delivered goods.
	task_types |= /datum/amas_task/receive_supply

/// The Warden also checks from the desk between rounds of housekeeping.
/datum/amas_brain/proc/supply_work()
	if(length(SSamas.receiving))
		var/datum/amas_task/receive_supply/receive = new(src)
		if(receive.pick_target())
			return receive
		qdel(receive)
	if(world.time >= next_order_check)
		next_order_check = world.time + AMAS_ORDER_CHECK_TIME
		var/datum/amas_task/department_order/order = new(src)
		if(order.pick_target())
			return order
		qdel(order)
	return null

/datum/amas_task/receive_supply
	name = "Receiving departmental supplies"
	continuous = TRUE
	steps_count_as_progress = TRUE
	work_time = 2 SECONDS
	var/obj/structure/closet/crate/crate
	var/datum/amas_receipt/receipt
	var/obj/item/carried
	var/returning = FALSE
	var/cold_storage = FALSE
	var/deploy_printer = FALSE

/datum/amas_task/receive_supply/claim_key()
	return crate

/datum/amas_task/receive_supply/action_key()
	return "[REF(target)]|[returning]|[REF(carried)]"

/datum/amas_task/receive_supply/describe()
	if(cold_storage)
		return "storing the blood freezer in Medical"
	if(returning)
		return "leaving an empty crate outside for Cargo"
	if(carried)
		return "putting [carried] away in [get_area_name(target, TRUE)]"
	return target == crate ? "checking the delivery in [get_area_name(crate, TRUE)]" : "collecting [target] from the delivery"

/datum/amas_task/receive_supply/pick_target()
	if(world.time < brain.next_receiving_check || !length(SSamas.receiving))
		return FALSE
	brain.supply_hold = null
	if(find_shipment())
		return TRUE
	brain.next_receiving_check = world.time + 15 SECONDS
	return FALSE

/// Prefer the mapped blood bank. A delivered freezer can become the permanent chest.
/obj/structure/closet/crate/freezer/var/amas_blood_storage = FALSE

/datum/amas_brain/proc/blood_chest(obj/structure/closet/crate/source)
	var/obj/structure/closet/crate/freezer/backup
	for(var/area/station/medical/room in GLOB.areas)
		if(istype(room, /area/station/medical/virology))
			continue
		for(var/turf/spot as anything in room.get_turfs_by_zlevel(body.z))
			for(var/obj/structure/closet/crate/freezer/chest in spot)
				if(chest == source || chest.opened || chest.pulledby || chest.locked || length(chest.contents) >= chest.storage_capacity || (locate(/mob/living) in chest))
					continue
				if(!is_reachable(chest) || in_danger_zone(chest))
					continue
				if(istype(chest, /obj/structure/closet/crate/freezer/blood))
					return chest
				if(chest.amas_blood_storage)
					backup = chest
	return backup

/datum/amas_task/receive_supply/proc/destination(obj/item/item, list/reserved)
	if(receipt.department == DEPARTMENT_MEDICAL && istype(item, /obj/item/reagent_containers/blood))
		var/obj/structure/closet/crate/freezer/chest = brain.blood_chest(crate)
		if(chest && length(chest.contents) + (reserved?[chest] || 0) < chest.storage_capacity)
			return chest
	if(receipt.department == DEPARTMENT_ENGINEERING)
		if(istype(item, /obj/item/flatpacked_machine/organics_printer))
			var/turf/site = brain.organics_printer_site()
			if(site)
				return site
		if(istype(item, /obj/item/stack/sheet/plastic_wall_panel))
			for(var/obj/machinery/rnd/production/machine as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production))
				if(machine.z == brain.body.z && amas_in_engineering(machine) && machine.is_operational && machine.materials?.silo && brain.is_reachable(machine) && !brain.in_danger_zone(machine))
					return machine
	return brain.supply_shelf(item, reserved)

/// Check the real contents before opening. If storage is full leave the crate intact.
/datum/amas_task/receive_supply/proc/can_unpack(obj/structure/closet/crate/box)
	var/list/reserved = list()
	for(var/obj/item/item in box)
		if(!(WEAKREF(item) in receipt.items))
			continue
		if(istype(item, /obj/item/scythe) && length(SSamas.vine_reports))
			continue
		if(brain.department == DEPARTMENT_SECURITY && amas_armory_category(item))
			continue
		var/atom/spot = destination(item, reserved)
		if(!spot)
			brain.supply_hold = "No storage for [item] from [box] in [brain.department]"
			if(world.time >= receipt.next_report)
				receipt.next_report = world.time + 5 MINUTES
				brain.log_activity(brain.supply_hold)
				SSamas.dispatch_radio(brain.body, "[brain.supply_hold]. Leaving it packed.", null)
			return FALSE
		reserved[spot]++
	return TRUE

/datum/amas_task/receive_supply/proc/find_shipment()
	var/list/claimed = SSamas.claimed_targets(type, brain)
	for(var/datum/weakref/key as anything in SSamas.receiving.Copy())
		var/obj/structure/closet/crate/box = key.resolve()
		if(!box)
			SSamas.receiving -= key
			continue
		var/datum/amas_receipt/ticket = SSamas.receiving[key]
		if(ticket.department != brain.department || (ticket.department == DEPARTMENT_SECURITY && !istype(brain, /datum/amas_brain/security/warden)) || claimed[box] || box.z != brain.body.z || !isturf(box.loc) || box.pulledby || box.anchored)
			continue
		if((!ticket.staging_since && !istype(get_area(box), ticket.goal)) || !brain.is_reachable(box) || brain.in_danger_zone(box))
			continue
		crate = box
		receipt = ticket
		if(ticket.staging_since && !amas_crate_empty(box))
			// Once reused, this is no longer an empty return.
			SSamas.receiving -= key
			continue
		if(!box.opened && !amas_crate_empty(box))
			if(ticket.department == DEPARTMENT_MEDICAL && istype(box, /obj/structure/closet/crate/freezer) && (locate(/obj/item/reagent_containers/blood) in box) && !brain.blood_chest(box))
				cold_storage = TRUE
				target = box
				return TRUE
			var/has_rcf = FALSE
			if(ticket.department == DEPARTMENT_ENGINEERING)
				for(var/obj/item/flatpacked_machine/pack in box)
					if(pack.type == /obj/item/flatpacked_machine)
						has_rcf = TRUE
						break
			if((ticket.department == DEPARTMENT_SECURITY && amas_is_armory_crate(box)) || has_rcf || (locate(/mob/living) in box) || !can_unpack(box))
				continue
			target = box
			return TRUE
		if(box.opened && !ticket.unpacked_at)
			ticket.unpacked_at = get_turf(box)
		if(ticket.unpacked_at)
			for(var/datum/weakref/item_key as anything in ticket.items)
				var/obj/item/item = item_key.resolve()
				if(!item || !isturf(item.loc) || item.anchored || item.pulledby)
					continue
				if(item.loc != ticket.unpacked_at && item.loc != ticket.items[item_key])
					continue
				if(ticket.department == DEPARTMENT_SECURITY && amas_armory_category(item))
					continue
				// Engineering deploys the base RCF. Store the kit's other flat packs with the supplies.
				if((ticket.department == DEPARTMENT_ENGINEERING && item.type == /obj/item/flatpacked_machine) || !brain.is_reachable(item) || brain.in_danger_zone(item))
					continue
				if(!destination(item))
					brain.supply_hold = "No free shelf for [item] in [brain.department]"
					continue
				target = item
				return TRUE
		if(amas_crate_empty(box))
			target = box
			return TRUE
	return FALSE

/datum/amas_task/receive_supply/still_needed()
	if(QDELETED(crate) || QDELETED(target) || SSamas.receiving[WEAKREF(crate)] != receipt)
		return FALSE
	if(returning)
		return brain.body.pulling == crate && (cold_storage ? (!crate.opened && (locate(/obj/item/reagent_containers/blood) in crate) && !(locate(/mob/living) in crate)) : amas_crate_empty(crate))
	if(carried)
		return !QDELETED(carried) && carried.loc == brain.body
	if(target == crate)
		return !crate.pulledby && !crate.anchored && (receipt.staging_since || istype(get_area(crate), receipt.goal))
	var/obj/item/item = target
	return isturf(item.loc) && !item.anchored && !item.pulledby && (item.loc == receipt.unpacked_at || item.loc == receipt.items[WEAKREF(item)])

/datum/amas_task/receive_supply/do_job(mob/living/worker)
	if(!still_needed() || !worker.Adjacent(get_turf(target)))
		target = null
		return
	if(returning)
		worker.stop_pulling()
		// The dragged crate normally trails one step behind the worker, two steps from the pickup tile.
		if(amas_return_square(target, worker, cold_storage) && crate.Adjacent(worker) && get_dist(crate, target) <= 2)
			crate.forceMove(target)
		if(get_turf(crate) == target)
			if(cold_storage)
				var/obj/structure/closet/crate/freezer/cold = crate
				cold.amas_blood_storage = TRUE
				cold.set_anchored(TRUE)
			SSamas.receiving -= WEAKREF(crate)
			brain.log_activity(cold_storage ? "Stored [crate] in Medical with its blood packs chilled." : "Left [crate] outside for Cargo.")
		target = null
		return
	if(carried)
		if(deploy_printer || !isturf(target))
			deliver_special(worker)
			target = null
			return
		var/turf/spot = target
		var/count = 0
		for(var/obj/item/other in spot)
			count++
		if(amas_shelf_on(spot) && count < AMAS_ARMORY_SHELF_SPACE)
			if(iscyborg(worker))
				carried.forceMove(spot)
			else
				worker.transferItemToLoc(carried, spot)
			if(carried.loc == spot)
				receipt.items -= WEAKREF(carried)
				carried.pixel_x = (count % 3 - 1) * 7
				carried.pixel_y = (count < 3 ? 4 : -4)
				brain.log_activity("Stored [carried] in [get_area_name(spot, TRUE)].")
				carried = null
				brain.next_receiving_check = 0
		target = null
		return
	if(target != crate)
		var/obj/item/item = target
		var/atom/shelf = destination(item)
		if(shelf && brain.take_supply(item))
			carried = item
			deploy_printer = istype(item, /obj/item/flatpacked_machine/organics_printer) && isturf(shelf) && !amas_shelf_on(shelf)
			target = shelf
			return
		target = null
		return
	target = null
	if(cold_storage)
		if(worker.pulling || crate.opened || !(locate(/obj/item/reagent_containers/blood) in crate) || (locate(/mob/living) in crate))
			return
		var/turf/cold_spot = brain.return_square(crate, TRUE)
		if(!cold_spot)
			brain.supply_hold = "No clear place in Medical for the blood freezer"
			return
		worker.start_pulling(crate)
		if(worker.pulling == crate)
			target = cold_spot
			returning = TRUE
		return
	if(!amas_crate_empty(crate))
		if(receipt.staging_since || crate.opened || (locate(/mob/living) in crate))
			return
		if(crate.locked)
			if(!crate.allowed(worker))
				brain.supply_hold = "No access to [crate]"
				return
			crate.togglelock(worker, silent = TRUE)
		if(can_unpack(crate) && crate.open(worker))
			receipt.unpacked_at = get_turf(crate)
			var/datum/amas_brain/security/warden/warden = brain
			if(istype(warden))
				for(var/datum/weakref/key as anything in receipt.items)
					var/obj/item/item = key.resolve()
					if(item && item.loc == receipt.unpacked_at && amas_armory_category(item))
						warden.unpacked_items[key] = item.loc
			brain.next_receiving_check = 0
		return
	if(crate.opened && ((locate(/mob/living) in crate.loc) || !crate.close(worker)))
		return
	if(!amas_crate_empty(crate) || worker.pulling || crate.anchored)
		return
	if(!receipt.staging_since)
		receipt.staging_since = world.time
	var/turf/spot = brain.return_square(crate)
	if(!spot)
		brain.supply_hold = "No clear crate pickup spot outside [brain.department]"
		return
	worker.start_pulling(crate)
	if(worker.pulling == crate)
		target = spot
		returning = TRUE

/// Use the actual kit, stock and storage limits. A failed transfer remains on the receipt.
/datum/amas_task/receive_supply/proc/deliver_special(mob/living/worker)
	var/datum/weakref/key = WEAKREF(carried)
	if(deploy_printer)
		var/datum/component/deployable/deployer = carried.GetComponent(/datum/component/deployable)
		if(!deployer || !amas_kit_site(target, brain))
			return
		deployer.deploy(carried, null, target, SOUTH)
		brain.log_activity("Deployed the organic materials printer in [get_area_name(target, TRUE)].")
	else if(istype(target, /obj/structure/closet/crate/freezer))
		var/obj/structure/closet/crate/freezer/chest = target
		if(chest.opened || chest.locked || chest.pulledby || length(chest.contents) >= chest.storage_capacity || !chest.insertion_allowed(carried))
			return
		chest.set_anchored(TRUE)
		SSamas.unsecured_blood_banks -= chest
		if(iscyborg(worker))
			chest.insert(carried)
		else
			worker.transferItemToLoc(carried, chest)
		if(carried.loc != chest)
			return
		brain.log_activity("Stocked [chest] in [get_area_name(chest, TRUE)].")
	else
		var/obj/machinery/rnd/production/machine = target
		if(!istype(machine) || !machine.is_operational || !machine.materials?.silo || !istype(carried, /obj/item/stack/sheet/plastic_wall_panel))
			return
		machine.materials.insert_item(carried)
		if(!QDELETED(carried))
			return
		brain.log_activity("Recycled wall panels into the station material supply.")
	receipt.items -= key
	carried = null
	brain.next_receiving_check = 0

/datum/amas_task/receive_supply/on_end(mob/living/worker)
	if(worker && crate && worker.pulling == crate)
		worker.stop_pulling()
	if(worker && carried && carried.loc == worker)
		if(iscyborg(worker))
			carried.forceMove(get_turf(worker))
		else
			worker.dropItemToGround(carried)
		if(isturf(carried.loc))
			receipt.items[WEAKREF(carried)] = carried.loc

/datum/amas_task/receive_supply/Destroy()
	crate = null
	receipt = null
	carried = null
	return ..()
