// AmpCheck on handhelds. A console reads the powernet it sits on. A PDA or laptop
// has no wire, so it reads a power monitoring console on its own Z level instead
// and shows that console's feed.

/datum/computer_file/program/power_monitor
	can_run_on_flags = PROGRAM_ALL
	tgui_id = "MaverickNtosAmpCheck"
	/// The power monitoring console a handheld copy is reading from.
	var/datum/weakref/remote_console_ref

/datum/computer_file/program/power_monitor/proc/is_remote()
	return !(computer?.hardware_flag & PROGRAM_CONSOLE)

/// Power monitoring consoles on the same Z level as the device.
/datum/computer_file/program/power_monitor/proc/get_remote_consoles()
	. = list()
	var/turf/here = get_turf(computer)
	if(!here)
		return
	for(var/obj/machinery/computer/monitor/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/monitor))
		var/turf/there = get_turf(console)
		if(there?.z == here.z)
			. += console

/// The selected console, if it is still on this Z level and working.
/datum/computer_file/program/power_monitor/proc/get_remote_console()
	var/obj/machinery/computer/monitor/console = remote_console_ref?.resolve()
	if(QDELETED(console) || !console.is_operational)
		return null
	var/turf/here = get_turf(computer)
	var/turf/there = get_turf(console)
	if(!here || there?.z != here.z)
		return null
	return console

/datum/computer_file/program/power_monitor/on_start(mob/living/user)
	. = ..()
	if(!. || !is_remote() || remote_console_ref?.resolve())
		return
	var/list/consoles = get_remote_consoles()
	if(length(consoles) == 1)
		remote_console_ref = WEAKREF(consoles[1])

/datum/computer_file/program/power_monitor/search()
	if(is_remote())
		return
	return ..()

/datum/computer_file/program/power_monitor/get_powernet()
	if(!is_remote())
		return ..()
	var/obj/machinery/computer/monitor/console = get_remote_console()
	return console ? console.get_powernet() : FALSE

/datum/computer_file/program/power_monitor/record()
	if(is_remote())
		return
	return ..()

/datum/computer_file/program/power_monitor/ui_data()
	var/list/data = ..()
	if(!is_remote())
		return data
	data["remote"] = TRUE
	var/obj/machinery/computer/monitor/selected = get_remote_console()
	data["selected"] = selected ? REF(selected) : null
	if(selected)
		data["stored"] = selected.record_size
		data["interval"] = selected.record_interval / 10
		data["history"] = selected.history
	else
		data["history"] = list("supply" = list(), "demand" = list())

	var/list/consoles = list()
	var/list/name_counts = list()
	for(var/obj/machinery/computer/monitor/console as anything in get_remote_consoles())
		var/console_name = get_area_name(console, TRUE)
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
	var/obj/machinery/computer/monitor/console = locate(params["ref"]) in get_remote_consoles()
	if(!console)
		return
	remote_console_ref = WEAKREF(console)
	return TRUE
