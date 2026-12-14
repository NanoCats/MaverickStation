/**
 * The supermatter, run by AMAS when there is no one in engineering to run it.
 *
 * An engineering unit orders the crystal at the engine choice beacon, then sets the engine up the way a careful engineer
 * would for a low power nitrogen start: nitrogen canisters on the ports, the feed pumps swapped for volume pumps at full rate,
 * every pump in the loop swapped for an open digital valve so the whole loop is one body of gas that the vents, scrubbers,
 * filters and freezers all work on at once, and the chamber air alarm set to push everything in and siphon everything out. It drags one emitter to
 * a clear line on the crystal, wires it in and welds it down. The emitter only goes on once the chamber is mostly nitrogen
 * and the crystal is cold and whole.
 *
 * SSamas then watches the crystal it started. If it gets hot or takes damage, the emitters go off, engineering hears it on
 * the radio and a power alarm goes up so the engineers follow up. AMAS leaves the engine alone while engineering has players.
 */

/// Every area that makes up a supermatter engine: the chamber, the room around it and its waste line
GLOBAL_LIST_INIT(amas_engine_area_types, typecacheof(/area/station/engineering/supermatter))

/// The engine choice option for the crystal, as the beacon spells it
#define AMAS_ENGINE_CHOICE_SUPERMATTER "Supermatter Crystal"

// Steps of setting up the engine, in the order they are done
#define ENGINE_STEP_CANISTER "canister"
#define ENGINE_STEP_SWAP "swap"
#define ENGINE_STEP_CHAMBER_AIR "chamber air"
#define ENGINE_STEP_PUMP "pump"
#define ENGINE_STEP_FILTER "filter"
#define ENGINE_STEP_FREEZER "freezer"
#define ENGINE_STEP_FETCH_EMITTER "fetch emitter"
#define ENGINE_STEP_PLACE_EMITTER "place emitter"
#define ENGINE_STEP_WIRE "wire"
#define ENGINE_STEP_WELD "weld"
#define ENGINE_STEP_START "start"

/// Whether something is part of a supermatter engine
/proc/amas_in_engine(atom/thing)
	var/area/place = get_area(thing)
	return is_type_in_typecache(place, GLOB.amas_engine_area_types)

/// Whether AMAS may run the engine: there is nobody in engineering to do it
/proc/amas_may_run_engine()
	return !SSamas.department_has_players(DEPARTMENT_BITFLAG_ENGINEERING)

/// Whether the chamber is safe to start the crystal in: mostly nitrogen, cool, enough gas, and the crystal cold and whole
/proc/amas_engine_safe_to_start(obj/machinery/power/supermatter_crystal/crystal)
	if(crystal.damage > 0 || crystal.get_status() > SUPERMATTER_NORMAL)
		return FALSE
	var/turf/crystal_turf = get_turf(crystal)
	var/datum/gas_mixture/air = crystal_turf?.return_air()
	if(isnull(air))
		return FALSE
	var/total = air.total_moles()
	if(total < AMAS_ENGINE_MIN_MOLES || air.temperature > AMAS_ENGINE_MAX_START_TEMP)
		return FALSE
	var/nitrogen = air.moles[/datum/gas/nitrogen] || 0
	return nitrogen / total >= AMAS_ENGINE_MIN_NITROGEN

/// Whether a beam passes this tile: only grilles and windows in the way, which an emitter beam shoots through
/proc/amas_beam_passes(turf/spot)
	if(isnull(spot) || spot.density)
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(!thing.density || istype(thing, /obj/structure/grille) || istype(thing, /obj/structure/window))
			continue
		return FALSE
	return TRUE

/// Which way a reflector turns a laser coming in at this angle, the way the reflector's own code does it. Null if it stops the beam.
/proc/amas_reflected_angle(obj/structure/reflector/reflector, beam_angle)
	if(istype(reflector, /obj/structure/reflector/box))
		return reflector.rotation_angle
	var/incidence = GET_ANGLE_OF_INCIDENCE(reflector.rotation_angle, (beam_angle + 180))
	if(istype(reflector, /obj/structure/reflector/single) && abs(incidence) > 90 && abs(incidence) < 270)
		return null
	return SIMPLIFY_DEGREES(reflector.rotation_angle + incidence)

/**
 * Follows an emitter's beam tile by tile: straight on through windows and grilles, and turned by any finished
 * reflector the way a laser really turns. Returns TRUE if the beam reaches the crystal.
 */
/proc/amas_beam_reaches(obj/machinery/power/emitter/emitter, obj/machinery/power/supermatter_crystal/crystal)
	var/turf/crystal_turf = get_turf(crystal)
	var/turf/current = get_turf(emitter)
	var/direction = emitter.dir
	if(isnull(crystal_turf) || !(direction in GLOB.cardinals))
		return FALSE
	for(var/i in 1 to AMAS_ENGINE_BEAM_REACH)
		current = get_step(current, direction)
		if(isnull(current))
			return FALSE
		if(current == crystal_turf)
			return TRUE
		var/obj/structure/reflector/reflector = locate() in current
		if(reflector?.finished && reflector.allowed_projectile_typecache[emitter.projectile_type])
			var/new_angle = amas_reflected_angle(reflector, dir2angle(direction))
			// Reflectors only pass on a beam going straight along the grid
			if(isnull(new_angle) || round(new_angle) != new_angle || new_angle % 90)
				return FALSE
			direction = angle2dir(new_angle)
			continue
		if(!amas_beam_passes(current))
			return FALSE
	return FALSE

/// Every emitter in the engine whose beam reaches the crystal, straight or off reflectors, closest first
/proc/amas_aimed_emitters(obj/machinery/power/supermatter_crystal/crystal)
	. = list()
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(emitter.z != crystal.z || get_dist(emitter, crystal) > AMAS_ENGINE_RANGE || !amas_in_engine(emitter))
			continue
		if(amas_beam_reaches(emitter, crystal))
			. += emitter
	sortTim(., GLOBAL_PROC_REF(cmp_amas_closest_to_crystal))

/proc/cmp_amas_closest_to_crystal(obj/machinery/power/emitter/a, obj/machinery/power/emitter/b)
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(isnull(crystal))
		return 0
	return get_dist(a, crystal) - get_dist(b, crystal)

/**
 * Whether a running engine can take one more emitter: no damage, running normally, power well under where it
 * starts doing harm, and the chamber gas well under the temperature where the crystal starts taking damage.
 */
/proc/amas_engine_can_take_more(obj/machinery/power/supermatter_crystal/crystal)
	if(crystal.damage > 0 || crystal.get_status() > SUPERMATTER_NORMAL)
		return FALSE
	if(crystal.internal_energy > POWER_PENALTY_THRESHOLD * AMAS_ENGINE_RAMP_POWER_SHARE)
		return FALSE
	var/turf/crystal_turf = get_turf(crystal)
	var/datum/gas_mixture/air = crystal_turf?.return_air()
	if(isnull(air))
		return FALSE
	return air.temperature < crystal.temp_limit - AMAS_ENGINE_RAMP_HEAT_MARGIN

/// Whether an emitter can stand on this tile: open floor, nothing solid on it but maybe an emitter
/proc/amas_emitter_spot_clear(turf/spot)
	if(!isfloorturf(spot) || spot.density)
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(thing.density && !istype(thing, /obj/machinery/power/emitter))
			return FALSE
	return TRUE

/**
 * Tiles outside the chamber where an emitter would hit the crystal, to which way it would face.
 * Walks out from the crystal in each direction through the chamber and its windows, and takes the first clear floor in the room.
 */
/proc/amas_engine_firing_spots(obj/machinery/power/supermatter_crystal/crystal)
	. = list()
	var/area/chamber = get_area(crystal)
	for(var/direction in GLOB.cardinals)
		var/turf/check = get_turf(crystal)
		for(var/i in 1 to AMAS_ENGINE_FIRING_RANGE)
			check = get_step(check, direction)
			if(isnull(check) || !amas_in_engine(check))
				break
			if(get_area(check) != chamber && amas_emitter_spot_clear(check))
				.[check] = REVERSE_DIR(direction)
				break
			if(!amas_beam_passes(check))
				break

/// The emitter on a firing spot, set to face the crystal, or null
/proc/amas_emitter_on_spot(turf/spot, facing)
	for(var/obj/machinery/power/emitter/emitter in spot)
		if(emitter.dir == facing)
			return emitter
	return null

/// Whether a tile has power cable on the layer machines plug into
/proc/amas_has_power_cable(turf/spot)
	for(var/obj/structure/cable/cable in spot)
		if(cable.cable_layer & CABLE_LAYER_2)
			return TRUE
	return FALSE

/// Whether a tile's cable reaches a powernet that has power in it
/proc/amas_has_live_cable(turf/spot)
	for(var/obj/structure/cable/cable in spot)
		if(!(cable.cable_layer & CABLE_LAYER_2) || isnull(cable.powernet))
			continue
		if(cable.powernet.avail > 0 || cable.powernet.newavail > 0 || (locate(/obj/machinery/power/smes) in cable.powernet.nodes))
			return TRUE
	return FALSE

/// Whether cable can be run across a tile in the engine room: open floor that is not a window
/proc/amas_can_run_cable(turf/spot)
	if(!isfloorturf(spot) || spot.density || !amas_in_engine(spot))
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(istype(thing, /obj/structure/window) || istype(thing, /obj/structure/grille))
			return FALSE
		if(thing.density && !istype(thing, /obj/machinery/door) && !istype(thing, /obj/machinery/power/emitter))
			return FALSE
	return TRUE

/**
 * The tiles to lay cable on to wire a spot to live cable, the spot first, or null if there is no live cable in reach.
 * An empty list means the spot is already wired.
 */
/proc/amas_cable_run_to(turf/spot)
	if(amas_has_power_cable(spot))
		return list()
	var/list/came_from = list()
	came_from[spot] = spot
	var/list/queue = list(spot)
	var/list/steps = list()
	steps[spot] = 0
	while(length(queue))
		var/turf/current = queue[1]
		queue.Cut(1, 2)
		if(current != spot && amas_has_live_cable(current))
			var/list/run = list()
			var/turf/back = came_from[current]
			while(back != spot)
				run.Insert(1, back)
				back = came_from[back]
			run.Insert(1, spot)
			return run
		if(steps[current] >= AMAS_ENGINE_CABLE_REACH)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || came_from[next])
				continue
			// Live cable may sit under something we cannot lay cable on, like a machine
			if(!amas_can_run_cable(next) && !amas_has_live_cable(next))
				continue
			came_from[next] = current
			steps[next] = steps[current] + 1
			queue += next
	return null

/**
 * Orders the supermatter at the engine choice beacon when engineering has nobody to pick an engine.
 * Engineers who join later can still cancel it at the beacon while it counts down.
 */
/datum/amas_task/choose_engine
	name = "Ordering the engine"
	work_time = AMAS_ENGINE_ORDER_TIME

/datum/amas_task/choose_engine/get_candidates()
	return SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice)

/datum/amas_task/choose_engine/needs_job(obj/machinery/engine_choice/beacon)
	if(beacon.deployment_timer_id || !amas_may_run_engine())
		return FALSE
	return STATION_TIME_PASSED() >= AMAS_ENGINE_ORDER_GRACE

/datum/amas_task/choose_engine/describe()
	return "ordering the supermatter at [get_area_name(target, TRUE)]"

/datum/amas_task/choose_engine/start_job(mob/living/worker)
	playsound(target, 'sound/machines/terminal/terminal_prompt_confirm.ogg', 50, FALSE)
	worker.visible_message(span_notice("[worker] opens [target]'s selection panel and starts keying in an order."))
	target.balloon_alert_to_viewers("ordering an engine...")

/datum/amas_task/choose_engine/do_job(mob/living/worker)
	var/obj/machinery/engine_choice/beacon = target
	if(beacon.deployment_timer_id)
		return
	var/turf/center = get_turf(beacon)
	beacon.radio.talk_into(beacon, "[worker] has selected option \"[AMAS_ENGINE_CHOICE_SUPERMATTER]\" to be used for the shift! Stay clear of the deployment zone! ETA: [beacon.deployment_time / 10] seconds!", RADIO_CHANNEL_ENGINEERING)
	playsound(beacon, SFX_SPARKS, 50, FALSE)
	new /obj/effect/temp_visual/telegraphing/big(center, beacon.deployment_time)
	beacon.deployment_timer_id = addtimer(CALLBACK(beacon, TYPE_PROC_REF(/obj/machinery/engine_choice, do_deploy), center, AMAS_ENGINE_CHOICE_SUPERMATTER), beacon.deployment_time, TIMER_UNIQUE | TIMER_OVERRIDE | TIMER_STOPPABLE | TIMER_DELETE_ME)
	brain.log_activity("Ordered the supermatter at [get_area_name(beacon, TRUE)], with nobody in engineering to pick an engine.")
	log_game("AMAS: [worker.real_name] selected engine type \"[AMAS_ENGINE_CHOICE_SUPERMATTER]\" at [AREACOORD(center)].")
	worker.investigate_log("selected engine type \"[AMAS_ENGINE_CHOICE_SUPERMATTER]\" to be used for the shift [AREACOORD(center)]", INVESTIGATE_ENGINE)

/**
 * Sets up the supermatter for a low power nitrogen start and turns an emitter on once the chamber is safe.
 * Goes one step at a time, each with its own walk and its own work at the machine.
 */
/datum/amas_task/start_engine
	name = "Starting the supermatter"
	continuous = TRUE
	work_time = AMAS_ENGINE_STEP_TIME
	/// The crystal we are setting up
	var/obj/machinery/power/supermatter_crystal/crystal
	/// What we are doing now: an ENGINE_STEP_ define
	var/step
	/// The firing spot we are putting the emitter on, and which way it faces
	var/turf/firing_spot
	var/firing_dir
	/// The emitter we are moving to the firing spot
	var/obj/machinery/power/emitter/hauled
	/// The port the canister we are moving goes on
	var/obj/machinery/atmospherics/components/unary/portables_connector/port_for_canister
	/// The engine's atmos machines, gathered once
	var/list/engine_atmos
	/// For a swap step: what the pump we work on gets replaced with
	var/swap_to

/datum/amas_task/start_engine/Destroy()
	crystal = null
	firing_spot = null
	hauled = null
	port_for_canister = null
	engine_atmos = null
	return ..()

/datum/amas_task/start_engine/get_candidates()
	return GLOB.main_supermatter_engine ? list(GLOB.main_supermatter_engine) : list()

/datum/amas_task/start_engine/needs_job(obj/machinery/power/supermatter_crystal/candidate)
	if(!amas_may_run_engine() || candidate.damage > 0 || candidate.get_status() > SUPERMATTER_NORMAL)
		return FALSE
	if(!SSamas.engine_may_start(candidate))
		return FALSE
	crystal = candidate
	return !isnull(plan_step())

/datum/amas_task/start_engine/pick_target()
	. = ..()
	if(.)
		plan_step()

/datum/amas_task/start_engine/claim_key()
	return crystal

/datum/amas_task/start_engine/callout_line()
	return "On the supermatter startup."

/datum/amas_task/start_engine/still_needed()
	if(QDELETED(crystal) || !amas_may_run_engine() || !SSamas.engine_may_start(crystal))
		return FALSE
	if(crystal.damage > 0 || crystal.get_status() > SUPERMATTER_NORMAL)
		return FALSE
	return !isnull(plan_step())

/datum/amas_task/start_engine/on_end(mob/living/worker)
	if(hauled && worker?.pulling == hauled)
		worker.stop_pulling()

/datum/amas_task/start_engine/can_keep_working()
	return !QDELETED(crystal)

/datum/amas_task/start_engine/describe()
	switch(step)
		if(ENGINE_STEP_FETCH_EMITTER, ENGINE_STEP_PLACE_EMITTER)
			return "hauling an emitter into place in [get_area_name(crystal, TRUE)]"
		if(ENGINE_STEP_WIRE)
			return "wiring an emitter in [get_area_name(crystal, TRUE)]"
		if(ENGINE_STEP_START)
			return "starting the supermatter"
	return "setting up the supermatter in [get_area_name(crystal || target, TRUE)]"

/// Gathers the engine's atmos machines once: everything in the engine areas near the crystal
/datum/amas_task/start_engine/proc/get_engine_atmos()
	if(engine_atmos)
		return engine_atmos
	engine_atmos = list()
	for(var/obj/machinery/atmospherics/components/machine in range(AMAS_ENGINE_RANGE, crystal))
		if(amas_in_engine(machine))
			engine_atmos += machine
	return engine_atmos

/// Works out the next step and its target. Returns the step, or null when there is nothing left to do now.
/datum/amas_task/start_engine/proc/plan_step()
	step = null
	if(QDELETED(crystal))
		return null
	var/area/chamber = get_area(crystal)
	var/list/feed_lines = list()
	var/list/chamber_vent_lines = list()
	var/list/chamber_scrub_lines = list()
	var/list/freezer_lines = list()
	var/obj/machinery/atmospherics/components/unary/portables_connector/free_port
	var/obj/machinery/portable_atmospherics/canister/loose_canister
	for(var/obj/machinery/atmospherics/components/machine as anything in get_engine_atmos())
		if(QDELETED(machine))
			continue
		if(istype(machine, /obj/machinery/atmospherics/components/unary/portables_connector))
			var/obj/machinery/atmospherics/components/unary/portables_connector/port = machine
			if(amas_is_nitrogen_canister(port.connected_device))
				feed_lines |= port.parents
			else if(isnull(port.connected_device) && isnull(loose_canister))
				var/obj/machinery/portable_atmospherics/canister/canister = locate() in port.loc
				if(amas_is_nitrogen_canister(canister) && isnull(canister.connected_port))
					free_port = port
					loose_canister = canister
		else if(istype(machine, /obj/machinery/atmospherics/components/unary/thermomachine))
			freezer_lines |= machine.parents
		else if(get_area(machine) == chamber)
			if(istype(machine, /obj/machinery/atmospherics/components/unary/vent_scrubber))
				chamber_scrub_lines |= machine.parents
			else if(istype(machine, /obj/machinery/atmospherics/components/unary/vent_pump) || istype(machine, /obj/machinery/atmospherics/components/unary/outlet_injector))
				chamber_vent_lines |= machine.parents
	if(loose_canister)
		return set_step(ENGINE_STEP_CANISTER, loose_canister, free_port)
	var/list/loop_lines = amas_engine_loop_lines(get_engine_atmos(), chamber, chamber_vent_lines | chamber_scrub_lines | freezer_lines, feed_lines)
	for(var/obj/machinery/atmospherics/components/binary/pump in get_engine_atmos())
		if(QDELETED(pump) || !(istype(pump, /obj/machinery/atmospherics/components/binary/pump) || istype(pump, /obj/machinery/atmospherics/components/binary/volume_pump)))
			continue
		if(istype(pump, /obj/machinery/atmospherics/components/binary/pump) && (pump.parents[1] in feed_lines))
			swap_to = /obj/machinery/atmospherics/components/binary/volume_pump
			return set_step(ENGINE_STEP_SWAP, pump)
		if((pump.parents[1] in loop_lines) && (pump.parents[2] in loop_lines))
			swap_to = /obj/machinery/atmospherics/components/binary/valve/digital/on
			return set_step(ENGINE_STEP_SWAP, pump)
	var/list/chamber_air = amas_chamber_air_to_set(chamber)
	if(length(chamber_air))
		return set_step(ENGINE_STEP_CHAMBER_AIR, amas_chamber_air_alarm(chamber, crystal) || chamber_air[1])
	for(var/obj/machinery/atmospherics/components/binary/pump in get_engine_atmos())
		if(QDELETED(pump) || !(istype(pump, /obj/machinery/atmospherics/components/binary/pump) || istype(pump, /obj/machinery/atmospherics/components/binary/volume_pump)))
			continue
		if(pump.on && amas_pump_at_max(pump))
			continue
		var/datum/pipeline/input = pump.parents[1]
		var/datum/pipeline/output = pump.parents[2]
		if((input in feed_lines) || (output in chamber_vent_lines) || (input in chamber_scrub_lines) || (input in freezer_lines) || (output in freezer_lines))
			return set_step(ENGINE_STEP_PUMP, pump)
	for(var/obj/machinery/atmospherics/components/trinary/filter/loop_filter in get_engine_atmos())
		if(!loop_filter.on || loop_filter.transfer_rate < MAX_TRANSFER_RATE)
			return set_step(ENGINE_STEP_FILTER, loop_filter)
	for(var/obj/machinery/atmospherics/components/unary/thermomachine/freezer in get_engine_atmos())
		if((!freezer.on || freezer.target_temperature > freezer.min_temperature) && !freezer.panel_open && !(freezer.machine_stat & (BROKEN|NOPOWER)))
			return set_step(ENGINE_STEP_FREEZER, freezer)
	return plan_emitter_step()

/**
 * The emitter part of the setup. Every emitter whose beam reaches the crystal, straight or off reflectors, gets wired
 * and welded. The first goes on once the chamber is safe, then one more at a time while the engine has room for it.
 * With no emitter aimed, or all of them firing and room for more, a loose one gets hauled to a free firing spot.
 */
/datum/amas_task/start_engine/proc/plan_emitter_step()
	var/list/aimed = amas_aimed_emitters(crystal)
	var/list/ready = list()
	var/firing = 0
	for(var/obj/machinery/power/emitter/emitter as anything in aimed)
		if(emitter.anchored && emitter.welded)
			ready += emitter
			if(emitter.active)
				firing++
			continue
		var/list/run = amas_cable_run_to(get_turf(emitter))
		if(isnull(run))
			continue
		if(length(run))
			if(isnull(amas_carried_coil(brain.body)))
				continue
			return set_step(ENGINE_STEP_WIRE, run[length(run)])
		return set_step(ENGINE_STEP_WELD, emitter)
	if(!length(ready))
		return plan_haul_step(aimed)
	// Solars first, so power keeps coming in if the engine has to be shut down
	if(amas_solars_waiting(crystal.z))
		return null
	if(!may_add_emitter(firing))
		return null
	for(var/obj/machinery/power/emitter/emitter as anything in ready)
		if(!emitter.active)
			return set_step(ENGINE_STEP_START, emitter)
	return plan_haul_step(aimed)

/// Whether another emitter may go on now: the first once the chamber is safe, more once the engine has room and has settled
/datum/amas_task/start_engine/proc/may_add_emitter(firing)
	if(!firing)
		return amas_engine_safe_to_start(crystal)
	if(world.time < SSamas.engine_ramped_at + AMAS_ENGINE_RAMP_DELAY)
		return FALSE
	return amas_engine_can_take_more(crystal)

/// Brings a loose emitter in the engine to a free firing spot, if there is one and it can be wired in
/datum/amas_task/start_engine/proc/plan_haul_step(list/aimed)
	var/list/spots = amas_engine_firing_spots(crystal)
	for(var/turf/spot as anything in spots)
		if(locate(/obj/machinery/power/emitter) in spot)
			spots -= spot
	if(isnull(firing_spot) || !(firing_spot in spots) || isnull(amas_cable_run_to(firing_spot)))
		firing_spot = null
		for(var/turf/spot as anything in spots)
			if(!isnull(amas_cable_run_to(spot)))
				firing_spot = spot
				firing_dir = spots[spot]
				break
	if(isnull(firing_spot))
		return null
	if(QDELETED(hauled) || hauled.welded || !amas_in_engine(hauled) || (hauled in aimed))
		hauled = find_loose_emitter(aimed)
	if(isnull(hauled))
		return null
	if(brain.body.pulling == hauled)
		return set_step(ENGINE_STEP_PLACE_EMITTER, firing_spot)
	return set_step(ENGINE_STEP_FETCH_EMITTER, hauled)

/// The closest emitter in the engine that is not bolted down and not already firing at the crystal
/datum/amas_task/start_engine/proc/find_loose_emitter(list/aimed)
	var/obj/machinery/power/emitter/best
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(emitter.welded || (emitter in aimed) || emitter.z != crystal.z || get_dist(emitter, crystal) > AMAS_ENGINE_RANGE || !amas_in_engine(emitter))
			continue
		if(isnull(best) || get_dist(brain.body, emitter) < get_dist(brain.body, best))
			best = emitter
	return best

/// Sets the step and what we work on. A canister step also names the port it goes on.
/datum/amas_task/start_engine/proc/set_step(new_step, atom/new_target, atom/second)
	step = new_step
	target = new_target
	port_for_canister = second
	work_time = new_step == ENGINE_STEP_WIRE ? AMAS_ENGINE_WIRE_TIME : AMAS_ENGINE_STEP_TIME
	switch(new_step)
		if(ENGINE_STEP_CANISTER, ENGINE_STEP_FETCH_EMITTER, ENGINE_STEP_PLACE_EMITTER)
			tool_type = /obj/item/wrench
		if(ENGINE_STEP_SWAP)
			tool_type = /obj/item/pipe_dispenser
		if(ENGINE_STEP_WIRE)
			tool_type = /obj/item/stack/cable_coil
		if(ENGINE_STEP_WELD)
			tool_type = /obj/item/weldingtool
		else
			tool_type = null
	return step

/datum/amas_task/start_engine/start_job(mob/living/worker)
	switch(step)
		if(ENGINE_STEP_CANISTER)
			playsound(target, 'sound/items/tools/ratchet.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] starts wrenching [target] onto [port_for_canister]."))
			target.balloon_alert_to_viewers("connecting...")
		if(ENGINE_STEP_SWAP)
			playsound(target, 'sound/items/tools/ratchet.ogg', 50, TRUE)
			var/obj/machinery/atmospherics/new_kind = swap_to
			worker.visible_message(span_notice("[worker] starts unwrenching [target] to put in \a [initial(new_kind.name)]."))
			target.balloon_alert_to_viewers("swapping out...")
		if(ENGINE_STEP_CHAMBER_AIR)
			playsound(target, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
			worker.visible_message(span_notice("[worker] configures the Supermatter air alarm."))
		if(ENGINE_STEP_PUMP, ENGINE_STEP_FILTER)
			playsound(target, 'sound/machines/click.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] checks the gauges on [target] and turns it up all the way."))
		if(ENGINE_STEP_FREEZER)
			playsound(target, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
			worker.visible_message(span_notice("[worker] dials [target] down to its coldest setting."))
		if(ENGINE_STEP_FETCH_EMITTER)
			playsound(target, 'sound/items/tools/ratchet.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] unbolts [target] and gets a grip on it."))
			target.balloon_alert_to_viewers("unbolting...")
		if(ENGINE_STEP_PLACE_EMITTER)
			worker.visible_message(span_notice("[worker] lines [hauled] up on the crystal."))
			hauled.balloon_alert_to_viewers("lining up...")
		if(ENGINE_STEP_WIRE)
			playsound(target, 'sound/items/deconstruct.ogg', 25, TRUE)
			worker.visible_message(span_notice("[worker] starts running cable to the emitter."))
		if(ENGINE_STEP_WELD)
			playsound(target, 'sound/items/tools/welder.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] starts welding [target] to the floor."))
			target.balloon_alert_to_viewers("welding...")
		if(ENGINE_STEP_START)
			playsound(target, 'sound/machines/terminal/terminal_prompt_confirm.ogg', 50, FALSE)
			worker.visible_message(span_notice("[worker] reads the chamber gauges, then reaches for [target]'s switch."))
			target.balloon_alert_to_viewers("checking the chamber...")

/datum/amas_task/start_engine/do_job(mob/living/worker)
	switch(step)
		if(ENGINE_STEP_CANISTER)
			var/obj/machinery/portable_atmospherics/canister/canister = target
			if(port_for_canister && !port_for_canister.connected_device && canister.connect(port_for_canister))
				worker.visible_message(span_notice("[worker] wrenches [canister] onto [port_for_canister]."))
				brain.log_activity("Connected a nitrogen canister in [get_area_name(canister, TRUE)].")
		if(ENGINE_STEP_SWAP)
			var/obj/machinery/atmospherics/components/binary/old = target
			if(QDELETED(old) || isnull(swap_to))
				return
			var/old_name = old.name
			var/list/atmos = get_engine_atmos()
			atmos -= old
			var/obj/machinery/atmospherics/components/binary/fresh = amas_swap_atmos_device(old, swap_to)
			if(isnull(fresh))
				return
			atmos += fresh
			if(istype(fresh, /obj/machinery/atmospherics/components/binary/volume_pump))
				amas_set_to_max(fresh)
				fresh.set_on(TRUE)
			playsound(fresh, 'sound/items/tools/ratchet.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] fastens [fresh] where [old_name] was."))
			brain.log_activity("Swapped [old_name] for [fresh] in [get_area_name(fresh, TRUE)].")
			fresh.investigate_log("replaced [old_name] by AMAS ([worker.real_name])", INVESTIGATE_ATMOS)
		if(ENGINE_STEP_CHAMBER_AIR)
			var/area/chamber = get_area(crystal)
			for(var/obj/machinery/atmospherics/components/unary/device as anything in amas_chamber_air_to_set(chamber))
				amas_set_chamber_air(device)
			brain.log_activity("Set the supermatter chamber's vents and scrubbers.")
		if(ENGINE_STEP_PUMP, ENGINE_STEP_FILTER)
			var/obj/machinery/atmospherics/components/machine = target
			amas_set_to_max(machine)
			machine.set_on(TRUE)
			worker.visible_message(span_notice("[worker] switches on [machine]."))
			brain.log_activity("Switched on [machine] in [get_area_name(machine, TRUE)].")
			machine.investigate_log("was turned on by AMAS ([worker.real_name])", INVESTIGATE_ATMOS)
		if(ENGINE_STEP_FREEZER)
			var/obj/machinery/atmospherics/components/unary/thermomachine/freezer = target
			freezer.target_temperature = freezer.min_temperature
			freezer.set_on(TRUE)
			freezer.update_appearance(UPDATE_ICON)
		if(ENGINE_STEP_FETCH_EMITTER)
			var/obj/machinery/power/emitter/emitter = target
			if(emitter.welded)
				return
			emitter.set_anchored(FALSE)
			worker.start_pulling(emitter)
		if(ENGINE_STEP_PLACE_EMITTER)
			if(QDELETED(hauled) || hauled.welded || !firing_spot || !amas_emitter_spot_clear(firing_spot))
				return
			worker.stop_pulling()
			hauled.forceMove(firing_spot)
			hauled.setDir(firing_dir)
			hauled.set_anchored(TRUE)
			playsound(hauled, 'sound/items/tools/ratchet.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] bolts [hauled] down, aimed at [crystal]."))
			brain.log_activity("Set up an emitter on [crystal] in [get_area_name(hauled, TRUE)].")
			hauled = null
		if(ENGINE_STEP_WIRE)
			var/turf/spot = target
			var/obj/item/stack/cable_coil/coil = amas_carried_coil(worker)
			if(isnull(coil) || amas_has_power_cable(spot))
				return
			amas_lay_cable(spot, CABLE_LAYER_2, coil)
			worker.visible_message(span_notice("[worker] lays a length of cable toward the emitter."))
		if(ENGINE_STEP_WELD)
			var/obj/machinery/power/emitter/emitter = target
			emitter.set_anchored(TRUE)
			emitter.welded = TRUE
			emitter.connect_to_network()
			update_cable_icons_on_turf(get_turf(emitter))
			worker.visible_message(span_notice("[worker] welds [emitter] to the floor."))
		if(ENGINE_STEP_START)
			var/obj/machinery/power/emitter/emitter = target
			if(emitter.active)
				return
			var/firing = 0
			for(var/obj/machinery/power/emitter/other as anything in amas_aimed_emitters(crystal))
				if(other.active)
					firing++
			if(!may_add_emitter(firing))
				return
			if(emitter.interact(worker) == FALSE)
				return
			SSamas.engine_ramped_at = world.time
			if(!firing)
				SSamas.engine_started(crystal, worker)
				brain.log_activity("Started the supermatter: the chamber is [round(amas_chamber_nitrogen(crystal) * 100)]% nitrogen.")
				return
			emitter.investigate_log("turned on by AMAS ([worker.real_name]) as emitter [firing + 1] on the supermatter", INVESTIGATE_ENGINE)
			brain.log_activity("Brought another emitter onto the supermatter: [firing + 1] firing.")

/// Whether a canister holds nitrogen to cool the engine with
/proc/amas_is_nitrogen_canister(obj/machinery/portable_atmospherics/canister/canister)
	if(!istype(canister))
		return FALSE
	var/total = canister.air_contents.total_moles()
	if(total < 1)
		return FALSE
	return (canister.air_contents.moles[/datum/gas/nitrogen] || 0) / total >= 0.9

/**
 * The chamber's vents and scrubbers, set the way engineers set them from the chamber air alarm:
 * vents push in everything the loop brings, with no pressure limit inside or out, and scrubbers siphon
 * everything back out over a wide area. The loop's filters decide what stays.
 */
/proc/amas_chamber_air_to_set(area/chamber)
	. = list()
	if(isnull(chamber))
		return
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/vent as anything in chamber.air_vents)
		if(!vent.on || vent.pump_direction != ATMOS_DIRECTION_RELEASING || vent.pressure_checks != ATMOS_INTERNAL_BOUND || vent.internal_pressure_bound != 0)
			. += vent
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in chamber.air_scrubbers)
		if(!scrubber.on || scrubber.scrubbing != ATMOS_DIRECTION_SIPHONING || !scrubber.widenet)
			. += scrubber

/// Sets one chamber vent or scrubber as [/proc/amas_chamber_air_to_set] wants it
/proc/amas_set_chamber_air(obj/machinery/atmospherics/components/unary/device)
	if(istype(device, /obj/machinery/atmospherics/components/unary/vent_pump))
		var/obj/machinery/atmospherics/components/unary/vent_pump/vent = device
		vent.on = TRUE
		vent.pump_direction = ATMOS_DIRECTION_RELEASING
		vent.pressure_checks = ATMOS_INTERNAL_BOUND
		vent.internal_pressure_bound = 0
	else if(istype(device, /obj/machinery/atmospherics/components/unary/vent_scrubber))
		var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber = device
		scrubber.on = TRUE
		scrubber.set_scrubbing(ATMOS_DIRECTION_SIPHONING)
		scrubber.set_widenet(TRUE)
	device.update_appearance(UPDATE_ICON)
	device.investigate_log("was set up for the supermatter chamber by AMAS", INVESTIGATE_ATMOS)

/// The air alarm that runs the chamber's vents and scrubbers, if one is near the crystal
/proc/amas_chamber_air_alarm(area/chamber, obj/machinery/power/supermatter_crystal/crystal)
	for(var/obj/machinery/airalarm/alarm as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/airalarm))
		if(alarm.my_area == chamber && alarm.z == crystal.z && get_dist(alarm, crystal) <= AMAS_ENGINE_RANGE && !(alarm.machine_stat & (BROKEN|NOPOWER)))
			return alarm

/**
 * The pipelines of the engine's gas loop: the chamber's vent and scrubber lines and the freezer lines, and every line
 * joined to them through a pump, an open digital valve or a filter. A line only counts if it stays in the engine rooms,
 * ends in no vent outside the chamber and has no canister port: that keeps out the nitrogen feed, the waste line to space
 * and any line from station atmos. Maps differ on which filter port is waste, so the vents decide, not the port.
 */
/proc/amas_engine_loop_lines(list/engine_atmos, area/chamber, list/start_lines, list/feed_lines)
	var/list/loop = start_lines.Copy()
	var/list/checked = list()
	var/grew = TRUE
	while(grew)
		grew = FALSE
		for(var/obj/machinery/atmospherics/components/machine as anything in engine_atmos)
			if(QDELETED(machine))
				continue
			var/list/pairs
			if(istype(machine, /obj/machinery/atmospherics/components/trinary/filter))
				// A filter joins its input to both of its outputs
				pairs = list(list(machine.parents[1], machine.parents[2]), list(machine.parents[1], machine.parents[3]))
			else if(istype(machine, /obj/machinery/atmospherics/components/binary/pump) || istype(machine, /obj/machinery/atmospherics/components/binary/volume_pump) || (istype(machine, /obj/machinery/atmospherics/components/binary/valve/digital) && machine.on))
				pairs = list(list(machine.parents[1], machine.parents[2]))
			else
				continue
			for(var/list/pair as anything in pairs)
				var/datum/pipeline/side_a = pair[1]
				var/datum/pipeline/side_b = pair[2]
				if(isnull(side_a) || isnull(side_b) || ((side_a in loop) == (side_b in loop)))
					continue
				var/datum/pipeline/other = (side_a in loop) ? side_b : side_a
				if(checked[other] || (other in feed_lines))
					continue
				checked[other] = TRUE
				if(!amas_engine_loop_line_ok(other, chamber))
					continue
				loop += other
				grew = TRUE
	return loop

/// Whether a pipeline can be part of the engine loop: all in the engine rooms, no vents outside the chamber, no canister ports
/proc/amas_engine_loop_line_ok(datum/pipeline/line, area/chamber)
	for(var/obj/machinery/atmospherics/pipe/pipe as anything in line.members)
		// The cooling loop runs out through radiators in space. Station air never uses heat exchange pipe.
		if(!amas_in_engine(pipe) && !istype(pipe, /obj/machinery/atmospherics/pipe/heat_exchanging))
			return FALSE
	for(var/obj/machinery/atmospherics/components/machine as anything in line.other_atmos_machines)
		if(!amas_in_engine(machine) || istype(machine, /obj/machinery/atmospherics/components/unary/portables_connector))
			return FALSE
		if(get_area(machine) == chamber)
			continue
		if(istype(machine, /obj/machinery/atmospherics/components/unary/vent_pump) || istype(machine, /obj/machinery/atmospherics/components/unary/vent_scrubber) || istype(machine, /obj/machinery/atmospherics/components/unary/outlet_injector) || istype(machine, /obj/machinery/atmospherics/components/unary/passive_vent))
			return FALSE
	return TRUE

/**
 * Takes a binary atmos device out of the pipe and fastens a new one of another kind in its place, on the same layer,
 * facing the same way, in the same pipe colour, keeping a name the map gave it. Returns the new device.
 */
/proc/amas_swap_atmos_device(obj/machinery/atmospherics/components/binary/old, new_type)
	var/turf/spot = old.loc
	if(!isturf(spot))
		return null
	var/facing = old.dir
	var/layer = old.piping_layer
	var/colour = old.pipe_color
	var/mapped_name = old.override_naming ? old.name : null
	old.relocate_airs()
	qdel(old)
	var/obj/machinery/atmospherics/components/binary/fresh = new new_type(spot, null, facing)
	fresh.on_construction(null, colour, layer)
	if(mapped_name)
		fresh.name = mapped_name
		fresh.override_naming = TRUE
	fresh.update_appearance()
	return fresh

/// Whether a pump is turned all the way up, as engineers run the engine's pumps
/proc/amas_pump_at_max(obj/machinery/atmospherics/components/binary/pump)
	if(istype(pump, /obj/machinery/atmospherics/components/binary/pump))
		var/obj/machinery/atmospherics/components/binary/pump/pressure_pump = pump
		return pressure_pump.target_pressure >= MAX_OUTPUT_PRESSURE
	if(istype(pump, /obj/machinery/atmospherics/components/binary/volume_pump))
		var/obj/machinery/atmospherics/components/binary/volume_pump/volume_pump = pump
		return volume_pump.transfer_rate >= MAX_TRANSFER_RATE
	return TRUE

/// Turns a pump or filter all the way up, like alt-clicking it
/proc/amas_set_to_max(obj/machinery/atmospherics/components/machine)
	if(istype(machine, /obj/machinery/atmospherics/components/binary/pump))
		var/obj/machinery/atmospherics/components/binary/pump/pressure_pump = machine
		pressure_pump.target_pressure = MAX_OUTPUT_PRESSURE
	else if(istype(machine, /obj/machinery/atmospherics/components/binary/volume_pump))
		var/obj/machinery/atmospherics/components/binary/volume_pump/volume_pump = machine
		volume_pump.transfer_rate = MAX_TRANSFER_RATE
	else if(istype(machine, /obj/machinery/atmospherics/components/trinary/filter))
		var/obj/machinery/atmospherics/components/trinary/filter/loop_filter = machine
		loop_filter.transfer_rate = MAX_TRANSFER_RATE

/// How much of the chamber's gas is nitrogen, from 0 to 1
/proc/amas_chamber_nitrogen(obj/machinery/power/supermatter_crystal/crystal)
	var/turf/crystal_turf = get_turf(crystal)
	var/datum/gas_mixture/air = crystal_turf?.return_air()
	var/total = air?.total_moles()
	if(!total)
		return 0
	return (air.moles[/datum/gas/nitrogen] || 0) / total

/datum/controller/subsystem/amas
	/// The crystal AMAS started, which it keeps an eye on
	var/datum/weakref/engine_ref
	/// When AMAS last shut the engine off, by world.time
	var/engine_tripped_at = 0
	/// When AMAS last turned an emitter on at the crystal, so the next one waits for the engine to settle
	var/engine_ramped_at = 0
	/// How many times AMAS shut the engine off this round
	var/engine_trips = 0
	/// Raises the power alarm when AMAS shuts the engine off
	var/datum/alarm_handler/engine_alarm

/// Whether AMAS may turn the emitters on for this crystal: not too soon after shutting it off, and not after shutting it off too often
/datum/controller/subsystem/amas/proc/engine_may_start(obj/machinery/power/supermatter_crystal/crystal)
	if(engine_trips >= AMAS_ENGINE_MAX_TRIPS)
		return FALSE
	return !engine_tripped_at || world.time - engine_tripped_at >= AMAS_ENGINE_RESTART_DELAY

/// Called when a unit turns an emitter on: from now on AMAS watches this crystal
/datum/controller/subsystem/amas/proc/engine_started(obj/machinery/power/supermatter_crystal/crystal, mob/living/worker)
	engine_ref = WEAKREF(crystal)
	if(engine_alarm)
		engine_alarm.clear_alarm(ALARM_POWER)
	dispatch_radio(worker, "Supermatter is running on a low power nitrogen start. I'll keep an eye on it.", RADIO_CHANNEL_ENGINEERING)
	log_game("AMAS: [worker.real_name] started the supermatter at [AREACOORD(crystal)].")
	crystal.investigate_log("was started by AMAS ([worker.real_name]).", INVESTIGATE_ENGINE)

/**
 * Checks on the crystal AMAS started. If it runs hot or takes damage, every emitter firing at it goes off,
 * engineering hears it on the radio, and a power alarm goes up so the engineers follow up. Called from SSamas.fire.
 */
/datum/controller/subsystem/amas/proc/watch_engine()
	var/obj/machinery/power/supermatter_crystal/crystal = engine_ref?.resolve()
	if(QDELETED(crystal))
		engine_ref = null
		return
	if(!amas_may_run_engine())
		return
	if(crystal.damage < AMAS_ENGINE_TRIP_DAMAGE && crystal.get_status() <= SUPERMATTER_NORMAL)
		return
	var/list/stopped = list()
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(!emitter.active || emitter.z != crystal.z || get_dist(emitter, crystal) > AMAS_ENGINE_RANGE || !amas_in_engine(emitter))
			continue
		emitter.active = FALSE
		emitter.update_appearance()
		SEND_SIGNAL(emitter, COMSIG_EMITTER_MACHINE_SET_ON, FALSE)
		emitter.investigate_log("turned OFF by AMAS: the supermatter was at [round(crystal.get_integrity_percent(), 0.1)]% integrity", INVESTIGATE_ENGINE)
		stopped += emitter
	if(!length(stopped))
		return
	engine_trips++
	engine_tripped_at = world.time
	engine_ref = null
	var/integrity = round(crystal.get_integrity_percent(), 0.1)
	var/why = crystal.damage > 0 ? "it is at [integrity]% integrity" : "the chamber is running hot"
	if(isnull(engine_alarm))
		engine_alarm = new(crystal)
	engine_alarm.send_alarm(ALARM_POWER, crystal)
	dispatch_radio(ai_core || stopped[1], "Supermatter shut down: [why]. Emitters are off. An engineer needs to check the engine before it is restarted.", RADIO_CHANNEL_ENGINEERING)
	log_game("AMAS: shut the supermatter at [AREACOORD(crystal)] down ([why]), [length(stopped)] emitters off.")
	message_admins("AMAS shut the supermatter down: [why]. [ADMIN_VERBOSEJMP(crystal)]")

#undef AMAS_ENGINE_CHOICE_SUPERMATTER
#undef ENGINE_STEP_CANISTER
#undef ENGINE_STEP_SWAP
#undef ENGINE_STEP_CHAMBER_AIR
#undef ENGINE_STEP_PUMP
#undef ENGINE_STEP_FILTER
#undef ENGINE_STEP_FREEZER
#undef ENGINE_STEP_FETCH_EMITTER
#undef ENGINE_STEP_PLACE_EMITTER
#undef ENGINE_STEP_WIRE
#undef ENGINE_STEP_WELD
#undef ENGINE_STEP_START
