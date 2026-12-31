/**
 * The power soak: the supermatter blows on a staffed station with nobody playing, and AMAS engineers have to notice
 * the station drawing more than it makes and build generation back up: better glass on the solar panels they have,
 * new panels on the arrays, and wind turbines where the map is a planet with air.
 *
 * It only exists in a build made with -DAMAS_SOAK -DAMAS_SOAK_POWER, so CI never runs it. Run it with
 * AMAS_SOAK_EXTRA="-DAMAS_SOAK_POWER" tools/maverick/amas_soak.sh <map> <minutes>, or push to a project/soak/ branch
 * (see .github/workflows/maverick_amas_soak.yml). It writes what it saw to data/amas_soak.txt and data/amas_soak.json.
 *
 * It measures results, not intentions: what the station's generators make against what its rooms draw, and how many
 * rooms keep mains power. The main SMES running flat is fine; the station has recovered once generation covers demand.
 */
#if defined(AMAS_SOAK) && defined(AMAS_SOAK_POWER)

#ifndef AMAS_SOAK_MINUTES
#define AMAS_SOAK_MINUTES 45
#endif
#ifndef AMAS_SOAK_DELAM_AT
/// When the supermatter blows, in minutes into the soak
#define AMAS_SOAK_DELAM_AT 12
#endif
/// The latest minute the soak waits for a running engine before it blows whatever is there
#define AMAS_SOAK_DELAM_LATEST 30
/// How often the soak writes a line about the station's power
#define AMAS_POWER_SOAK_SAMPLE (150 SECONDS)
/// How long after the blast engineers have to add some generation before the soak fails
#define AMAS_POWER_SOAK_FIRST_GAIN (12 MINUTES)

/datum/unit_test/amas_power_soak
	test_flags = UNIT_TEST_FOCUS
	priority = TEST_LONGER

/// What the station can make and store at one moment
/datum/amas_power_sample
	/// What every panel on a working console could make in full sun, plus every outdoor turbine, in watts
	var/capacity = 0
	/// What the solar consoles reported making last tick, in watts
	var/solar_output = 0
	var/panels = 0
	/// How many panels have each glass tier, as "tier" = count
	var/list/tiers = list()
	var/turbines = 0
	/// Emergency generators running
	var/generators = 0
	/// Grid SMES charge as a share of their capacity, from 0 to 1
	var/smes_share = 0
	var/apcs_on_mains = 0
	var/apcs_total = 0
	/// What the station's generators made and its rooms drew, in watts
	var/generation = 0
	var/demand = 0

/datum/amas_power_sample/New()
	generation = amas_station_generation()
	demand = amas_station_demand()
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(!is_station_level(console.z) || (console.machine_stat & BROKEN))
			continue
		solar_output += console.lastgen
	for(var/obj/machinery/power/solar/panel as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar))
		if(!is_station_level(panel.z) || (panel.machine_stat & BROKEN) || isnull(panel.control))
			continue
		panels++
		tiers["[panel.power_tier]"] += 1
		capacity += 2500 * panel.power_tier
	for(var/obj/machinery/power/colony_wind_turbine/turbine as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/colony_wind_turbine))
		if(!is_station_level(turbine.z) || isnull(turbine.powernet))
			continue
		var/area/turbine_area = get_area(turbine)
		if(!turbine_area.outdoors)
			continue
		turbines++
		capacity += turbine.regular_power_production
	for(var/obj/machinery/power/port_gen/generator as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/port_gen))
		if(is_station_level(generator.z) && generator.active)
			generators++
	var/charge = 0
	var/most = 0
	for(var/obj/machinery/power/smes/smes as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/smes))
		if(!is_station_level(smes.z) || (smes.machine_stat & BROKEN) || !amas_smes_feeds_grid(smes))
			continue
		for(var/obj/item/stock_parts/power_store/power_cell in smes.component_parts)
			charge += power_cell.charge()
			most += power_cell.max_charge()
	smes_share = most ? charge / most : 0
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(!is_station_level(apc.z) || (apc.machine_stat & BROKEN))
			continue
		apcs_total++
		if(apc.main_status == APC_HAS_POWER)
			apcs_on_mains++

/datum/amas_power_sample/proc/describe()
	var/list/tier_parts = list()
	for(var/tier in tiers)
		tier_parts += "[tiers[tier]]x tier [tier]"
	return "making [display_power(generation)] against [display_power(demand)] drawn, [apcs_on_mains] of [apcs_total] rooms on mains, grid SMES [round(smes_share * 100)]%. Capacity [display_power(capacity)], [panels] panels ([jointext(tier_parts, ", ")]), [turbines] turbines, [generators] emergency generators running. Engineers read [display_power(SSamas.station_generation)] on average[SSamas.power_recovery ? ", building generation: [SSamas.power_recovery_reason]" : ""]"

/// Whether the station's generators cover what its rooms draw
/datum/amas_power_sample/proc/covered()
	return generation >= demand

/datum/unit_test/amas_power_soak/Run()
	SSamas.note_blueprints()
	SSamas.roundstart_staffing()
	SSamas.start_interaction_log()
	var/runtimes_at_start = GLOB.total_runtimes
	var/started = world.time
	var/ends = started + AMAS_SOAK_MINUTES MINUTES
	var/delam_at = started + AMAS_SOAK_DELAM_AT MINUTES
	var/silo_at_start = amas_power_soak_silo_text()
	var/list/lines = list()
	var/list/watches = list()
	var/list/all_watches = list()
	// What the engineers spent their time on after the blast, in looks, by task name
	var/list/engineer_work = list()
	var/datum/amas_power_sample/at_delam
	var/delamed_at = 0
	var/first_gain_at = 0
	var/peak_capacity = 0
	// After the blast: looks where generation covered demand, and the share of rooms on mains, summed over looks
	var/looks_after = 0
	var/looks_covered = 0
	var/rooms_share_sum = 0
	/// When generation last started covering demand for good, or 0 while it does not
	var/covered_since = 0
	var/next_line = started
	var/chamber_whole_at = 0
	var/new_engine_at = 0
	var/new_engine_running_at = 0
	var/next_look = started
	while(world.time < ends)
		sleep(5 SECONDS)
		var/elapsed = world.time - started
		// Blow the engine once it is running, from the set minute on, so the soak tests losing a working engine; give up
		// waiting at the latest minute and blow whatever is there
		var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
		if(!delamed_at && world.time >= delam_at && QDELETED(crystal))
			for(var/obj/machinery/power/supermatter_crystal/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal))
				if(is_station_level(candidate.z))
					crystal = candidate
					break
		if(!delamed_at && world.time >= delam_at && ((!QDELETED(crystal) && crystal.internal_energy > 0) || world.time >= started + AMAS_SOAK_DELAM_LATEST MINUTES))
			at_delam = new
			peak_capacity = at_delam.capacity
			delamed_at = elapsed
			if(QDELETED(crystal))
				lines += "[DisplayTimeText(elapsed)]: no supermatter on the station to blow"
			else
				lines += "[DisplayTimeText(elapsed)]: supermatter at [AREACOORD(crystal)] blows ([crystal.internal_energy > 0 ? "running" : "never started"]). Before: [at_delam.describe()]"
				var/datum/sm_delam/explosive/delam = new
				delam.delaminate(crystal)
		if(world.time >= next_look)
			next_look = world.time + 30 SECONDS
			for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
				if(QDELETED(brain.body))
					continue
				var/datum/amas_soak_watch/watch = watches[brain]
				if(isnull(watch))
					watch = new(brain)
					watches[brain] = watch
					all_watches[watch] = WEAKREF(brain)
				watch.look(brain, elapsed)
				if(delamed_at && istype(brain, /datum/amas_brain/engineering))
					var/task_name = brain.current_task ? brain.current_task.name : "Standing by"
					engineer_work[task_name] += 1
			if(delamed_at)
				var/datum/amas_power_sample/now = new
				looks_after++
				rooms_share_sum += now.apcs_total ? now.apcs_on_mains / now.apcs_total : 1
				if(now.covered())
					looks_covered++
					if(!covered_since)
						covered_since = elapsed
				else
					covered_since = 0
				if(now.capacity > peak_capacity)
					peak_capacity = now.capacity
					if(!first_gain_at && now.capacity > at_delam.capacity)
						first_gain_at = elapsed
						lines += "[DisplayTimeText(elapsed)]: first new generation, [DisplayTimeText(elapsed - delamed_at)] after the blast"
		// The chamber and the new crystal after the blast
		if(delamed_at)
			var/obj/machinery/power/supermatter_crystal/engine_now = GLOB.main_supermatter_engine
			if(!chamber_whole_at && elapsed - delamed_at >= 2 MINUTES && !length(amas_engine_rebuild_blockers()))
				chamber_whole_at = elapsed
				lines += "[DisplayTimeText(elapsed)]: supermatter chamber whole again, [DisplayTimeText(elapsed - delamed_at)] after the blast"
			if(!new_engine_at && !QDELETED(engine_now))
				new_engine_at = elapsed
				lines += "[DisplayTimeText(elapsed)]: new [engine_now.name] set in the chamber, [DisplayTimeText(elapsed - delamed_at)] after the blast"
			if(new_engine_at && !new_engine_running_at && !QDELETED(engine_now) && engine_now.internal_energy > 0)
				new_engine_running_at = elapsed
				lines += "[DisplayTimeText(elapsed)]: new engine running, [DisplayTimeText(elapsed - delamed_at)] after the blast"
		if(world.time >= next_line)
			next_line = world.time + AMAS_POWER_SOAK_SAMPLE
			var/datum/amas_power_sample/line_sample = new
			lines += "[DisplayTimeText(elapsed)]: [line_sample.describe()]"
			if(delamed_at && !chamber_whole_at)
				lines += "    chamber still needs: [english_list(amas_engine_rebuild_blockers(), nothing_text = "nothing")]"
	var/elapsed = world.time - started
	var/datum/amas_power_sample/at_end = new
	var/list/report_lines = list("AMAS power soak on [SSmapping.current_map.map_name], [AMAS_SOAK_MINUTES] minutes, supermatter blows at [AMAS_SOAK_DELAM_AT]")
	report_lines += "Runtimes during the soak: [GLOB.total_runtimes - runtimes_at_start]"
	report_lines += lines
	report_lines += "Ore silo: [silo_at_start] at the start, [amas_power_soak_silo_text()] at the end"
	var/list/order_parts = list()
	for(var/order_name in SSamas.power_orders)
		order_parts += "[SSamas.power_orders[order_name]]x [order_name]"
	report_lines += "Crates the AMAS core ordered for power work: [length(order_parts) ? jointext(order_parts, ", ") : "none"]"
	var/list/blocker_parts = list()
	for(var/reason in SSamas.power_order_blockers)
		blocker_parts += "[reason] ([SSamas.power_order_blockers[reason]]x)"
	if(length(blocker_parts))
		report_lines += "Orders that could not go out: [jointext(blocker_parts, "; ")]"
	var/list/miss_parts = list()
	for(var/miss in SSamas.power_search_misses)
		miss_parts += "[miss] ([SSamas.power_search_misses[miss]]x)"
	if(length(miss_parts))
		report_lines += "Sites where power jobs found no work: [jointext(miss_parts, "; ")]"
	if(at_delam)
		report_lines += "At the blast: [at_delam.describe()]"
	report_lines += "At the end: [at_end.describe()]"
	var/list/rebuilt_parts = list()
	for(var/kind in SSamas.machines_rebuilt)
		rebuilt_parts += "[SSamas.machines_rebuilt[kind]]x [kind]"
	report_lines += "Machines rebuilt after the blast: [length(rebuilt_parts) ? jointext(rebuilt_parts, ", ") : "none"]"
	var/list/held_parts = list()
	for(var/datum/amas_lost_machine/record as anything in SSamas.lost_machines())
		if(isnull(record.held_reason))
			record.ready()
		held_parts["[record.name] at ([record.spot.x],[record.spot.y]) ([record.held_reason || "ready, nobody took it"])"] += 1
	if(length(held_parts))
		var/list/held_text = list()
		for(var/held in held_parts)
			held_text += "[held_parts[held]]x [held]"
		report_lines += "Machines still lost at the end: [jointext(held_text, "; ")]"
	report_lines += "Supermatter chamber at the end: [length(amas_engine_rebuild_blockers()) ? "still needs [english_list(amas_engine_rebuild_blockers())]" : "whole"]. Shards ordered [SSamas.shards_ordered], set [SSamas.shards_placed][SSamas.shard_order_blocker ? ", last order stopped: [SSamas.shard_order_blocker]" : ""]"
	var/list/hull_left = amas_engine_hull_left()
	if(length(hull_left))
		report_lines += "Chamber hull still missing: [jointext(hull_left, "; ")]"
	var/obj/machinery/power/supermatter_crystal/engine_end = GLOB.main_supermatter_engine
	report_lines += "NEW ENGINE: [new_engine_running_at ? "running, [DisplayTimeText(new_engine_running_at - delamed_at)] after the blast" : (new_engine_at ? "set but not running" : "none")][QDELETED(engine_end) ? "" : " ([engine_end.name], [round(engine_end.internal_energy)] MeV, damage [round(engine_end.damage)])"]"
	var/list/work_parts = list()
	for(var/task_name in engineer_work)
		work_parts += "[task_name] [engineer_work[task_name]]"
	report_lines += "Engineer looks after the blast, by job: [jointext(work_parts, ", ")]"
	var/stuck_units = 0
	var/list/unit_report = list()
	for(var/datum/amas_soak_watch/watch as anything in all_watches)
		var/datum/weakref/brain_ref = all_watches[watch]
		var/datum/amas_brain/brain = brain_ref?.resolve()
		var/list/notes = watch.finish(brain)
		if(length(notes))
			stuck_units++
		if(!istype(brain, /datum/amas_brain/engineering) && !length(notes))
			continue
		unit_report[watch.name] = watch.as_list(brain)
		report_lines += watch.summary(brain)
		for(var/note in notes)
			report_lines += "    STUCK [note]"
	var/gained = at_delam ? at_end.capacity - at_delam.capacity : 0
	report_lines += "Generation added after the blast: [display_power(gained)] of capacity[first_gain_at ? ", first [DisplayTimeText(first_gain_at - delamed_at)] after it" : ""]. Units stuck at least once: [stuck_units] of [length(all_watches)]"
	var/recovered = covered_since && at_end.covered()
	report_lines += "RECOVERED: [recovered ? "yes, generation has covered demand since [DisplayTimeText(covered_since - delamed_at)] after the blast" : "no, generation is short of demand at the end"]. After the blast, generation covered demand in [looks_after ? round(looks_covered * 100 / looks_after) : 0]% of looks, and on average [looks_after ? round(rooms_share_sum * 100 / looks_after) : 0]% of rooms were on mains"
	rustg_file_write(json_encode(list(
		"recovered" = recovered,
		"recovered_after_seconds" = recovered ? (covered_since - delamed_at) / 10 : -1,
		"generation_at_end" = at_end.generation,
		"demand_at_end" = at_end.demand,
		"capacity_at_delam" = at_delam?.capacity,
		"capacity_at_end" = at_end.capacity,
		"first_gain_seconds" = first_gain_at ? (first_gain_at - delamed_at) / 10 : -1,
		"smes_share_at_end" = at_end.smes_share,
		"apcs_on_mains_at_end" = at_end.apcs_on_mains,
		"engineer_work" = engineer_work,
		"chamber_whole_seconds" = chamber_whole_at ? (chamber_whole_at - delamed_at) / 10 : -1,
		"new_engine_running_seconds" = new_engine_running_at ? (new_engine_running_at - delamed_at) / 10 : -1,
		"machines_rebuilt" = SSamas.machines_rebuilt,
		"units" = unit_report,
	)), "data/amas_soak.json")
	rustg_file_write(jointext(report_lines, "\n"), "data/amas_soak.txt")
	for(var/line in report_lines)
		log_world(line)
	if(!delamed_at || isnull(at_delam))
		TEST_FAIL("The supermatter never blew. See data/amas_soak.txt.")
		return
	if(!first_gain_at || first_gain_at - delamed_at > AMAS_POWER_SOAK_FIRST_GAIN)
		TEST_FAIL("Engineers added no generation within [DisplayTimeText(AMAS_POWER_SOAK_FIRST_GAIN)] of the blast. See data/amas_soak.txt.")
	if(stuck_units)
		TEST_FAIL("[stuck_units] AMAS units got stuck during the power soak. See data/amas_soak.txt.")

/// The silo stock that power work spends, in sheets
/proc/amas_power_soak_silo_text()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return "no silo"
	var/list/parts = list()
	for(var/mat_type in list(/datum/material/iron, /datum/material/glass, /datum/material/plasma, /datum/material/titanium, /datum/material/gold))
		var/datum/material/mat = SSmaterials.get_material(mat_type)
		parts += "[round(silo.materials.get_material_amount(mat) / SHEET_MATERIAL_AMOUNT)] [LOWER_TEXT(mat.name)]"
	return jointext(parts, ", ")

#undef AMAS_POWER_SOAK_SAMPLE
#undef AMAS_POWER_SOAK_FIRST_GAIN
#undef AMAS_SOAK_DELAM_AT
#undef AMAS_SOAK_DELAM_LATEST
#undef AMAS_SOAK_MINUTES
#endif
