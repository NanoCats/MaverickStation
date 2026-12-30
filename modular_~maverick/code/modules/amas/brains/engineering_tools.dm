/**
 * What an AMAS engineer builds with, pegged to what the station can make.
 *
 * Hand tools always work: rods, sheets and floor tiles, slow but sure. Once science researches the RCD, an engineer
 * automaton prints one at the lathe (paid out of the ore silo) and works much faster. Once the silo link upgrade is
 * researched, it adds that too and stops to reload less. Once the atmos holofan is researched, it carries one and
 * puts a holofan over a breach while it works, so the room stops losing air.
 *
 * Engineering cyborgs get the same research as upgrades to their modules, with nothing to print.
 */

/// Whether the station's research has this design
/proc/amas_station_researched(design_type)
	var/datum/techweb/station_web = locate(/datum/techweb/science) in SSresearch.techwebs
	return !!station_web?.researched_designs[design_type]

/// The best tools the station can give its engineers right now
/datum/controller/subsystem/amas/proc/engineering_tool_tier()
	if(!amas_station_researched(/datum/design/rcd_loaded))
		return AMAS_TOOLS_HAND
	if(!amas_station_researched(/datum/design/rcd_upgrade/silo_link))
		return AMAS_TOOLS_RCD
	return AMAS_TOOLS_SILO_RCD

/// What the lathe charges for each piece of gear, as on the design
/proc/amas_gear_cost(gear)
	switch(gear)
		if(AMAS_TOOLS_RCD)
			return list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 30, /datum/material/glass = SHEET_MATERIAL_AMOUNT * 15)
		if(AMAS_TOOLS_SILO_RCD)
			return list(
				/datum/material/iron = SHEET_MATERIAL_AMOUNT * 1.25,
				/datum/material/glass = SHEET_MATERIAL_AMOUNT * 1.25,
				/datum/material/silver = SHEET_MATERIAL_AMOUNT * 1.25,
				/datum/material/titanium = SHEET_MATERIAL_AMOUNT * 1.25,
				/datum/material/bluespace = SHEET_MATERIAL_AMOUNT * 1.25,
			)
		if("holofan")
			return list(
				/datum/material/iron = SHEET_MATERIAL_AMOUNT * 2.5,
				/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT,
				/datum/material/gold = HALF_SHEET_MATERIAL_AMOUNT,
				/datum/material/silver = HALF_SHEET_MATERIAL_AMOUNT,
			)
	return list()

/datum/amas_brain
	/// No new RCD before this, so a lost one is not printed over and over
	var/rcd_reprint_at = 0
	/// The same for the holofan projector
	var/holofan_reprint_at = 0

/**
 * Gets the engineer the gear the station can make, printing what it lacks and paying the ore silo for it.
 * Returns the tier of tools it ends up with. Cyborgs get the station's tier with nothing to print.
 */
/datum/amas_brain/proc/gear_up_engineer()
	var/tier = SSamas.engineering_tool_tier()
	if(!ishuman(body))
		return tier
	var/obj/item/construction/rcd/rcd = locate() in body.get_all_contents()
	if(tier >= AMAS_TOOLS_RCD && isnull(rcd))
		// One that went missing soon after it was printed is not printed again straight away: someone may bring it back
		if(world.time < rcd_reprint_at)
			return AMAS_TOOLS_HAND
		if(!amas_silo_pay(amas_gear_cost(AMAS_TOOLS_RCD), "RCD for [body.real_name]", body))
			return AMAS_TOOLS_HAND
		rcd_reprint_at = world.time + AMAS_GEAR_REPRINT_WAIT
		rcd = new /obj/item/construction/rcd/loaded(body)
		stow_gear(rcd)
		log_activity("Printed an RCD at the lathe.")
	if(isnull(rcd))
		return AMAS_TOOLS_HAND
	if(tier >= AMAS_TOOLS_SILO_RCD && !(rcd.construction_upgrades & RCD_UPGRADE_SILO_LINK))
		if(!amas_silo_pay(amas_gear_cost(AMAS_TOOLS_SILO_RCD), "RCD silo link for [body.real_name]", body))
			return AMAS_TOOLS_RCD
		rcd.install_upgrade(new /obj/item/rcd_upgrade/silo_link(body), body)
		log_activity("Fitted the silo link upgrade to its RCD.")
	if(world.time >= holofan_reprint_at && amas_station_researched(/datum/design/holosignatmos) && isnull(locate(/obj/item/holosign_creator/atmos) in body.get_all_contents()))
		if(amas_silo_pay(amas_gear_cost("holofan"), "holofan projector for [body.real_name]", body))
			holofan_reprint_at = world.time + AMAS_GEAR_REPRINT_WAIT
			stow_gear(new /obj/item/holosign_creator/atmos(body))
			log_activity("Printed an atmos holofan projector at the lathe.")
	return (rcd.construction_upgrades & RCD_UPGRADE_SILO_LINK) ? AMAS_TOOLS_SILO_RCD : AMAS_TOOLS_RCD

/// Puts a piece of gear in the bag, then on the body where it goes (a trash bag on the belt), then in a hand
/datum/amas_brain/proc/stow_gear(obj/item/gear)
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton) || !automaton.equip_to_storage(gear, ITEM_SLOT_BACK, indirect_action = TRUE))
		if(!body.equip_to_appropriate_slot(gear, indirect_action = TRUE) && !body.put_in_hands(gear))
			gear.forceMove(body.drop_location())

/// Whether the engineer can put up a holofan: a cyborg once the station researched it, an automaton carrying one
/datum/amas_brain/proc/has_holofan()
	if(!ishuman(body))
		return amas_station_researched(/datum/design/holosignatmos)
	return !isnull(locate(/obj/item/holosign_creator/atmos) in body.get_all_contents())

/// How long a hull job takes with these tools
/proc/amas_hull_work_time(fault, tier)
	switch(fault)
		if(AMAS_HULL_FLOOR)
			return tier == AMAS_TOOLS_HAND ? 6 SECONDS : 2 SECONDS
		if(AMAS_HULL_WALL)
			if(tier == AMAS_TOOLS_HAND)
				return 12 SECONDS
			return tier == AMAS_TOOLS_SILO_RCD ? 3 SECONDS : 4 SECONDS
		if(AMAS_HULL_WINDOW)
			if(tier == AMAS_TOOLS_HAND)
				return 8 SECONDS
			return tier == AMAS_TOOLS_SILO_RCD ? 3 SECONDS : 4 SECONDS
		if(AMAS_HULL_TILE)
			return tier == AMAS_TOOLS_HAND ? 2 SECONDS : 1 SECONDS
		if(AMAS_HULL_DIR_WINDOW)
			return tier == AMAS_TOOLS_HAND ? 4 SECONDS : 2 SECONDS
	return 2 SECONDS
