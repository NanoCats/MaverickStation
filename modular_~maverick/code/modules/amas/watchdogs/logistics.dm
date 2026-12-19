/// Watches how many arrived orders sit in the cargo bay with nobody loading them onto a MULEbot
/datum/amas_watchdog/logistics
	name = "Logistics"
	dispatch_job = /datum/job/cargo_technician
	dispatch_automaton_brain = /datum/amas_brain/cargo
	dispatch_unit_model = /mob/living/silicon/robot/model/cargo
	dispatch_brain = /datum/amas_brain/cargo/unit
	/// Waiting orders the bay can hold before it counts as backed up
	var/allowed_waiting = 2

/datum/amas_watchdog/logistics/measure()
	var/waiting = 0
	// Crates only count when there is a MULE to load them onto
	var/has_mule = FALSE
	for(var/mob/living/basic/bot/mulebot/custom/mule in GLOB.bots_list)
		if(is_station_level(mule.z) && mule.stat != DEAD)
			has_mule = TRUE
			break
	for(var/z_level in (has_mule ? SSmapping.levels_by_trait(ZTRAIT_STATION) : list()))
		for(var/obj/structure/closet/crate/crate as anything in amas_cargo_bay_crates(z_level))
			if(amas_crate_needs_delivery(crate))
				waiting++
	for(var/obj/item/storage/lockbox/order/order_case as anything in GLOB.amas_private_orders)
		if(isturf(order_case.loc) && is_station_level(order_case.z) && amas_in_cargo_bay(order_case))
			waiting++
	status_text = "[waiting] order\s waiting in the cargo bay, [allowed_waiting] allowed"
	// 100% up to the allowance, 50% at twice the allowance
	return allowed_waiting / max(waiting, allowed_waiting)
