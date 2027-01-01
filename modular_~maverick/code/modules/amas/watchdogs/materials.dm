/// Watches the station's ore silo: whether it holds enough of each kind of material, and how much came in lately
/datum/amas_watchdog/materials
	name = "Materials"
	dispatch_job = /datum/job/shaft_miner
	dispatch_unit_model = /mob/living/silicon/robot/model/miner
	dispatch_brain = /datum/amas_brain/mining
	dispatch_automaton_brain = /datum/amas_brain/mining
	/// Only deposits newer than this count toward the target
	var/window = 20 MINUTES
	/// Sheets per window the station wants with nobody aboard
	var/base_target_sheets = 50
	/// Extra sheets per window for each living player
	var/sheets_per_player = 15
	/// Silo total from the last measurement, to find what came in since then
	var/last_silo_total
	/// Deposits seen inside the window, as list(world.time, sheets) pairs
	var/list/deposits = list()
	roundstart_bodies = 2
	max_bodies = 2

/datum/amas_watchdog/materials/measure()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(silo))
		status_text = "No station ore silo"
		return 0

	// Polling the total catches every way materials reach the silo. Withdrawals made at the same time hide some inflow, which is fine for a rough measure.
	var/silo_total = silo.materials.total_amount()
	if(!isnull(last_silo_total) && silo_total > last_silo_total)
		deposits += list(list(world.time, (silo_total - last_silo_total) / SHEET_MATERIAL_AMOUNT))
	last_silo_total = silo_total

	var/sheets_in_window = 0
	for(var/list/deposit as anything in deposits.Copy())
		if(world.time - deposit[1] > window)
			deposits -= list(deposit)
			continue
		sheets_in_window += deposit[2]

	var/target = base_target_sheets + sheets_per_player * living_player_count()
	// What the silo holds counts by kind, not by the pile. Snapshot 189: 200 sheets of iron and sand read as fully
	// stocked while science had no silver and no plasma. A full silo of everything needs nobody digging.
	var/list/shortfall = amas_silo_shortfall()
	var/list/wants = amas_vent_material_wants()
	var/total_weight = 0
	var/missing = 0
	var/list/short_names = list()
	for(var/material_type in wants)
		var/weight = (material_type == /datum/material/iron || material_type == /datum/material/glass) ? 3 : 1
		total_weight += weight
		var/short = shortfall[material_type] || 0
		missing += weight * short
		if(short >= 0.5)
			var/datum/material/mat = material_type
			short_names += LOWER_TEXT(initial(mat.name))
	var/stock = total_weight ? 1 - missing / total_weight : 1
	status_text = "[round(sheets_in_window)] of [target] sheets in the last [DisplayTimeText(window)]"
	if(length(short_names))
		status_text += ", short of [english_list(short_names)]"
	return min(stock, 1)

/**
 * Miners knocked out of action on lavaland do not dig, so AMAS sends more, up to a couple over the usual crew.
 * Snapshot 81: a legion wore down the mining cyborgs one by one and nobody came to help.
 */
/datum/amas_watchdog/materials/has_room()
	return staffed_count() < max_bodies + min(miners_down(), AMAS_MINER_REINFORCEMENTS)

/// How many of our miners are out of action on a mining level
/datum/amas_watchdog/materials/proc/miners_down()
	. = 0
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.assignment != src || QDELETED(brain.body) || !is_mining_level(brain.body.z))
			continue
		// A dead one already frees its place, so count only the ones still counted as working
		if(brain.body.stat != DEAD && (!brain.can_work() || brain.body.health < brain.body.maxHealth * AMAS_RETREAT_HEALTH))
			.++
