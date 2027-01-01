/**
 * The AMAS core cleans up after a grey tide the way a station AI would. Snapshot 191: "the AMAS core should be able to
 * take on the AI's role of resolving greytide events."
 *
 * A grey tide leaves every door in the hit departments open and bolted and their lights off. A little after it ends,
 * the core unbolts and shuts those doors and turns the lights back on, then says so on the common channel. It only
 * does what an AI could: doors with the AI control wire cut, emagged doors and APCs it can't reach are left alone.
 * With a player AI aboard, the core leaves the job to them.
 */
/datum/round_event/grey_tide/end()
	. = ..()
	SSamas.note_grey_tide(grey_tide_areas)

/datum/controller/subsystem/amas/proc/note_grey_tide(list/areas)
	if(!length(areas))
		return
	addtimer(CALLBACK(src, PROC_REF(core_fix_grey_tide), areas.Copy()), AMAS_GREY_TIDE_FIX_DELAY)

/// Whether a thing stands in one of the departments a grey tide hit
/proc/amas_in_grey_tide_area(atom/thing, list/areas)
	var/area/place = get_area(thing)
	for(var/area_type in areas)
		if(istype(place, area_type))
			return TRUE
	return FALSE

/// Shuts and unbolts the doors a grey tide left open, and turns the lights back on. Returns how many doors it shut.
/datum/controller/subsystem/amas/proc/core_fix_grey_tide(list/areas)
	if(!core_online() || player_ai_on_duty())
		return 0
	var/doors = 0
	var/list/rooms = list()
	for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/airlock))
		if(!is_station_level(door.z) || !door.locked || door.density || door.critical_machine || (door.obj_flags & EMAGGED))
			continue
		if(!door.canAIControl() || !amas_in_grey_tide_area(door, areas))
			continue
		door.unbolt()
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, close))
		doors++
		rooms |= get_area_name(door, TRUE)
	for(var/obj/machinery/power/apc/apc as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/apc))
		if(!is_station_level(apc.z) || apc.aidisabled || apc.lighting != APC_CHANNEL_OFF || !amas_in_grey_tide_area(apc, areas))
			continue
		apc.lighting = APC_CHANNEL_AUTO_ON
		apc.update_appearance(UPDATE_ICON)
		apc.update()
	if(doors)
		log_game("AMAS: the core shut and unbolted [doors] doors after the grey tide, in [english_list(rooms)].")
		var/message = replacetext(pick(GLOB.amas.lines["core_grey_tide_fixed"]), "%count%", "[doors]")
		dispatch_radio(ai_core, message, RADIO_CHANNEL_COMMON)
	return doors
