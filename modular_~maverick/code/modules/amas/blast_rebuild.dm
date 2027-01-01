/**
 * Putting a bombed place's machines back, Aeri's standard for the supermatter (Dec 31): when the engine blows, the whole
 * chamber comes back as it was, or the engine will not run again. Players often skip that long repair, so AMAS does it.
 *
 * The hull work puts the walls, windows and floors back, the cleanup splices the cable and atmos lays the pipe. This file
 * covers the machines. Just before a blast lands, every machine in the bombed place that a crew could build again is
 * written down: machines built from a circuit board (freezers, consoles, lathes), APCs, air alarms, fire alarms, light
 * switches and lights. Once the floor and walls around one are back, an engineer prints its board or electronics at a
 * lathe, the silo paying for the board, the frame and the parts, carries the kit over and builds it where it stood.
 * A machine the blast left broken is taken out and built new.
 *
 * The engine's emitters and reflectors are not here: the engine plan prints and places those itself. The crystal is not
 * either. Once the chamber is whole again, an engineer orders a new shard on Engineering's budget, sets it where the old
 * crystal stood, and the startup job runs it like the first one.
 */

#define AMAS_LOST_BOARD "board"
#define AMAS_LOST_APC "apc"
#define AMAS_LOST_AIR_ALARM "air alarm"
#define AMAS_LOST_FIRE_ALARM "fire alarm"
#define AMAS_LOST_LIGHT_SWITCH "light switch"
#define AMAS_LOST_LIGHT "light"
#define AMAS_LOST_AIRLOCK "airlock"
#define AMAS_LOST_FIRELOCK "firelock"
#define AMAS_LOST_BLAST_DOOR "blast door"
#define AMAS_LOST_BUTTON "button"

#define REBUILD_STEP_PRINT "print"
#define REBUILD_STEP_BUILD "build"

/// How long a machine is left alone after it could not go back, before an engineer tries again
#define AMAS_REBUILD_HOLD (1 MINUTES)

/datum/controller/subsystem/amas
	/// Machines that stood in a cleanup zone just before its bomb went off, by a weakref to the machine
	var/list/datum/weakref/blast_machines = list()
	/// How many machines AMAS built again after a blast this round, by kind
	var/list/machines_rebuilt = list()

/// One machine a blast may have taken, and how to put it back
/datum/amas_lost_machine
	/// The tile it stood on
	var/turf/spot
	/// What it was
	var/machine_type
	/// AMAS_LOST_ define
	var/kind
	var/dir
	/// For atmos machines: the pipe layer and colour it joined
	var/piping_layer
	var/pipe_color
	/// Its name before the blast, for the logs
	var/name
	/// The machine itself, while it stands
	var/datum/weakref/original
	/// The board or electronics an engineer printed for it, until it is built
	var/datum/weakref/kit
	/// world.time we leave it alone until, after it could not go back
	var/held_until = 0
	/// Why it could not go back last time, for the logs and the soak
	var/held_reason
	/// For an SMES: which way its terminal stood, and on what cable layer, so the rebuild can wire it back in
	var/terminal_dir
	var/terminal_layer
	/// For a door: who it let through, so the rebuilt one keeps the same access
	var/list/door_access
	var/list/door_one_access
	/// For a shutter, blast door or button: the id that links the doors to their buttons
	var/link_id
	/// Whether a shutter or blast door stood open
	var/door_open = FALSE

/datum/amas_lost_machine/New(obj/machinery/machine, new_kind)
	kind = new_kind
	if(isnull(machine))
		return
	spot = get_turf(machine)
	machine_type = machine.type
	kind = new_kind
	dir = machine.dir
	name = machine.name
	original = WEAKREF(machine)
	if(istype(machine, /obj/machinery/atmospherics))
		var/obj/machinery/atmospherics/atmos_machine = machine
		piping_layer = atmos_machine.piping_layer
		pipe_color = atmos_machine.pipe_color
	if(istype(machine, /obj/machinery/door) || istype(machine, /obj/machinery/button))
		door_access = machine.req_access?.Copy()
		door_one_access = machine.req_one_access?.Copy()
	if(istype(machine, /obj/machinery/door/poddoor))
		var/obj/machinery/door/poddoor/blast_door = machine
		link_id = blast_door.id
		door_open = !blast_door.density
	if(istype(machine, /obj/machinery/button))
		var/obj/machinery/button/button = machine
		var/obj/item/assembly/control/control = button.device
		link_id = istype(control) ? control.id : button.id
	if(istype(machine, /obj/machinery/power/smes))
		var/obj/machinery/power/smes/storage = machine
		if(storage.terminal)
			terminal_dir = get_dir(machine, storage.terminal)
			terminal_layer = storage.terminal.cable_layer

/// The colony batteries' sprites have no light mask, so they ask for none (the SMES one is missing from their icon)
/obj/machinery/power/smes/battery_pack
	light_mask = null

/**
 * Whether it goes back as colony gear (Aeri, Jan 1: "use as much colony stuff as we can"). A lost SMES comes back as a
 * flat-packed stationary battery from the RCF: no frame, no board, no parts, just unfold it and wire it in. A colony
 * battery comes back as itself. Both need a working RCF.
 */
/datum/amas_lost_machine/proc/colony_battery()
	return ispath(machine_type, /obj/machinery/power/smes) && amas_station_has_rcf()

/// The colony machine it goes back as
/datum/amas_lost_machine/proc/colony_type()
	if(ispath(machine_type, /obj/machinery/power/smes/battery_pack))
		return machine_type
	return /obj/machinery/power/smes/battery_pack

/// The machine on its tile, the one written down or one built since, or null
/datum/amas_lost_machine/proc/standing()
	var/obj/machinery/machine = original?.resolve()
	if(!QDELETED(machine) && machine.loc == spot)
		return machine
	for(var/obj/machinery/other in spot)
		if((other.type == machine_type || (ispath(machine_type, /obj/machinery/power/smes) && istype(other, /obj/machinery/power/smes))) && !QDELETED(other) && (other.dir == dir || istype(other, /obj/machinery/power/smes)))
			original = WEAKREF(other)
			return other
	return null

/// Whether it needs building again: gone from its tile, or standing broken
/datum/amas_lost_machine/proc/lost()
	var/obj/machinery/machine = standing()
	return isnull(machine) || (machine.machine_stat & BROKEN)

/// Whether it hangs on a wall, so the wall has to be back before it goes up
/datum/amas_lost_machine/proc/wall_mounted()
	return !(kind in list(AMAS_LOST_BOARD, AMAS_LOST_AIRLOCK, AMAS_LOST_FIRELOCK, AMAS_LOST_BLAST_DOOR))

/**
 * Whether the place around it is ready for it: a floor under it, the walls and windows around it back, nothing in the
 * way. Notes why when it is not.
 */
/datum/amas_lost_machine/proc/ready()
	if(isnull(spot) || !isopenturf(spot) || isspaceturf(spot) || isopenspaceturf(spot) || amas_hull_fault(spot))
		held_reason = "the floor is not back"
		return FALSE
	for(var/turf/near as anything in RANGE_TURFS(1, spot))
		var/fault = amas_hull_fault(near)
		if(fault == AMAS_HULL_WALL || fault == AMAS_HULL_WINDOW)
			held_reason = "the walls around it are not back"
			return FALSE
	var/obj/machinery/broken = standing()
	var/obj/machinery/fake = machine_type
	if(!wall_mounted() && initial(fake.density))
		for(var/atom/movable/thing as anything in spot)
			// A thin window or railing on the tile's edge shared it with the machine before, as on Delta's tesla coils
			if(thing.flags_1 & ON_BORDER_1)
				continue
			if(thing != broken && thing.density && !ismob(thing))
				held_reason = "[thing] is in the way"
				return FALSE
	if(ispath(machine_type, /obj/machinery/atmospherics) && (length(SSair.rebuild_queue) || length(SSair.expansion_queue)))
		held_reason = "the pipe nets are still settling"
		return FALSE
	held_reason = null
	return TRUE

/// The board or electronics this machine is built from
/datum/amas_lost_machine/proc/kit_type()
	if(colony_battery())
		var/obj/machinery/power/smes/battery_pack/fake_battery = colony_type()
		return initial(fake_battery.repacked_type)
	switch(kind)
		if(AMAS_LOST_APC)
			return /obj/item/electronics/apc
		if(AMAS_LOST_AIR_ALARM)
			return /obj/item/electronics/airalarm
		if(AMAS_LOST_FIRE_ALARM)
			return /obj/item/electronics/firealarm
		if(AMAS_LOST_LIGHT_SWITCH)
			return /obj/item/wallframe/light_switch
		if(AMAS_LOST_LIGHT)
			var/obj/machinery/light/fake_light = machine_type
			return initial(fake_light.light_type)
		if(AMAS_LOST_AIRLOCK, AMAS_LOST_BLAST_DOOR)
			return /obj/item/electronics/airlock
		if(AMAS_LOST_BUTTON)
			return /obj/item/wallframe/button
		if(AMAS_LOST_FIRELOCK)
			return /obj/item/electronics/firelock
	return amas_machine_board(machine_type)

/// The kit an engineer printed for it, if that engineer still carries it
/datum/amas_lost_machine/proc/carried_kit(mob/living/body)
	var/obj/item/held = kit?.resolve()
	if(QDELETED(held) || !(held in body.get_all_contents()))
		return null
	return held

/// Whether the station can print its kit now: researched, for a circuit board
/datum/amas_lost_machine/proc/printable()
	var/kit_path = kit_type()
	if(!ispath(kit_path, /obj/item))
		return FALSE
	if(kind != AMAS_LOST_BOARD || colony_battery())
		return TRUE
	for(var/design_type in SSresearch.item_to_design[kit_path])
		if(amas_station_researched(design_type))
			return TRUE
	return FALSE

/// What it costs the silo: the kit, the frame and, for a board machine, the parts that go in it
/datum/amas_lost_machine/proc/cost()
	var/list/total = amas_item_cost(kit_type())
	if(colony_battery())
		return total
	switch(kind)
		if(AMAS_LOST_BOARD)
			total[/datum/material/iron] += SHEET_MATERIAL_AMOUNT * 5
			var/board_path = kit_type()
			if(ispath(board_path, /obj/item/circuitboard/machine))
				var/obj/item/circuitboard/machine/fake_board = new board_path(null)
				for(var/part in fake_board.req_components)
					var/part_path = part
					if(ispath(part, /datum/stock_part))
						var/datum/stock_part/fake_part = part
						part_path = initial(fake_part.physical_object_type)
					amas_add_cost(total, amas_item_cost(part_path, fake_board.req_components[part]))
				qdel(fake_board)
			else
				// A console's screen and wiring
				total[/datum/material/glass] += SHEET_MATERIAL_AMOUNT * 2
		if(AMAS_LOST_APC)
			amas_add_cost(total, amas_item_cost(/obj/item/wallframe/apc))
			amas_add_cost(total, amas_item_cost(/obj/item/stock_parts/power_store/cell/empty))
		if(AMAS_LOST_AIR_ALARM)
			amas_add_cost(total, amas_item_cost(/obj/item/wallframe/airalarm))
		if(AMAS_LOST_FIRE_ALARM)
			amas_add_cost(total, amas_item_cost(/obj/item/wallframe/firealarm))
		if(AMAS_LOST_LIGHT)
			amas_add_cost(total, amas_item_cost(/obj/item/wallframe/light_fixture))
		if(AMAS_LOST_AIRLOCK)
			// The airlock assembly: four sheets, and glass for a glass airlock
			total[/datum/material/iron] += SHEET_MATERIAL_AMOUNT * 4
			var/obj/machinery/door/airlock/fake_airlock = machine_type
			if(initial(fake_airlock.glass))
				total[/datum/material/glass] += SHEET_MATERIAL_AMOUNT
		if(AMAS_LOST_FIRELOCK)
			// The firelock frame
			total[/datum/material/iron] += SHEET_MATERIAL_AMOUNT * 3
		if(AMAS_LOST_BLAST_DOOR)
			// What the door is made of: plasteel for a blast door or a shutter
			var/obj/machinery/door/poddoor/fake_door = machine_type
			var/list/door_mats = initial(fake_door.custom_materials)
			for(var/mat in door_mats)
				total[mat] += door_mats[mat]
		if(AMAS_LOST_BUTTON)
			amas_add_cost(total, amas_item_cost(/obj/item/assembly/control))
	if(!length(total))
		total[/datum/material/iron] = SHEET_MATERIAL_AMOUNT
	return total

/**
 * Builds it on its tile from the kit, the way a crew would finish it: a board machine comes out of its frame with
 * standard parts, an APC gets its electronics, a cell and its terminal, an alarm its circuit. Returns the machine.
 */
/datum/amas_lost_machine/proc/build(mob/living/worker, obj/item/used_kit)
	var/obj/machinery/broken = standing()
	if(broken)
		qdel(broken)
	if(kind == AMAS_LOST_LIGHT)
		for(var/obj/structure/light_construct/leftover in spot)
			if(leftover.dir == dir)
				qdel(leftover)
	if(colony_battery())
		machine_type = colony_type()
	if(ispath(machine_type, /obj/machinery/power/smes))
		amas_rebuild_terminal(spot, terminal_dir, terminal_layer)
	var/obj/machinery/machine = new machine_type(spot)
	machine.setDir(dir)
	switch(kind)
		if(AMAS_LOST_BOARD)
			if(istype(machine, /obj/machinery/atmospherics))
				var/obj/machinery/atmospherics/atmos_machine = machine
				var/obj/item/circuitboard/machine/thermomachine/board = atmos_machine.circuit
				if(istype(board))
					board.pipe_layer = piping_layer
				atmos_machine.on_construction(worker, pipe_color, piping_layer)
				if(!atmos_machine.anchored)
					// Something else took its port
					qdel(atmos_machine)
					return null
		if(AMAS_LOST_APC)
			var/obj/machinery/power/apc/apc = machine
			apc.has_electronics = APC_ELECTRONICS_SECURED
			if(apc.cell_type)
				apc.cell = new apc.cell_type(apc)
				apc.cell.charge = 0
			apc.make_terminal()
			apc.opened = APC_COVER_CLOSED
			apc.operating = TRUE
			apc.set_machine_stat(apc.machine_stat & ~MAINT)
		if(AMAS_LOST_AIRLOCK, AMAS_LOST_FIRELOCK)
			machine.name = name
			machine.req_access = door_access?.Copy()
			machine.req_one_access = door_one_access?.Copy()
		if(AMAS_LOST_BLAST_DOOR)
			// The same id ties it back to the buttons that worked it
			var/obj/machinery/door/poddoor/blast_door = machine
			blast_door.name = name
			blast_door.id = link_id
			blast_door.req_access = door_access?.Copy()
			blast_door.req_one_access = door_one_access?.Copy()
			if(door_open)
				INVOKE_ASYNC(blast_door, TYPE_PROC_REF(/obj/machinery/door, open))
		if(AMAS_LOST_BUTTON)
			var/obj/machinery/button/button = machine
			button.name = name
			button.id = link_id
			button.req_access = door_access?.Copy()
			button.req_one_access = door_one_access?.Copy()
			if(!button.device && button.device_type)
				button.device = new button.device_type(button)
			button.setup_device()
			button.set_panel_open(FALSE)
		if(AMAS_LOST_AIR_ALARM)
			var/obj/machinery/airalarm/alarm = machine
			alarm.buildstage = AIR_ALARM_BUILD_COMPLETE
			alarm.set_panel_open(FALSE)
		if(AMAS_LOST_FIRE_ALARM)
			var/obj/machinery/firealarm/alarm = machine
			alarm.buildstage = FIRE_ALARM_BUILD_SECURED
			alarm.set_panel_open(FALSE)
	if(wall_mounted() && !machine.find_and_mount_on_atom())
		qdel(machine)
		return null
	machine.update_appearance()
	if(istype(machine, /obj/machinery/power/apc))
		var/obj/machinery/power/apc/apc = machine
		apc.update()
	if(used_kit)
		qdel(used_kit)
	kit = null
	original = WEAKREF(machine)
	return machine

/**
 * Puts an SMES terminal back where it stood, unless one still stands there, so the rebuilt SMES finds it when it
 * starts. Without one an SMES breaks itself at once, reads as lost again and gets rebuilt over and over.
 */
/proc/amas_rebuild_terminal(turf/spot, terminal_dir, terminal_layer)
	if(!terminal_dir)
		return
	var/turf/terminal_spot = get_step(spot, terminal_dir)
	if(isnull(terminal_spot))
		return
	for(var/obj/machinery/power/terminal/existing in terminal_spot)
		if(existing.dir == REVERSE_DIR(terminal_dir))
			return
	var/obj/machinery/power/terminal/terminal = new(terminal_spot)
	if(terminal_layer)
		terminal.cable_layer = terminal_layer
	terminal.setDir(REVERSE_DIR(terminal_dir))
	terminal.connect_to_network()

/// Why nobody has fixed a hull tile yet, for the soak: what stands in the way, or what the silo is short of
/proc/amas_hull_holdup(turf/spot, fault)
	var/list/reasons = list()
	for(var/mob/living/someone in spot)
		reasons += "[someone] standing on it"
	if(fault != AMAS_HULL_FLOOR && fault != AMAS_HULL_DIR_WINDOW)
		for(var/obj/thing in spot)
			if(istype(thing, /obj/structure/girder) || istype(thing, /obj/structure/grille) || istype(thing, /obj/structure/lattice) || istype(thing, /obj/effect) || istype(thing, /obj/machinery/atmospherics/pipe))
				continue
			if((thing.anchored && thing.density) || (fault == AMAS_HULL_WALL && istype(thing, /obj/machinery)))
				reasons += "blocked by [thing.type]"
	if(!amas_hull_workable_from(spot, null))
		reasons += "no solid ground beside it"
	if(!amas_silo_has(amas_hull_cost(fault, spot)))
		reasons += "the silo cannot pay"
	// Whether the engineers have given up on it, or on its room, after failing to get there
	var/engineers = 0
	var/given_up = 0
	var/room_skipped = 0
	for(var/datum/amas_brain/engineering/brain in SSamas.all_brains())
		engineers++
		if(!brain.is_reachable(spot))
			given_up++
		var/area/place = get_area(spot)
		if(place && brain.unreachable_areas?[place] && brain.area_still_skipped(place))
			room_skipped++
	if(given_up)
		reasons += "[given_up] of [engineers] engineers have given up on it[room_skipped ? ", [room_skipped] on the whole room" : ""]"
	return length(reasons) ? " ([jointext(reasons, ", ")])" : " (nothing in the way)"

/// The circuit board a machine is built from. The solar console sets its board only when taken apart, so it is named here.
/proc/amas_machine_board(machine_type)
	if(ispath(machine_type, /obj/machinery/power/solar_control))
		return /obj/item/circuitboard/computer/solar_control
	var/obj/machinery/fake = machine_type
	return initial(fake.circuit)

/// Adds one list of material costs into another
/proc/amas_add_cost(list/total, list/more)
	for(var/mat in more)
		total[mat] += more[mat]
	return total

/// What printing an item costs, as on its lathe design, or as it is made of when no design prints it
/proc/amas_item_cost(item_type, count = 1)
	. = list()
	if(!ispath(item_type, /obj/item))
		return
	var/list/mats
	for(var/design_type in SSresearch.item_to_design[item_type])
		var/datum/design/design = SSresearch.techweb_designs[design_type]
		if(length(design?.materials))
			mats = design.materials
			break
	if(!length(mats))
		var/obj/item/fake = item_type
		mats = initial(fake.custom_materials)
	for(var/mat in mats)
		var/mat_type = mat
		if(istype(mat, /datum/material))
			var/datum/material/instance = mat
			mat_type = instance.type
		if(ispath(mat_type, /datum/material))
			.[mat_type] += mats[mat] * count

/// What kind of machine this is for putting back after a blast, or null if it is not one AMAS rebuilds
/proc/amas_rebuild_kind(obj/machinery/machine)
	if(!isturf(machine.loc) || !istype(get_area(machine), /area/station) || (machine.resistance_flags & INDESTRUCTIBLE) || QDELETED(machine))
		return null
	if(istype(machine, /obj/machinery/power/apc))
		return AMAS_LOST_APC
	if(istype(machine, /obj/machinery/airalarm))
		return AMAS_LOST_AIR_ALARM
	if(istype(machine, /obj/machinery/firealarm))
		return AMAS_LOST_FIRE_ALARM
	if(istype(machine, /obj/machinery/light_switch))
		return AMAS_LOST_LIGHT_SWITCH
	if(istype(machine, /obj/machinery/light))
		var/obj/machinery/light/fixture = machine
		return ispath(fixture.light_type, /obj/item/light) ? AMAS_LOST_LIGHT : null
	// Airlocks and firelocks go back from their electronics and a frame (Aeri, Jan 1: the rebuilt chamber had no doors).
	if(istype(machine, /obj/machinery/door/airlock))
		return AMAS_LOST_AIRLOCK
	if(istype(machine, /obj/machinery/door/firedoor))
		return AMAS_LOST_FIRELOCK
	// Shutters and blast doors go back on the same id, so their buttons work them again (Aeri, Jan 1)
	if(istype(machine, /obj/machinery/door/poddoor))
		var/obj/machinery/door/poddoor/blast_door = machine
		return blast_door.id ? AMAS_LOST_BLAST_DOOR : null
	if(istype(machine, /obj/machinery/button))
		var/obj/machinery/button/button = machine
		return istype(button.device, /obj/item/assembly/control) ? AMAS_LOST_BUTTON : null
	// The engine plan prints its own emitters, the crystal has its own job
	if(istype(machine, /obj/machinery/power/emitter) || istype(machine, /obj/machinery/power/supermatter_crystal) || istype(machine, /obj/machinery/door))
		return null
	if(!machine.anchored)
		return null
	if(istype(machine.circuit, /obj/item/circuitboard/machine) || istype(machine.circuit, /obj/item/circuitboard/computer) || ispath(amas_machine_board(machine.type), /obj/item/circuitboard))
		return AMAS_LOST_BOARD
	return null

/// Writes down the machines on a tile just before a blast lands
/datum/controller/subsystem/amas/proc/note_blast_machines(turf/spot)
	for(var/obj/machinery/machine in spot)
		var/kind = amas_rebuild_kind(machine)
		if(isnull(kind))
			continue
		var/datum/weakref/key = WEAKREF(machine)
		if(blast_machines[key])
			continue
		blast_machines[key] = new /datum/amas_lost_machine(machine, kind)

/// The machines written down before a blast that are gone or broken, dropping the ones standing whole again
/datum/controller/subsystem/amas/proc/lost_machines()
	. = list()
	for(var/datum/weakref/key as anything in blast_machines.Copy())
		var/datum/amas_lost_machine/record = blast_machines[key]
		if(!record.lost())
			// Standing whole: once its cleanup zone is gone there is nothing left to watch
			if(!amas_in_cleanup_zone(record.spot))
				blast_machines -= key
			continue
		. += record

/**
 * Puts a new machine on the list to build, as if a blast had taken it: an engineer prints its board and builds it on
 * that tile. For machines AMAS adds, like a solar console for a wind farm's panels.
 */
/proc/amas_plan_machine(turf/spot, machine_type, machine_name, machine_dir = SOUTH)
	var/datum/amas_lost_machine/record = new(null, AMAS_LOST_BOARD)
	record.spot = spot
	record.machine_type = machine_type
	record.dir = machine_dir
	record.name = machine_name
	SSamas.blast_machines["planned [machine_type] [REF(spot)]"] = record
	return record

/// Whether a tile lies in a place still being cleaned up after a bomb
/proc/amas_in_cleanup_zone(turf/spot)
	for(var/turf/epicenter as anything in SSamas.cleanup_zones)
		if(epicenter.z == spot.z && get_dist(epicenter, spot) <= SSamas.cleanup_zones[epicenter])
			return TRUE
	return FALSE

/// The lost machines on a tile that an engineer could put back now
/proc/amas_rebuild_records(turf/spot)
	. = list()
	for(var/datum/amas_lost_machine/record as anything in SSamas.lost_machines())
		if(record.spot == spot && world.time >= record.held_until)
			. += record

/**
 * An engineer puts back a machine the blast took. Prints its kit at a lathe, the silo paying, then builds it where it
 * stood once the floor and walls are back.
 */
/datum/amas_task/rebuild_machine
	name = "Putting a machine back"
	work_time = 6 SECONDS
	/// PRINT or BUILD
	var/step
	/// The machine we are putting back
	var/datum/amas_lost_machine/record

/datum/amas_task/rebuild_machine/Destroy()
	record = null
	return ..()

/datum/amas_task/rebuild_machine/get_candidates()
	var/list/spots = list()
	for(var/datum/amas_lost_machine/record as anything in SSamas.lost_machines())
		if(world.time >= record.held_until)
			spots |= record.spot
	return spots

/datum/amas_task/rebuild_machine/needs_job(turf/spot)
	for(var/datum/amas_lost_machine/candidate as anything in amas_rebuild_records(spot))
		if(plan_for(candidate, dry_run = TRUE))
			return TRUE
	return FALSE

/datum/amas_task/rebuild_machine/pick_target()
	. = ..()
	if(!.)
		return
	var/turf/spot = target
	for(var/datum/amas_lost_machine/candidate as anything in amas_rebuild_records(spot))
		step = plan_for(candidate)
		if(step)
			record = candidate
			return TRUE
	target = null
	return FALSE

/datum/amas_task/rebuild_machine/claim_key()
	return record ? record.spot : target

/datum/amas_task/rebuild_machine/still_needed()
	if(isnull(record) || QDELETED(target) || isnull(step))
		return FALSE
	return record.lost() && plan_for(record, dry_run = TRUE) == step

/datum/amas_task/rebuild_machine/action_key()
	return "[REF(target)]:[step]"

/**
 * Works out the next step for a machine and points the task at where it is done. Returns the step, or null when there
 * is nothing this unit can do for it now. Notes why on the record when the place is not ready or the silo cannot pay.
 */
/datum/amas_task/rebuild_machine/proc/plan_for(datum/amas_lost_machine/candidate, dry_run = FALSE)
	if(!candidate.ready())
		return null
	if(candidate.carried_kit(brain.body))
		if(!dry_run)
			target = candidate.spot
		return REBUILD_STEP_BUILD
	if(!candidate.printable())
		candidate.held_reason = "the station cannot print its board"
		return null
	var/list/cost = candidate.cost()
	if(!amas_silo_has(cost))
		candidate.held_reason = "the silo cannot pay for it"
		return null
	var/obj/machinery/lathe = rebuild_lathe(candidate)
	if(isnull(lathe))
		candidate.held_reason = "no working lathe can print its kit"
		return null
	if(!dry_run)
		target = lathe
	return REBUILD_STEP_PRINT

/// The closest working lathe that can print this machine's kit: a circuit imprinter or techfab for a board
/datum/amas_task/rebuild_machine/proc/rebuild_lathe(datum/amas_lost_machine/candidate)
	var/obj/machinery/best
	var/best_distance = INFINITY
	if(candidate.colony_battery())
		for(var/obj/machinery/rnd/production/colony_lathe/rcf as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/colony_lathe))
			if(rcf.z != candidate.spot.z || (rcf.machine_stat & BROKEN) || !brain.is_reachable(rcf))
				continue
			var/distance = get_dist(rcf, candidate.spot)
			if(distance < best_distance)
				best = rcf
				best_distance = distance
		return best
	var/needs_imprinter = candidate.kind == AMAS_LOST_BOARD
	for(var/obj/machinery/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production))
		var/obj/machinery/rnd/production/production = lathe
		if(needs_imprinter && !(production.allowed_buildtypes & IMPRINTER))
			continue
		if(lathe.z != candidate.spot.z || (lathe.machine_stat & (BROKEN|NOPOWER)) || lathe.panel_open || !brain.is_reachable(lathe))
			continue
		var/distance = get_dist(lathe, candidate.spot)
		if(distance < best_distance)
			best = lathe
			best_distance = distance
	if(needs_imprinter)
		return best
	for(var/obj/machinery/autolathe/lathe as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/autolathe))
		if(lathe.z != candidate.spot.z || (lathe.machine_stat & (BROKEN|NOPOWER)) || lathe.panel_open || !brain.is_reachable(lathe))
			continue
		var/distance = get_dist(lathe, candidate.spot)
		if(distance < best_distance)
			best = lathe
			best_distance = distance
	return best

/datum/amas_task/rebuild_machine/describe()
	if(isnull(record))
		return "putting a machine back"
	if(step == REBUILD_STEP_PRINT)
		return "printing the parts for [record.name] at [get_area_name(target, TRUE)]"
	return "putting [record.name] back in [get_area_name(record.spot, TRUE)]"

/datum/amas_task/rebuild_machine/brief()
	return "Rebuilding [record ? record.name : "a machine"] ([get_area_name(record?.spot || target, TRUE)])"

/datum/amas_task/rebuild_machine/start_job(mob/living/worker)
	if(step == REBUILD_STEP_BUILD)
		worker.visible_message(span_notice("[worker] starts putting [record.name] together."))

/datum/amas_task/rebuild_machine/do_job(mob/living/worker)
	if(isnull(record) || !record.lost() || plan_for(record, dry_run = TRUE) != step)
		step = null
		return
	switch(step)
		if(REBUILD_STEP_PRINT)
			var/kit_path = record.kit_type()
			if(!amas_silo_pay(record.cost(), "parts to rebuild [record.name] ([get_area_name(record.spot, TRUE)])", worker))
				return
			var/obj/item/made = new kit_path(get_turf(target))
			if(iscyborg(worker))
				made.forceMove(worker)
			else
				brain.stow_gear(made)
			record.kit = WEAKREF(made)
			playsound(target, 'sound/machines/terminal/terminal_button07.ogg', 45, TRUE)
			worker.visible_message(span_notice("[worker] prints [made] and the parts for [record.name] at [target]."))
			brain.log_activity("Printed the parts for [record.name] at [get_area_name(target, TRUE)], to put it back in [get_area_name(record.spot, TRUE)].")
		if(REBUILD_STEP_BUILD)
			var/obj/item/kit = record.carried_kit(worker)
			var/obj/machinery/built = record.build(worker, kit)
			if(isnull(built))
				record.held_until = world.time + AMAS_REBUILD_HOLD
				record.held_reason = "it would not fit back where it stood"
				brain.log_activity("Could not put [record.name] back in [get_area_name(record.spot, TRUE)]: something took its place.")
				step = null
				return
			SSamas.machines_rebuilt[record.kind] += 1
			playsound(record.spot, 'sound/items/tools/ratchet.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] puts [built] back together."))
			brain.log_activity("Put [built] back in [get_area_name(record.spot, TRUE)].")
			log_game("AMAS: [worker.real_name] rebuilt [built] at [AREACOORD(record.spot)] after a blast.")
	step = null

/// The hull still missing in the bombed supermatter chamber, as "fault (x,y,z)" lines, for the logs and the soak
/proc/amas_engine_hull_left()
	. = list()
	var/turf/heart = SSamas.engine_spot
	if(isnull(heart))
		return
	for(var/turf/spot as anything in RANGE_TURFS(AMAS_ENGINE_RANGE, heart))
		if(!amas_in_engine(spot))
			continue
		var/fault = amas_hull_fault(spot)
		if(fault)
			. += "[fault] [spot.type] ([spot.x],[spot.y],[spot.z])[amas_hull_holdup(spot, fault)]"

/// Every reason a bombed supermatter chamber is not whole yet, as a list of short phrases. Empty when it is.
/proc/amas_engine_rebuild_blockers()
	. = list()
	var/turf/heart = SSamas.engine_spot
	if(isnull(heart))
		return
	var/hull_left = 0
	var/pipes_left = 0
	var/cable_left = 0
	for(var/turf/spot as anything in RANGE_TURFS(AMAS_ENGINE_RANGE, heart))
		if(!amas_in_engine(spot))
			continue
		if(amas_hull_fault(spot))
			hull_left++
		if(length(amas_missing_pipes(spot)))
			pipes_left++
		if(SSamas.cable_breaks[spot])
			cable_left++
	if(hull_left)
		. += "[hull_left] tile\s of hull"
	if(pipes_left)
		. += "pipe on [pipes_left] tile\s"
	if(cable_left)
		. += "cable on [cable_left] tile\s"
	var/machines_left = 0
	for(var/datum/amas_lost_machine/record as anything in SSamas.lost_machines())
		if(record.spot.z == heart.z && get_dist(record.spot, heart) <= AMAS_ENGINE_RANGE && amas_in_engine(record.spot))
			machines_left++
	if(machines_left)
		. += "[machines_left] machine\s"

#undef AMAS_LOST_BOARD
#undef AMAS_LOST_APC
#undef AMAS_LOST_AIRLOCK
#undef AMAS_LOST_FIRELOCK
#undef AMAS_LOST_BLAST_DOOR
#undef AMAS_LOST_BUTTON
#undef AMAS_LOST_AIR_ALARM
#undef AMAS_LOST_FIRE_ALARM
#undef AMAS_LOST_LIGHT_SWITCH
#undef AMAS_LOST_LIGHT
#undef REBUILD_STEP_PRINT
#undef REBUILD_STEP_BUILD
#undef AMAS_REBUILD_HOLD
