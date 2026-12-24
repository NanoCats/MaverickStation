// The engineers' plan for the emitter room: one layout worked out up front and built in order.
// These match the steps in engineering_supermatter.dm, which keeps its own copies.
#define ENGINE_STEP_FETCH_REFLECTOR "fetch reflector"
#define ENGINE_STEP_PLACE_REFLECTOR "place reflector"
#define ENGINE_STEP_TURN_REFLECTOR "turn reflector"
#define ENGINE_STEP_FETCH_EMITTER "fetch emitter"
#define ENGINE_STEP_PLACE_EMITTER "place emitter"
#define ENGINE_STEP_PRINT_EMITTER "print emitter"
#define ENGINE_STEP_PRINT_BOX "print box"
#define ENGINE_STEP_DISMANTLE "dismantle"
#define ENGINE_STEP_UNWELD "unweld"
#define AMAS_EMITTER_BEAM (/obj/machinery/power/emitter::projectile_type)

/**
 * One piece of the plan: a box reflector or an emitter, on its tile, facing the way it sends its beam.
 * Every emitter fires into the box it hangs off, and every box sends what it gets into the box above it, or into the chamber.
 */
/datum/amas_engine_slot
	/// The tile it goes on
	var/turf/spot
	/// AMAS_ENGINE_SLOT_BOX or AMAS_ENGINE_SLOT_EMITTER
	var/kind
	/// Which way it sends its beam
	var/facing
	/// The box it feeds, or null for the box or emitter that fires into the chamber
	var/datum/amas_engine_slot/parent
	/// How many boxes lie between it and the chamber
	var/depth = 0

/datum/amas_engine_slot/New(turf/new_spot, new_kind, new_facing, datum/amas_engine_slot/new_parent)
	spot = new_spot
	kind = new_kind
	facing = new_facing
	parent = new_parent
	depth = new_parent ? new_parent.depth + 1 : 0

/datum/amas_engine_slot/Destroy()
	spot = null
	parent = null
	return ..()

/// Whether the box this slot hangs off, and every box above it, is built and turned the right way
/datum/amas_engine_slot/proc/chain_ready()
	var/datum/amas_engine_slot/up = parent
	while(up)
		if(!up.built())
			return FALSE
		up = up.parent
	return TRUE

/// Whether what this slot calls for stands on its tile, facing the right way
/datum/amas_engine_slot/proc/built()
	if(kind == AMAS_ENGINE_SLOT_BOX)
		var/obj/structure/reflector/box/box = locate() in spot
		return box && box.anchored && round(box.rotation_angle) == dir2angle(facing)
	for(var/obj/machinery/power/emitter/emitter in spot)
		if(emitter.dir == facing && emitter.anchored)
			return TRUE
	return FALSE

/**
 * The plan for an engine's emitter room. It packs box reflectors and emitters around the beam's way into the chamber:
 * a box takes beams in from its three other sides and sends them all one way, so each box set down opens two more
 * emitter slots. Boxes are set down where they open the most slots, close in, so the layout comes out tight and even.
 * Every emitter keeps a tile beside it that people can walk to, and spare reflectors are stacked against the walls.
 */
/datum/amas_engine_plan
	var/obj/machinery/power/supermatter_crystal/crystal
	/// Every slot, in the order they get built: boxes from the chamber out, then emitters from the chamber out
	var/list/datum/amas_engine_slot/slots = list()
	/// Tiles against the walls where spare reflectors and emitters are stacked, in the order they fill
	var/list/storage = list()
	/// How many emitters the plan has room for
	var/emitter_slots = 0
	/// How many box reflectors it uses
	var/box_slots = 0
	/// Lines for the control panel
	var/list/notes = list()
	/// When it was worked out
	var/made_at = 0
	/// How many box reflectors the station had or could afford when it was worked out
	var/box_budget = 0

/datum/amas_engine_plan/Destroy()
	crystal = null
	QDEL_LIST(slots)
	storage = null
	return ..()

/// The slot on a tile, or null
/datum/amas_engine_plan/proc/slot_at(turf/spot)
	for(var/datum/amas_engine_slot/slot as anything in slots)
		if(slot.spot == spot)
			return slot
	return null

/// How many emitter slots have their emitter in place
/datum/amas_engine_plan/proc/emitters_built()
	. = 0
	for(var/datum/amas_engine_slot/slot as anything in slots)
		if(slot.kind == AMAS_ENGINE_SLOT_EMITTER && slot.built())
			.++

/// One line on the plan for the control panel and the behaviour report
/datum/amas_engine_plan/proc/describe()
	return "[box_slots] box reflector[box_slots == 1 ? "" : "s"] feeding [emitter_slots] emitter slot[emitter_slots == 1 ? "" : "s"], [emitters_built()] built"

/// Whether stock on a tile can be moved out of the plan's way: loose reflectors and emitters that are not welded down or locked
/proc/amas_engine_stock_movable(atom/movable/thing)
	if(istype(thing, /obj/machinery/power/emitter))
		var/obj/machinery/power/emitter/emitter = thing
		// Growing a plan, an emitter we welded down can be cut free again
		return !emitter.welded || SSamas.engine_planning_growth
	if(istype(thing, /obj/structure/reflector))
		var/obj/structure/reflector/reflector = thing
		return !reflector.admin
	return FALSE

/// Whether the plan may use a tile: floor in the emitter room with nothing on it that cannot be moved
/proc/amas_engine_plan_tile_ok(turf/spot, area/chamber)
	if(isnull(spot) || !isfloorturf(spot) || spot.density || get_area(spot) == chamber || !amas_in_engine(spot) || !amas_in_emitter_room(spot, chamber))
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(!thing.density || ismob(thing))
			continue
		if(!amas_engine_stock_movable(thing))
			return FALSE
	return TRUE

/// The floor people walk on around the engine, counting tiles that only hold stock the plan will move, outside the chamber
/proc/amas_engine_plan_floor(obj/machinery/power/supermatter_crystal/crystal)
	. = list()
	var/area/chamber = get_area(crystal)
	for(var/turf/open/spot in RANGE_TURFS(AMAS_ENGINE_FIRING_RANGE * 2, get_turf(crystal)))
		if(get_area(spot) == chamber || !amas_in_engine(spot) || spot.density || isspaceturf(spot))
			continue
		var/walkable = TRUE
		for(var/atom/movable/thing as anything in spot)
			if(thing.density && !istype(thing, /obj/machinery/door) && !ismob(thing) && !amas_engine_stock_movable(thing))
				walkable = FALSE
				break
		if(walkable)
			.[spot] = TRUE

/**
 * Works out the plan for an engine. Boxes is how many box reflectors it may use; the plan stops growing once it has
 * room for max_emitters. Returns null when the engine has no straight way in for a beam.
 */
/proc/amas_make_engine_plan(obj/machinery/power/supermatter_crystal/crystal, boxes, max_emitters = AMAS_ENGINE_PLAN_MAX)
	var/area/chamber = get_area(crystal)
	var/turf/crystal_turf = get_turf(crystal)
	var/list/entries = amas_engine_firing_spots(crystal, stock_ok = TRUE)
	if(!length(entries))
		return null
	var/datum/amas_engine_plan/plan = new
	plan.crystal = crystal
	// Tiles taken by the plan, and the beams' way from each entry into the chamber
	var/list/taken = list()
	var/list/beamline = list()
	for(var/turf/entry as anything in entries)
		var/list/crossed = list()
		amas_trace_beam(entry, dir2angle(entries[entry]), AMAS_EMITTER_BEAM, crystal_turf, null, null, crossed, TRUE)
		for(var/turf/crossed_turf as anything in crossed)
			if(crossed_turf != entry)
				beamline[crossed_turf] = TRUE
	var/list/nodes = list()
	var/list/leaves = list()
	for(var/turf/entry as anything in entries)
		if(!amas_engine_plan_tile_ok(entry, chamber))
			continue
		var/datum/amas_engine_slot/root = new(entry, boxes > 0 ? AMAS_ENGINE_SLOT_BOX : AMAS_ENGINE_SLOT_EMITTER, entries[entry], null)
		taken[entry] = root
		if(root.kind == AMAS_ENGINE_SLOT_BOX)
			boxes--
			nodes += root
			leaves += amas_engine_plan_open_sides(root, chamber, taken, beamline)
		else
			leaves += root
	// Set boxes down where each opens the most new slots, closest in first, while there are boxes and room
	while(boxes > 0 && length(leaves) < max_emitters)
		var/datum/amas_engine_slot/best
		var/best_gain = 1
		for(var/datum/amas_engine_slot/leaf as anything in leaves)
			var/gain = length(amas_engine_plan_free_sides(leaf, chamber, taken, beamline))
			if(gain > best_gain || (gain == best_gain && best && leaf.depth < best.depth))
				best = leaf
				best_gain = gain
		if(isnull(best))
			break
		best.kind = AMAS_ENGINE_SLOT_BOX
		leaves -= best
		nodes += best
		boxes--
		leaves += amas_engine_plan_open_sides(best, chamber, taken, beamline)
	// Emitters nobody could walk up to and work are left out, and a box left with nothing to feed it goes back to being an emitter
	var/list/floor = amas_engine_plan_floor(crystal)
	for(var/pass in 1 to 4)
		var/list/blocked = beamline.Copy()
		for(var/turf/spot as anything in taken)
			blocked[spot] = TRUE
		var/list/leaf_turfs = list()
		for(var/datum/amas_engine_slot/leaf as anything in leaves)
			leaf_turfs += leaf.spot
		var/list/access = amas_engine_access(floor, blocked, leaf_turfs)
		var/list/stranded = access[2]
		var/changed = FALSE
		for(var/datum/amas_engine_slot/leaf as anything in leaves.Copy())
			if(leaf.spot in stranded)
				leaves -= leaf
				taken -= leaf.spot
				plan.notes += "[leaf.spot.x],[leaf.spot.y]: left out, nobody could walk up to an emitter there"
				qdel(leaf)
				changed = TRUE
		for(var/datum/amas_engine_slot/node as anything in nodes.Copy())
			var/feeds = FALSE
			for(var/datum/amas_engine_slot/other as anything in leaves + nodes)
				if(other.parent == node)
					feeds = TRUE
					break
			if(!feeds)
				nodes -= node
				node.kind = AMAS_ENGINE_SLOT_EMITTER
				leaves += node
				changed = TRUE
		if(!changed)
			break
	// Boxes from the chamber out, then emitters from the chamber out
	sortTim(nodes, GLOBAL_PROC_REF(cmp_amas_engine_slot))
	sortTim(leaves, GLOBAL_PROC_REF(cmp_amas_engine_slot))
	plan.slots = nodes + leaves
	plan.box_slots = length(nodes)
	plan.emitter_slots = length(leaves)
	if(!plan.emitter_slots)
		qdel(plan)
		return null
	plan.storage = amas_engine_storage_spots(crystal, plan, floor, beamline)
	plan.made_at = world.time
	for(var/datum/amas_engine_slot/slot as anything in plan.slots)
		plan.notes += "[slot.spot.x],[slot.spot.y]: [slot.kind] facing [dir2text(slot.facing)][slot.parent ? ", into the box at [slot.parent.spot.x],[slot.parent.spot.y]" : ", into the chamber"]"
	return plan

/proc/cmp_amas_engine_slot(datum/amas_engine_slot/a, datum/amas_engine_slot/b)
	if(a.depth != b.depth)
		return a.depth - b.depth
	if(a.spot.y != b.spot.y)
		return b.spot.y - a.spot.y
	return a.spot.x - b.spot.x

/// The tiles beside a box that could take an emitter feeding it, as directions
/proc/amas_engine_plan_free_sides(datum/amas_engine_slot/node, area/chamber, list/taken, list/beamline)
	. = list()
	for(var/side in GLOB.cardinals)
		if(side == node.facing)
			continue
		var/turf/next = get_step(node.spot, side)
		if(taken[next] || beamline[next] || !amas_engine_plan_tile_ok(next, chamber))
			continue
		. += side
	// A slot that is already an emitter frees its own tile when it turns into a box, but the box needs it, so no change there

/// Fills a box's free sides with emitter slots facing into it, and returns them
/proc/amas_engine_plan_open_sides(datum/amas_engine_slot/node, area/chamber, list/taken, list/beamline)
	. = list()
	for(var/side in amas_engine_plan_free_sides(node, chamber, taken, beamline))
		var/turf/next = get_step(node.spot, side)
		var/datum/amas_engine_slot/leaf = new(next, AMAS_ENGINE_SLOT_EMITTER, REVERSE_DIR(side), node)
		taken[next] = leaf
		. += leaf

/**
 * Tiles to stack spare reflectors and emitters on, against the walls of the emitter room and away from the plan.
 * Each one must leave every emitter in the plan reachable and cut nobody off, so the stack never boxes anyone in.
 * The far side of the room from the plan fills first.
 */
/proc/amas_engine_storage_spots(obj/machinery/power/supermatter_crystal/crystal, datum/amas_engine_plan/plan, list/floor, list/beamline)
	. = list()
	var/area/chamber = get_area(crystal)
	var/list/blocked = beamline.Copy()
	var/list/leaf_turfs = list()
	var/list/near_plan = list()
	for(var/datum/amas_engine_slot/slot as anything in plan.slots)
		blocked[slot.spot] = TRUE
		if(slot.kind == AMAS_ENGINE_SLOT_EMITTER)
			leaf_turfs += slot.spot
		for(var/direction in GLOB.alldirs)
			near_plan[get_step(slot.spot, direction)] = TRUE
	var/turf/middle = plan.slots[1].spot
	var/list/candidates = list()
	for(var/turf/spot as anything in floor)
		if(blocked[spot] || near_plan[spot] || !amas_engine_plan_tile_ok(spot, chamber))
			continue
		var/against_wall = FALSE
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(spot, direction)
			if(next?.density)
				against_wall = TRUE
				break
		if(against_wall)
			candidates[spot] = get_dist(spot, middle)
	sortTim(candidates, GLOBAL_PROC_REF(cmp_numeric_dsc), associative = TRUE)
	var/list/baseline = amas_engine_access(floor, blocked, leaf_turfs)
	for(var/turf/spot as anything in candidates)
		if(length(.) >= AMAS_ENGINE_STORAGE_MAX)
			break
		blocked[spot] = TRUE
		var/list/access = amas_engine_access(floor, blocked, leaf_turfs)
		if(length(access[2]) > length(baseline[2]) || access[1] > baseline[1])
			blocked -= spot
			continue
		. += spot

/datum/controller/subsystem/amas
	/// The engineers' plan for the main engine's emitter room, made the first time they set the engine up
	var/datum/amas_engine_plan/engine_plan
	/// Set when the engine already had emitters on the crystal the first time we looked, so it was set up by hand and we leave it be
	var/engine_plan_skipped = FALSE
	/// Whether engineers may spend silo diamonds on new box reflectors to grow the plan. Aeri's call, Dec 19: yes.
	var/engine_build_boxes = TRUE
	/// Emitters we printed for the engine, which may still be on their way there from the lathe
	var/list/engine_printed = list()
	/// When the plan was last held up against what the silo can pay for
	var/engine_plan_checked_at = 0
	/// Set while a bigger plan is worked out, so emitters already welded down count as stock to move
	var/engine_planning_growth = FALSE

/// The plan for this crystal, worked out the first time it is asked for. Null when the room was set up by someone else.
/datum/controller/subsystem/amas/proc/engine_plan_for(obj/machinery/power/supermatter_crystal/crystal, list/aimed)
	if(engine_plan && engine_plan.crystal == crystal && !QDELETED(crystal))
		grow_engine_plan(crystal)
		return engine_plan
	if(engine_plan_skipped)
		return null
	if(engine_plan)
		QDEL_NULL(engine_plan)
	// Someone already has emitters on the crystal: their setup stands, and we only keep it running
	if(length(aimed))
		engine_plan_skipped = TRUE
		return null
	var/boxes = engine_box_budget(crystal)
	engine_plan = amas_make_engine_plan(crystal, boxes)
	if(isnull(engine_plan))
		engine_plan_skipped = TRUE
		return null
	engine_plan.box_budget = boxes
	engine_plan_checked_at = world.time
	return engine_plan

/**
 * How many box reflectors the plan can count on: the ones the station has, in the engine or on their way there, and
 * as many more as the silo can pay for while engineers have leave to spend diamonds. Never more than the plan has
 * room for, so the plan only grows as far as the silo really goes.
 */
/datum/controller/subsystem/amas/proc/engine_box_budget(obj/machinery/power/supermatter_crystal/crystal)
	var/list/have = list()
	for(var/obj/structure/reflector/box/box in range(AMAS_ENGINE_RANGE, get_turf(crystal)))
		if(!box.admin && amas_in_engine(box))
			have[box] = TRUE
	for(var/obj/structure/reflector/box/printed in engine_printed)
		if(!QDELETED(printed) && printed.z == crystal.z)
			have[printed] = TRUE
	. = length(have)
	if(engine_build_boxes)
		. = max(., min(. + amas_affordable_boxes(), CEILING((AMAS_ENGINE_PLAN_MAX - 1) / 2, 1)))

/// How many box reflectors the silo can pay for right now
/proc/amas_affordable_boxes()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return 0
	var/list/cost = amas_box_reflector_cost()
	. = INFINITY
	for(var/mat_type in cost)
		var/datum/material/mat = SSmaterials.get_material(mat_type)
		. = min(., round(silo.materials.get_material_amount(mat) / cost[mat_type]))

/**
 * Looks again at a plan the station can now afford more of, like when miners bring diamonds in after the engine
 * started. A bigger plan replaces the old one when it fits more emitters. What the old plan built and the new one
 * puts somewhere else gets taken down and moved, once the engine has settled, so the engine is never left dark for
 * an expansion that was never going to happen.
 */
/datum/controller/subsystem/amas/proc/grow_engine_plan(obj/machinery/power/supermatter_crystal/crystal)
	if(world.time < engine_plan_checked_at + AMAS_ENGINE_REPLAN_WAIT)
		return
	engine_plan_checked_at = world.time
	var/boxes = engine_box_budget(crystal)
	if(boxes <= engine_plan.box_budget)
		return
	engine_planning_growth = TRUE
	var/datum/amas_engine_plan/bigger = amas_make_engine_plan(crystal, boxes)
	engine_planning_growth = FALSE
	if(isnull(bigger) || bigger.emitter_slots <= engine_plan.emitter_slots)
		qdel(bigger)
		// Nothing more to gain at this budget, so the same budget is not worked out again
		engine_plan.box_budget = boxes
		return
	bigger.box_budget = boxes
	bigger.notes.Insert(1, "Grown from [engine_plan.emitter_slots] to [bigger.emitter_slots] emitter slots once the silo could pay for [boxes] box reflector[boxes == 1 ? "" : "s"].")
	log_game("AMAS: the supermatter plan grew from [engine_plan.emitter_slots] to [bigger.emitter_slots] emitter slots, with [boxes] box reflectors affordable.")
	qdel(engine_plan)
	engine_plan = bigger

/// Forgets the plan, so the next engineer works out a fresh one
/datum/controller/subsystem/amas/proc/forget_engine_plan()
	QDEL_NULL(engine_plan)
	engine_plan_skipped = FALSE

/datum/amas_task/start_engine
	/// The angle the reflector we are setting down goes at, when the plan says
	var/place_angle
	/// The reflector or emitter we are hauling goes on a stack against the wall, loose, not into the layout
	var/storing = FALSE
	/// We are moving stock for the plan, which may unbolt a reflector nobody's beam uses
	var/plan_hauling = FALSE

/**
 * The next step of building the plan. Boxes first, from the chamber out, each turned to send its beams on; then an
 * emitter in every slot we have one for; then spare stock off the floor and onto the stack against the wall. With
 * slots still empty and no emitter left to fill them, one gets printed once the station has the emitter researched.
 *
 * Until an emitter fires, the room is only being commissioned: the lathe prints just what the first beam needs, the
 * box at the chamber and an emitter if there is none at all, so a long expansion never keeps the engine dark.
 * Expansion prints wait for the first beam. An emitter welded where a grown plan wants something else is cut free
 * once the engine has settled, so it can be moved.
 */
/datum/amas_task/start_engine/proc/plan_build_step(datum/amas_engine_plan/plan, list/aimed, firing = 0)
	var/commissioned = firing > 0
	var/may_rebuild = !firing || may_add_emitter(firing)
	storing = FALSE
	place_angle = null
	plan_hauling = TRUE
	var/list/slot_spots = list()
	for(var/datum/amas_engine_slot/slot as anything in plan.slots)
		slot_spots[slot.spot] = slot
	var/emitters_short = FALSE
	for(var/datum/amas_engine_slot/slot as anything in plan.slots)
		if(slot.built() || !slot.chain_ready() || !brain.is_reachable(slot.spot))
			continue
		if(slot.kind == AMAS_ENGINE_SLOT_BOX)
			var/obj/machinery/power/emitter/welded_in = locate() in slot.spot
			if(welded_in?.welded)
				if(may_rebuild)
					return set_step(ENGINE_STEP_UNWELD, welded_in)
				continue
			var/obj/structure/reflector/box/there = locate() in slot.spot
			if(there)
				if(there.admin || !there.can_rotate)
					continue
				turn_to = dir2angle(slot.facing)
				return set_step(ENGINE_STEP_TURN_REFLECTOR, there)
			// Anything else on the tile goes to the stack first
			var/atom/movable/in_way = plan_blocker(slot.spot)
			if(in_way)
				return store_spare(plan, in_way, slot_spots)
			var/obj/structure/reflector/box/box = find_plan_box(slot_spots)
			if(isnull(box))
				// With leave to spend diamonds, a missing box gets printed: before the first beam, only the one at the chamber
				var/obj/machinery/rnd/production/box_lathe = (SSamas.engine_build_boxes && (commissioned || isnull(slot.parent))) ? plan_lathe(amas_box_reflector_cost()) : null
				if(box_lathe)
					return set_step(ENGINE_STEP_PRINT_BOX, box_lathe)
				continue
			hauled_reflector = box
			reflector_spot = slot.spot
			place_angle = dir2angle(slot.facing)
			if(brain.body.pulling == box)
				return set_step(ENGINE_STEP_PLACE_REFLECTOR, slot.spot)
			return set_step(ENGINE_STEP_FETCH_REFLECTOR, box)
		// An emitter slot
		var/obj/machinery/power/emitter/wrong_way = locate() in slot.spot
		if(wrong_way?.welded && wrong_way.dir != slot.facing)
			if(may_rebuild)
				return set_step(ENGINE_STEP_UNWELD, wrong_way)
			continue
		if(wrong_way && !wrong_way.welded)
			hauled = wrong_way
			firing_spot = slot.spot
			firing_dir = slot.facing
			if(brain.body.pulling == wrong_way)
				return set_step(ENGINE_STEP_PLACE_EMITTER, slot.spot)
			return set_step(ENGINE_STEP_FETCH_EMITTER, wrong_way)
		var/atom/movable/blocker = plan_blocker(slot.spot)
		if(blocker)
			return store_spare(plan, blocker, slot_spots)
		var/obj/machinery/power/emitter/emitter = find_plan_emitter(slot_spots)
		if(isnull(emitter))
			emitters_short = TRUE
			continue
		hauled = emitter
		firing_spot = slot.spot
		firing_dir = slot.facing
		if(brain.body.pulling == emitter)
			return set_step(ENGINE_STEP_PLACE_EMITTER, slot.spot)
		return set_step(ENGINE_STEP_FETCH_EMITTER, emitter)
	// Spare stock lying about the room goes onto the stack
	var/atom/movable/spare = find_spare(plan, slot_spots)
	if(spare)
		return store_spare(plan, spare, slot_spots)
	// Before the first beam, an emitter gets printed only when there is none aimed to start
	if(emitters_short && (commissioned || !length(aimed)))
		var/obj/machinery/rnd/production/lathe = emitter_lathe()
		if(lathe)
			return set_step(ENGINE_STEP_PRINT_EMITTER, lathe)
	return null

/// A movable piece of stock on a tile the plan needs, or null
/datum/amas_task/start_engine/proc/plan_blocker(turf/spot)
	for(var/atom/movable/thing as anything in spot)
		if((istype(thing, /obj/structure/reflector) || istype(thing, /obj/machinery/power/emitter)) && amas_engine_stock_movable(thing))
			return thing
	return null

/// The closest box reflector that is not already doing a job in the plan, anchored or not, and nobody's beam goes through
/datum/amas_task/start_engine/proc/find_plan_box(list/slot_spots)
	var/list/used = list()
	amas_beam_tiles(amas_aimed_emitters(crystal), crystal, used)
	var/obj/structure/reflector/box/best
	var/list/boxes = list()
	for(var/obj/structure/reflector/box/box in range(AMAS_ENGINE_RANGE, get_turf(crystal)))
		boxes += box
	// One we printed may still sit by the lathe, out across the station
	for(var/obj/structure/reflector/box/printed in SSamas.engine_printed)
		if(!QDELETED(printed) && printed.z == crystal.z)
			boxes |= printed
	for(var/obj/structure/reflector/box/box as anything in boxes)
		if(box.admin || !box.can_rotate || !box.finished || used[box] || (!amas_in_engine(box) && !SSamas.engine_printed[box] && !SSamas.engine_fetched[box]))
			continue
		var/datum/amas_engine_slot/slot = slot_spots[get_turf(box)]
		if(slot?.kind == AMAS_ENGINE_SLOT_BOX)
			continue
		if(isnull(best) || get_dist(brain.body, box) < get_dist(brain.body, best))
			best = box
	return best

/// The closest emitter not welded down and not already in a slot: loose in the engine, or one we printed for it
/datum/amas_task/start_engine/proc/find_plan_emitter(list/slot_spots)
	var/obj/machinery/power/emitter/best
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(emitter.welded || emitter.z != crystal.z || emitter.pulledby && emitter.pulledby != brain.body)
			continue
		var/printed = SSamas.engine_printed[emitter]
		if(!printed && (get_dist(emitter, crystal) > AMAS_ENGINE_RANGE || !amas_in_engine(emitter)))
			continue
		var/datum/amas_engine_slot/slot = slot_spots[get_turf(emitter)]
		if(slot?.kind == AMAS_ENGINE_SLOT_EMITTER && emitter.dir == slot.facing)
			continue
		if(isnull(best) || get_dist(brain.body, emitter) < get_dist(brain.body, best))
			best = emitter
	return best

/// Spare stock in the emitter room that is not in a slot and not on the stack yet
/datum/amas_task/start_engine/proc/find_spare(datum/amas_engine_plan/plan, list/slot_spots)
	var/area/chamber = get_area(crystal)
	var/atom/movable/best
	for(var/atom/movable/thing in range(AMAS_ENGINE_RANGE, get_turf(crystal)))
		if(!(istype(thing, /obj/structure/reflector) || istype(thing, /obj/machinery/power/emitter)) || !amas_engine_stock_movable(thing))
			continue
		var/turf/spot = get_turf(thing)
		if((spot in plan.storage) || get_area(spot) == chamber || thing.pulledby && thing.pulledby != brain.body)
			continue
		// Stock in the emitter room, or anything we moved that got left elsewhere nearby, like a haul dropped halfway
		if(!amas_in_emitter_room(spot, chamber) && !SSamas.engine_fetched[thing])
			continue
		var/datum/amas_engine_slot/slot = slot_spots[spot]
		if(slot && slot.built())
			continue
		// An unbuilt slot's tile is cleared by the slot itself, when its turn comes
		if(slot)
			continue
		if(istype(thing, /obj/machinery/power/emitter))
			// Emitters wait for slots before they count as spare
			if(plan.emitters_built() < plan.emitter_slots)
				continue
		if(isnull(best) || get_dist(brain.body, thing) < get_dist(brain.body, best))
			best = thing
	return best

/// Hauls a piece of stock to the first free tile of the stack against the wall
/datum/amas_task/start_engine/proc/store_spare(datum/amas_engine_plan/plan, atom/movable/thing, list/slot_spots)
	var/turf/free
	for(var/turf/spot as anything in plan.storage)
		if(brain.is_reachable(spot) && !plan_blocker(spot) && !(locate(/obj/structure/reflector) in spot) && !(locate(/obj/machinery/power/emitter) in spot))
			free = spot
			break
	if(isnull(free))
		// No room left on the stack: a plain reflector the plan has no use for is taken apart, and its glass goes to the silo
		if(istype(thing, /obj/structure/reflector) && !istype(thing, /obj/structure/reflector/box))
			return set_step(ENGINE_STEP_DISMANTLE, thing)
		return null
	storing = TRUE
	if(istype(thing, /obj/machinery/power/emitter))
		hauled = thing
		firing_spot = free
		firing_dir = thing.dir
		if(brain.body.pulling == thing)
			return set_step(ENGINE_STEP_PLACE_EMITTER, free)
		return set_step(ENGINE_STEP_FETCH_EMITTER, thing)
	var/obj/structure/reflector/reflector = thing
	hauled_reflector = reflector
	reflector_spot = free
	place_angle = reflector.rotation_angle
	if(brain.body.pulling == reflector)
		return set_step(ENGINE_STEP_PLACE_REFLECTOR, free)
	return set_step(ENGINE_STEP_FETCH_REFLECTOR, reflector)

/// Takes apart a spare reflector with nowhere to go, putting what it was made of back in the silo
/datum/amas_task/start_engine/proc/dismantle_spare(mob/living/worker, obj/structure/reflector/reflector)
	if(QDELETED(reflector) || istype(reflector, /obj/structure/reflector/box))
		return
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	// Reflectors are glass, plain or reinforced, so the glass is what comes back
	if(!QDELETED(silo) && reflector.buildstackamount)
		silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * reflector.buildstackamount, SSmaterials.get_material(/datum/material/glass))
	playsound(reflector, 'sound/items/tools/ratchet.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] takes [reflector] apart."))
	brain.log_activity("Took apart a spare [reflector.name] in [get_area_name(reflector, TRUE)], with no room left to store it, and put its glass in the silo.")
	qdel(reflector)

/// The lathe an engineer prints a new emitter at once the station has it researched and the silo can pay for it
/datum/amas_task/start_engine/proc/emitter_lathe()
	if(!amas_station_researched(/datum/design/board/emitter))
		return null
	return plan_lathe(amas_emitter_cost())

/// The lathe to print engine parts at, engineering's own first, while the silo can pay and we have not printed lately
/datum/amas_task/start_engine/proc/plan_lathe(list/cost)
	if(!amas_silo_has(cost) || world.time < SSamas.engine_print_at)
		return null
	var/obj/machinery/rnd/production/best
	for(var/obj/machinery/rnd/production/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production))
		if(lathe.z != crystal.z || (lathe.machine_stat & (BROKEN|NOPOWER)) || lathe.panel_open || (brain && !brain.is_reachable(lathe)))
			continue
		var/engineering = istype(lathe, /obj/machinery/rnd/production/protolathe/department/engineering) || istype(lathe, /obj/machinery/rnd/production/techfab/department/engineering)
		if(isnull(best) || (engineering && !istype(best, /obj/machinery/rnd/production/protolathe/department/engineering) && !istype(best, /obj/machinery/rnd/production/techfab/department/engineering)))
			best = lathe
	return best

/// What a new emitter costs the silo: its board, its frame, its laser and servo, and the cable that goes in it
/proc/amas_emitter_cost()
	return list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 6,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 2,
	)

/datum/controller/subsystem/amas
	/// When the engineers may print another emitter, so a stalled haul does not print one after another
	var/engine_print_at = 0

/// Prints an emitter at a lathe for the engine: the silo pays for board, frame and parts, and it comes out loose by the lathe
/datum/amas_task/start_engine/proc/print_emitter(mob/living/worker, obj/machinery/rnd/production/lathe)
	if(!amas_silo_pay(amas_emitter_cost(), "an emitter for the supermatter (Engineering)", worker))
		return
	SSamas.engine_print_at = world.time + AMAS_ENGINE_PRINT_WAIT
	var/obj/machinery/power/emitter/emitter = new(get_turf(lathe))
	emitter.set_anchored(FALSE)
	SSamas.engine_printed[emitter] = TRUE
	playsound(lathe, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
	worker.visible_message(span_notice("[worker] prints the parts for an emitter at [lathe] and puts it together."))
	brain.log_activity("Printed and built an emitter at [get_area_name(lathe, TRUE)] for the supermatter's empty slot.")
	log_game("AMAS: [worker.real_name] printed an emitter at [lathe] ([AREACOORD(lathe)]) for the supermatter.")

/// What a box reflector costs the silo: the frame's iron and the diamond its mirrors are cut from
/proc/amas_box_reflector_cost()
	return list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 10,
		/datum/material/diamond = SHEET_MATERIAL_AMOUNT,
	)

/// Prints a box reflector at a lathe for the plan: the silo pays for frame and diamond, and it comes out loose by the lathe
/datum/amas_task/start_engine/proc/print_box(mob/living/worker, obj/machinery/rnd/production/lathe)
	if(!amas_silo_pay(amas_box_reflector_cost(), "a box reflector for the supermatter (Engineering)", worker))
		return
	SSamas.engine_print_at = world.time + AMAS_ENGINE_PRINT_WAIT
	var/obj/structure/reflector/box/box = new(get_turf(lathe))
	SSamas.engine_printed[box] = TRUE
	playsound(lathe, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
	worker.visible_message(span_notice("[worker] prints a reflector frame at [lathe] and sets a diamond in it."))
	brain.log_activity("Built a box reflector at [get_area_name(lathe, TRUE)] for the supermatter's plan.")
	log_game("AMAS: [worker.real_name] built a box reflector at [lathe] ([AREACOORD(lathe)]) for the supermatter, spending a silo diamond.")

#undef ENGINE_STEP_FETCH_REFLECTOR
#undef ENGINE_STEP_PLACE_REFLECTOR
#undef ENGINE_STEP_TURN_REFLECTOR
#undef ENGINE_STEP_FETCH_EMITTER
#undef ENGINE_STEP_PLACE_EMITTER
#undef ENGINE_STEP_PRINT_EMITTER
#undef ENGINE_STEP_PRINT_BOX
#undef ENGINE_STEP_DISMANTLE
#undef ENGINE_STEP_UNWELD
#undef AMAS_EMITTER_BEAM
