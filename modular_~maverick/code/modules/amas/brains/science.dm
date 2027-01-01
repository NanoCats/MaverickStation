/// How often the science units look over the station's machines for ones worth upgrading
#define AMAS_UPGRADE_SURVEY_WAIT (2 MINUTES)
/// The most parts a science unit prints in one visit to a lathe
#define AMAS_UPGRADE_PRINT_MAX 12

/**
 * The science cyborg: keeps the station's machines on the best parts research has unlocked.
 *
 * When research unlocks a better tier of stock parts, it prints them at a lathe, paid for by the silo, and goes round
 * the station's machines swapping them in with its rapid part exchange device, the way a scientist does an upgrade
 * round. The old parts it takes out go back into the silo at its next lathe visit.
 */
/datum/amas_brain/science
	name = "Science unit"
	department = DEPARTMENT_SCIENCE
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/defuse_anomaly,
		/datum/amas_task/department_autolathe,
		/datum/amas_task/scan_machine,
		/datum/amas_task/upgrade_machine,
		/datum/amas_task/patrol,
	)

/// The part exchanger this body upgrades machines with
/datum/amas_brain/proc/part_replacer()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return locate(/obj/item/storage/part_replacer) in unit.model?.modules
	var/list/carried = body.get_all_contents()
	return (locate(/obj/item/storage/part_replacer/bluespace) in carried) || (locate(/obj/item/storage/part_replacer) in carried)

/datum/controller/subsystem/amas
	/// The best stock part research has unlocked for each kind of part, as base part type to a list of the tier and the design
	var/list/best_stock_parts = list()
	/// Station machines that could take better parts, from the last survey
	var/list/upgradable_machines = list()
	/// When the science units next look the machines over
	var/next_upgrade_survey = 0

/// Works out the best part of each kind the station can print, from what research has unlocked
/datum/controller/subsystem/amas/proc/survey_stock_parts()
	best_stock_parts = list()
	var/datum/techweb/station_web = locate(/datum/techweb/science) in SSresearch.techwebs
	if(isnull(station_web))
		return
	for(var/design_type in station_web.researched_designs)
		var/datum/design/design = SSresearch.techweb_designs[design_type]
		if(isnull(design) || !(design.build_type & PROTOLATHE) || !ispath(design.build_path, /obj/item/stock_parts))
			continue
		var/datum/stock_part/part = GLOB.stock_part_datums_per_object[design.build_path]
		if(isnull(part))
			continue
		var/list/best = best_stock_parts[part.physical_object_base_type]
		if(isnull(best) || part.tier > best[1])
			best_stock_parts[part.physical_object_base_type] = list(part.tier, design)

/**
 * How many better parts a machine could take, by base part type. Empty when it is already as good as it gets.
 * Only the swappable stock parts count, not the board or cells.
 */
/proc/amas_machine_upgrades(obj/machinery/machine)
	var/list/needs = list()
	for(var/datum/stock_part/part in machine.component_parts)
		var/list/best = SSamas.best_stock_parts[part.physical_object_base_type]
		if(best && best[1] > part.tier)
			needs[part.physical_object_base_type]++
	return needs

/// Looks the station's machines over for ones that could take better parts, now and then
/datum/controller/subsystem/amas/proc/survey_upgradable_machines()
	if(world.time < next_upgrade_survey)
		return upgradable_machines
	next_upgrade_survey = world.time + AMAS_UPGRADE_SURVEY_WAIT
	survey_stock_parts()
	upgradable_machines = list()
	if(!length(best_stock_parts))
		return upgradable_machines
	for(var/obj/machinery/machine as anything in SSmachines.get_all_machines())
		if(!length(machine.component_parts) || (machine.machine_stat & BROKEN))
			continue
		// The station's machines, and the boulder line down at the lavaland outpost
		if(!(is_station_level(machine.z) && istype(get_area(machine), /area/station)) && !amas_remote_upgrade_machine(machine))
			continue
		if(length(amas_machine_upgrades(machine)))
			upgradable_machines += machine
	return upgradable_machines

/**
 * An upgrade round, one machine at a time: print the better parts it needs at a lathe if the part exchanger lacks
 * them, then open the machine's panel, swap the parts in and close it again. A machine with someone inside it is
 * left alone until they are out.
 */
/datum/amas_task/upgrade_machine
	name = "Upgrading a machine"
	work_time = 4 SECONDS
	tool_type = /obj/item/storage/part_replacer
	/// The machine we are upgrading, while we print its parts at a lathe
	var/obj/machinery/machine
	/// Set while the target is the lathe we print at
	var/printing = FALSE

/datum/amas_task/upgrade_machine/Destroy()
	machine = null
	return ..()

/// One tier outweighs the longest possible same-level walk. The normal filters still require a viable job.
/// During a power recovery, the grid SMES come first.
/datum/amas_task/upgrade_machine/candidate_cost(obj/machinery/candidate)
	var/tier = 1
	// While engineering rebuilds the station's power, better parts in the SMES let more of it through to the rooms
	if(SSamas.power_recovery && istype(candidate, /obj/machinery/power/smes) && amas_smes_feeds_grid(candidate))
		tier = -1
	else if(istype(candidate, /obj/machinery/rnd/production) || istype(candidate, /obj/machinery/autolathe) || istype(candidate, /obj/machinery/ammo_workbench) || istype(candidate, /obj/machinery/mecha_part_fabricator) || istype(candidate, /obj/machinery/bouldertech) || istype(candidate, /obj/machinery/mineral/ore_redemption))
		tier = 0
	else if(istype(candidate, /obj/machinery/holopad))
		tier = 2
	var/atom/spot = amas_remote_upgrade_machine(candidate) ? brain.upgrade_spot(candidate) : candidate
	return tier * (max(world.maxx, world.maxy) + 1) + get_dist(brain.body, spot || candidate)

/datum/amas_task/upgrade_machine/get_candidates()
	return SSamas.survey_upgradable_machines()

/datum/amas_task/upgrade_machine/needs_job(obj/machinery/candidate)
	if(QDELETED(candidate) || (candidate.machine_stat & BROKEN) || candidate.occupant || !brain.part_replacer())
		return FALSE
	if(!length(amas_machine_upgrades(candidate)))
		return FALSE
	var/atom/spot = brain.upgrade_spot(candidate)
	if(spot == candidate && !brain.science_field_access(candidate))
		return FALSE
	if(isnull(spot))
		return FALSE
	return has_parts_for(candidate) || !isnull(amas_parts_lathe(spot, parts_to_print(candidate), brain))

/datum/amas_task/upgrade_machine/pick_target()
	// Like the usual pick, except a lavaland machine is judged by the camera console it is worked from
	var/closest_cost = INFINITY
	var/list/claimed = SSamas.claimed_targets(type, brain)
	for(var/obj/machinery/candidate as anything in get_candidates())
		if(claimed[candidate] || !needs_job(candidate))
			continue
		var/atom/spot = brain.upgrade_spot(candidate)
		if(isnull(spot) || !is_station_level(spot.z) || spot.z != brain.body.z || !brain.is_reachable(spot) || brain.in_danger_zone(spot))
			continue
		var/cost = candidate_cost(candidate)
		if(cost < closest_cost)
			closest_cost = cost
			target = candidate
	if(isnull(target))
		return FALSE
	machine = target
	var/atom/work_spot = brain.upgrade_spot(machine)
	if(isnull(work_spot))
		target = null
		machine = null
		return FALSE
	if(has_parts_for(machine))
		printing = FALSE
		// A lavaland machine is upgraded from a camera console with a bluespace RPED
		target = work_spot
		return TRUE
	var/obj/machinery/rnd/production/lathe = amas_parts_lathe(work_spot, parts_to_print(machine), brain)
	if(isnull(lathe))
		target = null
		machine = null
		return FALSE
	target = lathe
	printing = TRUE
	return TRUE

/datum/amas_task/upgrade_machine/still_needed()
	if(QDELETED(machine) || QDELETED(target))
		return FALSE
	if(printing)
		return TRUE
	// Recheck the actual terminal and tool at the end of the timed action too.
	if(target != machine && brain.upgrade_spot(machine) != target)
		return FALSE
	return length(amas_machine_upgrades(machine))

/datum/amas_task/upgrade_machine/claim_key()
	return machine

/datum/amas_task/upgrade_machine/action_key()
	return "[REF(target)]:[printing]"

/// Whether the part exchanger holds a better part for every slot the machine could upgrade
/datum/amas_task/upgrade_machine/proc/has_parts_for(obj/machinery/candidate)
	return !length(parts_to_print(candidate))

/// The better parts the exchanger still lacks for a machine, as design to count
/datum/amas_task/upgrade_machine/proc/parts_to_print(obj/machinery/candidate)
	var/list/to_print = list()
	var/obj/item/storage/part_replacer/replacer = brain.part_replacer()
	if(isnull(replacer))
		return to_print
	var/list/needs = amas_machine_upgrades(candidate)
	for(var/base_type in needs)
		var/list/best = SSamas.best_stock_parts[base_type]
		var/carried = 0
		for(var/obj/item/stock_parts/part in replacer.contents)
			if(istype(part, base_type) && part.get_part_rating() >= best[1])
				carried++
		var/short = needs[base_type] - carried
		if(short > 0)
			to_print[best[2]] = short
	return to_print

/datum/amas_task/upgrade_machine/do_job(mob/living/worker)
	if(printing)
		print_parts(worker)
		return
	var/obj/item/storage/part_replacer/replacer = brain.part_replacer()
	if(isnull(replacer) || machine.occupant)
		return
	var/was_open = machine.panel_open
	machine.panel_open = TRUE
	var/list/before = amas_machine_upgrades(machine)
	machine.exchange_parts(worker, replacer)
	machine.panel_open = was_open
	machine.update_appearance()
	var/list/after = amas_machine_upgrades(machine)
	if(length(after) < length(before) || length(after) == 0)
		if(target != machine)
			worker.visible_message(span_notice("[worker] swaps better parts into [machine] through [target]'s cameras."))
			brain.log_activity("Upgraded [machine] at [get_area_name(machine, TRUE)] through the cameras at [get_area_name(target, TRUE)].")
		else
			worker.visible_message(span_notice("[worker] opens [machine], swaps in better parts and closes it up."))
			brain.log_activity("Upgraded [machine] at [get_area_name(machine, TRUE)].")
	else
		// It took nothing, so we leave it rather than come straight back
		brain.skip_until[REF(machine)] = world.time + AMAS_UPGRADE_SURVEY_WAIT

/// Prints the parts a machine needs at the lathe the body stands at, the silo paying, and hands the old parts back to the silo
/datum/amas_task/upgrade_machine/proc/print_parts(mob/living/worker)
	var/obj/item/storage/part_replacer/replacer = brain.part_replacer()
	if(isnull(replacer))
		return
	var/list/to_print = parts_to_print(machine)
	if(!amas_can_print_batch(target, to_print))
		return
	recycle_old_parts(replacer)
	var/printed = 0
	for(var/datum/design/design as anything in to_print)
		for(var/i in 1 to to_print[design])
			if(printed >= AMAS_UPGRADE_PRINT_MAX || !amas_silo_pay(design.materials, "[LOWER_TEXT(design.name)] for an upgrade (Science)", worker))
				break
			var/obj/item/part = new design.build_path(get_turf(target))
			if(!replacer.atom_storage.attempt_insert(part, worker, override = TRUE, force = STORAGE_SOFT_LOCKED, messages = FALSE))
				qdel(part)
				break
			printed++
	if(printed)
		playsound(target, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
		worker.visible_message(span_notice("[worker] prints a batch of parts at [target]."))
		brain.log_activity("Printed [printed] better [printed == 1 ? "part" : "parts"] at [get_area_name(target, TRUE)] to upgrade [machine].")
		log_game("AMAS: [worker.real_name] printed [printed] stock parts at [target] ([AREACOORD(target)]).")
	else
		brain.skip_until[REF(machine)] = world.time + AMAS_UPGRADE_SURVEY_WAIT

/// The parts in the exchanger that research has since beaten go back into the silo for their materials
/datum/amas_task/upgrade_machine/proc/recycle_old_parts(obj/item/storage/part_replacer/replacer)
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return
	for(var/obj/item/stock_parts/part in replacer.contents)
		var/datum/stock_part/kind = GLOB.stock_part_datums_per_object[part.type]
		var/list/best = kind ? SSamas.best_stock_parts[kind.physical_object_base_type] : null
		if(isnull(best) || part.get_part_rating() >= best[1])
			continue
		for(var/datum/material/mat as anything in part.custom_materials)
			silo.materials.insert_amount_mat(part.custom_materials[mat], mat)
		qdel(part)

/datum/amas_task/upgrade_machine/describe()
	if(printing)
		return "printing parts at [get_area_name(target, TRUE)] to upgrade [machine]"
	if(target != machine)
		return "upgrading [machine] at [get_area_name(machine, TRUE)] through the cameras at [get_area_name(target, TRUE)]"
	return "upgrading [machine] at [get_area_name(machine, TRUE)]"

/datum/amas_task/upgrade_machine/brief()
	return printing ? "Printing parts ([get_area_name(target, TRUE)])" : "Upgrading [machine] ([get_area_name(machine, TRUE)])"

/// The production machine builds this list from its local techweb, build types and departmental permissions.
/proc/amas_can_print_batch(obj/machinery/rnd/production/lathe, list/batch)
	if(!istype(lathe) || QDELETED(lathe) || !lathe.is_operational || lathe.panel_open || lathe.busy || !length(batch))
		return FALSE
	for(var/datum/design/design as anything in batch)
		if(!istype(design) || !(design in lathe.cached_designs))
			return FALSE
	return TRUE

/// The nearest working protolathe or techfab to a machine, while the silo can pay for the parts it needs
/proc/amas_parts_lathe(atom/near, list/to_print, datum/amas_brain/worker)
	if(!length(to_print))
		return null
	var/datum/design/design = to_print[1]
	if(!istype(design) || !amas_silo_has(design.materials))
		return null
	var/obj/machinery/rnd/production/best
	for(var/obj/machinery/rnd/production/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production))
		if(lathe.z != near.z || !amas_can_print_batch(lathe, to_print))
			continue
		if(worker && (!worker.is_reachable(lathe) || !worker.science_field_access(lathe)))
			continue
		if(isnull(best) || get_dist(lathe, near) < get_dist(best, near))
			best = lathe
	return best

#undef AMAS_UPGRADE_SURVEY_WAIT
#undef AMAS_UPGRADE_PRINT_MAX

/// The ready-made research cyborg never set its model, so it came out a plain cyborg. AMAS builds these.
/mob/living/silicon/robot/model/sci
	set_model = /obj/item/robot_model/sci

/// The standing research borg changes parts. An understaffed lab also gets a scientist for fieldwork.
/datum/amas_watchdog/science
	name = "Research staffing"
	dispatch_job = /datum/job/scientist
	dispatch_automaton_brain = /datum/amas_brain/science/automaton

/datum/amas_watchdog/science/measure()
	if(SSamas.department_has_players(SSjob.get_job_type(dispatch_job).departments_bitflags) || has_active_body())
		status_text = "Science staffed"
		return 1
	status_text = "No scientist on duty"
	return 0

/datum/amas_brain/science/automaton
	name = "Scientist automaton"
	task_types = list(
		/datum/amas_task/defuse_anomaly,
		/datum/amas_task/get_brped,
		/datum/amas_task/upgrade_machine,
		/datum/amas_task/scan_machine,
		/datum/amas_task/patrol,
	)

/datum/controller/subsystem/amas
	/// Limit the core to one purchase per minute, even when the web has a large surplus.
	var/next_research_check = 0
	/// Explain the last decision on the unit debugger.
	var/research_reason = "Waiting for the core"

/datum/amas_brain/science/debug_lines()
	. = ..()
	. += list(list("Core research", SSamas.research_reason))

/**
 * The cyborg upgrades worth fitting to each AMAS model, best first. Snapshot 189: "Borgs should probably pursue useful
 * upgrades at some point, they do not currently appear to do so." Each is researched, printed at the exosuit fabricator
 * and fitted one at a time, as a roboticist would.
 */
/proc/amas_borg_upgrade_plan()
	var/static/list/plan = list(
		/obj/item/robot_model/miner = list(/datum/design/borg_upgrade_diamonddrill, /datum/design/borg_upgrade_lavaproof, /datum/design/borg_upgrade_holding, /datum/design/borg_upgrade_selfrepair),
		/obj/item/robot_model/janitor = list(/datum/design/borg_upgrade_advancedmop, /datum/design/borg_upgrade_trashofholding, /datum/design/borg_upgrade_selfrepair),
		/obj/item/robot_model/engineering = list(/datum/design/borg_upgrade_rped, /datum/design/borg_upgrade_inducer, /datum/design/borg_upgrade_selfrepair),
		/obj/item/robot_model/medical = list(/datum/design/borg_upgrade_piercinghypospray, /datum/design/borg_upgrade_defibrillator, /datum/design/borg_upgrade_surgicalprocessor, /datum/design/borg_upgrade_selfrepair),
		/obj/item/robot_model/security = list(/datum/design/borg_upgrade_disablercooler, /datum/design/borg_upgrade_selfrepair),
		/obj/item/robot_model/peacekeeper = list(/datum/design/borg_upgrade_selfrepair),
		/obj/item/robot_model/cargo = list(/datum/design/borg_upgrade_selfrepair),
	)
	return plan

/// The next upgrade worth fitting to a working AMAS cyborg, as a design type, or null when it has them all
/proc/amas_borg_design(mob/living/silicon/robot/unit)
	if(QDELETED(unit) || unit.client || unit.stat == DEAD || !unit.model)
		return
	// A miner with the diamond drill built in already has what the upgrade gives
	var/has_diamond = !isnull(locate(/obj/item/pickaxe/drill/diamonddrill) in unit.model.modules)
	var/has_amop = !isnull(locate(/obj/item/mop/advanced) in unit.model.modules)
	var/list/plan = amas_borg_upgrade_plan()
	for(var/model_type in plan)
		if(!istype(unit.model, model_type))
			continue
		for(var/design_type in plan[model_type])
			if((design_type == /datum/design/borg_upgrade_diamonddrill && has_diamond) || (design_type == /datum/design/borg_upgrade_advancedmop && has_amop))
				continue
			var/datum/design/design = SSresearch.techweb_designs[design_type]
			if(isnull(design) || !ispath(design.build_path, /obj/item/borg/upgrade))
				continue
			if(locate(design.build_path) in unit.upgrades)
				continue
			if(unit.amas_upgrade_refused[design_type] || unit.amas_upgrades_fitted[design_type])
				continue
			return design_type
	return null

/mob/living/silicon/robot
	/// Upgrades that would not fit this cyborg, so nobody prints them for it again
	var/list/amas_upgrade_refused = list()
	/// Upgrades fitted to this cyborg, by design, including one-use ones that leave nothing behind
	var/list/amas_upgrades_fitted = list()

/// Count installed slots by tier, rather than treating one low-tier machine as a whole department.
/datum/controller/subsystem/amas/proc/research_demand()
	var/list/demand = list()
	for(var/obj/machinery/machine as anything in SSmachines.get_all_machines())
		if(!length(machine.component_parts) || !is_station_level(machine.z) || (machine.machine_stat & BROKEN) || !istype(get_area(machine), /area/station))
			continue
		for(var/datum/stock_part/part in machine.component_parts)
			if(!part.physical_object_base_type || part.tier < 1 || part.tier >= 4)
				continue
			var/list/counts = demand[part.physical_object_base_type]
			if(!counts)
				counts = list(0, 0, 0)
				demand[part.physical_object_base_type] = counts
			counts[part.tier]++
	for(var/mob/living/silicon/robot/unit as anything in units)
		if(!QDELETED(unit) && !unit.client && unit.stat != DEAD && istype(units[unit], /datum/amas_brain/engineering))
			demand[/datum/design/rcd_loaded]++
			demand[/datum/design/rcd_upgrade/silo_link]++
			demand[/datum/design/holosignatmos]++
		var/design_type = amas_borg_design(unit)
		if(design_type)
			demand[design_type]++
	return demand

/// A missing field tool is worth ten stock parts. Prefer broad improvements and shorter paths.
/datum/controller/subsystem/amas/proc/research_value(datum/design/design, list/demand)
	if(!design)
		return 0
	if(demand[design.type])
		return demand[design.type] * 10
	if(!(design.build_type & PROTOLATHE) || !ispath(design.build_path, /obj/item/stock_parts))
		return 0
	var/datum/stock_part/part = GLOB.stock_part_datums_per_object[design.build_path]
	if(!part)
		return 0
	var/list/counts = demand[part.physical_object_base_type]
	var/list/best = best_stock_parts[part.physical_object_base_type]
	if(!counts || (best && best[1] >= part.tier))
		return 0
	var/benefit = 0
	for(var/tier in 1 to min(length(counts), part.tier - 1))
		benefit += counts[tier]
	return benefit

/// Walk only known prerequisite chains. Never bypass an experiment or reveal hidden research.
/proc/amas_research_step(datum/techweb/web, datum/techweb_node/node, depth = 1)
	if(!node || depth > 8 || web.hidden_nodes[node.type] || web.researched_nodes[node.type])
		return
	if(web.available_nodes[node.type])
		if(web.have_experiments_for_node(node))
			return list(node, depth)
		return
	var/list/shortest
	for(var/path in node.prerequisite_nodes)
		var/list/step = amas_research_step(web, SSresearch.techweb_nodes[path], depth + 1)
		if(step && (!shortest || step[2] < shortest[2]))
			shortest = step
	return shortest

/datum/controller/subsystem/amas/proc/plan_research()
	if(!roundstart_staffing_done || world.time < next_research_check || QDELETED(ai_core) || ai_core.dead || !can_dispatch_for(DEPARTMENT_SCIENCE))
		return
	next_research_check = world.time + 1 MINUTES
	var/datum/techweb/web = locate(/datum/techweb/science) in SSresearch.techwebs
	if(!web || length(web.research_queue_nodes))
		research_reason = web ? "Waiting for the crew's research queue" : "No research network"
		return
	survey_stock_parts()
	var/list/plan = choose_research(web, research_demand())
	if(!plan)
		research_reason = "No available research ready to purchase"
		return
	var/datum/techweb_node/purchase = plan[1]
	var/goal = plan[2]
	if(!web.can_unlock_node(purchase) || !web.research_node(purchase, research_source = ai_core))
		research_reason = "Saving for [purchase.display_name] toward [goal]"
		return
	next_upgrade_survey = 0
	research_reason = "Unlocked [purchase.display_name] toward [goal]"
	log_game("AMAS research: [research_reason].")

/// Plan without changing the web. A player queue takes precedence even with spare points.
/datum/controller/subsystem/amas/proc/choose_research(datum/techweb/web, list/demand)
	if(length(web.research_queue_nodes))
		return
	var/best_score = 0
	var/datum/techweb_node/purchase
	var/goal
	for(var/path in SSresearch.techweb_nodes)
		var/datum/techweb_node/node = SSresearch.techweb_nodes[path]
		if(web.researched_nodes[path] || web.hidden_nodes[path])
			continue
		var/value = 0
		for(var/design_path in node.unlocked_designs)
			if(!web.researched_designs[design_path])
				value += research_value(SSresearch.techweb_designs[design_path], demand)
		if(value <= best_score)
			continue
		var/list/step = amas_research_step(web, node)
		if(step && value / step[2] > best_score)
			best_score = value / step[2]
			purchase = step[1]
			goal = node.display_name
	if(purchase)
		return list(purchase, goal)

	// Once demand is satisfied, fill out the visible web. Never save up for a blocked optional node.
	for(var/path in web.available_nodes)
		var/datum/techweb_node/node = SSresearch.techweb_nodes[path]
		if(!node || web.researched_nodes[path] || web.hidden_nodes[path] || !web.can_unlock_node(node))
			continue
		return list(node, "remaining station research")

/datum/amas_brain/science
	/// A personal scanner keeps concurrent field studies independent.
	var/obj/item/experi_scanner/scanner
	/// Do not poll every lab instrument on every idle tick.
	var/next_scan_check = 0

/datum/amas_brain/science/Destroy()
	QDEL_NULL(scanner)
	return ..()

/datum/amas_task/scan_machine
	name = "Running a machinery experiment"
	work_time = 4 SECONDS
	/// Station experiment currently under way.
	var/datum/experiment/scanning/study
	/// The unit's scanner, linked to the station research network.
	var/datum/component/experiment_handler/handler

/datum/amas_task/scan_machine/Destroy()
	handler = null
	study = null
	return ..()

/datum/amas_task/scan_machine/pick_target()
	var/datum/amas_brain/science/scientist = brain
	if(world.time < scientist.next_scan_check)
		return FALSE
	scientist.next_scan_check = world.time + 20 SECONDS
	if(QDELETED(scientist.scanner))
		scientist.scanner = new(scientist.body)
	handler = scientist.scanner.GetComponent(/datum/component/experiment_handler)
	for(var/datum/experiment/scanning/candidate in handler?.linked_web?.available_experiments)
		if(!istype(candidate, /datum/experiment/scanning/points/machinery_tiered_scan) && !istype(candidate, /datum/experiment/scanning/points/machinery_pinpoint_scan))
			continue
		if((candidate.traits & EXPERIMENT_TRAIT_DESTRUCTIVE) || !handler.can_select_experiment(candidate))
			continue
		study = candidate
		if(..())
			return TRUE
	return FALSE

/datum/amas_task/scan_machine/get_candidates()
	var/list/machines = list()
	for(var/path in study.required_atoms)
		if(!ispath(path, /obj/machinery))
			continue
		// The general benchmark accepts any machinery. Skip empty fixtures before path and hazard checks.
		var/list/candidates = path == /obj/machinery ? SSmachines.get_all_machines() : SSmachines.get_machines_by_type_and_subtypes(path)
		for(var/obj/machinery/machine as anything in candidates)
			if(machine.z == brain.body.z && length(machine.component_parts) && istype(get_area(machine), /area/station))
				machines += machine
	return machines

/// Optional fieldwork should not call for an escort into restricted rooms.
/datum/amas_brain/proc/science_field_access(obj/machinery/machine)
	var/area/room = get_area(machine)
	// The recycler sits in the waste disposal room, and it is upgraded before the janitors switch its belt on
	if(istype(room, /area/station/maintenance) && !istype(machine, /obj/machinery/recycler))
		return FALSE
	return !ishuman(body) || room == get_area(body) || may_enter_area(room)

/datum/amas_task/scan_machine/needs_job(obj/machinery/machine)
	if(QDELETED(machine) || machine.occupant || (machine.machine_stat & BROKEN) || !brain.science_field_access(machine) || QDELETED(handler) || !handler.can_select_experiment(study))
		return FALSE
	// The handheld scanner announces failed part checks. Preselect silently before asking it to scan.
	var/datum/experiment/scanning/points/machinery_tiered_scan/tiered = study
	var/datum/experiment/scanning/points/machinery_pinpoint_scan/exact = study
	for(var/datum/stock_part/part in machine.component_parts)
		if(istype(tiered) ? part.tier >= tiered.required_tier : istype(part.physical_object_reference, exact.required_stock_part))
			return study.actionable(handler, machine)
	for(var/obj/item/stock_parts/item in machine.component_parts)
		if(istype(tiered) ? item.rating >= tiered.required_tier : istype(item, exact.required_stock_part))
			return study.actionable(handler, machine)
	return FALSE

/datum/amas_task/scan_machine/do_job(mob/living/worker)
	if(!worker.Adjacent(target) || !needs_job(target) || !(handler.parent in worker.contents))
		return
	handler.link_experiment(study)
	if(handler.action_experiment(handler.parent, target))
		worker.visible_message(span_notice("[worker] scans [target] with an experi-scanner."))
	handler.unlink_experiment()

/// Match the AMAS remote fabrication convention. Only pay once the recipient is present.
/datum/amas_task/fit_borg
	name = "Installing a cyborg upgrade"
	work_time = 4 SECONDS

/datum/amas_task/fit_borg/get_candidates()
	return SSamas.units

/datum/amas_task/fit_borg/needs_job(mob/living/silicon/robot/unit)
	var/design_type = amas_borg_design(unit)
	if(!design_type || !(unit in SSamas.units) || !amas_station_researched(design_type))
		return FALSE
	var/datum/design/design = SSresearch.techweb_designs[design_type]
	if(!design || !amas_silo_has(design.materials))
		return FALSE
	for(var/obj/machinery/mecha_part_fabricator/fab as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/mecha_part_fabricator))
		if(fab.z == unit.z && fab.is_operational && !fab.panel_open && istype(get_area(fab), /area/station))
			return TRUE
	return FALSE

/datum/amas_task/fit_borg/do_job(mob/living/worker)
	var/mob/living/silicon/robot/unit = target
	if(!worker.Adjacent(unit) || !needs_job(unit))
		return
	var/design_type = amas_borg_design(unit)
	var/datum/design/design = SSresearch.techweb_designs[design_type]
	// See that it fits this model before the silo pays for it
	var/obj/item/borg/upgrade/module = new design.build_path(null)
	if(length(module.model_type) && !is_type_in_list(unit.model, module.model_type))
		unit.amas_upgrade_refused[design_type] = TRUE
		qdel(module)
		return
	if(!amas_silo_pay(design.materials, design.name, worker))
		qdel(module)
		return
	module.forceMove(get_turf(worker))
	if(!module.action(unit, worker))
		unit.amas_upgrade_refused[design_type] = TRUE
		brain.log_activity("[module] would not fit [unit].")
		return
	unit.amas_upgrades_fitted[design_type] = TRUE
	if(!QDELETED(module))
		unit.add_to_upgrades(module)
	worker.visible_message(span_notice("[worker] installs [design.name] in [unit]."))
