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

/**
 * Whether a room has no hole left in it to space, so work that needs a closed room can start, air or no air.
 * Only space counts: a missing inner wall or window leaves the room as closed as the room next door, and waiting for
 * it held up the floor and the sweeping in the whole room (bomb soak).
 */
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
