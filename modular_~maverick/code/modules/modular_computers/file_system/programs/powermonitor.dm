/**
 * AmpCheck on a PDA.
 * A console still reads the cable it sits on, as TG's program does. A PDA has no cable of its own, so it lists the
 * power monitoring consoles on its Z level and shows the feed of the one you pick. A console with no power sends nothing.
 */
/datum/computer_file/program/power_monitor
	can_run_on_flags = PROGRAM_CONSOLE | PROGRAM_PDA
	tgui_id = "NtosMaverickAmpCheck"
	/// On a PDA, the power monitoring console whose feed we show
	var/datum/weakref/watched_console_ref

/// Whether this copy shows a console's feed instead of reading the cable under it
/datum/computer_file/program/power_monitor/proc/reads_console_feed()
	return !(computer?.hardware_flag & PROGRAM_CONSOLE)

/datum/computer_file/program/power_monitor/search()
	if(reads_console_feed())
		return
	return ..()

/// Every power monitoring console on the same Z level as this computer
/datum/computer_file/program/power_monitor/proc/consoles_on_level()
	var/list/consoles = list()
	var/turf/here = get_turf(computer)
	if(isnull(here))
		return consoles
	for(var/obj/machinery/computer/monitor/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/monitor))
		if(console.z == here.z)
			consoles += console
	return consoles

/// The console we are watching. With none picked, or the picked one out of reach, the first working one.
/datum/computer_file/program/power_monitor/proc/get_watched_console(list/consoles)
	var/obj/machinery/computer/monitor/watched = watched_console_ref?.resolve()
	if(watched && (watched in consoles))
		return watched
	watched_console_ref = null
	for(var/obj/machinery/computer/monitor/console as anything in consoles)
		if(console.is_operational)
			watched_console_ref = WEAKREF(console)
			return console
	return null

/datum/computer_file/program/power_monitor/ui_data(mob/user)
	if(!reads_console_feed())
		return ..()
	var/list/consoles = consoles_on_level()
	var/obj/machinery/computer/monitor/watched = get_watched_console(consoles)
	var/list/data
	if(watched?.is_operational)
		data = watched.ui_data(user)
	else
		data = list("attached" = FALSE, "areas" = list())
	data["console_feed"] = TRUE
	data["watched"] = watched ? REF(watched) : null
	var/list/console_list = list()
	for(var/obj/machinery/computer/monitor/console as anything in consoles)
		console_list += list(list(
			"ref" = REF(console),
			"area" = get_area_name(console, TRUE),
			"online" = console.is_operational,
		))
	data["consoles"] = console_list
	return data

/datum/computer_file/program/power_monitor/ui_act(action, params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action != "PRG_watch_console" || !reads_console_feed())
		return
	var/obj/machinery/computer/monitor/console = locate(params["ref"]) in consoles_on_level()
	if(isnull(console))
		return
	watched_console_ref = WEAKREF(console)
	return TRUE
