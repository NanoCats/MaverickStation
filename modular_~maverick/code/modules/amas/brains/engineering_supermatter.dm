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
/datum/amas_globals/var/list/engine_area_types

/datum/controller/subsystem/amas
	/// Turfs where engineering fitted a feed volume pump, which stays a pump and is never swapped again for a valve
	var/list/turf/engine_feed_pump_spots = list()

/// The engine choice option for the crystal, as the beacon spells it
#define AMAS_ENGINE_CHOICE_SUPERMATTER "Supermatter Crystal"

// Steps of setting up the engine, in the order they are done
#define ENGINE_STEP_CANISTER "canister"
#define ENGINE_STEP_SWAP "swap"
#define ENGINE_STEP_CHAMBER_AIR "chamber air"
#define ENGINE_STEP_PUMP "pump"
#define ENGINE_STEP_FILTER "filter"
#define ENGINE_STEP_FREEZER "freezer"
#define ENGINE_STEP_FETCH_REFLECTOR "fetch reflector"
#define ENGINE_STEP_PLACE_REFLECTOR "place reflector"
#define ENGINE_STEP_TURN_REFLECTOR "turn reflector"
#define ENGINE_STEP_FETCH_EMITTER "fetch emitter"
#define ENGINE_STEP_PLACE_EMITTER "place emitter"
#define ENGINE_STEP_WIRE "wire"
#define ENGINE_STEP_WELD "weld"
#define ENGINE_STEP_START "start"
#define ENGINE_STEP_PRINT_EMITTER "print emitter"
#define ENGINE_STEP_PRINT_BOX "print box"
#define ENGINE_STEP_DISMANTLE "dismantle"
#define ENGINE_STEP_UNWELD "unweld"

/// Whether something is part of a supermatter engine
/proc/amas_in_engine(atom/thing)
	var/area/place = get_area(thing)
	return is_type_in_typecache(place, GLOB.amas.engine_area_types)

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
/proc/amas_beam_passes(turf/spot, ignore_mobs = FALSE)
	if(isnull(spot) || spot.density)
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(!thing.density || istype(thing, /obj/structure/grille) || istype(thing, /obj/structure/window))
			continue
		// Someone standing in a live beam takes the shot, and the beam goes on once they step out
		if(ignore_mobs && ismob(thing))
			continue
		return FALSE
	return TRUE

/**
 * Which way a reflector turns a laser coming in at this angle, the way the reflector's own code does it. Null if it stops the beam.
 * Pass turned_to to work it out as if the reflector were turned to that angle.
 */
/proc/amas_reflected_angle(obj/structure/reflector/reflector, beam_angle, turned_to)
	var/facing = isnull(turned_to) ? reflector.rotation_angle : turned_to
	if(istype(reflector, /obj/structure/reflector/box))
		return SIMPLIFY_DEGREES(facing)
	var/incidence = GET_ANGLE_OF_INCIDENCE(facing, (beam_angle + 180))
	if(istype(reflector, /obj/structure/reflector/single) && abs(incidence) > 90 && abs(incidence) < 270)
		return null
	return SIMPLIFY_DEGREES(facing + incidence)

/**
 * What a reflector has to be turned to, to send a laser coming in at beam_angle off at wanted_angle. Null if it can't.
 * A box sends everything out its own way. A mirror bounces the beam, so it sits halfway between the two:
 * out = 2 * facing - in - 180, which puts the facing at (out + in + 180) / 2, or that turned half round.
 */
/proc/amas_reflector_angle_for(obj/structure/reflector/reflector, beam_angle, wanted_angle)
	if(istype(reflector, /obj/structure/reflector/box))
		return round(SIMPLIFY_DEGREES(wanted_angle), 0.1)
	var/facing = round(SIMPLIFY_DEGREES((wanted_angle + beam_angle + 180) / 2), 0.1)
	for(var/option in list(facing, SIMPLIFY_DEGREES(facing + 180)))
		if(!isnull(amas_reflected_angle(reflector, beam_angle, option)))
			return option
	return null

/// The angle from one tile's middle to another's, 0 being north and going clockwise, the way projectiles count it
/proc/amas_angle_between(turf/origin, turf/destination)
	return delta_to_angle(destination.x - origin.x, destination.y - origin.y)

/// A reflector a laser of this kind bounces off, on this tile
/proc/amas_beam_reflector(turf/spot, projectile_type)
	for(var/obj/structure/reflector/reflector in spot)
		if(reflector.finished && reflector.allowed_projectile_typecache[projectile_type])
			return reflector
	return null

/**
 * Follows a laser from the middle of a tile, at any angle, crossing tiles exactly the way a projectile does: it steps over
 * whichever tile edge it reaches first, and over a corner only when it hits one dead on. Windows and grilles let it through.
 * A reflector turns it, but only when the beam comes in straight off a side, not over a corner, because that is all a reflector
 * takes. The beam then goes on from the reflector's middle, as real ones do.
 *
 * Returns every tile the beam crosses, the goal last, or null if it never gets there.
 * Arguments:
 * * start - the tile the beam starts in the middle of
 * * beam_angle - which way it goes, 0 north and clockwise
 * * projectile_type - what the beam is, because reflectors only take some kinds
 * * goal - the tile it should end on
 * * turns - reflector to angle, to trace as if those reflectors were turned that way
 * * reflectors_hit - if passed, gets every reflector the beam bounces off
 * * crossed - if passed, gets every tile the beam crosses, whether or not it gets to the goal
 * * ignore_mobs - trace on through anyone standing in the way, as a live beam does once they move
 */
/proc/amas_trace_beam(turf/start, beam_angle, projectile_type, turf/goal, list/turns, list/reflectors_hit, list/crossed, ignore_mobs = FALSE)
	if(isnull(start) || isnull(goal) || start.z != goal.z)
		return null
	var/list/path = list()
	var/turf/current = start
	// Where in the tile the beam is, from its bottom left corner, in tiles
	var/along_x = 0.5
	var/along_y = 0.5
	var/bounces = 0
	var/travelled = 0
	while(travelled < AMAS_ENGINE_BEAM_REACH)
		var/step_x = sin(beam_angle)
		var/step_y = cos(beam_angle)
		if(abs(step_x) < 0.0001)
			step_x = 0
		if(abs(step_y) < 0.0001)
			step_y = 0
		var/to_x = INFINITY
		var/to_y = INFINITY
		if(step_x)
			to_x = ((step_x > 0 ? 1 : 0) - along_x) / step_x
		if(step_y)
			to_y = ((step_y > 0 ? 1 : 0) - along_y) / step_y
		var/distance = min(to_x, to_y)
		var/shift_x = to_x - distance < 0.0001 ? sign(step_x) : 0
		var/shift_y = to_y - distance < 0.0001 ? sign(step_y) : 0
		along_x = clamp(along_x + step_x * distance - shift_x, 0, 1)
		along_y = clamp(along_y + step_y * distance - shift_y, 0, 1)
		travelled += distance
		var/turf/next = locate(current.x + shift_x, current.y + shift_y, current.z)
		if(isnull(next))
			return null
		var/over_corner = shift_x && shift_y
		// Over a corner, both tiles beside it have to let the beam by too
		if(over_corner && (!amas_beam_passes(locate(current.x + shift_x, current.y, current.z), ignore_mobs) || !amas_beam_passes(locate(current.x, current.y + shift_y, current.z), ignore_mobs)))
			return null
		current = next
		path += current
		crossed?.Add(current)
		if(current == goal)
			return path
		var/obj/structure/reflector/reflector = amas_beam_reflector(current, projectile_type)
		if(reflector)
			if(over_corner || bounces >= AMAS_ENGINE_MAX_BOUNCES)
				return null
			var/new_angle = amas_reflected_angle(reflector, beam_angle, turns?[reflector])
			if(isnull(new_angle))
				return null
			if(!isnull(reflectors_hit))
				reflectors_hit[reflector] = beam_angle
			beam_angle = new_angle
			along_x = 0.5
			along_y = 0.5
			bounces++
			travelled = 0
			continue
		if(!amas_beam_passes(current, ignore_mobs))
			return null
	return null

/**
 * Follows an emitter's beam from its muzzle to see whether it reaches the crystal, straight or off reflectors at any angle.
 * Returns the tiles it crosses, or null if it does not get there.
 */
/proc/amas_emitter_beam_path(obj/machinery/power/emitter/emitter, obj/machinery/power/supermatter_crystal/crystal, list/reflectors_hit)
	if(!(emitter.dir in GLOB.cardinals))
		return null
	return amas_trace_beam(get_turf(emitter), dir2angle(emitter.dir), emitter.projectile_type, get_turf(crystal), null, reflectors_hit)

/// Whether an emitter's beam reaches the crystal, straight or off reflectors at any angle
/proc/amas_beam_reaches(obj/machinery/power/emitter/emitter, obj/machinery/power/supermatter_crystal/crystal)
	return !isnull(amas_emitter_beam_path(emitter, crystal))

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
	return isnull(amas_engine_ramp_hold(crystal))

/// Shared by the planner and the behaviour report.
/proc/amas_engine_ramp_hold(obj/machinery/power/supermatter_crystal/crystal)
	if(crystal.damage > 0 || crystal.get_status() > SUPERMATTER_NORMAL)
		return "damage or abnormal status"
	if(crystal.internal_energy > POWER_PENALTY_THRESHOLD * AMAS_ENGINE_RAMP_POWER_SHARE)
		return "internal energy above margin"
	var/turf/crystal_turf = get_turf(crystal)
	var/datum/gas_mixture/air = crystal_turf?.return_air()
	if(isnull(air))
		return "no chamber reading"
	if(air.temperature >= crystal.temp_limit - AMAS_ENGINE_RAMP_HEAT_MARGIN)
		return "chamber temperature above margin"
	return null

/// Whether an emitter can stand on this tile: open floor, nothing solid on it but maybe an emitter
/proc/amas_emitter_spot_clear(turf/spot, stock_ok = FALSE)
	if(!isfloorturf(spot) || spot.density)
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(!thing.density || istype(thing, /obj/machinery/power/emitter))
			continue
		// Planning around a room already set up, the reflectors in it are stock that can be moved
		if(stock_ok && istype(thing, /obj/structure/reflector))
			continue
		return FALSE
	return TRUE

/**
 * Tiles outside the chamber where an emitter would hit the crystal, to which way it would face.
 * Walks out from the crystal in each direction through the chamber and its windows, and takes the first clear floor in the room.
 */
/proc/amas_engine_firing_spots(obj/machinery/power/supermatter_crystal/crystal, stock_ok = FALSE)
	. = list()
	var/area/chamber = get_area(crystal)
	var/datum/amas_emitter_room/room = amas_emitter_room(chamber)
	for(var/direction in GLOB.cardinals)
		var/turf/check = get_turf(crystal)
		for(var/i in 1 to AMAS_ENGINE_FIRING_RANGE)
			check = get_step(check, direction)
			if(isnull(check) || !amas_in_engine(check))
				break
			// Past the hallway on Delta, say, to the emitter room behind it, where the map keeps its emitters
			if(get_area(check) != chamber && amas_emitter_spot_clear(check, stock_ok) && room?.allows(check))
				.[check] = REVERSE_DIR(direction)
				break
			// Someone standing in the chamber is no wall: they step out of the way
			if(!amas_beam_passes(check, ignore_mobs = TRUE))
				break

/// What AMAS worked out about each chamber's emitter room, by chamber area: an /datum/amas_emitter_room
/datum/amas_globals/var/list/emitter_rooms = list()

/datum/controller/subsystem/amas
	/// When an engineer last found the engine waiting on an unidentified emitter workspace, or 0
	var/engine_workspace_unknown_at = 0

/**
 * Engine work on hold because the emitter workspace was not identified and nothing is aimed at the crystal. The
 * engineers report it and get on with everything else.
 */
/datum/amas_brain/engineering/proc/engine_holdup()
	if(!SSamas.engine_workspace_unknown_at || world.time > SSamas.engine_workspace_unknown_at + AMAS_EMITTER_ROOM_RECHECK * 2)
		return null
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(QDELETED(crystal) || !amas_may_run_engine())
		return null
	var/datum/amas_emitter_room/room = amas_emitter_room(get_area(crystal))
	if(room?.status != AMAS_EMITTER_ROOM_FAILED)
		return null
	hold_code ||= AMAS_REASON_WORKSPACE_UNIDENTIFIED
	return "engine startup on hold: no emitter room identified and no emitter aimed at the crystal"

/**
 * Where the map keeps an engine's emitters, worked out once, at round start, before anyone moves them.
 *
 * Every emitter mapped near the crystal but outside the chamber is a clue. From each one it spreads over the floor it stands
 * on, stopping at walls, windows, doors and the chamber, to find the room it was put in. The result is one of four:
 *
 * - Identified: one bounded room holds the emitters. Emitters and reflectors go only in there.
 * - Several rooms: the emitters sit in more than one bounded room. Any of them will do.
 * - Open plan: every emitter stands in a space too big to be an emitter room, like a big open engine hall.
 *   Anywhere in the engine areas will do, the same as before.
 * - Failed: no mapped emitter to go by. AMAS then plans no new emitter or reflector positions at all, and only works
 *   with emitters already aimed at the crystal, so a bad guess never puts emitters out in a hallway. When that leaves
 *   the engine with nothing to start it, engineers report Workspace Unidentified and get on with their other work.
 *
 * A failed room is looked at again every AMAS_EMITTER_ROOM_RECHECK, and only worked out again when the emitters
 * wrenched down near the crystal have changed since the last look. The second look only takes bounded rooms: an
 * emitter someone left in a hallway is no reason to plan anywhere in the engine.
 *
 * An emitter standing in the open next to bounded rooms is left out, and the rooms are used.
 */
/datum/amas_emitter_room
	/// The supermatter chamber this is for
	var/area/chamber
	/// An AMAS_EMITTER_ROOM_ define
	var/status
	/// Tiles emitters and reflectors may go on, for identified and several rooms
	var/list/turf/tiles = list()
	/// How many bounded rooms were found
	var/rooms = 0
	/// Mapped emitters looked at, and how many of them stood in the open
	var/emitters = 0
	var/open_emitters = 0
	/// When it was worked out, or last looked at again
	var/noted_at = 0
	/// The crystal and the emitters wrenched down near it at the last look, to tell when they change
	var/signature

/datum/amas_emitter_room/New(area/new_chamber)
	chamber = new_chamber
	classify()
	signature = layout_signature()

/datum/amas_emitter_room/Destroy()
	chamber = null
	tiles = null
	return ..()

/datum/amas_emitter_room/proc/classify(anchored_only = FALSE)
	noted_at = world.time
	tiles = list()
	rooms = 0
	emitters = 0
	open_emitters = 0
	if(isnull(chamber))
		status = AMAS_EMITTER_ROOM_FAILED
		return
	var/atom/core = amas_engine_core(chamber)
	if(isnull(core))
		status = AMAS_EMITTER_ROOM_FAILED
		return
	var/list/turf/seen = list()
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		var/turf/spot = get_turf(emitter)
		if(isnull(spot) || get_area(spot) == chamber || !amas_in_engine(spot) || core.z != spot.z || get_dist(spot, core) > AMAS_ENGINE_FIRING_RANGE * 2)
			continue
		if(anchored_only && !emitter.anchored)
			continue
		emitters++
		if(seen[spot])
			continue
		var/list/turf/room = amas_emitter_room_from(spot, chamber)
		if(isnull(room))
			open_emitters++
			seen[spot] = TRUE
			continue
		rooms++
		for(var/turf/tile as anything in room)
			seen[tile] = TRUE
			tiles[tile] = TRUE
	if(rooms == 1)
		status = AMAS_EMITTER_ROOM_IDENTIFIED
	else if(rooms > 1)
		status = AMAS_EMITTER_ROOM_SEVERAL
	else if(open_emitters)
		status = AMAS_EMITTER_ROOM_OPEN
	else
		status = AMAS_EMITTER_ROOM_FAILED
	log_game("AMAS: emitter room for [chamber]: [describe()].")

/// The crystal and the emitters wrenched down near it, as text that changes when they do. Cheap: no flood fill.
/datum/amas_emitter_room/proc/layout_signature()
	var/atom/core = amas_engine_core(chamber)
	if(isnull(core))
		return "none"
	var/list/parts = list(REF(core))
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		var/turf/spot = get_turf(emitter)
		if(emitter.anchored && spot?.z == core.z && get_dist(spot, core) <= AMAS_ENGINE_FIRING_RANGE * 2 && get_area(spot) != chamber)
			parts += "[spot.x],[spot.y]"
	return jointext(sort_list(parts), ";")

/**
 * A second look at a failed room, when something may have changed: a crystal ordered in, emitters built and wrenched
 * down. Works the room out again only if the crystal or those emitters changed, and only takes bounded rooms.
 */
/datum/amas_emitter_room/proc/recheck()
	noted_at = world.time
	var/new_signature = layout_signature()
	if(new_signature == signature)
		return FALSE
	signature = new_signature
	classify(anchored_only = TRUE)
	if(status == AMAS_EMITTER_ROOM_OPEN)
		status = AMAS_EMITTER_ROOM_FAILED
		tiles = list()
		log_game("AMAS: emitter room for [chamber]: second look found only emitters in the open, still not identified.")
	return status != AMAS_EMITTER_ROOM_FAILED

/// Whether an emitter or a reflector may go on this tile
/datum/amas_emitter_room/proc/allows(turf/spot)
	switch(status)
		if(AMAS_EMITTER_ROOM_IDENTIFIED, AMAS_EMITTER_ROOM_SEVERAL)
			return !!tiles[spot]
		if(AMAS_EMITTER_ROOM_OPEN)
			return TRUE
	return FALSE

/// In plain words, for the panel and the behaviour report
/datum/amas_emitter_room/proc/describe()
	switch(status)
		if(AMAS_EMITTER_ROOM_IDENTIFIED)
			. = "identified, [length(tiles)] tiles"
		if(AMAS_EMITTER_ROOM_SEVERAL)
			. = "[rooms] rooms, [length(tiles)] tiles"
		if(AMAS_EMITTER_ROOM_OPEN)
			. = "open plan, anywhere in the engine"
		else
			. = "not found, no new emitter positions planned"
	. += " ([emitters] mapped [emitters == 1 ? "emitter" : "emitters"][open_emitters && status != AMAS_EMITTER_ROOM_OPEN ? ", [open_emitters] in the open and left out" : ""])"

/**
 * The bounded room an emitter stands in: the tiles reached from it without going through a wall, a window, a door, a grille
 * or into the chamber. Null if the space runs past AMAS_EMITTER_ROOM_MAX tiles, which no emitter room is.
 */
/proc/amas_emitter_room_from(turf/start, area/chamber)
	var/list/turf/room = list()
	room[start] = TRUE
	var/list/turf/queue = list(start)
	while(length(queue))
		var/turf/current = queue[queue.len]
		queue.len--
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || room[next] || isclosedturf(next) || get_area(next) == chamber || !amas_in_engine(next))
				continue
			if(locate(/obj/machinery/door) in next)
				continue
			if(locate(/obj/structure/grille) in next)
				continue
			if(amas_edge_closed_on(current, direction) || amas_edge_closed_on(next, REVERSE_DIR(direction)))
				continue
			room[next] = TRUE
			queue += next
			if(length(room) > AMAS_EMITTER_ROOM_MAX)
				return null
	return room

/// What AMAS knows of a chamber's emitter room, worked out the first time it is asked. SSamas asks at round start.
/proc/amas_emitter_room(area/chamber)
	if(isnull(chamber))
		return null
	var/datum/amas_emitter_room/known = GLOB.amas.emitter_rooms[chamber]
	if(known)
		if(known.status == AMAS_EMITTER_ROOM_FAILED && world.time >= known.noted_at + AMAS_EMITTER_ROOM_RECHECK)
			known.recheck()
		return known
	known = new(chamber)
	GLOB.amas.emitter_rooms[chamber] = known
	return known

/// What sits at the heart of a chamber: the crystal, or the engine choice beacon before one is ordered
/proc/amas_engine_core(area/chamber)
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(crystal && get_area(crystal) == chamber)
		return crystal
	for(var/obj/machinery/engine_choice/beacon as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice))
		if(get_area(beacon) == chamber)
			return beacon
	return null

/// Whether a tile is somewhere AMAS may put an emitter or a reflector, going by the emitter room
/proc/amas_in_emitter_room(turf/spot, area/chamber)
	var/datum/amas_emitter_room/room = amas_emitter_room(chamber)
	return room?.allows(spot)

/**
 * Notes the engine's emitter room before anyone has moved its emitters. Called once the round starts, with the blueprints.
 * On a map with an engine choice beacon there is no crystal yet, so the beacon's room stands in for the chamber.
 */
/datum/controller/subsystem/amas/proc/note_engine_room()
	var/atom/core = GLOB.main_supermatter_engine
	if(isnull(core))
		core = locate(/obj/machinery/engine_choice) in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice)
	if(core)
		amas_emitter_room(get_area(core))
		// Where a new shard goes if this crystal is ever lost
		engine_spot = get_turf(core)

/// What AMAS plans its emitters around: the beam the engine's emitters fire as built
#define AMAS_EMITTER_BEAM (/obj/machinery/power/emitter::projectile_type)

/**
 * Every tile the beams of these emitters cross on their way to the crystal, and the emitters' own tiles: nothing new may stand there.
 * Puts every reflector those beams bounce off into used.
 */
/proc/amas_beam_tiles(list/emitters, obj/machinery/power/supermatter_crystal/crystal, list/used)
	. = list()
	for(var/obj/machinery/power/emitter/emitter as anything in emitters)
		var/list/hit = list()
		var/list/path = amas_emitter_beam_path(emitter, crystal, hit)
		if(isnull(path))
			continue
		. |= path
		. |= get_turf(emitter)
		for(var/obj/structure/reflector/reflector as anything in hit)
			used[reflector] = TRUE

/**
 * The tile an emitter would stand on to shoot a beam travelling this way into a reflector: back from the reflector, past windows
 * and grilles, to the first clear floor outside the chamber. A tile with an emitter on it counts if that emitter already faces the right way.
 */
/proc/amas_reflector_feed_spot(turf/mirror_turf, travel, area/chamber)
	var/back = REVERSE_DIR(travel)
	var/turf/check = mirror_turf
	for(var/i in 1 to AMAS_ENGINE_FIRING_RANGE)
		check = get_step(check, back)
		if(isnull(check) || !amas_in_engine(check))
			return null
		var/obj/machinery/power/emitter/there = locate() in check
		if(there)
			return there.dir == travel ? check : null
		if(locate(/obj/structure/reflector) in check)
			return null
		if(get_area(check) != chamber && amas_emitter_spot_clear(check) && amas_in_emitter_room(check, chamber))
			return check
		if(!amas_beam_passes(check))
			return null
	return null

/**
 * Tiles where an emitter would hit the crystal off a reflector, at whatever angle the reflector has to send it.
 * Each spot maps to list(which way the emitter faces, the reflector, the angle to turn the reflector to or null if it is set right).
 * Works out the angle from the reflector to the crystal, then what the reflector must be turned to for a beam coming in from
 * each side, and traces the whole beam to check nothing is in the way. Reflectors already set right come first.
 * Only a reflector no other beam to the crystal goes through gets turned, and never one inside the chamber or locked.
 */
/proc/amas_reflector_firing_spots(obj/machinery/power/supermatter_crystal/crystal, list/aimed)
	var/list/set_right = list()
	var/list/to_turn = list()
	var/turf/crystal_turf = get_turf(crystal)
	var/area/chamber = get_area(crystal)
	var/list/used = list()
	var/list/busy = amas_beam_tiles(aimed, crystal, used)
	for(var/obj/structure/reflector/reflector in range(AMAS_ENGINE_FIRING_RANGE, crystal_turf))
		var/turf/mirror_turf = get_turf(reflector)
		if(!reflector.finished || mirror_turf == crystal_turf || !amas_in_engine(reflector))
			continue
		var/may_turn = reflector.can_rotate && !reflector.admin && get_area(reflector) != chamber && !used[reflector]
		var/wanted = amas_angle_between(mirror_turf, crystal_turf)
		for(var/travel in GLOB.cardinals)
			var/turf/spot = amas_reflector_feed_spot(mirror_turf, travel, chamber)
			if(isnull(spot) || (spot in busy) || set_right[spot] || to_turn[spot])
				continue
			var/beam_angle = dir2angle(travel)
			var/list/turns = null
			var/list/hit = list()
			var/list/path = amas_trace_beam(spot, beam_angle, AMAS_EMITTER_BEAM, crystal_turf, null, hit)
			if(isnull(path) || !hit[reflector])
				if(!may_turn)
					continue
				var/facing = amas_reflector_angle_for(reflector, beam_angle, wanted)
				if(isnull(facing))
					continue
				turns = list()
				turns[reflector] = facing
				hit = list()
				path = amas_trace_beam(spot, beam_angle, AMAS_EMITTER_BEAM, crystal_turf, turns, hit)
				if(isnull(path) || !hit[reflector])
					continue
			// The beam must not come back round through the emitter's own tile
			if(spot in path)
				continue
			if(turns)
				to_turn[spot] = list(travel, reflector, turns[reflector])
			else
				set_right[spot] = list(travel, reflector, null)
	return set_right + to_turn

/**
 * The best tile to set a loose reflector down on, so emitters can bounce beams off it onto the crystal from an angle.
 * It has to be clear floor in the engine room, off the straight lines the emitters use, with an unbroken line to the crystal,
 * and a free tile beside it for an emitter to feed it from. Close to the crystal wins, then close to where the reflector is now.
 */
/proc/amas_reflector_placement(obj/machinery/power/supermatter_crystal/crystal, list/aimed, obj/structure/reflector/reflector)
	var/turf/crystal_turf = get_turf(crystal)
	var/area/chamber = get_area(crystal)
	var/list/busy = amas_beam_tiles(aimed, crystal, list())
	var/turf/best
	var/best_score
	for(var/turf/spot as anything in RANGE_TURFS(AMAS_ENGINE_FIRING_RANGE, crystal_turf))
		if(spot.x == crystal_turf.x || spot.y == crystal_turf.y || get_dist(spot, crystal_turf) < AMAS_ENGINE_REFLECTOR_MIN_RANGE)
			continue
		var/score = get_dist(spot, crystal_turf) * 2 + get_dist(spot, reflector)
		if(best && score >= best_score)
			continue
		if(!amas_reflector_spot_free(spot, chamber, busy))
			continue
		var/wanted = amas_angle_between(spot, crystal_turf)
		var/list/hit = list()
		var/list/beam = amas_trace_beam(spot, wanted, AMAS_EMITTER_BEAM, crystal_turf, null, hit)
		if(isnull(beam) || length(hit))
			continue
		var/fed = FALSE
		for(var/travel in GLOB.cardinals)
			var/turf/feed = get_step(spot, REVERSE_DIR(travel))
			if(isnull(feed) || (feed in beam) || !amas_reflector_spot_free(feed, chamber, busy))
				continue
			if(isnull(amas_reflector_angle_for(reflector, dir2angle(travel), wanted)) || isnull(amas_cable_run_to(feed)))
				continue
			fed = TRUE
			break
		if(!fed)
			continue
		best = spot
		best_score = score
	return best

/**
 * On an engine with only one way in for a beam, like a single window, the straight firing spot is worth more as a box reflector
 * than as one emitter: emitters on every side of the box all go through the same window. Returns that spot, or null when
 * the engine has more ways in, the spot is taken, or fewer than two emitters could feed a box there.
 */
/proc/amas_collector_spot(obj/machinery/power/supermatter_crystal/crystal, list/straight_spots)
	if(length(straight_spots) != 1)
		return null
	var/turf/spot = straight_spots[1]
	var/area/chamber = get_area(crystal)
	if(!amas_reflector_spot_free(spot, chamber, list()))
		return null
	var/feeds = 0
	for(var/travel in GLOB.cardinals)
		if(travel == REVERSE_DIR(straight_spots[spot]))
			continue
		var/turf/feed = amas_reflector_feed_spot(spot, travel, chamber)
		if(feed && !isnull(amas_cable_run_to(feed)))
			feeds++
	return feeds >= 2 ? spot : null

/// Whether a tile is free for a reflector or a new emitter: clear floor in the engine room, outside the chamber, off every beam
/proc/amas_reflector_spot_free(turf/spot, area/chamber, list/busy)
	if((spot in busy) || get_area(spot) == chamber || !amas_in_engine(spot) || !amas_emitter_spot_clear(spot) || !amas_in_emitter_room(spot, chamber))
		return FALSE
	return !(locate(/obj/machinery/power/emitter) in spot) && !(locate(/obj/structure/reflector) in spot)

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

/datum/controller/subsystem/amas
	/// Set by the engine tests to cut the engine's power, the way a station starts some shifts with flat SMES
	var/engine_power_cut_for_test = FALSE

/// For the engine tests, which run many steps in one tick: makes what AMAS remembers about the engine that much older
/datum/controller/subsystem/amas/proc/engine_test_pass_time(amount)
	for(var/thing in engine_fetched)
		var/list/record = engine_fetched[thing]
		record[4] -= amount

/// Whether a tile's cable reaches a powernet that has power in it
/proc/amas_has_live_cable(turf/spot)
	if(SSamas.engine_power_cut_for_test)
		return FALSE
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
	if(beacon.deployment_timer_id || !is_station_level(beacon.z) || GLOB.main_supermatter_engine)
		return FALSE
	// Told to: no waiting for an engineer to turn up and pick, and a player engineer on shift does not stop it
	if(directed())
		return TRUE
	if(!amas_may_run_engine())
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
	/// The angle we are turning a reflector to, so it bounces an emitter's beam onto the crystal
	var/turn_to
	/// A loose reflector we are moving, and the tile it goes on
	var/obj/structure/reflector/hauled_reflector
	var/turf/reflector_spot
	/// The port the canister we are moving goes on
	var/obj/machinery/atmospherics/components/unary/portables_connector/port_for_canister
	/// The engine's atmos machines, gathered once
	var/list/engine_atmos
	/// For a swap step: what the pump we work on gets replaced with
	var/swap_to
	/// The emitter or reflector we are hauling is going back where we found it, not into the layout
	var/putting_back = FALSE

/datum/amas_task/start_engine/Destroy()
	crystal = null
	firing_spot = null
	hauled = null
	hauled_reflector = null
	reflector_spot = null
	port_for_canister = null
	engine_atmos = null
	return ..()

/datum/amas_task/start_engine/get_candidates()
	return GLOB.main_supermatter_engine ? list(GLOB.main_supermatter_engine) : list()

/datum/amas_task/start_engine/needs_job(obj/machinery/power/supermatter_crystal/candidate)
	if((!amas_may_run_engine() && !directed()) || candidate.damage > 0 || candidate.get_status() > SUPERMATTER_NORMAL)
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
	if(!QDELETED(crystal) && (crystal.activation_logged || crystal.internal_energy > 0))
		return null
	return "Starting the supermatter."

/datum/amas_task/start_engine/still_needed()
	if(QDELETED(crystal) || (!amas_may_run_engine() && !directed()) || !SSamas.engine_may_start(crystal))
		return FALSE
	if(crystal.damage > 0 || crystal.get_status() > SUPERMATTER_NORMAL)
		return FALSE
	return !isnull(plan_step())

/datum/amas_task/start_engine/on_end(mob/living/worker)
	if(worker && ((hauled && worker.pulling == hauled) || (hauled_reflector && worker.pulling == hauled_reflector)))
		worker.stop_pulling()

/datum/amas_task/start_engine/can_keep_working()
	return !QDELETED(crystal)

/datum/amas_task/start_engine/action_key()
	return "[step]|[REF(target)]|[REF(firing_spot)]|[firing_dir]|[REF(reflector_spot)]|[turn_to]|[REF(port_for_canister)]|[putting_back]|[storing]|[place_angle]"

/datum/amas_task/start_engine/describe()
	switch(step)
		if(ENGINE_STEP_FETCH_EMITTER, ENGINE_STEP_PLACE_EMITTER)
			return "hauling an emitter into place in [get_area_name(crystal, TRUE)]"
		if(ENGINE_STEP_WIRE)
			return "wiring an emitter in [get_area_name(crystal, TRUE)]"
		if(ENGINE_STEP_FETCH_REFLECTOR, ENGINE_STEP_PLACE_REFLECTOR)
			return "setting a reflector down in [get_area_name(crystal, TRUE)]"
		if(ENGINE_STEP_TURN_REFLECTOR)
			return "angling a reflector onto the supermatter"
		if(ENGINE_STEP_START)
			return "starting the supermatter"
		if(ENGINE_STEP_PRINT_EMITTER)
			return "printing an emitter for the supermatter at [get_area_name(target, TRUE)]"
		if(ENGINE_STEP_PRINT_BOX)
			return "building a box reflector for the supermatter at [get_area_name(target, TRUE)]"
		if(ENGINE_STEP_DISMANTLE)
			return "taking apart a reflector the emitter room has no use for"
		if(ENGINE_STEP_UNWELD)
			return "cutting an emitter free to move it into the grown plan"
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
		// A feed pump stays a volume pump. Snapshot 189: a feed pump whose line also counted as the loop went pressure
		// pump to volume pump to digital valve, two swaps for one pump, and the feed lost its pump.
		if((pump.parents[1] in feed_lines) || SSamas.engine_feed_pump_spots[get_turf(pump)])
			continue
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
	var/datum/amas_engine_plan/current_plan = SSamas.engine_plan
	for(var/obj/machinery/power/emitter/emitter as anything in aimed)
		if(emitter.anchored && emitter.welded)
			ready += emitter
			if(emitter.active)
				firing++
			continue
		// Cut free to make room for a grown plan: it gets moved, not welded back where it stood
		var/datum/amas_engine_slot/its_slot = current_plan?.crystal == crystal ? current_plan.slot_at(get_turf(emitter)) : null
		if(its_slot && (its_slot.kind != AMAS_ENGINE_SLOT_EMITTER || its_slot.facing != emitter.dir))
			continue
		var/list/run = amas_cable_run_to(get_turf(emitter))
		if(isnull(run))
			continue
		if(length(run))
			if(isnull(amas_carried_coil(brain.body)))
				continue
			return set_step(ENGINE_STEP_WIRE, run[length(run)])
		return set_step(ENGINE_STEP_WELD, emitter)
	// The engineers' plan for the room, when they have one. The first emitter that is ready goes on before the rest
	// gets built, so the engine has power while the room fills out.
	var/datum/amas_engine_plan/plan = SSamas.engine_plan_for(crystal, aimed)
	if(plan)
		if(!firing && length(ready) && !solars_hold_engine() && may_add_emitter(0))
			return set_step(ENGINE_STEP_START, ready[1])
		. = plan_build_step(plan, aimed, firing)
		if(. || !length(ready))
			return
	else if(!length(ready))
		. = plan_haul_step(aimed)
		// Nothing aimed, and nowhere it may put an emitter: the engine waits for someone to set up its workspace
		var/datum/amas_emitter_room/room = amas_emitter_room(get_area(crystal))
		SSamas.engine_workspace_unknown_at = (isnull(.) && room?.status == AMAS_EMITTER_ROOM_FAILED) ? world.time : 0
		return
	// Solars first, so power keeps coming in if the engine has to be shut down
	if(solars_hold_engine())
		return null
	if(!may_add_emitter(firing))
		return null
	for(var/obj/machinery/power/emitter/emitter as anything in ready)
		if(!emitter.active)
			return set_step(ENGINE_STEP_START, emitter)
	return plan ? null : plan_haul_step(aimed)

/**
 * Whether the engine waits for the solars. On its own a unit wires the solars first, so power keeps coming in if the
 * engine goes wrong. That is a choice about order, not safety, so a head's directive to start the engine goes ahead
 * while another engineer finishes the solars.
 */
/datum/amas_task/start_engine/proc/solars_hold_engine()
	return !directed() && amas_solars_waiting(crystal.z)

/// Whether another emitter may go on now: the first once the chamber is safe, more once the engine has room and has settled
/datum/amas_task/start_engine/proc/may_add_emitter(firing)
	if(!firing)
		return amas_engine_safe_to_start(crystal)
	if(world.time < SSamas.engine_ramped_at + AMAS_ENGINE_RAMP_DELAY)
		return FALSE
	return amas_engine_can_take_more(crystal)

/**
 * Brings a loose emitter in the engine to a free firing spot, if there is one and it can be wired in. Firing spots are the
 * straight lines on the crystal first, then tiles that feed a reflector which bounces the beam onto the crystal at an angle.
 * A reflector gets turned to the crystal before its emitter comes. With no spot left, a loose reflector gets set down where
 * it opens a new angle on the crystal.
 */
/datum/amas_task/start_engine/proc/plan_haul_step(list/aimed)
	var/list/spots = amas_engine_firing_spots(crystal)
	// One window in: a box reflector goes there first, so several emitters can fire through it
	var/turf/collector = amas_collector_spot(crystal, spots)
	if(collector)
		if(QDELETED(hauled_reflector) || hauled_reflector.anchored || !istype(hauled_reflector, /obj/structure/reflector/box))
			hauled_reflector = find_loose_reflector(aimed, /obj/structure/reflector/box)
		if(hauled_reflector)
			reflector_spot = collector
			if(brain.body.pulling == hauled_reflector)
				return set_step(ENGINE_STEP_PLACE_REFLECTOR, reflector_spot)
			return set_step(ENGINE_STEP_FETCH_REFLECTOR, hauled_reflector)
	var/list/bounced = amas_reflector_firing_spots(crystal, aimed)
	for(var/turf/spot as anything in bounced)
		var/list/plan = bounced[spot]
		var/obj/machinery/power/emitter/there = amas_emitter_on_spot(spot, plan[1])
		// An emitter already stands there but its reflector sends the beam elsewhere: turn the reflector onto the crystal
		if(there && there.anchored && !there.active && !isnull(plan[3]))
			turn_to = plan[3]
			return set_step(ENGINE_STEP_TURN_REFLECTOR, plan[2])
		if(isnull(spots[spot]))
			spots[spot] = plan[1]
	for(var/turf/spot as anything in spots)
		if(locate(/obj/machinery/power/emitter) in spot)
			spots -= spot
	// Anything we moved that no beam on the crystal uses, and no planned firing spot needs, goes back where it was
	var/atom/movable/stray = SSamas.engine_stray_placement(crystal, aimed, spots, bounced)
	if(stray)
		return put_back(stray)
	if(QDELETED(hauled) || hauled.welded || !amas_in_engine(hauled) || (hauled in aimed))
		hauled = find_loose_emitter(aimed, spots)
	if(isnull(hauled))
		return null
	// A spot already chosen is kept while it still works, so the plan does not flip between two near equal spots
	if(isnull(firing_spot) || !(firing_spot in spots) || spots[firing_spot] != firing_dir || isnull(amas_cable_run_to(firing_spot)))
		firing_spot = null
		var/list/layout = amas_plan_emitter_layout(crystal, spots, bounced, hauled)
		if(length(layout))
			firing_spot = layout[1]
			firing_dir = spots[firing_spot]
	if(isnull(firing_spot))
		// A reflector set down earlier still waits for an emitter: no second one until it is fed or put back
		if(SSamas.engine_unfed_reflector(crystal, aimed))
			return null
		return plan_reflector_haul(aimed)
	var/list/reflector_plan = bounced[firing_spot]
	if(reflector_plan && !isnull(reflector_plan[3]))
		turn_to = reflector_plan[3]
		return set_step(ENGINE_STEP_TURN_REFLECTOR, reflector_plan[2])
	if(brain.body.pulling == hauled)
		return set_step(ENGINE_STEP_PLACE_EMITTER, firing_spot)
	return set_step(ENGINE_STEP_FETCH_EMITTER, hauled)

/**
 * Every free firing spot that can be wired in, best first, and notes the whole layout for the control panel.
 * A spot costs the cable to lay to it, the haul from where the emitter is now, and the beam's length to the crystal.
 * It also costs each walkway tile its beam would cross and each tile of the engine rooms the beam would cut off from the way in.
 * A spot whose beam would leave an emitter with nowhere reachable and safe to stand and work it is rejected outright.
 * A spot fed through a reflector costs a little more, and more again when the reflector must be turned first.
 * The search is bounded by the firing spots the engine has, a handful on any map, so it runs in full every time.
 */
/proc/amas_plan_emitter_layout(obj/machinery/power/supermatter_crystal/crystal, list/spots, list/bounced, obj/machinery/power/emitter/hauled)
	var/list/scores = list()
	var/list/notes = list()
	// The beams already planned, and the floor around the chamber that people walk and work on
	var/list/aimed = amas_aimed_emitters(crystal)
	var/list/beams = amas_beam_tiles(aimed, crystal, list())
	var/list/floor = amas_engine_walkway(crystal)
	var/list/emitter_turfs = list()
	for(var/obj/machinery/power/emitter/emitter as anything in aimed)
		emitter_turfs += get_turf(emitter)
	var/list/baseline = amas_engine_access(floor, beams, emitter_turfs)
	for(var/turf/spot as anything in spots)
		var/list/run = amas_cable_run_to(spot)
		if(isnull(run))
			notes += "[spot.x],[spot.y]: no live cable in reach"
			continue
		var/list/via = bounced[spot]
		var/score = length(run) * AMAS_LAYOUT_WIRE_COST + get_dist(spot, crystal)
		if(hauled)
			score += get_dist(hauled, spot)
		if(via)
			score += isnull(via[3]) ? AMAS_LAYOUT_BOUNCE_COST : AMAS_LAYOUT_TURN_COST
		// Where its beam would go, and what that leaves for the people working the engine
		var/list/turns
		if(via && !isnull(via[3]))
			turns = list()
			turns[via[2]] = via[3]
		var/list/path = amas_trace_beam(spot, dir2angle(spots[spot]), AMAS_EMITTER_BEAM, get_turf(crystal), turns)
		var/list/with_beam = beams.Copy()
		var/walkway = 0
		for(var/turf/crossed as anything in path)
			with_beam[crossed] = TRUE
			if(floor[crossed])
				walkway++
		with_beam[spot] = TRUE
		var/list/access = amas_engine_access(floor, with_beam, emitter_turfs + spot)
		// An emitter nobody could get to before is not this spot's fault
		var/list/stranded = access[2] - baseline[2]
		if(length(stranded))
			var/list/where = list()
			for(var/turf/emitter_turf as anything in stranded)
				where += "[emitter_turf.x],[emitter_turf.y]"
			notes += "[spot.x],[spot.y] facing [dir2text(spots[spot])]: rejected, its beam leaves nowhere safe to stand and work the emitter at [jointext(where, ", ")]"
			continue
		var/cut_off = max(access[1] - baseline[1], 0)
		score += walkway * AMAS_LAYOUT_WALKWAY_COST + cut_off * AMAS_LAYOUT_CUTOFF_COST
		scores[spot] = score
		notes += "[spot.x],[spot.y] facing [dir2text(spots[spot])]: score [score] ([length(run)] cable[via ? ", off a reflector[isnull(via[3]) ? "" : " to turn"]" : ", straight"], beam over [walkway] walkway tile[walkway == 1 ? "" : "s"][cut_off ? ", cuts off [cut_off]" : ""])"
	sortTim(scores, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)
	. = list()
	for(var/turf/spot as anything in scores)
		. += spot
	SSamas.engine_layout = notes
	SSamas.engine_layout_at = world.time

/// Whether people can walk over a tile, for judging an engine layout: open floor with nothing solid on it but a door or a person
/proc/amas_layout_walkable(turf/spot)
	if(isnull(spot) || spot.density || isspaceturf(spot))
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(thing.density && !istype(thing, /obj/machinery/door) && !ismob(thing))
			return FALSE
	return TRUE

/// The walkable engine floor around the crystal, outside its chamber: where the crew walk and work the emitters
/proc/amas_engine_walkway(obj/machinery/power/supermatter_crystal/crystal)
	. = list()
	var/area/chamber = get_area(crystal)
	for(var/turf/open/spot in RANGE_TURFS(AMAS_ENGINE_FIRING_RANGE * 2, get_turf(crystal)))
		if(get_area(spot) != chamber && amas_in_engine(spot) && amas_layout_walkable(spot))
			.[spot] = TRUE

/**
 * What a set of beams leaves the people working the engine. Spreads over the engine's walkway from wherever it meets
 * the rest of the station, never crossing a beam. Returns how many walkway tiles that cannot reach, and the emitters
 * left with no reachable tile beside them to stand on and work them.
 */
/proc/amas_engine_access(list/floor, list/beams, list/emitter_turfs)
	var/list/reached = list()
	var/list/queue = list()
	for(var/turf/spot as anything in floor)
		if(beams[spot])
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/out = get_step(spot, direction)
			if(!floor[out] && !beams[out] && !amas_in_engine(out) && amas_layout_walkable(out))
				reached[spot] = TRUE
				queue += spot
				break
	var/index = 1
	while(index <= length(queue))
		var/turf/spot = queue[index]
		index++
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(spot, direction)
			if(floor[next] && !beams[next] && !reached[next])
				reached[next] = TRUE
				queue += next
	var/cut_off = 0
	for(var/turf/spot as anything in floor)
		if(!beams[spot] && !reached[spot])
			cut_off++
	var/list/stranded = list()
	for(var/turf/emitter_turf as anything in emitter_turfs)
		var/can_reach = FALSE
		for(var/direction in GLOB.cardinals)
			if(reached[get_step(emitter_turf, direction)])
				can_reach = TRUE
				break
		if(!can_reach)
			stranded += emitter_turf
	return list(cut_off, stranded)

/datum/controller/subsystem/amas
	/// The last emitter layout worked out, one line per firing spot, for the control panel and the behaviour report
	var/list/engine_layout = list()
	/// When it was worked out
	var/engine_layout_at = 0

/// Moves a loose reflector to where it gives the emitters a new angle on the crystal
/**
 * Puts back an emitter or reflector we moved that nothing uses now: fetch it, then set it down where it was, facing the
 * way it faced, bolted as it was. If that tile is taken, the closest clear one in the emitter room.
 */
/datum/amas_task/start_engine/proc/put_back(atom/movable/thing)
	putting_back = TRUE
	var/turf/home = SSamas.engine_home_spot(thing, crystal)
	if(isnull(home))
		putting_back = FALSE
		SSamas.engine_placed -= thing
		return null
	if(istype(thing, /obj/machinery/power/emitter))
		hauled = thing
		firing_spot = home
		if(brain.body.pulling == thing)
			return set_step(ENGINE_STEP_PLACE_EMITTER, home)
		return set_step(ENGINE_STEP_FETCH_EMITTER, thing)
	hauled_reflector = thing
	reflector_spot = home
	if(brain.body.pulling == thing)
		return set_step(ENGINE_STEP_PLACE_REFLECTOR, home)
	return set_step(ENGINE_STEP_FETCH_REFLECTOR, thing)

/// Sets something we are putting back down where it came from, as it was
/datum/amas_task/start_engine/proc/finish_put_back(mob/living/worker, atom/movable/thing)
	putting_back = FALSE
	var/list/record = SSamas.engine_placed[thing] || SSamas.engine_fetched[thing]
	var/turf/home = SSamas.engine_home_spot(thing, crystal)
	if(QDELETED(thing) || isnull(home) || isnull(record))
		return
	worker.stop_pulling()
	thing.forceMove(home)
	if(istype(thing, /obj/machinery/power/emitter))
		thing.setDir(record[2])
	else
		var/obj/structure/reflector/reflector = thing
		reflector.set_angle(record[2])
	thing.set_anchored(record[3])
	SSamas.engine_placed -= thing
	SSamas.engine_fetched -= thing
	SSamas.engine_put_back[thing] = world.time
	playsound(thing, 'sound/items/tools/ratchet.ogg', 40, TRUE)
	worker.visible_message(span_notice("[worker] puts [thing] back where it was. Nothing needs it there."))
	brain.log_activity("Put [thing] back where it was in [get_area_name(thing, TRUE)]: no beam on [crystal] uses it.")

/datum/amas_task/start_engine/proc/plan_reflector_haul(list/aimed)
	if(QDELETED(hauled_reflector) || hauled_reflector.anchored || !amas_in_engine(hauled_reflector))
		hauled_reflector = find_loose_reflector(aimed)
		reflector_spot = null
	if(isnull(hauled_reflector))
		return null
	if(isnull(reflector_spot) || !amas_reflector_spot_free(reflector_spot, get_area(crystal), amas_beam_tiles(aimed, crystal, list())))
		reflector_spot = amas_reflector_placement(crystal, aimed, hauled_reflector)
	if(isnull(reflector_spot))
		return null
	if(brain.body.pulling == hauled_reflector)
		return set_step(ENGINE_STEP_PLACE_REFLECTOR, reflector_spot)
	return set_step(ENGINE_STEP_FETCH_REFLECTOR, hauled_reflector)

/// The closest finished reflector of this type in the engine room that is not bolted down, can be turned and no beam on the crystal uses
/datum/amas_task/start_engine/proc/find_loose_reflector(list/aimed, reflector_type = /obj/structure/reflector)
	var/list/used = list()
	amas_beam_tiles(aimed, crystal, used)
	var/area/chamber = get_area(crystal)
	var/obj/structure/reflector/best
	for(var/obj/structure/reflector/reflector in range(AMAS_ENGINE_RANGE, get_turf(crystal)))
		if(!istype(reflector, reflector_type) || !reflector.finished || reflector.anchored || !reflector.can_rotate || reflector.admin || used[reflector])
			continue
		if(SSamas.engine_put_back[reflector] && world.time < SSamas.engine_put_back[reflector] + AMAS_ENGINE_PUT_BACK_WAIT)
			continue
		if(get_area(reflector) == chamber || !amas_in_engine(reflector))
			continue
		if(isnull(best) || get_dist(brain.body, reflector) < get_dist(brain.body, best))
			best = reflector
	return best

/**
 * The closest emitter in the engine that is not bolted down and not already firing at the crystal. One already on a
 * firing spot and facing the way that spot needs, like one waiting for its reflector to be turned, stays where it is.
 */
/datum/amas_task/start_engine/proc/find_loose_emitter(list/aimed, list/spots)
	var/obj/machinery/power/emitter/best
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(emitter.welded || (emitter in aimed) || emitter.z != crystal.z || get_dist(emitter, crystal) > AMAS_ENGINE_RANGE || !amas_in_engine(emitter))
			continue
		if(emitter.anchored && spots && amas_on_firing_spot(emitter, spots, crystal))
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
		if(ENGINE_STEP_CANISTER, ENGINE_STEP_FETCH_EMITTER, ENGINE_STEP_PLACE_EMITTER, ENGINE_STEP_PLACE_REFLECTOR)
			tool_type = /obj/item/wrench
		if(ENGINE_STEP_SWAP)
			tool_type = /obj/item/pipe_dispenser
		if(ENGINE_STEP_WIRE)
			tool_type = /obj/item/stack/cable_coil
		if(ENGINE_STEP_WELD, ENGINE_STEP_UNWELD)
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
		if(ENGINE_STEP_FETCH_REFLECTOR)
			worker.visible_message(span_notice("[worker] gets a grip on [target]."))
		if(ENGINE_STEP_PLACE_REFLECTOR)
			worker.visible_message(span_notice("[worker] sights along [hauled_reflector] toward the crystal."))
			hauled_reflector.balloon_alert_to_viewers("lining up...")
		if(ENGINE_STEP_TURN_REFLECTOR)
			worker.visible_message(span_notice("[worker] sights from [target] to the crystal and works out the angle."))
			target.balloon_alert_to_viewers("measuring...")
		if(ENGINE_STEP_WIRE)
			playsound(target, 'sound/items/deconstruct.ogg', 25, TRUE)
			worker.visible_message(span_notice("[worker] starts running cable to the emitter."))
		if(ENGINE_STEP_WELD)
			playsound(target, 'sound/items/tools/welder.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] starts welding [target] to the floor."))
			target.balloon_alert_to_viewers("welding...")
		if(ENGINE_STEP_UNWELD)
			playsound(target, 'sound/items/tools/welder.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] switches [target] off and starts cutting it free from the floor."))
			target.balloon_alert_to_viewers("cutting free...")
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
				SSamas.engine_feed_pump_spots[get_turf(fresh)] = TRUE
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
			SSamas.note_engine_fetch(emitter, emitter.dir)
			emitter.set_anchored(FALSE)
			worker.start_pulling(emitter)
		if(ENGINE_STEP_FETCH_REFLECTOR)
			var/obj/structure/reflector/reflector = target
			// Only one we set down ourselves gets unbolted again, to put it back
			if(reflector.anchored && !(putting_back && SSamas.engine_placed[reflector]) && !plan_hauling)
				return
			SSamas.note_engine_fetch(reflector, reflector.rotation_angle)
			reflector.set_anchored(FALSE)
			worker.start_pulling(reflector)
		if(ENGINE_STEP_PLACE_REFLECTOR)
			if(putting_back)
				finish_put_back(worker, hauled_reflector)
				hauled_reflector = null
				reflector_spot = null
				return
			if(QDELETED(hauled_reflector) || hauled_reflector.anchored || !reflector_spot || !amas_reflector_spot_free(reflector_spot, get_area(crystal), list()))
				return
			worker.stop_pulling()
			hauled_reflector.forceMove(reflector_spot)
			if(storing)
				// Onto the stack against the wall, loose, as it was
				if(!isnull(place_angle) && hauled_reflector.can_rotate)
					hauled_reflector.set_angle(place_angle)
				hauled_reflector.set_anchored(FALSE)
				worker.visible_message(span_notice("[worker] sets [hauled_reflector] down against the wall, out of the way."))
				brain.log_activity("Put a spare reflector away against the wall in [get_area_name(hauled_reflector, TRUE)].")
				hauled_reflector = null
				reflector_spot = null
				storing = FALSE
				return
			if(!isnull(place_angle) && hauled_reflector.can_rotate && !hauled_reflector.admin)
				hauled_reflector.set_angle(place_angle)
			hauled_reflector.set_anchored(TRUE)
			SSamas.engine_printed -= hauled_reflector
			SSamas.note_engine_placed(hauled_reflector)
			playsound(hauled_reflector, 'sound/items/tools/ratchet.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] bolts [hauled_reflector] down with a clear line on [crystal]."))
			brain.log_activity("Set a reflector down on an angle to [crystal] in [get_area_name(hauled_reflector, TRUE)].")
			hauled_reflector = null
			reflector_spot = null
		if(ENGINE_STEP_TURN_REFLECTOR)
			var/obj/structure/reflector/reflector = target
			if(QDELETED(reflector) || isnull(turn_to) || !reflector.can_rotate || reflector.admin)
				return
			if(!reflector.anchored)
				reflector.set_anchored(TRUE)
			reflector.set_angle(turn_to)
			playsound(reflector, 'sound/items/tools/ratchet.ogg', 40, TRUE)
			worker.visible_message(span_notice("[worker] turns [reflector] to [turn_to] degrees, square on [crystal]."))
			brain.log_activity("Turned a reflector to [turn_to] degrees to bounce an emitter onto [crystal].")
			turn_to = null
		if(ENGINE_STEP_PLACE_EMITTER)
			if(putting_back)
				finish_put_back(worker, hauled)
				hauled = null
				firing_spot = null
				return
			if(QDELETED(hauled) || hauled.welded || !firing_spot || !amas_emitter_spot_clear(firing_spot))
				return
			worker.stop_pulling()
			hauled.forceMove(firing_spot)
			hauled.setDir(firing_dir)
			if(storing)
				hauled.set_anchored(FALSE)
				worker.visible_message(span_notice("[worker] sets [hauled] down against the wall, out of the way."))
				brain.log_activity("Put a spare emitter away against the wall in [get_area_name(hauled, TRUE)].")
				hauled = null
				storing = FALSE
				return
			hauled.set_anchored(TRUE)
			SSamas.engine_printed -= hauled
			SSamas.note_engine_placed(hauled)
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
		if(ENGINE_STEP_PRINT_EMITTER)
			print_emitter(worker, target)
		if(ENGINE_STEP_PRINT_BOX)
			print_box(worker, target)
		if(ENGINE_STEP_DISMANTLE)
			dismantle_spare(worker, target)
		if(ENGINE_STEP_UNWELD)
			var/obj/machinery/power/emitter/emitter = target
			if(QDELETED(emitter) || !emitter.welded)
				return
			if(emitter.active)
				emitter.active = FALSE
				emitter.update_appearance()
				SEND_SIGNAL(emitter, COMSIG_EMITTER_MACHINE_SET_ON, FALSE)
				emitter.investigate_log("turned OFF by AMAS ([worker.real_name]) to move it into the grown engine plan", INVESTIGATE_ENGINE)
			emitter.welded = FALSE
			emitter.disconnect_from_network()
			update_cable_icons_on_turf(get_turf(emitter))
			worker.visible_message(span_notice("[worker] cuts [emitter] free from the floor."))
			brain.log_activity("Cut an emitter free in [get_area_name(emitter, TRUE)] to move it into the grown engine plan.")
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

/// Whether an emitter stands on a planned firing spot, facing the way that spot needs
/proc/amas_on_firing_spot(obj/machinery/power/emitter/emitter, list/spots, obj/machinery/power/supermatter_crystal/crystal)
	var/turf/spot = get_turf(emitter)
	return spots[spot] == emitter.dir

/**
 * What AMAS moved around the engine, so it can put back anything it moved for nothing.
 * Fetched: where each emitter or reflector stood before we first moved it, as list(turf, facing, anchored).
 * Placed: the same record, for the ones we then set down in the layout.
 */
/datum/controller/subsystem/amas
	var/list/engine_fetched = list()
	var/list/engine_placed = list()
	/// Reflectors we put back because nothing could use them, with when, so we do not set them down again straight away
	var/list/engine_put_back = list()

/// Notes where something stood before we first moved it. A second move keeps the first record.
/datum/controller/subsystem/amas/proc/note_engine_fetch(atom/movable/thing, facing)
	if(engine_fetched[thing] || engine_placed[thing])
		return
	engine_fetched[thing] = list(get_turf(thing), facing, thing.anchored, world.time)

/// Notes something we set down in the layout
/datum/controller/subsystem/amas/proc/note_engine_placed(atom/movable/thing)
	var/list/record = engine_fetched[thing] || engine_placed[thing]
	engine_fetched -= thing
	engine_placed[thing] = record || list(null, istype(thing, /obj/machinery/power/emitter) ? thing.dir : 0, FALSE, world.time)

/// Where something we moved goes back to: where it stood, or the closest clear tile in the emitter room to it
/datum/controller/subsystem/amas/proc/engine_home_spot(atom/movable/thing, obj/machinery/power/supermatter_crystal/crystal)
	var/list/record = engine_placed[thing] || engine_fetched[thing]
	var/turf/home = record?[1]
	if(isnull(home))
		return null
	var/area/chamber = get_area(crystal)
	if(get_turf(thing) == home)
		return home
	if(amas_emitter_spot_clear(home) && !(locate(/obj/machinery/power/emitter) in home) && !(locate(/obj/structure/reflector) in home))
		return home
	for(var/turf/spot as anything in RANGE_TURFS(3, home))
		if(amas_reflector_spot_free(spot, chamber, list()))
			return spot
	return null

/**
 * Something we set down in the layout that no beam on the crystal uses and no planned firing spot needs: a reflector
 * nobody can feed, or an emitter aimed at nothing. Null if everything we placed is in use or still planned.
 */
/datum/controller/subsystem/amas/proc/engine_stray_placement(obj/machinery/power/supermatter_crystal/crystal, list/aimed, list/spots, list/bounced)
	if(!length(engine_placed))
		return null
	var/list/used = list()
	amas_beam_tiles(aimed, crystal, used)
	// Reflectors a planned spot still feeds through, and the spots planned
	var/list/planned_reflectors = list()
	for(var/turf/spot as anything in bounced)
		var/list/plan = bounced[spot]
		var/obj/machinery/power/emitter/there = amas_emitter_on_spot(spot, plan[1])
		if(there || !isnull(amas_cable_run_to(spot)))
			planned_reflectors[plan[2]] = TRUE
	for(var/atom/movable/thing as anything in engine_placed.Copy())
		if(QDELETED(thing) || !amas_in_engine(thing))
			engine_placed -= thing
			continue
		if(istype(thing, /obj/machinery/power/emitter))
			var/obj/machinery/power/emitter/emitter = thing
			if((emitter in aimed) || emitter.welded || amas_on_firing_spot(emitter, spots, crystal) || bounced[get_turf(emitter)])
				continue
			return emitter
		if(used[thing] || planned_reflectors[thing])
			continue
		return thing
	// Something we picked up and never set down in the layout, like when the job was cut short mid-haul
	for(var/atom/movable/thing as anything in engine_fetched.Copy())
		var/list/record = engine_fetched[thing]
		if(QDELETED(thing) || !amas_in_engine(thing) || get_turf(thing) == record[1])
			engine_fetched -= thing
			continue
		if(thing.pulledby || world.time - record[4] < AMAS_ENGINE_HAUL_GRACE || used[thing] || (thing in aimed))
			continue
		return thing
	return null

/// A reflector we set down that no beam on the crystal goes through yet
/datum/controller/subsystem/amas/proc/engine_unfed_reflector(obj/machinery/power/supermatter_crystal/crystal, list/aimed)
	var/list/used = list()
	amas_beam_tiles(aimed, crystal, used)
	for(var/obj/structure/reflector/reflector in engine_placed)
		if(!QDELETED(reflector) && !used[reflector])
			return reflector
	return null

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

/// Clears the power alarm AMAS raised over a crystal and lets go of the crystal
/datum/controller/subsystem/amas/proc/drop_engine_alarm()
	SIGNAL_HANDLER
	if(isnull(engine_alarm))
		return
	if(engine_alarm.source_atom)
		UnregisterSignal(engine_alarm.source_atom, COMSIG_QDELETING)
	QDEL_NULL(engine_alarm)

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
	if(engine_alarm?.source_atom != crystal)
		drop_engine_alarm()
		engine_alarm = new(crystal)
		// The alarm holds on to its crystal, so it goes when the crystal does
		RegisterSignal(crystal, COMSIG_QDELETING, PROC_REF(drop_engine_alarm))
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
#undef ENGINE_STEP_PRINT_EMITTER
#undef ENGINE_STEP_PRINT_BOX
#undef ENGINE_STEP_DISMANTLE
#undef ENGINE_STEP_UNWELD
#undef ENGINE_STEP_TURN_REFLECTOR
#undef ENGINE_STEP_FETCH_REFLECTOR
#undef ENGINE_STEP_PLACE_REFLECTOR
#undef AMAS_EMITTER_BEAM

/datum/amas_globals/New()
	. = ..()
	engine_area_types = typecacheof(/area/station/engineering/supermatter)
