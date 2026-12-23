/**
 * Cargo's belts and blast doors (Aeri). The cargo borg switches the bay's conveyor belts on and leaves them running, as
 * a cargo tech would at the start of a shift. It still loads and unloads the shuttle by hand, since it never gets tired.
 *
 * A belt someone else switched off stays off for a while: a player working the bay gets the last word. A crate on a
 * running belt only counts as on its way while the belt can move it. One stuck against a shut blast door is not, so the
 * crew deals with it by hand. Before the shuttle leaves, every cargo blast door around it has to be shut. A door with
 * something in the doorway holds the shuttle, and the borg says what is in the way.
 */

/datum/controller/subsystem/amas
	/// Cargo belt switches we turned on, by weakref, so one found off again was switched off by someone else
	var/list/cargo_belts_switched_on = list()
	/// Switches someone else turned off, by weakref, with when we may turn them on again
	var/list/cargo_belts_left_off = list()
	/// When the supply shuttle was last held for a blocked blast door, so the radio call is not repeated
	var/next_cargo_door_call = 0
	/// Whether the freight lane a cargo borg fits on the shuttle is finished, so its switch may be turned on
	var/supply_lane_ready = FALSE

/// Whether a conveyor switch runs the cargo bay's belts: the loading and unloading lines, or the shuttle lane we fit
/proc/amas_cargo_belt_switch(obj/machinery/conveyor_switch/lever)
	if(findtext(lever.id, "cargoload") || findtext(lever.id, "cargounload") || findtext(lever.id, "amas_lane_"))
		return TRUE
	return FALSE

/// Switches the cargo bay's belts on and leaves them running
/datum/amas_task/run_cargo_belts
	name = "Switching on the cargo belts"
	work_time = 1 SECONDS

/datum/amas_task/run_cargo_belts/get_candidates()
	. = list()
	for(var/obj/machinery/conveyor_switch/lever as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/conveyor_switch))
		if(lever.z == brain.body.z && amas_cargo_belt_switch(lever))
			. += lever

/datum/amas_task/run_cargo_belts/needs_job(obj/machinery/conveyor_switch/lever)
	if(!istype(lever) || QDELETED(lever) || lever.position != 0 /* off */ || (lever.machine_stat & BROKEN))
		return FALSE
	var/datum/weakref/lever_ref = WEAKREF(lever)
	// We turned it on and it is off now: someone switched it off, and they get the last word for a while
	if(SSamas.cargo_belts_switched_on[lever_ref])
		SSamas.cargo_belts_switched_on -= lever_ref
		SSamas.cargo_belts_left_off[lever_ref] = world.time + 10 MINUTES
		brain.log_activity("Someone switched [lever] off. Leaving it off for now.")
		return FALSE
	var/left_off_until = SSamas.cargo_belts_left_off[lever_ref]
	if(left_off_until && left_off_until > world.time)
		return FALSE
	// The shuttle lane we fit runs only once it is finished: a half-built line would carry freight into nowhere
	if(findtext(lever.id, "amas_lane_") && !SSamas.supply_lane_ready)
		return FALSE
	return TRUE

/datum/amas_task/run_cargo_belts/describe()
	return "switching on the cargo belts"

/datum/amas_task/run_cargo_belts/do_job(mob/living/worker)
	var/obj/machinery/conveyor_switch/lever = target
	if(!needs_job(lever))
		return
	lever.on_user_activation(worker, 1) // forwards, as a click does
	if(lever.position == 0)
		return
	SSamas.cargo_belts_switched_on[WEAKREF(lever)] = TRUE
	SSamas.cargo_belts_left_off -= WEAKREF(lever)
	worker.visible_message(span_notice("[worker] switches [lever] on."))
	brain.log_activity("Switched on [lever] ([lever.id]).")
	target = null

/// The cargo blast doors around the supply shuttle: the station's and the shuttle's own
/proc/amas_supply_blast_doors()
	. = list()
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	if(isnull(shuttle))
		return
	for(var/turf/spot as anything in shuttle.return_turfs())
		for(var/turf/near as anything in RANGE_TURFS(1, spot))
			for(var/obj/machinery/door/poddoor/door in near)
				if(findtext(door.id, "cargoload") || findtext(door.id, "cargounload"))
					. |= door

/**
 * What stands in a blast door's doorway and would stop it shutting, or null. Only someone standing there, or something
 * solid that can be moved, like a crate. Plastic flaps, belts and anything else fixed in place are part of the doorway,
 * and loose items on the floor do not stop a blast door.
 */
/proc/amas_doorway_blocker(obj/machinery/door/poddoor/door)
	for(var/atom/movable/thing in get_turf(door))
		if(thing == door || thing.invisibility || iseffect(thing) || isobserver(thing))
			continue
		if(isliving(thing))
			return thing
		if(thing.density && !thing.anchored)
			return thing
	return null

/**
 * Shuts the cargo blast doors before the shuttle leaves. Returns TRUE when they are all shut and it may go. A borg works
 * the door buttons from where it stands, as it can with any button it can see. Something in a doorway holds the shuttle,
 * and the worker says what over the supply channel.
 */
/proc/amas_shut_supply_blast_doors(mob/living/worker, datum/amas_brain/brain)
	var/all_shut = TRUE
	for(var/obj/machinery/door/poddoor/door as anything in amas_supply_blast_doors())
		// Shut means closed and done moving: a door still on its way down does not count yet
		if(door.density && !door.operating)
			continue
		all_shut = FALSE
		if(door.operating)
			continue
		var/atom/movable/blocker = amas_doorway_blocker(door)
		if(blocker)
			brain.set_doing("Holding the supply shuttle, [blocker] is in a blast doorway")
			if(world.time >= SSamas.next_cargo_door_call)
				SSamas.next_cargo_door_call = world.time + 2 MINUTES
				brain.log_activity("Holding the supply shuttle: [blocker] is in the doorway of [door].")
				SSamas.dispatch_radio(worker, "Holding the supply shuttle: [blocker] is in the [get_area_name(door, TRUE)] blast doorway.", RADIO_CHANNEL_SUPPLY)
			continue
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door, close))
		brain.log_activity("Shut [door] before the shuttle leaves.")
	return all_shut
