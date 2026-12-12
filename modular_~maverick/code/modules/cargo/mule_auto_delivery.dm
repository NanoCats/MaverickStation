/// Every crate that carries an Auto Deliver tag, for custom MULEs to look through.
GLOBAL_LIST_EMPTY(mule_auto_delivery_crates)

/**
 * Auto Deliver tag on a cargo crate.
 *
 * A custom MULEbot (/mob/living/basic/bot/mulebot/custom) picks up tagged crates from the
 * cargo bay and takes them to the department named on the tag. The tag only exists on sealed
 * crates that cargo generated for an order, and it comes off the first time the crate opens,
 * so a MULE never carries a crate that someone could have packed by hand.
 */
/datum/component/mule_auto_delivery
	dupe_mode = COMPONENT_DUPE_UNIQUE
	/// Area type of the room the crate is meant for. For a departmental order, the crate only opens here.
	var/goal_area_type
	/// Department name for examine text and radio reports.
	var/department_name
	/// Other delivery areas of the same department, used when the goal room has no MULE beacon.
	var/list/department_area_types
	/// When TRUE, a MULE may take the crate.
	var/enabled = FALSE
	/// TRUE when the tag came from a manifest (cargo order), which needs the manifest to stay on.
	var/needs_manifest = FALSE
	/// The MULE that is working on this crate.
	var/datum/weakref/claimed_by
	/// world.time before which MULEs leave this crate alone, after one could not reach it.
	var/skip_until = 0

/datum/component/mule_auto_delivery/Initialize(goal_area_type, department_name, list/department_area_types, enabled = FALSE, needs_manifest = FALSE)
	if(!istype(parent, /obj/structure/closet/crate) || !ispath(goal_area_type, /area))
		return COMPONENT_INCOMPATIBLE
	src.goal_area_type = goal_area_type
	src.department_name = department_name || "its department"
	src.department_area_types = department_area_types?.Copy() || list()
	src.department_area_types -= goal_area_type
	src.enabled = enabled
	src.needs_manifest = needs_manifest
	GLOB.mule_auto_delivery_crates += parent

/datum/component/mule_auto_delivery/Destroy(force)
	GLOB.mule_auto_delivery_crates -= parent
	claimed_by = null
	return ..()

/datum/component/mule_auto_delivery/RegisterWithParent()
	RegisterSignal(parent, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(parent, COMSIG_CLICK_ALT_SECONDARY, PROC_REF(on_toggle))
	RegisterSignal(parent, COMSIG_CLOSET_POST_OPEN, PROC_REF(on_opened))

/datum/component/mule_auto_delivery/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_ATOM_EXAMINE, COMSIG_CLICK_ALT_SECONDARY, COMSIG_CLOSET_POST_OPEN))

/// Area the crate is meant for, or null if the station has no such area.
/datum/component/mule_auto_delivery/proc/get_goal_area()
	return GLOB.areas_by_type[goal_area_type]

/// Returns TRUE if a MULE may start a job on this crate right now.
/datum/component/mule_auto_delivery/proc/is_available()
	if(!enabled || world.time < skip_until || claimed_by?.resolve())
		return FALSE
	if(needs_manifest && !has_manifest())
		return FALSE
	return !isnull(get_goal_area())

/datum/component/mule_auto_delivery/proc/has_manifest()
	var/obj/structure/closet/crate/crate = parent
	return !isnull(crate.manifest?.resolve())

/datum/component/mule_auto_delivery/proc/claim(mob/living/basic/bot/mulebot/custom/mule)
	claimed_by = WEAKREF(mule)

/datum/component/mule_auto_delivery/proc/release(skip_for = 0)
	claimed_by = null
	if(skip_for)
		skip_until = world.time + skip_for

/datum/component/mule_auto_delivery/proc/on_examine(obj/structure/closet/crate/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	var/area/goal = get_goal_area()
	var/status = enabled ? "on" : "off"
	examine_list += span_notice("An <b>Auto Deliver</b> tag says this crate is for [department_name][goal ? " ([goal.name])" : ""]. Auto Deliver is [status].")
	if(needs_manifest && !has_manifest())
		examine_list += span_warning("The tag needs the shipping manifest attached, so MULEbots will ignore this crate.")
	examine_list += span_info("Cargo staff can <b>Alt-Right-Click</b> the crate to turn Auto Deliver [enabled ? "off" : "on"]. The tag comes off when the crate is opened.")

/datum/component/mule_auto_delivery/proc/on_toggle(obj/structure/closet/crate/source, mob/living/user)
	SIGNAL_HANDLER
	if(!isliving(user) || !user.can_perform_action(source))
		return NONE
	var/obj/item/card/id/card = user.get_idcard(hand_first = TRUE)
	var/list/user_access = user.get_access()
	if(card)
		user_access |= card.GetAccess()
	if(!(ACCESS_CARGO in user_access) && !HAS_SILICON_ACCESS(user))
		source.balloon_alert(user, "needs cargo access!")
		return COMPONENT_CANCEL_CLICK_ALT_SECONDARY
	enabled = !enabled
	source.balloon_alert(user, "auto deliver [enabled ? "on" : "off"]")
	playsound(source, 'sound/machines/click.ogg', 30, TRUE)
	return COMPONENT_CANCEL_CLICK_ALT_SECONDARY

/datum/component/mule_auto_delivery/proc/on_opened(obj/structure/closet/crate/source, force)
	SIGNAL_HANDLER
	source.visible_message(span_notice("The Auto Deliver tag on [source] pops off."))
	qdel(src)

/// Returns TRUE if a crate here is in the cargo bay or on the supply shuttle while it sits at the station.
/proc/mule_in_pickup_area(atom/thing)
	var/area/here = get_area(thing)
	if(istype(here, /area/station/cargo))
		return TRUE
	return istype(here, /area/shuttle/supply) && is_station_level(thing.z)

/// Finds the delivery area and the other delivery areas for a job title. Returns list(goal, list/others, department name) or null.
/proc/mule_delivery_areas_for_rank(rank)
	var/datum/job/job = SSjob.get_job(rank)
	if(isnull(job))
		return null
	for(var/department_type in job.departments_list)
		var/datum/job_department/department = SSjob.get_department_type(department_type)
		if(isnull(department))
			continue
		var/list/existing = list()
		for(var/area_type in department.department_delivery_areas)
			if(GLOB.areas_by_type[area_type])
				existing += area_type
		if(length(existing))
			return list(existing[1], existing, department.department_name)
	return null

/// Finds the department that lists an area type as a delivery area. Returns list(goal, list/others, department name).
/proc/mule_delivery_areas_for_area(goal_area_type)
	for(var/datum/job_department/department as anything in SSjob.joinable_departments)
		if(!(goal_area_type in department.department_delivery_areas))
			continue
		var/list/existing = list()
		for(var/area_type in department.department_delivery_areas)
			if(GLOB.areas_by_type[area_type])
				existing += area_type
		return list(goal_area_type, existing, department.department_name)
	var/area/goal = GLOB.areas_by_type[goal_area_type]
	return list(goal_area_type, list(), goal?.name)

/// Departmental orders and manifested orders get an Auto Deliver tag.
/datum/supply_order/generate(atom/A)
	. = ..()
	var/obj/structure/closet/crate/crate = .
	if(!istype(crate))
		return
	if(department_destination)
		// Departmental order: the delivery lock already limits where it opens, so it starts on.
		var/list/areas = mule_delivery_areas_for_area(department_destination)
		crate.AddComponent(/datum/component/mule_auto_delivery, areas[1], areas[3], areas[2], TRUE, FALSE)
		return
	if(!orderer_rank)
		return
	// Cargo order with a manifest: tag it for the orderer's department, off until cargo turns it on.
	var/list/areas = mule_delivery_areas_for_rank(orderer_rank)
	if(isnull(areas))
		return
	crate.AddComponent(/datum/component/mule_auto_delivery, areas[1], areas[3], areas[2], FALSE, TRUE)

/// Ordered MULEbots are the custom kind that can run deliveries.
/datum/supply_pack/service/mule
	contains = list(/mob/living/basic/bot/mulebot/custom)
