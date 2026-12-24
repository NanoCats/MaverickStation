// AmpCheck on handhelds. A console reads the powernet it sits on. A PDA or laptop
// has no wire, so it reads a console on the station (or on its own Z level) instead:
// either a power monitoring console or a modular computer with AmpCheck installed.

/datum/computer_file/program/power_monitor
	can_run_on_flags = PROGRAM_ALL
	tgui_id = "MaverickNtosAmpCheck"
	/// The console a handheld copy is reading from.
	var/datum/weakref/remote_console_ref

/datum/computer_file/program/power_monitor/proc/is_remote()
	return !(computer?.hardware_flag & PROGRAM_CONSOLE)

/// Whether a handheld copy can read this console: it must be on a station level or the device's own level.
/datum/computer_file/program/power_monitor/proc/can_reach(obj/machinery/console)
	var/turf/here = get_turf(computer)
	var/turf/there = get_turf(console)
	if(!here || !there)
		return FALSE
	return there.z == here.z || is_station_level(there.z)

/// Consoles a handheld copy can read.
/datum/computer_file/program/power_monitor/proc/get_remote_consoles()
	. = list()
	for(var/obj/machinery/computer/monitor/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/monitor))
		if(can_reach(console))
			. += console
	for(var/obj/machinery/modular_computer/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/modular_computer))
		if(can_reach(console) && get_console_program(console))
			. += console

/// The AmpCheck installed on a modular console, if any. It does not have to be running.
/datum/computer_file/program/power_monitor/proc/get_console_program(obj/machinery/modular_computer/console)
	return locate(/datum/computer_file/program/power_monitor) in console.cpu?.stored_files

/// The selected console, if it is still in reach and working.
/datum/computer_file/program/power_monitor/proc/get_remote_console()
	var/obj/machinery/console = remote_console_ref?.resolve()
	if(QDELETED(console) || !console.is_operational)
		return null
	if(!can_reach(console))
		return null
	if(istype(console, /obj/machinery/modular_computer) && !get_console_program(console))
		return null
	return console

/datum/computer_file/program/power_monitor/proc/select_console(obj/machinery/console)
	remote_console_ref = WEAKREF(console)
	history["supply"] = list()
	history["demand"] = list()
	next_record = 0

/datum/computer_file/program/power_monitor/on_start(mob/living/user)
	. = ..()
	if(!. || !is_remote() || remote_console_ref?.resolve())
		return
	var/list/consoles = get_remote_consoles()
	if(length(consoles) == 1)
		select_console(consoles[1])

/datum/computer_file/program/power_monitor/search()
	if(is_remote())
		return
	return ..()

/datum/computer_file/program/power_monitor/get_powernet()
	if(!is_remote())
		return ..()
	var/obj/machinery/console = get_remote_console()
	if(istype(console, /obj/machinery/computer/monitor))
		var/obj/machinery/computer/monitor/monitor_console = console
		return monitor_console.get_powernet()
	if(istype(console, /obj/machinery/modular_computer))
		var/datum/computer_file/program/power_monitor/console_program = get_console_program(console)
		if(!console_program.get_powernet())
			console_program.search()
		return console_program.get_powernet()
	return FALSE

// A power monitoring console keeps its own feed, so only a modular console's
// powernet is recorded here.
/datum/computer_file/program/power_monitor/record()
	if(is_remote() && !istype(get_remote_console(), /obj/machinery/modular_computer))
		return
	return ..()

/datum/computer_file/program/power_monitor/ui_data()
	var/list/data = ..()
	if(!is_remote())
		return data
	data["remote"] = TRUE
	var/obj/machinery/selected = get_remote_console()
	data["selected"] = selected ? REF(selected) : null
	if(istype(selected, /obj/machinery/computer/monitor))
		var/obj/machinery/computer/monitor/monitor_console = selected
		data["stored"] = monitor_console.record_size
		data["interval"] = monitor_console.record_interval / 10
		data["history"] = monitor_console.history

	var/list/consoles = list()
	var/list/name_counts = list()
	for(var/obj/machinery/console as anything in get_remote_consoles())
		var/console_name = "[get_area_name(console, TRUE)] [istype(console, /obj/machinery/modular_computer) ? "computer" : "power monitor"]"
		name_counts[console_name] += 1
		if(name_counts[console_name] > 1)
			console_name += " ([name_counts[console_name]])"
		consoles += list(list(
			"ref" = REF(console),
			"name" = console_name,
			"online" = console.is_operational,
		))
	data["consoles"] = consoles
	return data

/datum/computer_file/program/power_monitor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action != "select_console" || !is_remote())
		return
	var/obj/machinery/console = locate(params["ref"]) in get_remote_consoles()
	if(!console)
		return
	select_console(console)
	return TRUE
