/**
 * Cleaning up after a bomb, Aeri's engineering standard: blow up part of the station, wait long enough, and AMAS has
 * put it all back. The hull work in engineering_hull.dm seals the holes and puts the walls and windows up. This file
 * covers the rest of the job, the part the bomb soak showed nobody did:
 *
 * - The cables the blast cut are spliced back in, once the floor under them is back.
 * - Girders and wrecked machine frames the blast left standing are taken apart by an engineer.
 * - The scrap is picked up by a janitor and taken to a disposal bin, which feeds the recycler.
 *
 * A bombed place stays a cleanup zone until all of that is done, which is longer than it stays a blast zone (the hull
 * part). Units that know of cleanup work left do not leave the station or step back for a colleague until it is done.
 *
 * Only what the blast made counts as scrap. Anything that already lay in the room when the bomb went off, like the
 * sheets in engineering storage or a board in tech storage, is somebody's and stays where it lands.
 */
/datum/controller/subsystem/amas
	/// Bombed places still being cleaned up: epicenter turf to reach
	var/list/turf/cleanup_zones = list()
	/// world.time each cleanup zone was marked, so a zone is not dropped before the damage behind it lands
	var/list/turf/cleanup_zone_times = list()
	/// The cable layers on each tile of a cleanup zone just before the bomb, for splicing back what it cut
	var/list/turf/blast_cable_layers = list()
	/// Scrap, girders and frames that already stood in a cleanup zone when its bomb went off. Somebody's, so not debris.
	/// Keyed by weakref, so nothing here keeps them around.
	var/list/datum/weakref/pre_blast_things = list()
	/// The last cleanup scan, shared by every unit that asks within the same tick
	var/datum/amas_cleanup_scan/cleanup_scan
	var/cleanup_scan_at = -1

/// What is left to clean up in the cleanup zones, from one scan
/datum/amas_cleanup_scan
	/// Loose scrap a janitor should take away
	var/list/obj/item/debris = list()
	/// Girders and machine frames an engineer should take apart
	var/list/obj/structure/wreckage = list()
	/// Floor tiles broken or burnt by the blast
	var/list/turf/damaged_floors = list()
	/// Tiles with air or disposal pipes the blast broke, for atmos to put back
	var/list/turf/broken_pipes = list()

/// Marks a bombed place for cleanup. Runs from the explosion alarm, before the blast lands, so it can tell what was already there.
/datum/controller/subsystem/amas/proc/note_cleanup_zone(turf/epicenter, reach)
	if(isnull(epicenter) || reach <= 0)
		return
	cleanup_zones[epicenter] = max(cleanup_zones[epicenter], min(reach, AMAS_HULL_MAX_REACH))
	cleanup_zone_times[epicenter] = world.time
	cleanup_scan = null
	for(var/turf/spot as anything in RANGE_TURFS(cleanup_zones[epicenter], epicenter))
		if(!istype(spot.loc, /area/station))
			note_hull_edge(spot)
			continue
		var/layers = NONE
		for(var/obj/structure/cable/cable in spot)
			layers |= cable.cable_layer
		if(layers)
			blast_cable_layers[spot] |= layers
		note_blast_pipes(spot)
		note_blast_machines(spot)
		for(var/atom/movable/thing as anything in spot)
			if(ismob(thing))
				continue
			for(var/atom/movable/inner as anything in thing.get_all_contents())
				if(amas_scrap_type(inner) || istype(inner, /obj/structure/girder) || istype(inner, /obj/structure/frame))
					pre_blast_things[WEAKREF(inner)] = TRUE

/**
 * Some of the hull sits outside every station room on the map: a wall or window in a space area, right against a room.
 * The blueprints only cover station rooms, so a blast through one left a hole to space nobody ever closed (bomb soak:
 * Delta's departures checkpoint). Just before the blast lands, any such wall or window beside a station room goes on
 * the blueprints too.
 */
/datum/controller/subsystem/amas/proc/note_hull_edge(turf/spot)
	var/obj/structure/window/pane
	if(locate(/obj/structure/grille) in spot)
		for(var/obj/structure/window/window in spot)
			if(window.fulltile)
				pane = window
				break
	if(!iswallturf(spot) && isnull(pane))
		return
	var/beside_room = FALSE
	for(var/turf/next as anything in get_adjacent_open_turfs(spot))
		if(istype(next.loc, /area/station))
			beside_room = TRUE
			break
	if(!beside_room)
		return
	hull_edges[spot] = TRUE
	if(iswallturf(spot))
		blueprint_walls[spot] = spot.type
	else
		blueprint_windows[spot] = pane.type

/datum/controller/subsystem/amas
	/// Hull outside the station rooms, put on the blueprints when a blast was about to hit it
	var/list/turf/hull_edges = list()

/// Whether a thing is the kind of scrap a blast leaves: glass, metal, cable, pipe fittings and machine parts
/proc/amas_scrap_type(atom/movable/thing)
	return is_type_in_typecache(thing, GLOB.amas.blast_scrap_types)

/datum/amas_globals
	/// What counts as scrap when a blast left it lying around. Tools, clothes and the like are somebody's belongings.
	var/list/blast_scrap_types

/datum/amas_globals/New()
	. = ..()
	blast_scrap_types = typecacheof(list(
		/obj/item/shard,
		/obj/item/stack/sheet,
		/obj/item/stack/rods,
		/obj/item/stack/tile,
		/obj/item/stack/cable_coil,
		/obj/item/stack/ducts,
		/obj/item/pipe,
		/obj/item/pipe_meter,
		/obj/item/wallframe,
		/obj/item/electronics,
		/obj/item/circuitboard,
		/obj/item/stock_parts,
		/obj/item/rack_parts,
		/obj/item/light,
		/obj/item/trash,
		/obj/item/broken_bottle,
	))
	// A power cell is worth keeping, wherever it came from
	blast_scrap_types -= typesof(/obj/item/stock_parts/power_store)

/// Whether a thing already stood in a cleanup zone when its bomb went off. Looks without making a weakref for it.
/proc/amas_was_there_before(datum/thing)
	return !isnull(thing.weak_reference) && SSamas.pre_blast_things[thing.weak_reference]

/// Whether a loose item is blast scrap that a janitor should take away
/proc/amas_is_blast_debris(obj/item/thing)
	if(!isitem(thing) || !isturf(thing.loc) || thing.anchored || HAS_TRAIT(thing, TRAIT_NODROP) || amas_was_there_before(thing))
		return FALSE
	if(!amas_scrap_type(thing))
		return FALSE
	// On a table or a rack it was put there on purpose
	if((locate(/obj/structure/table) in thing.loc) || (locate(/obj/structure/rack) in thing.loc))
		return FALSE
	return TRUE

/// Whether a girder or frame is wreckage the blast left, for an engineer to take apart. A girder where a wall stood is the wall job's.
/proc/amas_is_blast_wreckage(obj/structure/thing)
	if(QDELETED(thing) || !isturf(thing.loc) || amas_was_there_before(thing))
		return FALSE
	if(istype(thing, /obj/structure/girder))
		return !SSamas.blueprint_walls[thing.loc]
	return istype(thing, /obj/structure/frame)

/**
 * Looks over the cleanup zones once a tick at most, and drops a zone once nothing is left in it to do. A zone with hull
 * work still waiting stays: the hull work and what comes after it share the place.
 */
/datum/controller/subsystem/amas/proc/scan_cleanup()
	if(cleanup_scan && cleanup_scan_at == world.time)
		return cleanup_scan
	cleanup_scan_at = world.time
	cleanup_scan = new
	for(var/turf/epicenter as anything in cleanup_zones)
		var/found = FALSE
		for(var/turf/spot as anything in RANGE_TURFS(cleanup_zones[epicenter], epicenter))
			if(!istype(spot.loc, /area/station))
				continue
			if(amas_hull_fault(spot, refit = TRUE))
				found = TRUE
			if(amas_floor_damaged(spot))
				found = TRUE
				cleanup_scan.damaged_floors |= spot
				damaged_floors[spot] = TRUE
			if(note_blast_cable_break(spot))
				found = TRUE
			if(length(amas_missing_pipes(spot)))
				found = TRUE
				cleanup_scan.broken_pipes |= spot
			for(var/obj/thing in spot)
				if(isitem(thing))
					if(amas_is_blast_debris(thing))
						found = TRUE
						cleanup_scan.debris |= thing
				else if(isstructure(thing) && amas_is_blast_wreckage(thing))
					found = TRUE
					cleanup_scan.wreckage |= thing
		if(!found && world.time > cleanup_zone_times[epicenter] + AMAS_BLAST_ZONE_GRACE && !blast_zones[epicenter])
			drop_cleanup_zone(epicenter)
	return cleanup_scan

/datum/controller/subsystem/amas/proc/drop_cleanup_zone(turf/epicenter)
	for(var/turf/spot as anything in RANGE_TURFS(cleanup_zones[epicenter], epicenter))
		blast_cable_layers -= spot
		blast_pipes -= spot
	cleanup_zones -= epicenter
	cleanup_zone_times -= epicenter
	if(!length(cleanup_zones))
		pre_blast_things.Cut()
	log_game("AMAS: cleanup after the blast at [AREACOORD(epicenter)] is done.")

/**
 * Cable the blast cut on this tile goes on the splicing list once the tile can take it again: floor back over a hole,
 * no wall where a wall stood. Returns TRUE while cable is still missing here.
 */
/datum/controller/subsystem/amas/proc/note_blast_cable_break(turf/spot)
	var/layers = blast_cable_layers[spot]
	if(!layers)
		return FALSE
	if(isclosedturf(spot))
		blast_cable_layers -= spot
		return FALSE
	var/missing = amas_missing_cable_layers(spot, layers)
	if(!missing)
		blast_cable_layers -= spot
		return FALSE
	if(!isspaceturf(spot) && !amas_hull_fault(spot))
		note_cable_break(spot, missing)
	return TRUE

/// Whether there is cleanup work left after a blast anywhere on the station
/datum/controller/subsystem/amas/proc/cleanup_work_left()
	if(length(blast_zones))
		return TRUE
	if(!length(cleanup_zones))
		return FALSE
	scan_cleanup()
	return length(cleanup_zones) > 0

/// Whether this unit is wanted for the cleanup after a blast, so it should not leave or step back yet
/datum/amas_brain/proc/needed_for_cleanup()
	return FALSE

/datum/amas_brain/engineering/needed_for_cleanup()
	return SSamas.cleanup_work_left()

/datum/amas_brain/janitor/needed_for_cleanup()
	return SSamas.cleanup_work_left()

/datum/amas_brain/atmospherics/needed_for_cleanup()
	return SSamas.cleanup_work_left()

/**
 * Whether a room has no hole left in it to space, so work that needs a closed room can start, air or no air.
 * Only space counts: a missing inner wall or window leaves the room as closed as the room next door, and waiting for
 * it held up the floor and the sweeping in the whole room (bomb soak).
 */
/datum/controller/subsystem/amas
	/// When each room was first seen sealed since it was last seen open, as "room ref|z" to world.time
	var/list/room_sealed_since = list()
	/// How long a room has to stay sealed before atmos trusts it, see amas_room_sealed_steady()
	var/seal_settle_time = AMAS_ROOM_SEAL_SETTLE

/**
 * Whether a room has stayed sealed for a while. A room can read sealed one moment and open the next, while a firelock
 * cycles or a patched hole gives again; a vent turned back on in that moment blows the station's air into space
 * (Meta soak, Dec 30: Hydroponics flickered open and shut for forty minutes and drained the air supply).
 */
/proc/amas_room_sealed_steady(turf/spot)
	var/area/room = spot?.loc
	if(!istype(room))
		return FALSE
	var/key = "[REF(room)]|[spot.z]"
	if(!amas_room_sealed(spot))
		SSamas.room_sealed_since -= key
		return FALSE
	if(isnull(SSamas.room_sealed_since[key]))
		SSamas.room_sealed_since[key] = world.time
	return world.time - SSamas.room_sealed_since[key] >= SSamas.seal_settle_time

/proc/amas_room_sealed(turf/spot)
	var/area/room = spot?.loc
	if(!istype(room, /area/station))
		return FALSE
	var/key = "[REF(room)]|[spot.z]"
	var/list/cached = SSamas.sealed_room_cache[key]
	if(cached && cached[1] == world.time)
		return cached[2]
	var/sealed = TRUE
	for(var/turf/open/inside in room.get_turfs_by_zlevel(spot.z))
		if(isspaceturf(inside) || istype(inside, /turf/open/misc/asteroid/airless))
			sealed = FALSE
			break
		for(var/turf/neighbor as anything in inside.atmos_adjacent_turfs)
			if(isspaceturf(neighbor))
				sealed = FALSE
				break
			// Airless plating or a catwalk outside the station leads to space too, through a grille with no window
			// (Delta soak, Dec 30: the Warehouse read sealed for half an hour while it leaked out that way)
			if(!istype(neighbor.loc, /area/station))
				var/datum/gas_mixture/outside = neighbor.return_air()
				if(!outside || outside.return_pressure() < ONE_ATMOSPHERE * 0.2)
					sealed = FALSE
					break
		if(!sealed)
			break
	SSamas.sealed_room_cache[key] = list(world.time, sealed)
	return sealed

/datum/controller/subsystem/amas
	/// Whether each room is sealed, worked out once a tick: "area ref|z" to list(world.time, sealed)
	var/list/sealed_room_cache = list()

/**
 * Takes apart a girder or a wrecked machine frame the blast left standing, the way an engineer clears a site before
 * the janitor sweeps it: a wrench and a welder, and the metal falls in a pile for the janitor to take away.
 */
/datum/amas_task/clear_wreckage
	name = "Clearing wreckage"
	work_time = 4 SECONDS

/datum/amas_task/clear_wreckage/get_candidates()
	if(!length(SSamas.cleanup_zones))
		return list()
	var/datum/amas_cleanup_scan/scan = SSamas.scan_cleanup()
	return scan.wreckage.Copy()

/datum/amas_task/clear_wreckage/needs_job(obj/structure/thing)
	return amas_is_blast_wreckage(thing) && amas_room_sealed(get_turf(thing))

/datum/amas_task/clear_wreckage/describe()
	return "clearing wreckage in [get_area_name(target, TRUE)]"

/datum/amas_task/clear_wreckage/brief()
	return "Clearing wreckage ([get_area_name(target, TRUE)])"

/datum/amas_task/clear_wreckage/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts taking [target] apart."))
	playsound(target, 'sound/items/tools/ratchet.ogg', 40, TRUE)

/datum/amas_task/clear_wreckage/do_job(mob/living/worker)
	var/obj/structure/thing = target
	if(!needs_job(thing))
		return
	var/turf/spot = get_turf(thing)
	var/what = thing.name
	thing.deconstruct(TRUE)
	playsound(spot, 'sound/items/deconstruct.ogg', 40, TRUE)
	brain.log_activity("Took apart [what] in [get_area_name(spot, TRUE)].")
	log_game("AMAS: [worker.real_name] took apart blast wreckage ([what]) at [AREACOORD(spot)].")

/// Damaged floor tiles in a bombed place come before the routine work, unlike a stray burn somewhere else
/datum/amas_task/fix_floor/blast

/datum/amas_task/fix_floor/blast/get_candidates()
	if(!length(SSamas.cleanup_zones))
		return list()
	var/datum/amas_cleanup_scan/scan = SSamas.scan_cleanup()
	return scan.damaged_floors.Copy()

/**
 * A janitor picks up the scrap a blast left, into its trash bag, and takes the bag to a disposal bin like any other
 * load of trash: the bins feed the recycler.
 *
 * Sheets and rods are too big for a trash bag by the rules. A janitor would wheel a cart over for them, so the bag
 * takes them anyway, as long as it has room for one more thing.
 */
/datum/amas_task/clear_debris
	name = "Clearing up blast debris"
	work_time = 1 SECONDS
	tool_type = /obj/item/storage/bag/trash

/datum/amas_task/clear_debris/get_candidates()
	if(!length(SSamas.cleanup_zones))
		return list()
	var/datum/amas_cleanup_scan/scan = SSamas.scan_cleanup()
	return scan.debris.Copy()

/datum/amas_task/clear_debris/needs_job(obj/item/thing)
	if(!amas_is_blast_debris(thing) || !amas_room_sealed(get_turf(thing)))
		return FALSE
	var/obj/item/storage/bag/trash/bag = amas_trash_bag(brain.body)
	return !isnull(bag) && amas_bag_has_room(bag)

/// Whether a trash bag can take one more thing, going by how many things it holds
/proc/amas_bag_has_room(obj/item/storage/bag/trash/bag)
	return length(bag.contents) < bag.atom_storage.max_slots

/datum/amas_task/clear_debris/describe()
	return "clearing up blast debris in [get_area_name(target, TRUE)]"

/datum/amas_task/clear_debris/brief()
	return "Blast debris ([get_area_name(target, TRUE)])"

/datum/amas_task/clear_debris/do_job(mob/living/worker)
	var/obj/item/storage/bag/trash/bag = amas_trash_bag(worker)
	var/obj/item/thing = target
	if(isnull(bag) || !needs_job(thing))
		return
	var/turf/spot = thing.loc
	var/picked = 0
	for(var/obj/item/more in spot)
		if(!amas_is_blast_debris(more) || !amas_bag_has_room(bag))
			continue
		if(bag.atom_storage.can_insert(more, worker, messages = FALSE))
			bag.atom_storage.attempt_insert(more, worker, messages = FALSE)
		else
			// Too big for the bag by the rules: see the note above
			more.forceMove(bag.atom_storage.real_location)
			more.do_pickup_animation(bag, worker)
		picked++
	if(!picked)
		return
	worker.visible_message(span_notice("[worker] gathers up the debris on [spot]."))
	// The room the debris was in gets its mopping next
	var/datum/amas_brain/janitor/janitor = brain
	if(istype(janitor) && amas_is_kept_area(spot.loc))
		janitor.work_room = spot.loc
	brain.log_activity("Picked up [picked] piece\s of blast debris in [get_area_name(spot, TRUE)].")

/**
 * Stocking the silo. A station starts the shift with stacks of iron and glass lying around its storage rooms, and the
 * ore silo with none. When the silo is too short to pay for repairs, an engineer carries those stacks to the silo, or to
 * the nearest lathe linked to it, and feeds them in, the way a player stocks the lathes, instead of waiting on the
 * miners. (Aeri's playtest notes, Dec 30: the walls waited on iron while the map's own iron sat in storage.)
 *
 * Blast scrap is not stock: that goes down a disposal bin with the rest of the mess.
 */
/datum/amas_brain
	/// Stacks this unit carries to feed into the silo. Weakrefs.
	var/list/datum/weakref/salvage_carried

/datum/amas_globals
	/// Sheets an engineer stocks the silo with
	var/list/stock_sheet_types

/datum/amas_globals/New()
	. = ..()
	stock_sheet_types = typecacheof(list(
		/obj/item/stack/sheet/iron,
		/obj/item/stack/sheet/glass,
		/obj/item/stack/sheet/rglass,
		/obj/item/stack/sheet/plasteel,
	))

/datum/controller/subsystem/amas
	/// Loose stacks of sheets on the station, looked for once a minute at most
	var/list/obj/item/stack/sheet/stock_sheets = list()
	var/stock_sheets_at = -INFINITY

/// Whether a stack of sheets is station stock an engineer may carry to the silo: loose on a station floor, table or rack
/proc/amas_is_stock(obj/item/stack/sheet/stack)
	if(!istype(stack) || stack.is_cyborg || stack.anchored || !isturf(stack.loc) || !is_type_in_typecache(stack, GLOB.amas.stock_sheet_types))
		return FALSE
	if(!is_station_level(stack.z) || !istype(get_area(stack), /area/station))
		return FALSE
	// Scrap lying in a bombed place goes to the janitors and disposals
	if(length(SSamas.cleanup_zones))
		var/datum/amas_cleanup_scan/scan = SSamas.scan_cleanup()
		if(stack in scan.debris)
			return FALSE
	return TRUE

/datum/controller/subsystem/amas
	/// Closed crates of sheets on the station, looked for with the loose sheets
	var/list/obj/structure/closet/crate/stock_crates = list()

GLOBAL_LIST_EMPTY(amas_station_crates)

/obj/structure/closet/crate/Initialize(mapload)
	. = ..()
	GLOB.amas_station_crates += src

/obj/structure/closet/crate/Destroy()
	GLOB.amas_station_crates -= src
	return ..()

/**
 * A closed crate of iron, glass or plasteel an engineer may open for the silo: on the station, unlocked, not a secure
 * crate someone paid to keep shut, not on a shuttle, and mostly sheets, like the sheet crates cargo orders.
 */
/proc/amas_is_stock_crate(obj/structure/closet/crate/crate)
	if(QDELETED(crate) || crate.opened || crate.locked || crate.welded || !isturf(crate.loc) || !is_station_level(crate.z))
		return FALSE
	var/area/place = get_area(crate)
	if(!istype(place, /area/station) || istype(place, /area/shuttle))
		return FALSE
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return FALSE
	var/sheets = 0
	var/other = 0
	for(var/obj/item/thing in crate)
		if(istype(thing, /obj/item/stack/sheet) && is_type_in_typecache(thing, GLOB.amas.stock_sheet_types) && amas_silo_short_of(thing))
			sheets++
		else if(!istype(thing, /obj/item/paper))
			other++
	return sheets && sheets >= other

/// Whether the silo is short of iron or glass, the sheets nearly every repair needs
/proc/amas_silo_short_of_basics()
	var/list/shortfall = amas_silo_shortfall()
	return (shortfall[/datum/material/iron] || 0) > 0.5 || (shortfall[/datum/material/glass] || 0) > 0.5

/// Whether the silo is too short of the material in a stack to pay for repairs
/proc/amas_silo_short_of(obj/item/stack/sheet/stack)
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo) || !length(stack.custom_materials))
		return FALSE
	for(var/datum/material/mat as anything in stack.custom_materials)
		if(silo.materials.can_hold_material(mat) && silo.materials.get_material_amount(mat) < AMAS_SILO_LOW_SHEETS * SHEET_MATERIAL_AMOUNT)
			return TRUE
	return FALSE

/// Marks a stack as carried for the silo
/datum/amas_brain/proc/note_salvage(obj/item/stack/stack)
	LAZYADD(salvage_carried, WEAKREF(stack))

/// The stacks this unit still carries for the silo, dropping what it no longer has
/datum/amas_brain/proc/carried_salvage()
	var/list/obj/item/stack/carried = list()
	for(var/datum/weakref/ref as anything in salvage_carried)
		var/obj/item/stack/stack = ref.resolve()
		if(QDELETED(stack) || !body || !(stack in body.get_all_contents()))
			LAZYREMOVE(salvage_carried, ref)
			continue
		carried += stack
	return carried

/// What a unit carries stock in, if it has room for this stack: the bag on its back, or a cyborg's sheet apparatus
/proc/amas_salvage_pack(mob/living/worker, obj/item/stack/stack)
	if(iscyborg(worker))
		var/mob/living/silicon/robot/borg = worker
		var/obj/item/borg/apparatus/sheet_manipulator/arm = locate() in borg.model?.modules
		// The apparatus holds one stack at a time
		if(isnull(arm) || (stack && arm.stored))
			return null
		return arm
	if(!iscarbon(worker))
		return null
	var/obj/item/pack = worker.get_item_by_slot(ITEM_SLOT_BACK)
	if(isnull(pack?.atom_storage))
		return null
	if(stack && !pack.atom_storage.can_insert(stack, worker, messages = FALSE))
		return null
	return pack

/datum/amas_task/stock_silo
	name = "Stocking the silo"
	work_time = 1 SECONDS

/datum/amas_task/stock_silo/get_candidates()
	// Also while engineering rebuilds the station's power, which runs on silo sheets, and whenever the silo runs short
	// of iron or glass. Snapshot 189: units ran out of iron with crates of sheets sitting unopened on the station.
	if(!SSamas.cleanup_work_left() && !SSamas.power_recovery && !amas_silo_short_of_basics())
		return list()
	if(world.time >= SSamas.stock_sheets_at + 1 MINUTES)
		SSamas.stock_sheets_at = world.time
		SSamas.stock_sheets = list()
		for(var/obj/item/stack/sheet/stack in world)
			if(amas_is_stock(stack))
				SSamas.stock_sheets += stack
		SSamas.stock_crates = list()
		for(var/obj/structure/closet/crate/crate as anything in GLOB.amas_station_crates)
			if(amas_is_stock_crate(crate))
				SSamas.stock_crates += crate
	return SSamas.stock_sheets + SSamas.stock_crates

/datum/amas_task/stock_silo/needs_job(atom/movable/thing)
	// A crate of sheets gets opened, and its sheets are stock like any others
	if(istype(thing, /obj/structure/closet/crate))
		return amas_is_stock_crate(thing) && brain.is_reachable(thing)
	var/obj/item/stack/sheet/stack = thing
	if(QDELETED(stack) || !amas_is_stock(stack) || !amas_silo_short_of(stack))
		return FALSE
	return !isnull(amas_salvage_pack(brain.body, stack))

/datum/amas_task/stock_silo/describe()
	return "fetching [target] from [get_area_name(target, TRUE)] for the ore silo"

/datum/amas_task/stock_silo/brief()
	return "Stocking the silo ([get_area_name(target, TRUE)])"

/datum/amas_task/stock_silo/do_job(mob/living/worker)
	if(istype(target, /obj/structure/closet/crate))
		var/obj/structure/closet/crate/crate = target
		SSamas.stock_crates -= crate
		if(crate.open(worker))
			worker.visible_message(span_notice("[worker] opens [crate]."))
			brain.log_activity("Opened [crate] in [get_area_name(crate, TRUE)] for its sheets.")
			// Its sheets are on the floor now: look again at once rather than in a minute
			SSamas.stock_sheets_at = -INFINITY
		return
	var/obj/item/stack/sheet/stack = target
	if(!needs_job(stack))
		return
	var/obj/item/pack = amas_salvage_pack(worker, stack)
	var/what = "[stack.amount] [stack.singular_name]\s"
	if(istype(pack, /obj/item/borg/apparatus))
		var/obj/item/borg/apparatus/arm = pack
		arm.pre_attack(stack, worker, list(), list())
		if(arm.stored != stack)
			return
	else if(!pack.atom_storage.attempt_insert(stack, worker, messages = FALSE))
		return
	SSamas.stock_sheets -= stack
	if(!QDELETED(stack))
		brain.note_salvage(stack)
	worker.visible_message(span_notice("[worker] picks up [what]."))
	brain.log_activity("Picked up [what] in [get_area_name(worker, TRUE)] for the ore silo.")

/// The ore silo and the machines linked to it that take stacks
/proc/amas_salvage_receivers()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(QDELETED(silo))
		return list()
	var/list/receivers = list(silo)
	for(var/datum/remote_materials/receptacle as anything in silo.ore_connected_machines)
		if(receptacle.mat_container_flags & MATCONTAINER_NO_INSERT)
			continue
		var/obj/machinery/machine = receptacle.parent
		if(istype(machine) && machine.anchored && istype(get_area(machine), /area/station))
			receivers += machine
	return receivers

/**
 * Feeds the stacks a unit carries into the silo, at the silo or a lathe linked to it, whichever is nearer. A unit goes
 * once its bag is full, or once no other stock it would fetch lies close by.
 */
/datum/amas_task/deposit_salvage
	name = "Feeding the silo"
	work_time = 2 SECONDS
	shared_target = TRUE

/datum/amas_task/deposit_salvage/pick_target()
	var/list/carried = brain.carried_salvage()
	if(!length(carried))
		return FALSE
	var/obj/item/stack/stack = carried[1]
	var/obj/item/pack = stack.loc
	var/full = isnull(pack?.atom_storage) || length(pack.contents) >= pack.atom_storage.max_slots
	if(!full)
		for(var/obj/item/stack/sheet/near as anything in SSamas.stock_sheets)
			if(!QDELETED(near) && near.z == brain.body.z && get_dist(near, brain.body) <= AMAS_STOCK_NEAR && amas_is_stock(near) && amas_silo_short_of(near))
				return FALSE
	return ..()

/datum/amas_task/deposit_salvage/get_candidates()
	return amas_salvage_receivers()

/datum/amas_task/deposit_salvage/needs_job(obj/machinery/machine)
	if(QDELETED(machine) || machine.machine_stat || machine.panel_open || !length(brain.carried_salvage()))
		return FALSE
	if(istype(machine, /obj/machinery/ore_silo))
		return TRUE
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	for(var/datum/remote_materials/receptacle as anything in silo?.ore_connected_machines)
		if(receptacle.parent == machine)
			return receptacle.can_use_resource(FALSE, ID_DATA(brain.body))
	return FALSE

/datum/amas_task/deposit_salvage/describe()
	return "feeding sheets into [target] at [get_area_name(target, TRUE)]"

/datum/amas_task/deposit_salvage/brief()
	return "Feeding the silo ([get_area_name(target, TRUE)])"

/datum/amas_task/deposit_salvage/do_job(mob/living/worker)
	var/obj/machinery/machine = target
	if(!needs_job(machine))
		return
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	var/alist/user_data = ID_DATA(worker)
	var/sheets = 0
	for(var/obj/item/stack/stack as anything in brain.carried_salvage())
		var/amount = silo.materials.insert_item(stack, 1, machine, TRUE, user_data)
		if(amount > 0)
			sheets += amount / SHEET_MATERIAL_AMOUNT
	brain.carried_salvage()
	if(!sheets)
		return
	worker.visible_message(span_notice("[worker] feeds sheets into [machine]."))
	playsound(machine, 'sound/items/deconstruct.ogg', 30, TRUE)
	brain.log_activity("Fed [round(sheets, 0.1)] sheet\s into the ore silo at [get_area_name(machine, TRUE)].")
	log_game("AMAS: [worker.real_name] fed [round(sheets, 0.1)] sheets into the ore silo at [AREACOORD(machine)].")

/**
 * Pipes. A blast tears up the air pipes and the disposal pipes under the floor, and until they are back the vents in
 * the bombed rooms have nothing to give and the bins drain nowhere. Just before the blast lands, every air pipe, vent,
 * scrubber and disposal pipe in the bombed place is written down, and an atmos tech puts back whatever is gone, the way
 * a player lays pipe with a pipe dispenser. (Aeri's notes, Dec 30: atmos fixes the air AND disposal pipes.)
 */
/datum/controller/subsystem/amas
	/// The pipes on each tile of a cleanup zone just before the bomb: a list of entries, see note_blast_pipes()
	var/list/turf/blast_pipes = list()

/**
 * Writes down the pipes on a tile: air pipes as list(type, dir, init dirs, layer, colour, on, flipped, filter gas),
 * disposal pipes as list(type, dir). Air pipes are everything a pipe dispenser lays: pipes, vents and scrubbers, and
 * the pumps, valves, filters, mixers, ports and injectors of a supermatter loop (Aeri, Dec 31: the whole chamber comes back).
 */
/datum/controller/subsystem/amas/proc/note_blast_pipes(turf/spot)
	var/list/found = list()
	for(var/obj/machinery/atmospherics/machine in spot)
		if(!amas_dispenser_lays(machine))
			continue
		var/flipped = FALSE
		var/filter_gas
		if(istype(machine, /obj/machinery/atmospherics/components/trinary))
			var/obj/machinery/atmospherics/components/trinary/three_way = machine
			flipped = three_way.flipped
			if(istype(machine, /obj/machinery/atmospherics/components/trinary/filter))
				var/obj/machinery/atmospherics/components/trinary/filter/gas_filter = machine
				filter_gas = gas_filter.filter_type?.Copy()
		found += list(list(machine.type, machine.dir, machine.get_init_directions(), machine.piping_layer, machine.pipe_color, machine.on, flipped, filter_gas))
	for(var/obj/structure/disposalpipe/pipe in spot)
		if(!istype(pipe, /obj/structure/disposalpipe/broken))
			found += list(list(pipe.type, pipe.dir))
	if(length(found) && isnull(blast_pipes[spot]))
		blast_pipes[spot] = found

/// Whether a pipe dispenser makes this kind of air pipe or device, so atmos can lay it again from its dispenser
/proc/amas_dispenser_lays(obj/machinery/atmospherics/machine)
	var/static/list/dispenser_types
	if(isnull(dispenser_types))
		var/list/types = list()
		for(var/category in GLOB.atmos_pipe_recipes)
			for(var/datum/pipe_info/pipe/recipe in GLOB.atmos_pipe_recipes[category])
				if(ispath(recipe.id, /obj/machinery/atmospherics))
					types += recipe.id
		dispenser_types = typecacheof(types)
	return is_type_in_typecache(machine, dispenser_types)

/// The pipes written down for a tile that are no longer there and could go back now: not in a wall, not over space
/proc/amas_missing_pipes(turf/spot)
	. = list()
	var/list/noted = SSamas.blast_pipes[spot]
	if(!length(noted) || isclosedturf(spot) || isspaceturf(spot) || isopenspaceturf(spot))
		return
	for(var/list/entry as anything in noted)
		var/pipe_type = entry[1]
		var/there = FALSE
		if(ispath(pipe_type, /obj/structure/disposalpipe))
			for(var/obj/structure/disposalpipe/pipe in spot)
				if(pipe.type == pipe_type && pipe.dir == entry[2])
					there = TRUE
					break
		else
			for(var/obj/machinery/atmospherics/machine in spot)
				if(machine.type == pipe_type && machine.piping_layer == entry[4])
					there = TRUE
					break
		if(!there)
			. += list(entry)

/datum/amas_task/fix_blast_pipes
	name = "Laying pipe"
	work_time = 3 SECONDS

/datum/amas_task/fix_blast_pipes/get_candidates()
	if(!length(SSamas.cleanup_zones))
		return list()
	var/datum/amas_cleanup_scan/scan = SSamas.scan_cleanup()
	return scan.broken_pipes.Copy()

/datum/amas_task/fix_blast_pipes/needs_job(turf/spot)
	return length(amas_missing_pipes(spot)) > 0

/datum/amas_task/fix_blast_pipes/describe()
	return "laying pipe in [get_area_name(target, TRUE)]"

/datum/amas_task/fix_blast_pipes/brief()
	return "Laying pipe ([get_area_name(target, TRUE)])"

/datum/amas_task/fix_blast_pipes/do_job(mob/living/worker)
	var/turf/spot = target
	var/laid = 0
	var/air_laid = FALSE
	for(var/list/entry as anything in amas_missing_pipes(spot))
		var/air_pipe = !ispath(entry[1], /obj/structure/disposalpipe)
		// One air pipe at a time: each joins the pipe nets around it before the next goes in
		if(air_pipe && air_laid)
			continue
		if(amas_lay_pipe(spot, entry, worker))
			laid++
			air_laid ||= air_pipe
	if(!laid)
		return
	playsound(spot, 'sound/items/tools/ratchet.ogg', 40, TRUE)
	worker.visible_message(span_notice("[worker] lays new pipe in [get_area_name(spot, TRUE)]."))
	brain.log_activity("Put back [laid] pipe\s the blast broke in [get_area_name(spot, TRUE)].")
	log_game("AMAS: [worker.real_name] put back [laid] blast-broken pipes at [AREACOORD(spot)].")

/// Puts one written-down pipe back on a tile. Returns TRUE if it went in.
/proc/amas_lay_pipe(turf/spot, list/entry, mob/living/worker)
	var/pipe_type = entry[1]
	if(ispath(pipe_type, /obj/structure/disposalpipe))
		// A broken pipe left where this one ran goes first, as when a player fits a new segment
		for(var/obj/structure/disposalpipe/broken/wreck in spot)
			qdel(wreck)
		var/obj/structure/disposalconstruct/segment = new(spot, pipe_type, entry[2])
		segment.set_anchored(TRUE)
		new pipe_type(spot, segment)
		return TRUE
	// Wait for the station's pipe nets to finish settling after the blast and the last pipe laid, so no machine on a
	// line this pipe joins is left between pipe nets
	if(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		return FALSE
	var/obj/machinery/atmospherics/fake = pipe_type
	var/part_type = initial(fake.construction_type)
	var/obj/item/pipe/part = new part_type(spot, pipe_type, entry[2], null, entry[5], entry[3])
	part.set_piping_layer(entry[4])
	// A filter or mixer that was mapped mirrored goes back mirrored, the way make_from_existing() copies one
	if(length(entry) >= 7 && entry[7] && istype(part, /obj/item/pipe/trinary/flippable))
		var/obj/item/pipe/trinary/flippable/three_way = part
		three_way.do_a_flip()
	var/obj/item/wrench/wrench = new(null)
	part.wrench_act(worker, wrench)
	qdel(wrench)
	if(!QDELETED(part))
		// Something else sits on that tile in the way
		qdel(part)
		return FALSE
	// Vents, scrubbers and loop devices go back to running as they were, a filter on the gas it took out
	for(var/obj/machinery/atmospherics/machine in spot)
		if(machine.type != pipe_type || machine.piping_layer != entry[4])
			continue
		if(length(entry) >= 8 && entry[8] && istype(machine, /obj/machinery/atmospherics/components/trinary/filter))
			var/obj/machinery/atmospherics/components/trinary/filter/gas_filter = machine
			var/list/gases = entry[8]
			gas_filter.filter_type = gases.Copy()
		if(entry[6])
			machine.on = TRUE
		machine.update_appearance()
		break
	return TRUE
