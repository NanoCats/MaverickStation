/**
 * Watches hydroponics: ripe, dead or neglected trays, and a kitchen short of its staples while a cook is aboard.
 * Sends a botanist when either goes on too long.
 */
/datum/amas_watchdog/botany
	name = "Hydroponics"
	dispatch_job = /datum/job/botanist
	dispatch_automaton_brain = /datum/amas_brain/botany
	grace_period = 5 MINUTES
	warmup = 15 MINUTES

/datum/amas_watchdog/botany/measure()
	var/list/trays = amas_farm_trays()
	if(!length(trays))
		status_text = "No hydroponics trays"
		return 1
	var/waiting = 0
	for(var/obj/machinery/hydroponics/tray as anything in trays)
		if(amas_tray_harvestable(tray) || amas_tray_dead(tray) || amas_tray_needs_tending(tray))
			waiting++
	var/short = 0
	if(amas_station_has_cook())
		var/list/stock = amas_kitchen_stock(GLOB.amas_kitchen_staples)
		for(var/crop in GLOB.amas_kitchen_staples)
			if(stock[crop] < GLOB.amas_kitchen_staples[crop] / 2)
				short++
	var/list/parts = list()
	parts += waiting ? "[waiting] [waiting == 1 ? "tray needs" : "trays need"] work" : "Trays looked after"
	if(short)
		parts += "the kitchen is low on [short] [short == 1 ? "staple" : "staples"]"
	status_text = jointext(parts, ", ")
	if(waiting > 2 || short >= 3)
		return 0
	return 1
