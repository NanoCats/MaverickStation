/**
 * The behaviour debugger: what a unit knows and why it does what it does, for the control panel and the
 * Export Behaviour Report button. Each kind of unit adds what matters for its own job.
 *
 * Every line is a list of label and text. Nothing here changes the unit.
 */
/datum/amas_brain/proc/debug_lines()
	var/list/lines = list()
	if(supply_hold)
		lines += list(list("Supplies", supply_hold))
	if(last_route_failure)
		lines += list(list("Last failed route", last_route_failure))
	if(last_progress_at)
		lines += list(list("Progress", "[progress_count] times, last [DisplayTimeText(world.time - last_progress_at, 1)] ago: [last_progress_text]"))
	else
		lines += list(list("Progress", watch_progress ? "None yet" : "Not watched for this job"))
	if(stall_stage || last_stall_text)
		lines += list(list("Stuck", "Stage [stall_stage] of [AMAS_STALL_REPORT]. Last time: [last_stall_text || "none"]"))
	if(current_task)
		lines += list(list("Task held for", DisplayTimeText(world.time - task_started_at, 1)))
		var/turf/spot = current_task.interaction_spot(current_task.target)
		if(spot)
			lines += list(list("Works from", "[spot.x], [spot.y], [spot.z]"))
	if(world.time < danger_until)
		lines += list(list("Keeping away", "[danger_text] ([danger_reason]), for [DisplayTimeText(danger_until - world.time, 1)] more"))
	if(hold_reason)
		lines += list(list("On hold", hold_reason))
	if(world.time < stranded_until)
		lines += list(list("Cut off", "For [DisplayTimeText(stranded_until - world.time, 1)] more"))
	var/tolerance = current_hazard_tolerance()
	var/tolerates = list()
	if(tolerance & AMAS_HAZARD_HOSTILES)
		tolerates += "hostile creatures"
	if(tolerance & AMAS_HAZARD_WILDLIFE)
		tolerates += "idle wildlife"
	if(tolerance & AMAS_HAZARD_FIRE)
		tolerates += "fire"
	if((tolerance & AMAS_HAZARD_HEAT) || iscyborg(body))
		tolerates += "heat"
	var/urgency = medical_urgency()
	var/why = urgency == AMAS_URGENCY_CRITICAL ? " (patient in critical condition)" : (urgency == AMAS_URGENCY_REVIVABLE ? " (patient can still be revived)" : "")
	lines += list(list("Works through", "[length(tolerates) ? english_list(tolerates) : "nothing dangerous"][why]"))
	var/list/driven = list()
	for(var/key in driven_off)
		var/list/entry = driven_off[key]
		if(world.time <= entry[2] + AMAS_HAZARD_MEMORY)
			driven += "[entry[1]]x, [DisplayTimeText(world.time - entry[2], 1)] ago"
	if(length(driven))
		lines += list(list("Driven off work", jointext(driven, "; ")))
	var/list/reports = list()
	for(var/datum/amas_hazard_report/report as anything in SSamas.hazard_reports)
		reports += report.describe()
	if(length(reports))
		lines += list(list("Creature reports", jointext(reports, "; ")))
	lines += list(list("Shift tally", "[tasks_taken] tasks taken, [jobs_done] jobs worked, [give_ups_total] targets given up, [tasks_abandoned_total] tasks abandoned"))
	var/list/spent = list()
	for(var/noun in silo_spending)
		var/list/entry = silo_spending[noun]
		spent += "[noun]: [entry[1]]x, [round(entry[2], 0.01)] sheets"
	if(length(spent))
		lines += list(list("Silo spending", jointext(spent, "; ")))
	return lines

/datum/amas_brain/engineering/debug_lines()
	. = ..()
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(!QDELETED(crystal))
		var/list/aimed = amas_aimed_emitters(crystal)
		var/ready = 0
		var/running = 0
		for(var/obj/machinery/power/emitter/emitter as anything in aimed)
			if(emitter.anchored && emitter.welded)
				ready++
				if(emitter.active)
					running++
		. += list(list("Emitters", "[length(aimed)] aimed, [ready] welded in place, [running] switched on"))
		if(running)
			var/remaining = SSamas.engine_ramped_at + AMAS_ENGINE_RAMP_DELAY - world.time
			. += list(list("Ramp safety", remaining > 0 ? "Settling for [DisplayTimeText(remaining)]" : (amas_engine_ramp_hold(crystal) || "Within limits")))
	for(var/area/chamber as anything in GLOB.amas.emitter_rooms)
		var/datum/amas_emitter_room/room = GLOB.amas.emitter_rooms[chamber]
		. += list(list("Emitter room", "[get_area_name(chamber, TRUE)]: [room.describe()]"))
	if(length(SSamas.engine_layout))
		. += list(list("Emitter layout", "Worked out [DisplayTimeText(world.time - SSamas.engine_layout_at, 1)] ago, best first: [jointext(SSamas.engine_layout, "; ")]"))
	. += list(list("Blast zones", "[length(SSamas.blast_zones)] remembered"))
	if(SSamas.engine_workspace_unknown_at)
		. += list(list("Engine", "[AMAS_REASON_WORKSPACE_UNIDENTIFIED], found [DisplayTimeText(world.time - SSamas.engine_workspace_unknown_at, 1)] ago. Startup waits for an emitter room or an emitter aimed at the crystal."))

/datum/amas_brain/mining/debug_lines()
	. = ..()
	. += list(list("Trips", "[trips_done] done, last back because: [last_return_reason || "not back yet"]"))
	. += list(list("Ore handed in", "[ore_delivered], [mining_points] mining points"))
	for(var/z_key in SSamas.mining_frontiers)
		var/datum/amas_mining_frontier/frontier = SSamas.mining_frontiers[z_key]
		. += list(list("Frontier (level [z_key])", "[length(frontier.rocks)] rocks in reach (limit [frontier.step_limit] steps, [length(frontier.reach)]/[frontier.tile_limit] tiles), [frontier.dug] dug, [frontier.capped ? "search capped" : "fully searched"], built [DisplayTimeText(world.time - frontier.built_at, 1)] ago"))

/**
 * One unit's whole behaviour report, as plain text: status, debugger lines, task list and recent log.
 */
/datum/amas_brain/proc/behaviour_report()
	var/list/out = list()
	var/turf/here = get_turf(body)
	out += "=== [body.real_name] ([iscyborg(body) ? "cyborg" : "automaton"], [name]) ==="
	out += "At [here ? "[get_area_name(here, TRUE)] ([here.x], [here.y], [here.z])" : "nowhere"], round time [round_timestamp()]"
	out += "Doing: [doing_now()]"
	out += "Why: [get_reason()]"
	out += ""
	out += "-- Status --"
	out += status_report_text()
	out += ""
	out += "-- Debugger --"
	for(var/list/line as anything in debug_lines())
		out += "[line[1]]: [line[2]]"
	out += "Unreachable targets: [length(unreachable)], left alone for now: [length(skip_until)], gave up [recent_give_ups()] times in the last 30 seconds"
	out += ""
	out += "-- Recent log --"
	out += activity_log
	return jointext(out, "\n")

/// Writes a behaviour report to the round's log folder and offers it to an admin to save
/proc/amas_export_behaviour_report(client/user, list/brains)
	if(!user || !length(brains))
		return
	var/list/parts = list("AMAS behaviour report, round [GLOB.round_id || "local"], [length(brains)] [length(brains) == 1 ? "unit" : "units"]", "")
	for(var/datum/amas_brain/brain as anything in brains)
		if(QDELETED(brain) || QDELETED(brain.body))
			continue
		parts += brain.behaviour_report()
		parts += ""
	var/datum/amas_brain/first = brains[1]
	var/name_part = length(brains) == 1 && !QDELETED(first?.body) ? replacetext(LOWER_TEXT(first.body.real_name), " ", "_") : "all_units"
	var/file_name = "amas_behaviour_[name_part]_[world.time].txt"
	var/file_path = "[GLOB.log_directory]/amas_reports/[file_name]"
	text2file(jointext(parts, "\n"), file_path)
	user << ftp(file(file_path), file_name)
	to_chat(user, span_notice("AMAS behaviour report saved. A copy also stays in the round's log folder as [file_path]."))
