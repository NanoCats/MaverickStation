/// How close a firefighter gets before it sprays, in tiles. An extinguisher's spray carries about this far.
#define AMAS_FIRE_SPRAY_RANGE 3
/// How long between a firefighter's shouts at a fire, so it does not shout every spray
#define AMAS_FIRE_SHOUT_WAIT (20 SECONDS)
/// Below this share of its water, a firefighter tops up before it takes on another fire
#define AMAS_FIRE_REFILL_SHARE 0.25
/// The temperature a firefighter sets a heat pump to
#define AMAS_HEAT_PUMP_TARGET T20C
/// The most heat pumps the atmos techs mount in one room
#define AMAS_HEAT_PUMPS_PER_ROOM 2
/// Heat pump frames an atmos tech starts the shift with
#define AMAS_HEAT_PUMP_KIT 3
/// How long an atmos tech leaves an alarm after it did what it could there, before it looks at it again
#define AMAS_AIR_ALARM_REST (3 MINUTES)
/// How long it leaves a room's fire alarm after resetting it, in case the firelocks shut again
#define AMAS_FIRE_ALARM_REST (2 MINUTES)
/// How long a firefighter waits before it says a fire is out again
#define AMAS_FIRE_OUT_WAIT (30 SECONDS)
/// The nozzle mode that sprays plain water, which the nozzle code keeps to its own file
#define AMAS_NOZZLE_WATER 0
/// A heater's mode that heats or cools to its target, which the heater code keeps to its own file
#define AMAS_HEATER_AUTO "auto"

/**
 * The atmospheric technician: the station's firefighter.
 *
 * It answers fire and air alarms by fixing what set them off, the way an atmos tech does. It puts out fires with its
 * extinguisher, hauling firelocks open on its way in. It resets a room's fire alarm once the room is safe again. It
 * reads a room's air alarm to see what is wrong and fixes that: a heat pump mounted on a free wall for a room too
 * cold or too hot, the vents and scrubbers set to clear bad gas or refill thin air, and the alarm put back to normal
 * once the air is right. The cyborg uses its own extinguisher. The automaton has an atmospherics MODsuit built into
 * its frame, and its resin mister is its extinguisher.
 */
/datum/amas_brain/atmospherics
	name = "Atmospherics unit"
	department = DEPARTMENT_ENGINEERING
	hazard_tolerance = AMAS_HAZARD_FIRE | AMAS_HAZARD_HEAT
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/refill_extinguisher,
		/datum/amas_task/fight_fire,
		/datum/amas_task/mind_vents,
		/datum/amas_task/set_room_alarm,
		/datum/amas_task/fix_blast_pipes,
		/datum/amas_task/refill_room,
		/datum/amas_task/deploy_scrubber,
		/datum/amas_task/fill_air_pump,
		/datum/amas_task/request_canister,
		/datum/amas_task/plant_gas_miner,
		/datum/amas_task/keep_air_loop,
		/datum/amas_task/set_up_distro,
		/datum/amas_task/reset_fire_alarm,
		/datum/amas_task/fix_air_alarm,
		/datum/amas_task/patrol,
	)
	/// When it may shout at a fire again
	var/next_fire_shout = 0
	/// When it last said a fire was out
	var/fire_out_said_at = -INFINITY

/datum/amas_brain/atmospherics/automaton
	name = "Atmospheric technician automaton"
	built_in_suit = /obj/item/mod/control/pre_equipped/atmospheric
	task_types = list(
		/datum/amas_task/refill_extinguisher,
		/datum/amas_task/fight_fire,
		/datum/amas_task/mind_vents,
		/datum/amas_task/set_room_alarm,
		/datum/amas_task/fix_blast_pipes,
		/datum/amas_task/refill_room,
		/datum/amas_task/deploy_scrubber,
		/datum/amas_task/fill_air_pump,
		/datum/amas_task/request_canister,
		/datum/amas_task/plant_gas_miner,
		/datum/amas_task/keep_air_loop,
		/datum/amas_task/set_up_distro,
		/datum/amas_task/reset_fire_alarm,
		/datum/amas_task/fix_air_alarm,
		/datum/amas_task/patrol,
	)

/// Check before each decision and after moving. Keep the frame sealed for a short
/// interval after crossing a hazard so it does not cycle at a doorway.
/datum/amas_brain/atmospherics/automaton
	var/safe_since

/datum/amas_brain/atmospherics/automaton/setup_body()
	. = ..()
	RegisterSignal(body, COMSIG_MOVABLE_MOVED, PROC_REF(check_suit_on_move))

/datum/amas_brain/atmospherics/automaton/proc/check_suit_on_move()
	SIGNAL_HANDLER
	if(!body.client && body.stat == STABLE)
		// Sealing and retracting the suit can wait on timed actions, which a move signal must not do
		INVOKE_ASYNC(src, PROC_REF(check_atmos_suit))

/datum/amas_brain/atmospherics/automaton/think()
	check_atmos_suit()
	return ..()

/datum/amas_brain/atmospherics/automaton/proc/check_atmos_suit()
	var/mob/living/carbon/human/worker = body
	if(!istype(worker))
		return
	var/obj/item/mod/control/suit = worker.back
	if(!amas_is_built_in_suit(suit) || suit.wearer != worker || suit.activating)
		return
	var/area/room = get_area(worker)
	// The air around us decides, not the room's alarm. Round 70: atmos techs kept their suits sealed all shift in rooms
	// whose alarm stayed tripped by something across the room, like the incinerator.
	var/danger = !room || !isturf(worker.loc) || istype(current_task, /datum/amas_task/fight_fire)
	if(!danger)
		for(var/turf/open/spot in RANGE_TURFS(1, worker))
			if(!amas_spot_holds_air(spot) || (locate(/obj/effect/hotspot) in spot))
				danger = TRUE
				break
			var/datum/gas_mixture/air = spot.return_air()
			if(air.return_pressure() > HAZARD_HIGH_PRESSURE || air.temperature >= BODYTEMP_HEAT_WARNING_1 || air.moles[/datum/gas/plasma] > MINIMUM_MOLE_COUNT || air.moles[/datum/gas/tritium] > MINIMUM_MOLE_COUNT)
				danger = TRUE
				break
	if(danger)
		safe_since = null
		if(!suit.active)
			suit.quick_activation()
		return
	if(isnull(safe_since))
		safe_since = world.time
	if(!suit.active || world.time < safe_since + 10 SECONDS)
		return
	for(var/obj/item/part as anything in suit.get_parts())
		if(part.loc == worker)
			suit.retract(null, part, instant = TRUE)
	if(suit.check_retracted())
		suit.control_activation(is_on = FALSE)
	else
		suit.quick_activation()
		safe_since = world.time

/// Starts the shift with a few heat pumps to mount
/datum/amas_brain/atmospherics/setup_body()
	if(length(amas_heat_pump_frames(body)))
		return
	for(var/i in 1 to AMAS_HEAT_PUMP_KIT)
		give_heat_pump_frame(new /obj/item/wallframe/heat_pump(body))

/// Puts a heat pump frame where this body carries it: an automaton's bag, a cyborg's own bay
/datum/amas_brain/atmospherics/proc/give_heat_pump_frame(obj/item/wallframe/heat_pump/frame)
	if(iscyborg(body))
		frame.forceMove(body)
		return
	stow_gear(frame)

/// The heat pump frames a body carries
/proc/amas_heat_pump_frames(mob/living/body)
	var/list/frames = list()
	for(var/obj/item/wallframe/heat_pump/frame in body.get_all_contents())
		frames += frame
	return frames

/**
 * The extinguisher this body sprays with: a cyborg's module, the resin mister built into an automaton's suit, or
 * any extinguisher it carries.
 */
/datum/amas_brain/atmospherics/proc/spray_tool()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return locate(/obj/item/extinguisher) in unit.model?.modules
	var/obj/item/mod/module/mister/mister = built_in_mister()
	if(mister)
		return mister.device
	for(var/obj/item/extinguisher/extinguisher in body.get_all_contents())
		return extinguisher

/// The resin mister of the suit built into this automaton, if it has one
/datum/amas_brain/atmospherics/proc/built_in_mister()
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton))
		return null
	var/obj/item/mod/control/suit = automaton.back
	if(!istype(suit))
		return null
	return locate(/obj/item/mod/module/mister) in suit.modules

/// The water the spray tool has left, and how much it holds, as a list of two numbers
/datum/amas_brain/atmospherics/proc/spray_water()
	var/obj/item/extinguisher/tool = spray_tool()
	if(isnull(tool) || isnull(tool.reagents))
		return list(0, 0)
	return list(tool.reagents.total_volume, tool.reagents.maximum_volume)

/// Takes the extinguisher in hand, the mister from the suit the way its wearer would
/datum/amas_brain/atmospherics/hold_tool(tool_type)
	if(!ispath(tool_type, /obj/item/extinguisher) || iscyborg(body))
		return ..()
	var/obj/item/mod/module/mister/mister = built_in_mister()
	if(isnull(mister))
		return ..()
	if(mister.device in body.held_items)
		return TRUE
	if(!free_a_hand())
		return FALSE
	mister.on_select(body)
	return (mister.device in body.held_items)

/// Sprays the extinguisher at a spot, with the safety off and the nozzle on plain water
/datum/amas_brain/atmospherics/proc/spray_at(atom/spot)
	if(!hold_tool(/obj/item/extinguisher))
		return FALSE
	var/obj/item/extinguisher/tool = locate() in body.held_items
	if(isnull(tool))
		return FALSE
	var/obj/item/extinguisher/mini/nozzle/nozzle = tool
	if(istype(nozzle) && nozzle.nozzle_mode != AMAS_NOZZLE_WATER)
		nozzle.nozzle_mode = AMAS_NOZZLE_WATER
	if(tool.safety)
		tool.attack_self(body)
	body.face_atom(spot)
	return tool.ranged_interact_with_atom(get_turf(spot), body) != NONE

/// Shouts a warning at a fire now and then, so people nearby know to get clear
/datum/amas_brain/atmospherics/proc/shout_at_fire()
	if(world.time < next_fire_shout)
		return
	next_fire_shout = world.time + AMAS_FIRE_SHOUT_WAIT
	body.say(amas_line("fire_shout"))

/**
 * Fire fighting: walks to the nearest fire and sprays it from a few tiles off until it is out. Someone on fire in
 * sight gets sprayed too. It shouts at people to stand back while it works.
 */
/datum/amas_task/fight_fire
	name = "Fighting a fire"
	hazard_exempt = TRUE
	tool_type = /obj/item/extinguisher
	shared_target = TRUE
	/// Set once it has sprayed, so it only says the fire is out when it fought one
	var/sprayed = FALSE

/datum/amas_task/fight_fire/get_candidates()
	var/list/fires = list()
	for(var/obj/effect/hotspot/hotspot as anything in SSair.hotspots)
		if(!QDELETED(hotspot) && is_station_level(hotspot.z))
			fires += hotspot
	for(var/mob/living/person in view(world.view, brain.body))
		if(person != brain.body && person.on_fire)
			fires += person
	return fires

/datum/amas_task/fight_fire/needs_job(atom/fire)
	var/datum/amas_brain/atmospherics/firefighter = brain
	if(!istype(firefighter))
		return FALSE
	var/list/water = firefighter.spray_water()
	if(water[1] < 5)
		return FALSE
	if(isliving(fire))
		var/mob/living/person = fire
		return person.on_fire && person.stat != DEAD
	return !QDELETED(fire)

/// Spraying from a few tiles off, once it can see the fire
/datum/amas_task/fight_fire/act_from_range(mob/living/worker)
	var/turf/fire_turf = get_turf(target)
	if(isnull(fire_turf) || fire_turf.z != worker.z || get_dist(worker, fire_turf) > AMAS_FIRE_SPRAY_RANGE || !can_see(worker, fire_turf, AMAS_FIRE_SPRAY_RANGE))
		return FALSE
	// Spraying through a window wets the glass, not the fire (round 70: spraying at nothing)
	if(!amas_clear_shot(worker, fire_turf))
		return FALSE
	var/datum/amas_brain/atmospherics/firefighter = brain
	firefighter.stop_moving()
	firefighter.shout_at_fire()
	firefighter.set_doing("Spraying the fire at [get_area_name(fire_turf, TRUE)]")
	if(firefighter.spray_at(fire_turf))
		sprayed = TRUE
	return TRUE

/datum/amas_task/fight_fire/do_job(mob/living/worker)
	var/datum/amas_brain/atmospherics/firefighter = brain
	if(firefighter.spray_at(target))
		sprayed = TRUE

/datum/amas_task/fight_fire/on_end(mob/living/worker)
	var/datum/amas_brain/atmospherics/firefighter = brain
	var/obj/item/extinguisher/tool = locate() in worker.held_items
	if(tool && !tool.safety && !istype(tool, /obj/item/extinguisher/mini/nozzle))
		tool.attack_self(worker)
	// Said once the last fire in sight is out
	if(!sprayed || world.time < firefighter.fire_out_said_at + AMAS_FIRE_OUT_WAIT)
		return
	if(!QDELETED(target) && !isliving(target))
		return
	for(var/obj/effect/hotspot/hotspot in view(world.view, worker))
		return
	firefighter.fire_out_said_at = world.time
	firefighter.log_activity("Put out the fire at [get_area_name(worker, TRUE)].")
	SSamas.atmos_incidents["fires put out"]++
	worker.say(firefighter.amas_line("fire_out"))

/datum/amas_task/fight_fire/claim_key()
	return get_area(target)

/datum/amas_task/fight_fire/describe()
	if(isliving(target))
		return "putting out [target] at [get_area_name(target, TRUE)]"
	return "fighting a fire at [get_area_name(target, TRUE)]"

/datum/amas_task/fight_fire/brief()
	return "Fighting a fire ([get_area_name(target, TRUE)])"

/datum/amas_task/fight_fire/callout_line()
	return "Fire in [get_area_name(target, TRUE)]. Atmos is on it."

/**
 * Tops up the extinguisher at a water tank when it runs low, before the next fire rather than in the middle of it.
 */
/datum/amas_task/refill_extinguisher
	name = "Refilling the extinguisher"
	work_time = 2 SECONDS
	shared_target = TRUE

/datum/amas_task/refill_extinguisher/get_candidates()
	return SSamas.water_tanks

/datum/amas_task/refill_extinguisher/needs_job(obj/structure/reagent_dispensers/watertank/tank)
	var/datum/amas_brain/atmospherics/firefighter = brain
	if(!istype(firefighter) || !tank.reagents?.has_reagent(/datum/reagent/water, 5))
		return FALSE
	var/list/water = firefighter.spray_water()
	return water[2] > 0 && water[1] < water[2] * AMAS_FIRE_REFILL_SHARE

/datum/amas_task/refill_extinguisher/still_needed()
	var/datum/amas_brain/atmospherics/firefighter = brain
	var/list/water = firefighter.spray_water()
	return !QDELETED(target) && water[1] < water[2]

/datum/amas_task/refill_extinguisher/do_job(mob/living/worker)
	var/datum/amas_brain/atmospherics/firefighter = brain
	var/obj/item/extinguisher/tool = firefighter.spray_tool()
	var/obj/structure/reagent_dispensers/watertank/tank = target
	if(isnull(tool?.reagents))
		return
	var/moved = tank.reagents.trans_to(tool, tool.reagents.maximum_volume - tool.reagents.total_volume, transferred_by = worker)
	if(moved > 0)
		playsound(tank, 'sound/effects/refill.ogg', 50, TRUE, -6)
		worker.visible_message(span_notice("[worker] tops up [tool] at [tank]."))
		firefighter.log_activity("Refilled [tool] at [get_area_name(tank, TRUE)].")

/**
 * Resets a room's fire alarm once the room is safe again: no fire left, and nothing at the firelocks that would shut
 * them. That opens the firelocks, the way an atmos tech resets the panel after a fire. If they shut again, the
 * room is left alone for a while, since the trouble is still there for the other tasks to fix.
 */
/datum/amas_task/reset_fire_alarm
	name = "Resetting a fire alarm"
	work_time = 2 SECONDS

/datum/amas_task/reset_fire_alarm/get_candidates()
	var/list/panels = list()
	for(var/area_type in GLOB.the_station_areas)
		var/area/room = GLOB.areas_by_type[area_type]
		if(isnull(room) || !room.fire)
			continue
		for(var/obj/machinery/firealarm/panel as anything in room.firealarms)
			if(panel.is_operational && panel.can_reset && is_station_level(panel.z) && brain.is_reachable(panel))
				panels += panel
				break
	return panels

/datum/amas_task/reset_fire_alarm/needs_job(obj/machinery/firealarm/panel)
	return amas_can_reset_alarm(panel, brain)

/// Hull repair and Atmos must agree before either opens every firelock on this circuit.
/proc/amas_can_reset_alarm(obj/machinery/firealarm/panel, datum/amas_brain/worker)
	var/area/room = panel?.my_area
	if(!room?.fire || !panel.is_operational || !panel.can_reset || world.time < SSamas.fire_alarm_retry_at[room])
		return FALSE
	if(!amas_tripped_firelocks_clear(room))
		SSamas.fire_fault_unfixable(room, worker)
		return FALSE
	return amas_room_holds_air(panel)

/datum/amas_task/reset_fire_alarm/do_job(mob/living/worker)
	var/obj/machinery/firealarm/panel = target
	if(!needs_job(panel))
		return
	panel.reset(worker)
	brain.skip_until[REF(panel)] = world.time + AMAS_FIRE_ALARM_REST
	SSamas.note_fire_alarm_reset(panel.my_area)
	worker.visible_message(span_notice("[worker] resets [panel]."))
	brain.log_activity("Reset the fire alarm in [get_area_name(panel, TRUE)]: the room is safe again.")
	SSamas.atmos_incidents["fire alarms reset"]++
	worker.say(brain.amas_line("fire_alarm_reset"))

/datum/amas_task/reset_fire_alarm/describe()
	return "resetting the fire alarm in [get_area_name(target, TRUE)]"

/// Whether nothing in a room would shut its firelocks: no fire, and no air at them too hot, cold, thin or thick
/proc/amas_area_safe_for_firelocks(area/room)
	for(var/obj/effect/hotspot/hotspot as anything in SSair.hotspots)
		if(get_area(hotspot) == room)
			return FALSE
	for(var/obj/machinery/door/firedoor/firelock as anything in room.firedoors)
		for(var/turf/open/near in RANGE_TURFS(1, firelock))
			if(get_area(near) != room || !(near.flags_1 & INITIALIZED_1))
				continue
			if(firelock.check_atmos(near))
				return FALSE
	return TRUE

/// What is wrong with the air an alarm reads, as AMAS_AIR_ flags. NONE when the alarm reads clear.
/proc/amas_air_alarm_faults(obj/machinery/airalarm/alarm)
	. = NONE
	var/turf/spot = get_turf(alarm)
	var/datum/gas_mixture/air = spot?.return_air()
	if(isnull(air) || isnull(alarm.tlv_collection))
		return
	var/pressure = air.return_pressure()
	var/datum/tlv/pressure_tlv = alarm.tlv_collection["pressure"]
	if(pressure_tlv.check_value(pressure))
		. |= (pressure < ONE_ATMOSPHERE) ? AMAS_AIR_THIN : AMAS_AIR_THICK
	var/temperature = air.return_temperature()
	var/datum/tlv/temperature_tlv = alarm.tlv_collection["temperature"]
	if(temperature_tlv.check_value(temperature))
		. |= (temperature < AMAS_HEAT_PUMP_TARGET) ? AMAS_AIR_COLD : AMAS_AIR_HOT
	// Too much of a gas is bad gas to scrub. Too little, like oxygen in thin air, is the air being thin.
	var/total_moles = air.total_moles()
	if(total_moles)
		for(var/datum/gas/gas_path as anything in GLOB.meta_gas_info[META_GAS_ID])
			var/datum/tlv/gas_tlv = alarm.tlv_collection[gas_path]
			var/partial = pressure * (air.moles[gas_path] || 0) / total_moles
			if(isnull(gas_tlv) || !gas_tlv.check_value(partial))
				continue
			var/too_much = (gas_tlv.warning_max != TLV_VALUE_IGNORE && partial >= gas_tlv.warning_max) || (gas_tlv.hazard_max != TLV_VALUE_IGNORE && partial >= gas_tlv.hazard_max)
			. |= too_much ? AMAS_AIR_BAD_GAS : AMAS_AIR_THIN

/datum/controller/subsystem/amas
	/// Air alarms an atmos tech switched to another mode, with that mode, so it knows to put them back to filtering
	var/list/air_alarms_adjusted = list()
	/// Heat pumps the atmos techs mounted, by room, as a count
	var/list/heat_pumps_mounted = list()

/**
 * Answers an air alarm by fixing what set it off. Stands at the alarm to read it, then:
 * - too cold or too hot: switches on a heat pump in the room, or mounts one on a free wall nearby, set to room
 *   temperature, printing a new one at a lathe when it has none left;
 * - bad gas or air too thick: the room's scrubbers set to clear it;
 * - air too thin: the room's vents set to refill it;
 * - once the air reads clear again: the alarm put back to plain filtering.
 * Each visit does one step. What it could not fix it leaves for a few minutes rather than stand at the alarm.
 */
/datum/amas_task/fix_air_alarm
	name = "Fixing the air"
	work_time = 2 SECONDS
	/// What this visit does, as one of the steps below
	var/step
	/// The alarm we are answering, while the target is a wall, a heat pump or a lathe
	var/obj/machinery/airalarm/alarm

/datum/amas_task/fix_air_alarm/Destroy()
	alarm = null
	return ..()

/datum/amas_task/fix_air_alarm/get_candidates()
	var/list/alarms = list()
	for(var/obj/machinery/airalarm/candidate as anything in GLOB.air_alarms)
		if(!is_station_level(candidate.z) || (candidate.machine_stat & (NOPOWER|BROKEN)) || candidate.shorted || !amas_is_kept_area(get_area(candidate)))
			continue
		if(candidate.danger_level || SSamas.air_alarms_adjusted[candidate])
			alarms += candidate
	return alarms

/datum/amas_task/fix_air_alarm/needs_job(obj/machinery/airalarm/candidate)
	return !isnull(plan_for(candidate, dry_run = TRUE))

/datum/amas_task/fix_air_alarm/pick_target()
	. = ..()
	if(!.)
		return
	alarm = target
	step = plan_for(alarm)
	if(isnull(step))
		target = null
		alarm = null
		return FALSE

/// Checked all the way there: the air may have changed, or someone may have fixed it, while we walked
/datum/amas_task/fix_air_alarm/still_needed()
	if(QDELETED(alarm) || QDELETED(target) || isnull(step))
		return FALSE
	return plan_for(alarm, dry_run = TRUE) == step

/datum/amas_task/fix_air_alarm/claim_key()
	return alarm

/**
 * Works out the next step for an alarm and points the task at where it is done. Returns the step, or null when
 * there is nothing this unit can do there now. A dry run only answers whether there is a step.
 */
/datum/amas_task/fix_air_alarm/proc/plan_for(obj/machinery/airalarm/checked, dry_run = FALSE)
	var/faults = amas_air_alarm_faults(checked)
	if(!faults)
		// Put back only a mode we set ourselves. If someone set the alarm since, it is theirs.
		var/our_mode = SSamas.air_alarms_adjusted[checked]
		if(our_mode && checked.selected_mode?.type == our_mode && !istype(checked.selected_mode, /datum/air_alarm_mode/filtering))
			return AMAS_AIR_STEP_RESTORE
		SSamas.air_alarms_adjusted -= checked
		return null
	var/area/room = get_area(checked)
	// A selected preset can outlive a changed scrubber setting. Check the actual filters.
	if(faults & AMAS_AIR_BAD_GAS)
		if(!amas_scrubbing_room(checked))
			if(!dry_run)
				target = checked
			return AMAS_AIR_STEP_SCRUB
		return null
	if(faults & (AMAS_AIR_COLD|AMAS_AIR_HOT))
		var/obj/machinery/space_heater/heat_pump/idle = amas_idle_heat_pump(room)
		if(idle)
			if(!dry_run)
				target = idle
			return AMAS_AIR_STEP_HEAT_PUMP_ON
		if(SSamas.heat_pumps_mounted[room] < AMAS_HEAT_PUMPS_PER_ROOM)
			if(length(amas_heat_pump_frames(brain.body)))
				var/turf/wall_spot = amas_heat_pump_spot(checked, brain)
				if(wall_spot)
					if(!dry_run)
						target = wall_spot
					return AMAS_AIR_STEP_MOUNT
			else
				var/obj/machinery/rnd/production/lathe = amas_heat_pump_lathe(checked)
				if(lathe)
					if(!dry_run)
						target = lathe
					return AMAS_AIR_STEP_PRINT
	if((faults & AMAS_AIR_THICK) && !istype(checked.selected_mode, /datum/air_alarm_mode/contaminated))
		if(!dry_run)
			target = checked
		return AMAS_AIR_STEP_SCRUB
	if((faults & AMAS_AIR_THIN) && !(faults & AMAS_AIR_THICK))
		if(!dry_run)
			target = checked
		return AMAS_AIR_STEP_REFILL
	return null

/// A heat pump goes up from the floor tile beside its wall, so the body stands on that tile
/datum/amas_task/fix_air_alarm/interaction_spot(atom/thing)
	if(step == AMAS_AIR_STEP_MOUNT)
		return thing
	return null

/datum/amas_task/fix_air_alarm/action_key()
	return "[REF(target)]:[step]"

/datum/amas_task/fix_air_alarm/do_job(mob/living/worker)
	var/area/room = get_area(alarm)
	// One last look at the alarm before touching anything
	if(plan_for(alarm, dry_run = TRUE) != step)
		brain.log_activity("The air alarm in [get_area_name(room, TRUE)] changed before I got to it. Nothing to do there now.")
		step = null
		return
	switch(step)
		if(AMAS_AIR_STEP_RESTORE)
			alarm.select_mode(worker, /datum/air_alarm_mode/filtering)
			SSamas.air_alarms_adjusted -= alarm
			brain.log_activity("Air in [get_area_name(room, TRUE)] is back to normal. Set its alarm back to filtering.")
			SSamas.atmos_incidents["air alarms fixed"]++
			worker.say(brain.amas_line("air_fixed"))
		if(AMAS_AIR_STEP_SCRUB)
			alarm.select_mode(worker, /datum/air_alarm_mode/contaminated)
			SSamas.air_alarms_adjusted[alarm] = /datum/air_alarm_mode/contaminated
			for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in room.air_scrubbers)
				scrubber.atmos_conditions_changed()
			brain.log_activity("Set the scrubbers in [get_area_name(room, TRUE)] to clear the air.")
		if(AMAS_AIR_STEP_REFILL)
			// The inherited Refill preset targets three atmospheres. Use the normal one-atmosphere supply.
			alarm.select_mode(worker, /datum/air_alarm_mode/contaminated)
			SSamas.air_alarms_adjusted[alarm] = /datum/air_alarm_mode/contaminated
			if(amas_exchange_air(alarm))
				brain.log_activity("Replacing nitrogen-rich air in [get_area_name(room, TRUE)] with station air.")
			else
				brain.log_activity("Set the vents in [get_area_name(room, TRUE)] to normal pressure. Waiting for breathable air.")
		if(AMAS_AIR_STEP_HEAT_PUMP_ON)
			amas_run_heat_pump(target, worker)
			brain.log_activity("Switched on [target] in [get_area_name(room, TRUE)].")
		if(AMAS_AIR_STEP_MOUNT)
			mount_heat_pump(worker, room)
		if(AMAS_AIR_STEP_PRINT)
			print_heat_pump(worker)
	var/rest = step == AMAS_AIR_STEP_PRINT ? 0 : AMAS_AIR_ALARM_REST
	if(step == AMAS_AIR_STEP_SCRUB || step == AMAS_AIR_STEP_REFILL)
		rest = 20 SECONDS
	brain.skip_until[REF(alarm)] = world.time + rest
	step = null

/// Mounts a heat pump from the kit on the wall beside the tile we stand on, and sets it running
/datum/amas_task/fix_air_alarm/proc/mount_heat_pump(mob/living/worker, area/room)
	var/list/frames = amas_heat_pump_frames(worker)
	// The walk ends beside the spot, so step onto it to face the wall
	if(get_turf(worker) != target && get_dist(worker, target) == 1)
		worker.Move(target, get_dir(worker, target))
	if(!length(frames) || get_turf(worker) != target || !amas_pump_clearance(target, room))
		return
	var/turf/closed/wall = amas_heat_pump_wall(target)
	if(isnull(wall))
		return
	var/obj/item/wallframe/heat_pump/frame = frames[1]
	if(!(frame.interact_with_atom(wall, worker) & ITEM_INTERACT_SUCCESS))
		return
	var/obj/machinery/space_heater/heat_pump/pump
	for(var/obj/machinery/space_heater/heat_pump/mounted in target)
		if(mounted.dir == get_dir(target, wall))
			pump = mounted
	if(isnull(pump))
		return
	SSamas.heat_pumps_mounted[room]++
	amas_run_heat_pump(pump, worker)
	brain.log_activity("Mounted a heat pump in [get_area_name(room, TRUE)] and set it to room temperature.")
	worker.say(brain.amas_line("heat_pump_up"))

/// Prints a heat pump frame at a lathe, paid for by the silo
/datum/amas_task/fix_air_alarm/proc/print_heat_pump(mob/living/worker)
	if(!amas_silo_pay(amas_heat_pump_cost(), "a heat pump (Atmospherics)", worker))
		return
	var/datum/amas_brain/atmospherics/tech = brain
	var/obj/item/wallframe/heat_pump/frame = new(get_turf(target))
	if(istype(tech))
		tech.give_heat_pump_frame(frame)
	playsound(target, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
	worker.visible_message(span_notice("[worker] prints a heat pump at [target]."))
	brain.log_activity("Printed a heat pump at [get_area_name(target, TRUE)].")
	log_game("AMAS: [worker.real_name] printed a heat pump at [target] ([AREACOORD(target)]).")

/datum/amas_task/fix_air_alarm/describe()
	var/where = get_area_name(alarm || target, TRUE)
	switch(step)
		if(AMAS_AIR_STEP_RESTORE)
			return "setting the air alarm in [where] back to normal"
		if(AMAS_AIR_STEP_SCRUB)
			return "clearing the bad air in [where]"
		if(AMAS_AIR_STEP_REFILL)
			return "refilling the air in [where]"
		if(AMAS_AIR_STEP_HEAT_PUMP_ON)
			return "switching on the heat pump in [where]"
		if(AMAS_AIR_STEP_MOUNT)
			return "mounting a heat pump in [where]"
		if(AMAS_AIR_STEP_PRINT)
			return "printing a heat pump at [get_area_name(target, TRUE)]"
	return "answering the air alarm in [where]"

/// What a heat pump costs the silo, the same as at the lathe
/proc/amas_heat_pump_cost()
	return list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 4,
		/datum/material/silver = SHEET_MATERIAL_AMOUNT,
		/datum/material/gold = SMALL_MATERIAL_AMOUNT,
	)

/// The closest working lathe to an alarm, while the silo can pay for a heat pump
/proc/amas_heat_pump_lathe(atom/near)
	if(!amas_silo_has(amas_heat_pump_cost()))
		return null
	var/obj/machinery/rnd/production/best
	for(var/obj/machinery/rnd/production/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production))
		if(lathe.z != near.z || (lathe.machine_stat & (BROKEN|NOPOWER)) || lathe.panel_open)
			continue
		if(isnull(best) || get_dist(lathe, near) < get_dist(best, near))
			best = lathe
	return best

/// A heat pump in the room that is switched off, or set to the wrong temperature, that someone can just switch on
/proc/amas_idle_heat_pump(area/room)
	for(var/obj/machinery/space_heater/heat_pump/pump in room)
		if(!pump.is_operational || pump.panel_open)
			continue
		if(!pump.on || pump.set_mode != AMAS_HEATER_AUTO || pump.target_temperature != AMAS_HEAT_PUMP_TARGET)
			return pump
	return null

/// Switches a heat pump on, to keep the room at room temperature either way
/proc/amas_run_heat_pump(obj/machinery/space_heater/heat_pump/pump, mob/living/worker)
	pump.set_mode = AMAS_HEATER_AUTO
	pump.target_temperature = AMAS_HEAT_PUMP_TARGET
	if(!pump.on)
		pump.toggle_power(worker)
	pump.update_appearance()

/// The wall beside a floor tile that a heat pump could go on, or null
/proc/amas_heat_pump_wall(turf/open/floor)
	if(!isfloorturf(floor))
		return null
	for(var/direction in GLOB.cardinals)
		var/turf/closed/wall = get_step(floor, direction)
		if(!isclosedturf(wall) || check_wall_item(floor, direction))
			continue
		return wall
	return null

/// Keep wall units apart even if two technicians planned the same installation.
/proc/amas_pump_clearance(turf/spot, area/room)
	var/distance = INFINITY
	var/count = 0
	for(var/obj/machinery/space_heater/heat_pump/pump in room)
		if(pump.z != spot.z)
			continue
		count++
		distance = min(distance, get_dist(spot, pump))
	if(count >= AMAS_HEAT_PUMPS_PER_ROOM || distance < 4)
		return 0
	return distance

/// Prefer an accessible wall far from existing pumps, breaking ties by alarm distance.
/proc/amas_heat_pump_spot(obj/machinery/airalarm/checked, datum/amas_brain/brain)
	var/area/room = get_area(checked)
	var/turf/best
	var/best_distance = INFINITY
	var/best_clearance = 0
	for(var/turf/open/floor/spot in range(7, checked))
		if(get_area(spot) != room || spot.is_blocked_turf(exclude_mobs = TRUE) || isnull(amas_heat_pump_wall(spot)) || !brain.is_reachable(spot))
			continue
		var/clearance = amas_pump_clearance(spot, room)
		var/distance = get_dist(spot, checked)
		if(clearance && (clearance > best_clearance || (clearance == best_clearance && distance < best_distance)))
			best_clearance = clearance
			best = spot
			best_distance = distance
	return best

/datum/controller/subsystem/amas
	/// Water tanks on the map, for firefighters to refill at
	var/list/water_tanks = list()

/obj/structure/reagent_dispensers/watertank/Initialize(mapload)
	. = ..()
	SSamas.water_tanks += src

/obj/structure/reagent_dispensers/watertank/Destroy()
	SSamas.water_tanks -= src
	return ..()

#define AMAS_CROSSING_PRESSURE 1
#define AMAS_CROSSING_FIRE 2

/// Check the air at the door and adjacent open tiles again when the worker reaches it.
/obj/machinery/door/firedoor/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(density && amas_opens_firelocks(pass_info.requester_ref?.resolve()))
		return !welded && !panel_open
	return ..()

/obj/machinery/door/firedoor/Bumped(atom/movable/bumper)
	if(!density || !amas_opens_firelocks(bumper))
		return ..()
	if(welded || operating || panel_open || being_held_open)
		return
	var/mob/living/worker = bumper
	var/datum/amas_brain/brain = SSamas.brain_of(worker)
	if(brain.paused || !brain.move_loop || worker.stat || worker.body_position != STANDING_UP)
		return
	var/turf/door_tile = get_turf(src)
	var/hazard = amas_crossing_hazard()
	if(hazard)
		// Reuse the movement controller's detour. A failed search permits a protected crossing.
		if(brain.no_detour_turf != door_tile && !brain.current_avoid_turf())
			brain.avoid_turf = door_tile
			brain.avoid_until = world.time + AMAS_AVOID_TIME
			brain.stop_moving()
			return
		if(brain.current_avoid_turf() == door_tile || !brain.amas_crossing_protected(hazard))
			return
	// A timed opening, like AI control. No lasting crowbar hold if the job changes.
	open(opener = worker)
	if(!QDELETED(src))
		addtimer(CALLBACK(src, PROC_REF(correct_state)), 2 SECONDS, TIMER_UNIQUE)

/obj/machinery/door/firedoor/proc/amas_crossing_hazard()
	var/turf/center = get_turf(src)
	var/lowest = INFINITY
	var/highest = 0
	var/hazard = NONE
	for(var/turf/open/spot in RANGE_TURFS(1, center))
		if(spot != center && !(get_dir(center, spot) in GLOB.cardinals))
			continue
		var/datum/gas_mixture/air = spot.return_air()
		if(!air || spot.active_hotspot || air.temperature >= BODYTEMP_HEAT_WARNING_2)
			return AMAS_CROSSING_FIRE
		if(air.moles[/datum/gas/plasma] > MINIMUM_MOLE_COUNT || air.moles[/datum/gas/tritium] > MINIMUM_MOLE_COUNT)
			return AMAS_CROSSING_FIRE
		if(air.temperature <= BODYTEMP_COLD_WARNING_2)
			hazard = AMAS_CROSSING_PRESSURE
		var/pressure = air.return_pressure()
		lowest = min(lowest, pressure)
		highest = max(highest, pressure)
	if(lowest < HAZARD_LOW_PRESSURE || highest > HAZARD_HIGH_PRESSURE || highest - lowest >= ONE_ATMOSPHERE / 4)
		return AMAS_CROSSING_PRESSURE
	return hazard

/// Android workers tolerate vacuum and cold but can burn. Wait for the atmos suit to deploy.
/datum/amas_brain/proc/amas_crossing_protected(hazard)
	if(iscyborg(body))
		return TRUE
	var/mob/living/carbon/human/worker = body
	if(!istype(worker))
		return FALSE
	var/obj/item/mod/control/suit = worker.back
	if(istype(src, /datum/amas_brain/atmospherics) && amas_is_built_in_suit(suit) && suit.wearer == worker)
		if(!suit.active && !suit.activating)
			suit.quick_activation()
		if(!suit.active || suit.activating)
			return FALSE
		for(var/datum/mod_part/part as anything in suit.get_part_datums())
			if(!part.sealed || part.part_item?.loc != worker)
				return FALSE
		return TRUE
	return hazard == AMAS_CROSSING_PRESSURE && HAS_TRAIT(worker, TRAIT_RESISTLOWPRESSURE) && HAS_TRAIT(worker, TRAIT_RESISTHIGHPRESSURE) && HAS_TRAIT(worker, TRAIT_RESISTCOLD)

/datum/controller/subsystem/amas
	/// Rooms whose fire alarm a unit reset, to when and how many times in a row it tripped again soon after
	var/list/fire_alarm_resets = list()
	/// Rooms whose fire alarm no unit resets again until this time
	var/list/fire_alarm_retry_at = list()

/**
 * A unit reset a room's fire alarm. If it tripped again soon after the last reset, the cause is still there, so the
 * next reset waits twice as long each time, up to AMAS_FIRE_ALARM_BACKOFF_MAX.
 */
/datum/controller/subsystem/amas/proc/note_fire_alarm_reset(area/room)
	if(isnull(room))
		return
	var/list/last = fire_alarm_resets[room]
	var/streak = (last && world.time - last[1] < AMAS_FIRE_ALARM_RETRIP_WINDOW) ? last[2] + 1 : 0
	fire_alarm_resets[room] = list(world.time, streak)
	fire_alarm_retry_at[room] = world.time + AMAS_FIRE_ALARM_REST
	if(streak)
		var/wait = min(AMAS_FIRE_ALARM_REST * (2 ** streak), AMAS_FIRE_ALARM_BACKOFF_MAX)
		fire_alarm_retry_at[room] = world.time + wait
		log_game("AMAS: the fire alarm in [room.name] keeps tripping after a reset ([streak + 1] in a row). Next reset in [DisplayTimeText(wait)].")

/// Whether every firelock that tripped in a room sees safe air on both of its sides now, and no fire burns in the room
/proc/amas_tripped_firelocks_clear(area/room)
	for(var/obj/effect/hotspot/hotspot as anything in SSair.hotspots)
		if(get_area(hotspot) == room)
			return FALSE
	for(var/obj/machinery/door/firedoor/firelock as anything in room.active_firelocks)
		for(var/turf/open/near in RANGE_TURFS(1, firelock))
			if(!(near.flags_1 & INITIALIZED_1) || isspaceturf(near) || firelock.check_atmos(near))
				return FALSE
	return TRUE

#undef AMAS_CROSSING_PRESSURE
#undef AMAS_CROSSING_FIRE

/proc/amas_opens_firelocks(mob/living/walker)
	if(!isliving(walker) || walker.client)
		return FALSE
	var/datum/amas_brain/brain = SSamas.brain_of(walker)
	// Janitors too: the cleanup after a bomb is behind the firelocks that dropped for it (bomb soak)
	return istype(brain, /datum/amas_brain/atmospherics) || istype(brain, /datum/amas_brain/engineering) || istype(brain, /datum/amas_brain/janitor)

#undef AMAS_FIRE_SPRAY_RANGE
#undef AMAS_FIRE_SHOUT_WAIT
#undef AMAS_FIRE_REFILL_SHARE
#undef AMAS_HEAT_PUMP_TARGET
#undef AMAS_HEAT_PUMPS_PER_ROOM
#undef AMAS_HEAT_PUMP_KIT
#undef AMAS_AIR_ALARM_REST
#undef AMAS_FIRE_ALARM_REST
#undef AMAS_FIRE_OUT_WAIT
#undef AMAS_NOZZLE_WATER
#undef AMAS_HEATER_AUTO

/datum/controller/subsystem/amas
	/// Atmospheric problems the atmos techs dealt with this shift, by kind
	var/list/atmos_incidents = list()

/proc/amas_scrubbing_room(obj/machinery/airalarm/alarm)
	if(!istype(alarm.selected_mode, /datum/air_alarm_mode/contaminated))
		return FALSE
	var/area/room = get_area(alarm)
	var/datum/gas_mixture/air = alarm.loc.return_air()
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in room.air_scrubbers)
		if(!scrubber.on || !scrubber.widenet || scrubber.scrubbing != ATMOS_DIRECTION_SCRUBBING)
			return FALSE
		for(var/gas in air.moles)
			if(air.moles[gas] && gas != /datum/gas/oxygen && gas != /datum/gas/nitrogen && gas != /datum/gas/pluoxium && !(gas in scrubber.filter_types))
				return FALSE
	return TRUE

/// Normal-pressure nitrogen can leave no room for incoming air. Only exchange it with a live, oxygenated supply.
/proc/amas_exchange_air(obj/machinery/airalarm/alarm)
	var/area/room = get_area(alarm)
	var/datum/gas_mixture/air = alarm.loc.return_air()
	if(!air || air.return_pressure() < ONE_ATMOSPHERE * 0.95 || !air.moles[/datum/gas/nitrogen])
		return FALSE
	var/supplied = FALSE
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in room.air_vents)
		var/datum/gas_mixture/supply = vent.airs[1]
		if(!vent.is_operational || !vent.on || vent.welded || !vent.nodes[1] || !supply || supply.return_pressure() < ONE_ATMOSPHERE)
			continue
		if(supply.moles[/datum/gas/oxygen] >= 0.20 * supply.total_moles())
			supplied = TRUE
			break
	if(!supplied)
		return FALSE
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in room.air_scrubbers)
		if(!scrubber.is_operational || !scrubber.on || scrubber.welded || !scrubber.nodes[1] || (/datum/gas/nitrogen in scrubber.filter_types))
			continue
		scrubber.toggle_filters(/datum/gas/nitrogen)
		addtimer(CALLBACK(scrubber, TYPE_PROC_REF(/obj/machinery/atmospherics/components/unary/vent_scrubber, amas_end_exchange), scrubber.filter_types), 2 SECONDS)
		return TRUE
	return FALSE

/// A preset change replaces the filter list. Never undo a later user selection.
/obj/machinery/atmospherics/components/unary/vent_scrubber/proc/amas_end_exchange(list/previous)
	if(filter_types == previous)
		remove_filters(/datum/gas/nitrogen)

/**
 * Vents and breaches. A vent in a room open to space blows the station's air supply out into space, and on a map like
 * Delta, where some vents sit outside from the start, the supply pipes never fill. Nobody's air comes back while that
 * goes on. An atmos tech shuts off any vent blowing into vacuum, from the room's air alarm when it has one, and turns it
 * back on once the room is sealed again, so the room fills.
 * (Aeri's playtest notes, Dec 30: atmos units restore the air once a room seals again.)
 */
/datum/amas_task/mind_vents
	name = "Minding the vents"
	work_time = 2 SECONDS
	/// The vent we are switching, when the target is its room's air alarm
	var/obj/machinery/atmospherics/components/unary/vent_pump/vent

/datum/amas_task/mind_vents/Destroy()
	vent = null
	return ..()

/datum/controller/subsystem/amas
	/// Vents an atmos unit shut off because they blew into vacuum, to turn back on once their room is sealed
	var/list/obj/machinery/atmospherics/components/unary/vent_pump/vents_shut = list()

/// Whether a vent blows the air supply into vacuum: on, releasing, in a room open to space, with next to no air around it
/proc/amas_vent_wasting_air(obj/machinery/atmospherics/components/unary/vent_pump/checked)
	if(!checked.on || checked.welded || checked.pump_direction != ATMOS_DIRECTION_RELEASING)
		return FALSE
	var/turf/open/spot = get_turf(checked)
	if(!istype(spot) || amas_room_sealed(spot))
		return FALSE
	var/datum/gas_mixture/air = spot.return_air()
	return isnull(air) || air.return_pressure() < ONE_ATMOSPHERE * 0.2

/datum/amas_task/mind_vents/get_candidates()
	var/list/found = list()
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/checked as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/unary/vent_pump))
		if(!is_station_level(checked.z) || !istype(get_area(checked), /area/station) || !checked.is_operational)
			continue
		if(SSamas.vents_shut[checked] || amas_vent_wasting_air(checked))
			found += checked
	return found

/datum/amas_task/mind_vents/needs_job(obj/machinery/atmospherics/components/unary/vent_pump/checked)
	if(QDELETED(checked) || !checked.is_operational)
		return FALSE
	if(SSamas.vents_shut[checked])
		// Ours to turn back on, unless somebody already did
		if(checked.on)
			SSamas.vents_shut -= checked
			return FALSE
		return amas_room_sealed_steady(get_turf(checked))
	return amas_vent_wasting_air(checked)

/// The room's air alarm, where a vent is switched from, or the vent itself in a room with none
/datum/amas_task/mind_vents/proc/switch_spot(obj/machinery/atmospherics/components/unary/vent_pump/checked)
	var/area/room = get_area(checked)
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		if(get_area(alarm) == room && !(alarm.machine_stat & (NOPOWER|BROKEN)) && brain.is_reachable(alarm))
			return alarm
	return checked

/datum/amas_task/mind_vents/pick_target()
	. = ..()
	if(!.)
		return
	vent = target
	target = switch_spot(vent)

/datum/amas_task/mind_vents/still_needed()
	return !QDELETED(vent) && needs_job(vent)

/datum/amas_task/mind_vents/claim_key()
	return vent

/datum/amas_task/mind_vents/describe()
	return "[SSamas.vents_shut[vent] ? "turning a vent back on" : "shutting off a vent blowing into space"] in [get_area_name(vent, TRUE)]"

/datum/amas_task/mind_vents/brief()
	return "Minding the vents ([get_area_name(vent, TRUE)])"

/datum/amas_task/mind_vents/do_job(mob/living/worker)
	if(!needs_job(vent))
		return
	var/reopen = !!SSamas.vents_shut[vent]
	vent.on = reopen
	vent.update_appearance(UPDATE_ICON)
	vent.investigate_log("was turned [reopen ? "on" : "off"] by [key_name(worker)]", INVESTIGATE_ATMOS)
	if(reopen)
		SSamas.vents_shut -= vent
	else
		SSamas.vents_shut[vent] = TRUE
	worker.visible_message(span_notice("[worker] turns [reopen ? "on" : "off"] a vent in [get_area_name(vent, TRUE)]."))
	brain.log_activity("Turned [reopen ? "on" : "off"] a vent in [get_area_name(vent, TRUE)][reopen ? ", now the room is sealed" : ", it was blowing into space"].")

/**
 * The air supply. On a map like Delta the pump that feeds the station's vents, left at its mapped setting, never fills
 * the vent pipes, and a room sealed after a breach never gets its air back. An atmos tech turns the pump that feeds the
 * supply from the air tank up to full, and the supply pump itself up to three atmospheres. Not to full: at full the
 * vent pipes soak up the whole air tank (on Meta, 1200 kPa in the pipes and the tank down to 87), and one leak then
 * loses all of it. While a blast's broken air pipes wait, the supply pump goes back to one atmosphere until they are
 * laid again. (Aeri's notes, Dec 30: atmos fixes the pipes, then turns the supply up.)
 *
 * A pump somebody else set is left as they set it.
 */
/datum/amas_task/set_up_distro
	name = "Setting the air supply"
	work_time = 2 SECONDS

/datum/controller/subsystem/amas
	/// Air supply pumps an AMAS unit set, to the pressure it set them to
	var/list/obj/machinery/atmospherics/components/binary/pump/distro_pumps_set = list()

/// The station's air supply pumps: those feeding a pipe net with the station's vents on it, and those feeding them from a full tank. A pump keeps the role it was first seen in.
/proc/amas_air_supply_pumps()
	. = list()
	var/list/obj/machinery/atmospherics/components/binary/pump/found = list()
	for(var/obj/machinery/atmospherics/components/binary/pump/pump as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/binary/pump))
		if(!is_station_level(pump.z) || !istype(get_area(pump), /area/station/engineering/atmos))
			continue
		found += pump
		if(SSamas.air_pump_roles[pump])
			continue
		// Only air goes to the vents: a pump fed from the mix or the waste line stays as it is
		if(!isnull(pump.parents[2]) && amas_line_holds_air(pump.parents[1]) && amas_pump_feeds_vents(pump))
			SSamas.air_pump_roles[pump] = AMAS_PUMP_SUPPLY
	for(var/obj/machinery/atmospherics/components/binary/pump/pump as anything in found)
		if(!SSamas.air_pump_roles[pump] && amas_pump_is_tank_feed(pump))
			SSamas.air_pump_roles[pump] = AMAS_PUMP_FEED
	for(var/obj/machinery/atmospherics/components/binary/pump/pump as anything in found)
		if(SSamas.air_pump_roles[pump])
			. += pump

/// Whether a pipe net holds breathable air at a useful pressure
/proc/amas_line_holds_air(datum/pipeline/line)
	var/datum/gas_mixture/air = line?.air
	if(isnull(air) || air.return_pressure() < ONE_ATMOSPHERE / 2)
		return FALSE
	return amas_gas_breathable(air)

/**
 * Whether a gas mix is clean, breathable air: about a fifth oxygen, the rest nitrogen, and next to nothing else.
 * Carbon dioxide, plasma, nitrous oxide or any other gas past a trace fails it, so AMAS never lets a bad mix into a
 * room or the vents. (Codex's review of snapshot 142.)
 */
/proc/amas_gas_breathable(datum/gas_mixture/air)
	var/total = air?.total_moles()
	if(!total)
		return FALSE
	var/oxygen = (air.moles[/datum/gas/oxygen] || 0) / total
	if(oxygen < 0.16 || oxygen > 0.3)
		return FALSE
	var/other = total - (air.moles[/datum/gas/oxygen] || 0) - (air.moles[/datum/gas/nitrogen] || 0)
	return other <= total * AMAS_AIR_MAX_OTHER_GAS

/datum/controller/subsystem/amas
	/// What each air supply pump was found to be, the first time it was seen whole: AMAS_PUMP_SUPPLY or AMAS_PUMP_FEED
	var/list/obj/machinery/atmospherics/components/binary/pump/air_pump_roles = list()

/// Whether a pump feeds the station's vents right now: breathable air in, many vents out
/proc/amas_pump_feeds_vents(obj/machinery/atmospherics/components/binary/pump/pump)
	var/datum/pipeline/line = pump.parents[2]
	var/vents = 0
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent in line?.other_atmos_machines)
		vents++
	return vents >= AMAS_DISTRO_MIN_VENTS

/// Whether a pump still plainly fills an air supply pump's intake from a full tank of clean air
/proc/amas_pump_is_tank_feed(obj/machinery/atmospherics/components/binary/pump/pump)
	var/datum/pipeline/intake = pump.parents[1]
	var/datum/pipeline/outlet = pump.parents[2]
	if(isnull(intake) || isnull(outlet) || intake.air.return_pressure() <= AMAS_DISTRO_TANK_PRESSURE || !amas_gas_breathable(intake.air))
		return FALSE
	for(var/obj/machinery/atmospherics/components/binary/pump/supply as anything in SSamas.air_pump_roles)
		if(SSamas.air_pump_roles[supply] == AMAS_PUMP_SUPPLY && !QDELETED(supply) && supply.parents[1] == outlet)
			return TRUE
	return FALSE

/**
 * The pressure an air supply pump should run at now, or null to leave it alone for now.
 * A tank feed runs at full, but only while it still plainly is one: fed from a full tank of clean air into a supply
 * pump's intake. The supply runs at three atmospheres while the pipes hold, and one while a blast's broken pipes
 * wait or its own outlet is cut. A pump is never taken for a tank feed because a blast left it with few vents.
 */
/proc/amas_air_supply_target(obj/machinery/atmospherics/components/binary/pump/pump)
	var/role = pump ? SSamas.air_pump_roles[pump] : AMAS_PUMP_SUPPLY
	if(role == AMAS_PUMP_FEED)
		return amas_pump_is_tank_feed(pump) ? MAX_OUTPUT_PRESSURE : null
	if(role != AMAS_PUMP_SUPPLY)
		return null
	if(pump && isnull(pump.parents[2]))
		return ONE_ATMOSPHERE
	if(amas_supply_pipes_broken())
		return ONE_ATMOSPHERE
	return AMAS_DISTRO_PRESSURE

/**
 * Whether a recent blast left the air supply's own pipes open: a missing vent, or a missing blue supply pipe.
 * A missing scrubber or disposal pipe leaks nothing from the supply. After AMAS_DISTRO_HOLD_TIME the supply goes back
 * up even if a pipe is still missing, because one pipe nobody can reach should not hold the whole station at one
 * atmosphere; the vents in a room open to space get shut on their own.
 */
/proc/amas_supply_pipes_broken()
	if(!length(SSamas.cleanup_zones))
		return FALSE
	var/datum/amas_cleanup_scan/scan = SSamas.scan_cleanup()
	for(var/turf/epicenter as anything in SSamas.cleanup_zones)
		if(world.time > SSamas.cleanup_zone_times[epicenter] + AMAS_DISTRO_HOLD_TIME)
			continue
		var/reach = SSamas.cleanup_zones[epicenter]
		for(var/turf/spot as anything in scan.broken_pipes)
			if(spot.z != epicenter.z || get_dist(spot, epicenter) > reach)
				continue
			for(var/list/entry as anything in amas_missing_pipes(spot))
				var/pipe_type = entry[1]
				if(ispath(pipe_type, /obj/machinery/atmospherics/components/unary/vent_pump) || findtext("[pipe_type]", "/supply") || (length(entry) >= 5 && entry[5] == COLOR_BLUE))
					return TRUE
	return FALSE

/datum/amas_task/set_up_distro/get_candidates()
	return amas_air_supply_pumps()

/datum/amas_task/set_up_distro/needs_job(obj/machinery/atmospherics/components/binary/pump/pump)
	if(QDELETED(pump) || !pump.is_operational)
		return FALSE
	var/ours = SSamas.distro_pumps_set[pump]
	// Somebody else set it since we did
	if(!isnull(ours) && (pump.target_pressure != ours || !pump.on))
		return FALSE
	var/wanted = amas_air_supply_target(pump)
	// Not sure what the pump does right now: leave it be
	if(isnull(wanted))
		return FALSE
	// Left as mapped until we turn it up, and never turned down from a higher mapped setting
	if(isnull(ours) && (wanted == ONE_ATMOSPHERE || (pump.on && pump.target_pressure >= wanted)))
		return FALSE
	return !pump.on || pump.target_pressure != wanted

/datum/amas_task/set_up_distro/describe()
	return "setting [target] at [get_area_name(target, TRUE)]"

/datum/amas_task/set_up_distro/brief()
	return "Setting the air supply ([get_area_name(target, TRUE)])"

/datum/amas_task/set_up_distro/do_job(mob/living/worker)
	var/obj/machinery/atmospherics/components/binary/pump/pump = target
	if(!needs_job(pump))
		return
	var/wanted = amas_air_supply_target(pump)
	if(!pump.on)
		pump.set_on(TRUE)
	pump.target_pressure = wanted
	SSamas.distro_pumps_set[pump] = wanted
	pump.update_appearance(UPDATE_ICON)
	pump.investigate_log("was set to [wanted] kPa by [key_name(worker)]", INVESTIGATE_ATMOS)
	var/down = wanted == ONE_ATMOSPHERE
	worker.visible_message(span_notice("[worker] sets [pump] to [round(wanted)] kPa."))
	brain.log_activity("Set [pump] to [round(wanted)] kPa[down ? " while the blast's broken air pipes wait" : ""] at [get_area_name(pump, TRUE)].")
	log_game("AMAS: [worker.real_name] set [pump] to [wanted] kPa at [AREACOORD(pump)].")
