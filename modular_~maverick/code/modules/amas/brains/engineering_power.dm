/// The longest run of missing cable an engineering unit will lay to hook up a solar array
#define AMAS_CABLE_GAP_MAX 40
/// How far from its control console a solar array can be and still count as that console's array
#define AMAS_SOLAR_ARRAY_RANGE 50
/// How many tiles of distance one deck up or down counts as, when telling which console a loose solar panel belongs to
#define AMAS_SOLAR_DECK_TILES 10
/// How long into the round the engine waits on unwired solars before it starts anyway
#define AMAS_SOLAR_WAIT_MAX (8 MINUTES)

/**
 * Finds the shortest run of tiles that would join a powernet to any of a list of other powernets with cable.
 *
 * Works on the default cable layer, the one a plain cable coil lays. Walls are never crossed, and the run never touches a
 * third powernet with a machine on it, so a unit cannot short something unrelated into the array. Bare stubs of cable
 * along the way are followed and joined. Open space is crossed only on a catwalk,
 * or, with eva set, on any lattice that a rod would turn into a catwalk, and then only over tiles a unit can stand on,
 * because it walks the run as it lays it. With eva set the run stays outside: over space, or over the bare ground of an
 * array that stands on plating or a planet, never across the station's own floors.
 * With only_lost set, the run only crosses tiles that lost their cable this round, so a repair follows the old line.
 * With bridge set as well as eva, the run may also cross open space with no lattice at all, at a high cost, for a unit
 * carrying rods to lay lattice ahead of it, as on arrays whose rows the map leaves cut off by a stretch of open space.
 * Returns the tiles to lay cable on, in order from the first net outwards, or null.
 */
/proc/amas_find_cable_gap(datum/powernet/from_net, list/datum/powernet/to_nets, max_length = AMAS_CABLE_GAP_MAX, eva = FALSE, only_lost = FALSE, bridge = FALSE)
	if(isnull(from_net) || !length(to_nets))
		return null
	var/list/came_from = list()
	var/list/depth = list()
	var/list/cost = list()
	// Tiles waiting to be looked at, bucketed by what it costs to reach them, cheapest first
	var/list/buckets = list(list())
	for(var/obj/structure/cable/cable as anything in from_net.cables)
		if(!(cable.cable_layer & CABLE_LAYER_2))
			continue
		var/turf/start = get_turf(cable)
		if(isnull(start) || came_from[start])
			continue
		came_from[start] = start
		depth[start] = 0
		cost[start] = 0
		buckets[1] += start
	var/bucket_index = 1
	while(bucket_index <= length(buckets))
		var/list/bucket = buckets[bucket_index]
		for(var/turf/current as anything in bucket)
			// Reached more cheaply since it was queued here
			if(cost[current] != bucket_index - 1)
				continue
			for(var/direction in GLOB.cardinals)
				var/turf/next = get_step(current, direction)
				if(isnull(next) || next == came_from[current])
					continue
				var/datum/powernet/found_net = amas_cable_net(next)
				// A stub of cable that powers nothing is followed like any other tile: there is simply nothing to lay on it
				if(found_net && !(found_net in to_nets) && amas_dead_net(found_net))
					found_net = null
				if(found_net)
					if(!(found_net in to_nets))
						continue
					// Joined up. Walk back to the first net for the tiles that need cable.
					var/list/gap = list()
					var/turf/step_back = current
					while(came_from[step_back] != step_back)
						gap.Insert(1, step_back)
						step_back = came_from[step_back]
					return gap
				if(depth[current] >= max_length || isclosedturf(next))
					continue
				if(eva)
					// Out at an array, cable goes along the catwalks over open space, or across the array's own bare
					// ground where it stands on plating or a planet's surface, but never through the station proper
					var/open_space = bridge && amas_needs_lattice(next)
					if(!(open_space || amas_outdoor_cable_spot(next)) || !amas_eva_walkable(next, build = bridge, from = current) || amas_touches_other_net(next, from_net, to_nets))
						continue
				else if(!next.can_have_cabling())
					continue
				// A repair only follows where cable ran before it was cut
				else if(only_lost && !(SSamas.lost_cables[next] & CABLE_LAYER_2))
					continue
				var/new_cost = cost[current] + amas_cable_step_cost(next)
				if(!isnull(cost[next]) && cost[next] <= new_cost)
					continue
				came_from[next] = current
				depth[next] = depth[current] + 1
				cost[next] = new_cost
				while(length(buckets) <= new_cost)
					buckets += list(list())
				buckets[new_cost + 1] += next
		bucket_index++
	return null

/**
 * What a tile costs in a cable run. A catwalk that is already there costs one. Bare lattice that needs a rod first costs
 * more, so a run follows the catwalks laid out for it, the way a person would, unless going round them is far longer.
 * Open space with no lattice at all costs the most, so a run only builds out over it where nothing else reaches.
 */
/proc/amas_cable_step_cost(turf/spot)
	if(amas_needs_lattice(spot))
		return 12
	return amas_needs_catwalk(spot) ? 4 : 1

/// The powernet of the cable on a tile's default layer, or null
/proc/amas_cable_net(turf/spot)
	for(var/obj/structure/cable/cable in spot)
		if(cable.cable_layer & CABLE_LAYER_2)
			return cable.powernet
	return null

/// Whether cable can go on a tile, counting bare lattice that one rod would turn into a catwalk
/proc/amas_cable_spot(turf/spot)
	if(isnull(spot) || isclosedturf(spot))
		return FALSE
	if(spot.can_have_cabling())
		return TRUE
	return isspaceturf(spot) && !isnull(locate(/obj/structure/lattice) in spot)

/**
 * Whether cable can go on a tile out at a solar array: open space with lattice, or bare ground that is outside the
 * station or part of a solar array area, as on maps whose arrays sit on plating or on a planet's surface.
 */
/proc/amas_outdoor_cable_spot(turf/spot)
	if(!amas_cable_spot(spot))
		return FALSE
	if(isspaceturf(spot))
		return TRUE
	var/area/spot_area = get_area(spot)
	return spot.can_have_cabling() && (istype(spot_area, /area/station/solars) || !istype(spot_area, /area/station))

/// Whether a tile is open space with nothing to stand on yet
/proc/amas_needs_lattice(turf/spot)
	return isspaceturf(spot) && isnull(locate(/obj/structure/lattice) in spot)

/// Whether a tile needs a rod laid to make a catwalk before cable can go on it
/proc/amas_needs_catwalk(turf/spot)
	return isspaceturf(spot) && isnull(locate(/obj/structure/lattice/catwalk) in spot)
/// Whether a unit can stand on a tile out on a job in space: floor, a door it can open, or open space with lattice to hold on to.
/// With build, open space counts too, since the unit can lay lattice there first. With unbolt, a bolted airlock counts
/// when a cyborg could lift its bolts. A railing or other edge piece only blocks its own edge, so with from given, the step
/// from there is checked against the edges it crosses, the way a walkway lined with railings is walked along but not across.
/proc/amas_eva_walkable(turf/spot, build = FALSE, unbolt = FALSE, turf/from)
	if(isnull(spot) || !isopenturf(spot))
		return FALSE
	if(!build && isspaceturf(spot) && isnull(locate(/obj/structure/lattice) in spot))
		return FALSE
	var/list/passable = list()
	for(var/obj/machinery/door/door in spot)
		if(door.welded || (door.locked && !(unbolt && amas_can_unbolt(door))))
			return FALSE
		passable += door
	for(var/obj/thing in spot)
		if(thing.flags_1 & ON_BORDER_1)
			passable += thing
	if(spot.is_blocked_turf(exclude_mobs = TRUE, ignore_atoms = passable))
		return FALSE
	return isnull(from) || !amas_edge_blocked(from, spot)

/// Whether a railing, a directional window or the like stands on the edge between two neighbouring tiles
/proc/amas_edge_blocked(turf/start, turf/finish)
	var/direction = get_dir(start, finish)
	for(var/obj/thing in start)
		if((thing.flags_1 & ON_BORDER_1) && thing.density && (thing.dir & direction) && !istype(thing, /obj/machinery/door))
			return TRUE
	var/reverse = REVERSE_DIR(direction)
	for(var/obj/thing in finish)
		if((thing.flags_1 & ON_BORDER_1) && thing.density && (thing.dir & reverse) && !istype(thing, /obj/machinery/door))
			return TRUE
	return FALSE

/// Whether a cyborg can lift a door's bolts from a distance: a powered airlock with its bolt wire intact
/proc/amas_can_unbolt(obj/machinery/door/door)
	var/obj/machinery/door/airlock/airlock = door
	return istype(airlock) && !airlock.welded && airlock.hasPower() && !airlock.wires.is_cut(WIRE_BOLTS)

/// Whether cable laid on a tile would join up with a powernet that is neither where it comes from nor where it goes
/proc/amas_touches_other_net(turf/spot, datum/powernet/from_net, list/datum/powernet/to_nets)
	for(var/direction in GLOB.cardinals)
		var/datum/powernet/neighbour_net = amas_cable_net(get_step(spot, direction))
		if(neighbour_net && neighbour_net != from_net && !(neighbour_net in to_nets) && !amas_dead_net(neighbour_net))
			return TRUE
	return FALSE

/// Whether a powernet is bare cable with no machine on it, like a stub left on the catwalks, so joining it shorts nothing
/proc/amas_dead_net(datum/powernet/net)
	return !isnull(net) && !length(net.nodes)

/**
 * The powernets of solar panels and trackers that belong to a console's array but are not wired to it.
 * A panel belongs to the nearest working console on its level, so a unit never wires one array into its neighbour.
 */
/proc/amas_loose_solar_nets(obj/machinery/power/solar_control/console)
	// Decks of the same station count, for an array spread over two decks like Northstar's, with its console one deck down
	var/list/decks = SSmapping.get_connected_levels(console.z) || list(console.z)
	var/list/consoles = list()
	for(var/obj/machinery/power/solar_control/other as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if((other.z in decks) && !(other.machine_stat & BROKEN))
			consoles += other
	var/list/nets = list()
	var/list/parts = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar) + SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/tracker)
	for(var/obj/machinery/power/part as anything in parts)
		if(!(part.z in decks) || isnull(part.powernet) || part.powernet == console.powernet || (part.machine_stat & BROKEN) || (part.powernet in nets))
			continue
		var/obj/machinery/power/solar/panel = part
		var/obj/machinery/power/tracker/tracker = part
		if(istype(panel) ? panel.control : tracker.control)
			continue
		var/distance = amas_solar_distance(part, console)
		if(distance > AMAS_SOLAR_ARRAY_RANGE)
			continue
		var/nearest = TRUE
		for(var/obj/machinery/power/solar_control/other as anything in consoles)
			if(other != console && amas_solar_distance(part, other) < distance)
				nearest = FALSE
				break
		if(nearest)
			nets += part.powernet
	return nets

/// How far a solar part is from a console, counting each deck between them as a few tiles
/proc/amas_solar_distance(atom/part, atom/console)
	return get_dist(locate(part.x, part.y, console.z), console) + abs(part.z - console.z) * AMAS_SOLAR_DECK_TILES

/**
 * The way from solid floor out to the first tile of a cable gap, for gaps that sit out in space.
 * Walks back from the gap over lattice, floor and doors until it reaches a station floor tile with no door on it.
 * Returns the tiles to walk, starting on that floor tile and ending next to the gap, or null if there is no way.
 */
/proc/amas_catwalk_approach(turf/gap_start, max_length = AMAS_CABLE_GAP_MAX, unbolt = FALSE)
	if(!isspaceturf(gap_start))
		return list()
	var/list/came_from = list()
	var/list/depth = list()
	came_from[gap_start] = gap_start
	depth[gap_start] = 0
	var/list/queue = list(gap_start)
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || came_from[next] || !amas_eva_walkable(next, unbolt = unbolt, from = current))
				continue
			came_from[next] = current
			depth[next] = depth[current] + 1
			// Station floor only: a patch of plating out in space, like the one off Delta's aft solars, is no way inside,
			// and neither is a hut that only a catwalk joins to the station, like Delta's Space Observatory
			if(!isspaceturf(next) && isnull(locate(/obj/machinery/door) in next) && amas_station_mainland(next))
				var/list/approach = list()
				var/turf/step_back = next
				while(step_back != gap_start)
					approach += step_back
					step_back = came_from[step_back]
				return approach
			if(depth[next] < max_length)
				queue += next
	return null

/**
 * The tiles to walk from one tile to the one next to another, out in space or in, without the station's pathfinding.
 * Returns them in order, not counting either end, or null if there is no way within reach.
 */
/proc/amas_eva_path(turf/from, turf/destination, max_length = AMAS_CABLE_GAP_MAX * 2, build = FALSE, unbolt = FALSE)
	if(isnull(from) || isnull(destination))
		return null
	if(get_dist(from, destination) <= 1)
		return list()
	var/list/came_from = list()
	var/list/depth = list()
	came_from[from] = from
	depth[from] = 0
	var/list/queue = list(from)
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || came_from[next] || next == destination || !amas_eva_walkable(next, build, unbolt, current))
				continue
			came_from[next] = current
			depth[next] = depth[current] + 1
			if(get_dist(next, destination) == 1 && (get_dir(next, destination) in GLOB.cardinals) && !amas_edge_blocked(next, destination))
				var/list/path = list()
				var/turf/step_back = next
				while(step_back != from)
					path.Insert(1, step_back)
					step_back = came_from[step_back]
				return path
			if(depth[next] < max_length)
				queue += next
	return null

/**
 * Hooks a solar array up to its control console when the cable between them was never laid, as on some maps.
 *
 * The unit walks to the gap and lays the cable one tile at a time from its own coil, so the job costs real cable and
 * anyone watching sees it done. Out in space it first lays a rod on bare lattice to make a catwalk, as a person would,
 * since cable will not go on bare lattice. Under a floor tile the cable goes beneath the tile, as a person would after prying it.
 * It keeps going until every row of the array is joined to the console, linking panels and the tracker and setting the
 * console tracking as each row comes up, then walks back inside.
 */
/datum/amas_task/wire_solars
	name = "Wiring up a solar array"
	work_time = 1 SECONDS
	tool_type = /obj/item/stack/cable_coil
	continuous = TRUE
	/// The console whose array we are wiring
	var/datum/weakref/console_ref
	/// Every tile still to visit, in order: the walk out, then the tiles that need cable
	var/list/turf/route = list()
	/// The tiles that still need cable
	var/list/turf/gap = list()
	/// The way back inside once the array is done, walked from the end of the list
	var/list/turf/walk_back = list()
	/// Whether the array is done and we are only walking back
	var/done = FALSE

/datum/amas_task/wire_solars/Destroy()
	route = null
	gap = null
	walk_back = null
	return ..()

/datum/amas_task/wire_solars/pick_target()
	if(isnull(get_coil()))
		return FALSE
	var/closest_distance = INFINITY
	// A console on another deck still counts when the cable to lay is on ours
	var/list/decks = SSmapping.get_connected_levels(brain.body.z) || list(brain.body.z)
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(!is_station_level(console.z) || !(console.z in decks) || (console.machine_stat & BROKEN) || isnull(console.powernet) || console_claimed(console))
			continue
		var/list/turf/found_gap = find_gap(console)
		if(!length(found_gap))
			continue
		var/list/turf/approach = amas_catwalk_approach(found_gap[1], unbolt = issilicon(brain.body))
		if(isnull(approach))
			continue
		var/list/turf/found_route = approach + found_gap
		if(!brain.is_reachable(found_route[1]))
			continue
		var/distance = get_dist(brain.body, found_route[1])
		if(distance >= closest_distance)
			continue
		closest_distance = distance
		console_ref = WEAKREF(console)
		gap = found_gap
		route = found_route
		target = found_route[1]
	return !isnull(target)

/// The next run of cable that joins one more row of a console's array, if we carry what it takes
/datum/amas_task/wire_solars/proc/find_gap(obj/machinery/power/solar_control/console)
	var/list/loose = amas_loose_solar_nets(console)
	var/list/turf/found_gap = amas_find_cable_gap(console.powernet, loose, eva = TRUE)
	// A row the map leaves cut off by open space: lay lattice out to it, if we have the rods
	if(!length(found_gap) && get_rods())
		found_gap = amas_find_cable_gap(console.powernet, loose, eva = TRUE, bridge = TRUE)
	if(!length(found_gap) || isnull(get_coil()))
		return null
	// Units keep to their own deck, so a run on another deck is left for whoever works there
	var/turf/first = found_gap[1]
	if(first.z != brain.body.z)
		return null
	if(isnull(get_rods()))
		for(var/turf/spot as anything in found_gap)
			if(amas_needs_catwalk(spot))
				return null
	return found_gap

/// Whether another engineer is already wiring this console's array
/datum/amas_task/wire_solars/proc/console_claimed(obj/machinery/power/solar_control/console)
	return SSamas.claimed_targets(type, brain)[console]

/datum/amas_task/wire_solars/claim_key()
	return console_ref?.resolve()

/datum/amas_task/wire_solars/callout_line()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	return console ? "Wiring the [get_area_name(console, TRUE)] solar array." : null

/// Sets up the job on a gap found elsewhere, for an admin order or a test
/datum/amas_task/wire_solars/proc/set_job(obj/machinery/power/solar_control/console, list/turf/found_gap)
	console_ref = WEAKREF(console)
	gap = found_gap.Copy()
	route = (amas_catwalk_approach(found_gap[1], unbolt = issilicon(brain.body)) || list()) + found_gap
	target = route[1]

/datum/amas_task/wire_solars/still_needed()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	if(QDELETED(console) || (console.machine_stat & BROKEN))
		return length(walk_back) > 0
	if(length(gap))
		return !isnull(get_coil())
	return length(route) || length(walk_back)

/datum/amas_task/wire_solars/describe()
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	return "wiring up the solar array at [console ? get_area_name(console, TRUE) : "nowhere"]"

/// The cable coil the body carries, or null
/datum/amas_task/wire_solars/proc/get_coil()
	for(var/obj/item/stack/cable_coil/coil in brain.body.get_all_contents())
		if(coil.get_amount() >= 1)
			return coil
	return null

/// The rods the body carries for making catwalks, or null
/datum/amas_task/wire_solars/proc/get_rods()
	for(var/obj/item/stack/rods/rods in brain.body.get_all_contents())
		if(rods.get_amount() >= 1)
			return rods
	return null

/// Whether a tile already has cable on the default layer
/datum/amas_task/wire_solars/proc/is_wired(turf/spot)
	return !isnull(amas_cable_net(spot))

/**
 * Steps the body onto a tile next to it, opening a door in the way first. Out on lattice there is nothing to push off
 * but the lattice itself. Returns TRUE once the body stands there, FALSE while it waits on a door.
 */
/datum/amas_task/wire_solars/proc/step_onto(mob/living/worker, turf/spot)
	if(get_turf(worker) == spot)
		return TRUE
	for(var/obj/machinery/door/door in spot)
		if(!door.density)
			continue
		var/obj/machinery/door/airlock/airlock = door
		// A cyborg lifts the bolts of a powered airlock from where it stands, the way a borg player ctrl-clicks it
		if(istype(airlock) && airlock.locked && issilicon(worker) && amas_can_unbolt(airlock))
			airlock.unbolt()
			brain.log_activity("Lifted the bolts on [airlock] at [get_area_name(airlock, TRUE)].")
			return FALSE
		if(!door.allowed(worker) || door.welded || door.locked)
			give_up(worker, "no way through [door] at [AREACOORD(door)]")
			return FALSE
		if(!door.operating)
			door.bumpopen(worker)
		return FALSE
	if(!worker.Move(spot, get_dir(worker, spot)) && get_turf(worker) != spot)
		worker.forceMove(spot)
	amas_hold_on(worker)
	take_loose_coil(worker, spot)
	return TRUE

/// Picks up a coil of cable left lying out at the array, as the maps leave one there for whoever wires it
/datum/amas_task/wire_solars/proc/take_loose_coil(mob/living/worker, turf/spot)
	if(issilicon(worker)) // A cyborg's cable comes from its own synthesizer
		return
	for(var/obj/item/stack/cable_coil/loose in spot)
		if(loose.anchored || QDELETED(loose))
			continue
		var/obj/item/stack/cable_coil/carried = get_coil()
		if(carried && loose.can_merge(carried))
			loose.merge(carried)
		else if(!worker.put_in_hands(loose))
			continue
		worker.visible_message(span_notice("[worker] picks up [loose]."))
		return

/// Drops what is left of the array and heads back inside
/datum/amas_task/wire_solars/proc/give_up(mob/living/worker, reason)
	if(reason)
		brain.log_activity("Stopped wiring the solar array: [reason].")
	route = list()
	gap = list()
	done = TRUE
	walk_back = amas_catwalk_approach(get_turf(worker), unbolt = issilicon(worker)) || list()

/**
 * Moves along the route a tile at a time once we stand next to it: out over the lattice, then onto each new piece of
 * cable while more lie ahead. A tile that still needs a catwalk or cable is left for do_job. When a run is done it joins
 * the row to the console and plans the next run from where it stands, and walks back once every row is joined.
 */
/datum/amas_task/wire_solars/act_from_range(mob/living/worker)
	if(!length(route))
		if(!length(walk_back))
			return FALSE
		if(step_onto(worker, walk_back[length(walk_back)]))
			walk_back.len--
		return TRUE
	if(!worker.Adjacent(target) && get_turf(worker) != target)
		return FALSE
	if(amas_needs_lattice(target))
		tool_type = /obj/item/stack/rods
		return FALSE
	if((target in gap) && !is_wired(target))
		tool_type = amas_needs_catwalk(target) ? /obj/item/stack/rods : /obj/item/stack/cable_coil
		return FALSE
	if(!step_onto(worker, target))
		return TRUE
	gap -= target
	route -= target
	if(!length(route))
		finish_wiring(worker)
		plan_next(worker)
		return TRUE
	target = route[1]
	return TRUE

/// After one run of cable, finds the next row of the array to join from where we stand, or sets off back inside
/datum/amas_task/wire_solars/proc/plan_next(mob/living/worker)
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	var/turf/here = get_turf(worker)
	if(!QDELETED(console) && !done)
		var/list/turf/next_gap = find_gap(console)
		if(length(next_gap))
			var/list/turf/path = amas_eva_path(here, next_gap[1], unbolt = issilicon(worker))
			// A row cut off by open space: lay lattice out to it, the way anyone with rods would
			if(isnull(path) && get_rods())
				path = amas_eva_path(here, next_gap[1], build = TRUE, unbolt = issilicon(worker))
			if(!isnull(path))
				gap = next_gap
				route = path + next_gap
				target = route[1]
				return
			give_up(worker, "no way over the lattice from [AREACOORD(here)] to [AREACOORD(next_gap[1])]")
			return
	give_up(worker)

/datum/amas_task/wire_solars/start_job(mob/living/worker)
	if(amas_needs_lattice(target))
		worker.visible_message(span_notice("[worker] starts laying a lattice out into space."))
	else if(amas_needs_catwalk(target))
		worker.visible_message(span_notice("[worker] starts laying rods across the lattice."))
	else
		worker.visible_message(span_notice("[worker] starts laying cable."))

/datum/amas_task/wire_solars/do_job(mob/living/worker)
	var/turf/spot = target
	if(amas_needs_lattice(spot))
		var/obj/item/stack/rods/lattice_rods = get_rods()
		if(isnull(lattice_rods) || !lattice_rods.use(1))
			give_up(worker, "out of rods")
			return
		new /obj/structure/lattice(spot)
		playsound(spot, 'sound/items/weapons/genhit.ogg', 50, TRUE)
		return
	if(!isturf(spot) || is_wired(spot))
		return
	if(amas_needs_catwalk(spot))
		var/obj/item/stack/rods/rods = get_rods()
		var/obj/structure/lattice/lattice = locate(/obj/structure/lattice) in spot
		if(isnull(rods) || isnull(lattice) || !rods.use(1))
			give_up(worker, isnull(rods) ? "out of rods" : "no lattice to build on at [AREACOORD(spot)]")
			return
		lattice.replace_with_catwalk()
		playsound(spot, 'sound/items/weapons/genhit.ogg', 50, TRUE)
		return
	var/obj/item/stack/cable_coil/coil = get_coil()
	if(isnull(coil))
		return
	var/obj/structure/cable/new_cable = new /obj/structure/cable(spot)
	var/datum/powernet/new_net = new()
	new_net.add_cable(new_cable)
	for(var/direction in GLOB.cardinals)
		new_cable.mergeConnectedNetworks(direction)
	new_cable.mergeConnectedNetworksOnTurf()
	coil.use(1)
	playsound(spot, 'sound/items/deconstruct.ogg', 25, TRUE)

/// Links the array to its console once a run of cable is down, and sets the console tracking
/datum/amas_task/wire_solars/proc/finish_wiring(mob/living/worker)
	var/obj/machinery/power/solar_control/console = console_ref?.resolve()
	if(QDELETED(console))
		return
	console.search_for_connected()
	if(!length(console.connected_panels))
		return
	if(console.connected_tracker)
		console.track = SOLAR_TRACK_AUTO
		console.connected_tracker.sun_update(SSsun, SSsun.azimuth)
	else
		console.track = SOLAR_TRACK_TIMED
	console.update_appearance()
	if(length(find_gap(console)))
		return
	brain.log_activity("Wired [length(console.connected_panels)] solar panels to the console at [get_area_name(console, TRUE)].")
	log_game("AMAS: [worker.real_name] wired the solar array to [console] at [AREACOORD(console)].")

/// Whether the engine waits for the solars. Tests that only check the engine turn it off.
/datum/amas_globals/var/engine_waits_for_solars = TRUE
/// The last answer to whether each level's solars hold the engine back, and when it was worked out, by z-level
/datum/amas_globals/var/list/solars_waiting_answers = list()
/datum/amas_globals/var/list/solars_waiting_checked = list()

/**
 * Whether a solar array on this level still has a run of cable an engineer could lay. Engineers wire the solars before
 * the emitters go on, so the station has power coming in if the engine goes wrong. Only early in the round: an array
 * nobody can finish never holds the engine back for good. Checked at most every few seconds.
 */
/proc/amas_solars_waiting(z)
	var/list/last_answer = GLOB.amas.solars_waiting_answers
	var/list/checked_at = GLOB.amas.solars_waiting_checked
	if(!GLOB.amas.engine_waits_for_solars || STATION_TIME_PASSED() > AMAS_SOLAR_WAIT_MAX)
		return FALSE
	// Only while someone is out there wiring: an array nobody can get to does not hold the engine back
	if(!amas_solars_being_wired(z))
		return FALSE
	var/key = "[z]"
	if(world.time < (checked_at[key] || -INFINITY) + 5 SECONDS)
		return last_answer[key]
	checked_at[key] = world.time
	last_answer[key] = FALSE
	for(var/obj/machinery/power/solar_control/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(console.z != z || !is_station_level(console.z) || (console.machine_stat & BROKEN) || isnull(console.powernet))
			continue
		var/list/loose = amas_loose_solar_nets(console)
		if(length(loose) && length(amas_find_cable_gap(console.powernet, loose, eva = TRUE, bridge = TRUE)))
			last_answer[key] = TRUE
			break
	return last_answer[key]

/// Whether an engineer is wiring a solar array on this level right now
/proc/amas_solars_being_wired(z)
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/datum/amas_task/wire_solars/wiring = brain.current_task
		if(istype(wiring) && brain.body?.z == z)
			return TRUE
	return FALSE

#undef AMAS_CABLE_GAP_MAX
#undef AMAS_SOLAR_ARRAY_RANGE
#undef AMAS_SOLAR_DECK_TILES
#undef AMAS_SOLAR_WAIT_MAX
