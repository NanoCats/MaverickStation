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
		/datum/amas_task/upgrade_machine,
		/datum/amas_task/patrol,
	)

/// The part exchanger this body upgrades machines with
/datum/amas_brain/proc/part_replacer()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return locate(/obj/item/storage/part_replacer) in unit.model?.modules
	return locate(/obj/item/storage/part_replacer) in body.get_all_contents()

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
		if(!is_station_level(machine.z) || !length(machine.component_parts) || (machine.machine_stat & BROKEN) || !istype(get_area(machine), /area/station))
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

/datum/amas_task/upgrade_machine/get_candidates()
	return SSamas.survey_upgradable_machines()

/datum/amas_task/upgrade_machine/needs_job(obj/machinery/candidate)
	if(QDELETED(candidate) || (candidate.machine_stat & BROKEN) || candidate.occupant || !brain.part_replacer())
		return FALSE
	if(!length(amas_machine_upgrades(candidate)))
		return FALSE
	return has_parts_for(candidate) || !isnull(amas_parts_lathe(candidate, parts_to_print(candidate)))

/datum/amas_task/upgrade_machine/pick_target()
	. = ..()
	if(!.)
		return
	machine = target
	if(has_parts_for(machine))
		printing = FALSE
		return TRUE
	var/obj/machinery/rnd/production/lathe = amas_parts_lathe(machine, parts_to_print(machine))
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
	return printing || length(amas_machine_upgrades(machine))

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
	recycle_old_parts(replacer)
	var/printed = 0
	var/list/to_print = parts_to_print(machine)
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
	return "upgrading [machine] at [get_area_name(machine, TRUE)]"

/datum/amas_task/upgrade_machine/brief()
	return printing ? "Printing parts ([get_area_name(target, TRUE)])" : "Upgrading [machine] ([get_area_name(machine, TRUE)])"

/// The nearest working protolathe or techfab to a machine, while the silo can pay for the parts it needs
/proc/amas_parts_lathe(atom/near, list/to_print)
	if(!length(to_print))
		return null
	var/datum/design/design = to_print[1]
	if(!istype(design) || !amas_silo_has(design.materials))
		return null
	var/obj/machinery/rnd/production/best
	for(var/obj/machinery/rnd/production/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production))
		if(istype(lathe, /obj/machinery/rnd/production/circuit_imprinter) || lathe.z != near.z || (lathe.machine_stat & (BROKEN|NOPOWER)) || lathe.panel_open)
			continue
		if(isnull(best) || get_dist(lathe, near) < get_dist(best, near))
			best = lathe
	return best

#undef AMAS_UPGRADE_SURVEY_WAIT
#undef AMAS_UPGRADE_PRINT_MAX

/// The ready-made research cyborg never set its model, so it came out a plain cyborg. AMAS builds these.
/mob/living/silicon/robot/model/sci
	set_model = /obj/item/robot_model/sci
