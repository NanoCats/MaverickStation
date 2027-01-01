/**
 * Prying open airlocks that have lost power.
 *
 * Aeri, snapshot 189: "Certain units need to be aware they can crowbar open depowered doors, by the way, that's rather
 * important in emergencies." A unit with a crowbar, in its kit or as a cyborg tool, plans its walk through an airlock
 * with no power and pries it open when it gets there, the way a person with a crowbar would. It still keeps to doors
 * its ID opens, except on red alert or higher, or on the way to the evacuation shuttle, when it gets out however it can.
 * Bolted, welded and sealed doors stay shut. Before this, a dark door was a wall to the pathfinder, and a janitor shut in
 * by one blamed a wardrobe on the other side of it.
 */

/datum/amas_brain
	/// Whether we carry something that pries doors, rechecked now and then
	var/carries_pry_tool = FALSE
	/// world.time of the next check of what we carry
	var/pry_tool_checked_at = -INFINITY

/// A crowbar or other prying tool we carry, or the cyborg module that pries
/datum/amas_brain/proc/find_pry_tool()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		for(var/obj/item/module as anything in unit.model?.modules)
			if(module.tool_behaviour == TOOL_CROWBAR)
				return module
		return null
	for(var/obj/item/tool in body.get_all_contents())
		if(tool.tool_behaviour == TOOL_CROWBAR)
			return tool
	return null

/// Whether we carry something that pries doors. Cheap enough for the pathfinder to ask at every door.
/datum/amas_brain/proc/can_pry_doors()
	if(world.time >= pry_tool_checked_at + AMAS_PRY_TOOL_RECHECK)
		pry_tool_checked_at = world.time
		carries_pry_tool = !isnull(find_pry_tool())
	return carries_pry_tool

/// Whether getting out matters more than which doors our ID opens: red alert, or heading for the evacuation shuttle
/datum/amas_brain/proc/emergency_exit()
	if(SSsecurity_level.get_current_level_as_number() >= SEC_LEVEL_RED)
		return TRUE
	return istype(current_task, /datum/amas_task/board_evac) || istype(current_task, /datum/amas_task/gather_for_evac)

/**
 * Whether this walker may pry this door open. A dark, unbolted, unwelded airlock, a prying tool, and either the access
 * or an emergency.
 */
/proc/amas_may_pry(obj/machinery/door/airlock/door, mob/living/walker, list/access)
	if(!istype(door) || !door.density || door.hasPower() || door.locked || door.welded || door.seal)
		return FALSE
	if(!isliving(walker) || walker.client)
		return FALSE
	var/datum/amas_brain/brain = SSamas.brain_of(walker)
	if(isnull(brain) || !brain.can_pry_doors())
		return FALSE
	if(isnull(access))
		return door.allowed(walker) || brain.emergency_exit()
	return door.check_access_list(access) || brain.emergency_exit()

/obj/machinery/door/airlock/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(density && !hasPower() && amas_may_pry(src, amas_route_worker(pass_info), pass_info.no_id ? list() : pass_info.access))
		return TRUE
	return ..()

/obj/machinery/door/airlock/Bumped(atom/movable/bumper)
	if(density && !hasPower() && !operating && amas_may_pry(src, bumper))
		amas_pry_open(bumper)
		return
	return ..()

/// Pries the door open with whatever prying tool the unit carries
/obj/machinery/door/airlock/proc/amas_pry_open(mob/living/worker)
	var/datum/amas_brain/brain = SSamas.brain_of(worker)
	var/obj/item/tool = brain?.find_pry_tool()
	if(isnull(tool))
		return FALSE
	worker.visible_message(span_notice("[worker] pries [src] open."))
	brain.log_activity("Pried open [src] in [get_area_name(src, TRUE)]: it has no power.")
	try_to_crowbar(tool, worker)
	return TRUE
