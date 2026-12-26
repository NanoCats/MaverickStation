#define EXPRESS_STAGE_PRINT 1
#define EXPRESS_STAGE_FRAME 2
#define EXPRESS_STAGE_FINISH 3

/**
 * Builds the express supply console, the way cargo does on most shifts once research has its board.
 *
 * Leadership's direction, Dec 26: cargo should know how to build the express console and do so most rounds. The cargo
 * automaton prints the board at a circuit imprinter, sets a computer frame down next to the supply console and finishes
 * it there. The silo pays for the board, the frame, the cable and the glass, as it would for a player at the lathe.
 */
/datum/amas_task/build_express_console
	name = "Building the express supply console"
	work_time = 4 SECONDS
	continuous = TRUE
	var/stage = EXPRESS_STAGE_PRINT
	/// The board we printed, carried to the build spot
	var/obj/item/circuitboard/computer/cargo/express/board
	/// Where the console goes, and which way it faces
	var/turf/build_spot
	var/build_dir = SOUTH
	/// The frame we set down
	var/obj/structure/frame/computer/frame

/datum/amas_task/build_express_console/Destroy()
	board = null
	build_spot = null
	frame = null
	return ..()

/// Whether the station already has a working express supply console
/proc/amas_has_express_console()
	for(var/obj/machinery/computer/cargo/express/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/cargo/express))
		if(is_station_level(console.z) && !(console.machine_stat & BROKEN))
			return TRUE
	return FALSE

/// What the frame costs the silo: five sheets of iron, five lengths of cable and two sheets of glass
/proc/amas_express_frame_cost()
	return list(
		/datum/material/iron = SHEET_MATERIAL_AMOUNT * 5 + SMALL_MATERIAL_AMOUNT * 5,
		/datum/material/glass = SHEET_MATERIAL_AMOUNT * 2 + SMALL_MATERIAL_AMOUNT * 5,
	)

/// What the whole console costs the silo: the board and the frame
/proc/amas_express_console_cost()
	var/datum/design/design = SSresearch.techweb_designs[/datum/design/cargo_express]
	var/list/cost = amas_express_frame_cost()
	for(var/material in design?.materials)
		cost[material] += design.materials[material]
	return cost

/// The station's supply console, which the express console goes next to
/proc/amas_supply_console(z_level)
	for(var/obj/machinery/computer/cargo/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/cargo))
		if(console.type != /obj/machinery/computer/cargo || console.z != z_level)
			continue
		return console
	return null

/datum/amas_task/build_express_console/get_candidates()
	if(world.time < SSamas.next_express_build || amas_has_express_console() || !iscarbon(brain.body))
		return list()
	if(!amas_silo_has(amas_express_console_cost()) || isnull(amas_supply_console(brain.body.z)))
		return list()
	. = list()
	for(var/obj/machinery/rnd/production/circuit_imprinter/imprinter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/circuit_imprinter))
		if(!is_station_level(imprinter.z) || (imprinter.machine_stat & (BROKEN|NOPOWER)) || imprinter.panel_open)
			continue
		if(imprinter.stored_research?.researched_designs[/datum/design/cargo_express])
			. += imprinter

/datum/amas_task/build_express_console/needs_job(obj/machinery/rnd/production/circuit_imprinter/imprinter)
	return !QDELETED(imprinter) && !(imprinter.machine_stat & (BROKEN|NOPOWER)) && !amas_has_express_console()

/datum/amas_task/build_express_console/pick_target()
	. = ..()
	if(!.)
		return
	stage = EXPRESS_STAGE_PRINT
	build_spot = find_build_spot()
	if(isnull(build_spot))
		target = null
		return FALSE

/datum/amas_task/build_express_console/still_needed()
	if(amas_has_express_console())
		return FALSE
	switch(stage)
		if(EXPRESS_STAGE_PRINT)
			return ..()
		if(EXPRESS_STAGE_FRAME)
			if(QDELETED(board) || !(board in brain.body.get_all_contents()))
				return FALSE
			if(build_spot.is_blocked_turf(exclude_mobs = TRUE))
				build_spot = find_build_spot()
			target = build_spot
			return !isnull(build_spot)
		if(EXPRESS_STAGE_FINISH)
			target = frame
			return !QDELETED(frame) && !QDELETED(board)
	return FALSE

/datum/amas_task/build_express_console/on_end(mob/living/worker)
	// A frame left half built is taken down again, so the bay is not cluttered with it
	if(!QDELETED(frame))
		frame.deconstruct(TRUE)
	frame = null

/datum/amas_task/build_express_console/action_key()
	return "[stage]|[REF(target)]"

/datum/amas_task/build_express_console/describe()
	switch(stage)
		if(EXPRESS_STAGE_PRINT)
			return "printing an express supply console board at [get_area_name(target, TRUE)]"
		if(EXPRESS_STAGE_FRAME)
			return "setting up a computer frame in [get_area_name(build_spot, TRUE)]"
	return "finishing the express supply console in [get_area_name(build_spot, TRUE)]"

/**
 * A free floor tile beside the supply console, with a wall or the console behind it, so the new console sits in the
 * same row and faces the room. Never in a doorway, on a conveyor or where it would block the way through.
 */
/datum/amas_task/build_express_console/proc/find_build_spot()
	var/obj/machinery/computer/cargo/supply = amas_supply_console(brain.body.z)
	if(isnull(supply))
		return null
	var/turf/best
	var/best_distance = INFINITY
	for(var/turf/open/spot in RANGE_TURFS(AMAS_EXPRESS_BUILD_RANGE, supply))
		if(isgroundlessturf(spot) || spot.is_blocked_turf() || amas_by_a_door(spot) || (locate(/obj/machinery/conveyor) in spot) || !brain.is_reachable(spot))
			continue
		if(get_area(spot) != get_area(supply))
			continue
		var/facing = express_facing(spot)
		if(isnull(facing))
			continue
		// Someone has to be able to stand in front of it
		var/turf/front = get_step(spot, facing)
		if(!isopenturf(front) || front.is_blocked_turf(exclude_mobs = TRUE))
			continue
		var/distance = get_dist(spot, supply)
		if(distance < best_distance)
			best_distance = distance
			best = spot
			build_dir = facing
	return best

/// Which way a console on this tile would face: away from the wall or machine behind it, or null with nothing behind
/datum/amas_task/build_express_console/proc/express_facing(turf/spot)
	for(var/direction in GLOB.cardinals)
		var/turf/behind = get_step(spot, direction)
		if(isclosedturf(behind) || (locate(/obj/machinery/computer) in behind))
			// Only against a wall with open floor across from it, so it does not cut a corridor in two
			var/turf/front = get_step(spot, REVERSE_DIR(direction))
			if(isopenturf(front))
				return REVERSE_DIR(direction)
	return null

/datum/amas_task/build_express_console/do_job(mob/living/worker)
	switch(stage)
		if(EXPRESS_STAGE_PRINT)
			var/datum/design/design = SSresearch.techweb_designs[/datum/design/cargo_express]
			if(isnull(design) || !amas_silo_pay(design.materials, "express supply console board (Cargo)", worker))
				brain.skip_until[REF(target)] = world.time + AMAS_CANCEL_SKIP_TIME
				target = null
				return
			board = new(get_turf(target))
			if(!worker.put_in_hands(board))
				worker.equip_to_storage(board, ITEM_SLOT_BACK, indirect_action = TRUE)
			worker.visible_message(span_notice("[worker] prints [board] at [target]."))
			brain.log_activity("Printed [board] at [get_area_name(target, TRUE)].")
			stage = EXPRESS_STAGE_FRAME
			target = build_spot
		if(EXPRESS_STAGE_FRAME)
			if(!amas_silo_pay(amas_express_frame_cost(), "computer frame, cable and glass for the express supply console (Cargo)", worker))
				return
			frame = new(build_spot)
			frame.setDir(build_dir)
			frame.set_anchored(TRUE)
			worker.visible_message(span_notice("[worker] sets up [frame] and wires it."))
			stage = EXPRESS_STAGE_FINISH
			target = frame
		if(EXPRESS_STAGE_FINISH)
			build_console(worker)
			stage = EXPRESS_STAGE_PRINT
			target = null

/// Fits the board and the screen and finishes the console where the frame stands
/datum/amas_task/build_express_console/proc/build_console(mob/living/worker)
	var/turf/spot = get_turf(frame)
	qdel(frame)
	frame = null
	qdel(board)
	board = null
	var/obj/machinery/computer/cargo/express/console = new(spot)
	console.setDir(build_dir)
	worker.visible_message(span_notice("[worker] fits the screen to the frame and finishes [console]."))
	playsound(spot, 'sound/items/tools/screwdriver.ogg', 50, TRUE)
	brain.log_activity("Built [console] in [get_area_name(spot, TRUE)].")
	brain.note_progress("Built the express supply console")
	log_game("AMAS: [worker.real_name] built an express supply console at [AREACOORD(console)].")
	SSamas.next_express_build = world.time + AMAS_EXPRESS_REBUILD_TIME
	return console

/datum/controller/subsystem/amas
	/// When cargo may build another express supply console, after the last one was built
	var/next_express_build = 0

#undef EXPRESS_STAGE_PRINT
#undef EXPRESS_STAGE_FRAME
#undef EXPRESS_STAGE_FINISH
