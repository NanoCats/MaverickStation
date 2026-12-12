/// Watches how many arrived orders sit in the cargo bay with nobody sending them on
/datum/amas_watchdog/logistics
	name = "Logistics"
	dispatch_job = /datum/job/cargo_technician
	dispatch_automaton_brain = /datum/amas_brain/cargo
	/// Waiting orders the bay can hold before it counts as backed up
	var/allowed_waiting = 2

/datum/amas_watchdog/logistics/measure()
	var/waiting = 0
	for(var/obj/structure/closet/crate/crate as anything in GLOB.mule_auto_delivery_crates)
		if(crate.opened || !isturf(crate.loc) || !is_station_level(crate.z) || !mule_in_pickup_area(crate))
			continue
		var/datum/component/mule_auto_delivery/tag = crate.GetComponent(/datum/component/mule_auto_delivery)
		if(tag && !tag.enabled && (!tag.needs_manifest || tag.has_manifest()))
			waiting++
	for(var/obj/item/storage/lockbox/order/order_case as anything in GLOB.amas_private_orders)
		if(isturf(order_case.loc) && is_station_level(order_case.z) && mule_in_pickup_area(order_case) && !istype(get_area(order_case), /area/station/cargo/lobby))
			waiting++
	status_text = "[waiting] order\s waiting in the cargo bay, [allowed_waiting] allowed"
	// 100% up to the allowance, 50% at twice the allowance
	return allowed_waiting / max(waiting, allowed_waiting)
