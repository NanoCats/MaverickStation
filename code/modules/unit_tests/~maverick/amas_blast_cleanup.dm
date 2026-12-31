/// A clear 3x3 patch of station hallway floor whose middle a test can bomb, or null
/proc/amas_test_hallway_patch()
	SSamas.note_blueprints()
	for(var/turf/open/floor/candidate as anything in SSamas.blueprint_floors)
		if(!istype(candidate.loc, /area/station/hallway) || !amas_room_sealed(candidate))
			continue
		var/clear = TRUE
		for(var/turf/near as anything in RANGE_TURFS(1, candidate))
			if(!isfloorturf(near) || near.loc != candidate.loc || near.is_blocked_turf() || (locate(/obj/item) in near) || (locate(/obj/structure) in near))
				clear = FALSE
				break
		if(clear)
			return candidate
	return null

/// What the blast left gets cleared: scrap into a janitor's bag, wreckage taken apart by an engineer, cut cable spliced.
/// What already lay in the room is left alone.
/datum/unit_test/amas_blast_cleanup
	priority = TEST_LONGER

/datum/unit_test/amas_blast_cleanup/Run()
	var/turf/open/floor/middle = amas_test_hallway_patch()
	if(isnull(middle))
		TEST_NOTICE(src, "No clear patch of station hallway on this map.")
		return
	var/list/old_zones = SSamas.cleanup_zones.Copy()
	SSamas.cleanup_zones.Cut()
	var/turf/west = get_step(middle, WEST)
	var/turf/east = get_step(middle, EAST)
	var/turf/north = get_step(middle, NORTH)

	// Before the bomb: a stack of iron somebody left, and a cable run
	var/obj/item/stack/sheet/iron/old_iron = allocate(/obj/item/stack/sheet/iron, west)
	var/obj/structure/cable/old_cable = allocate(/obj/structure/cable, north)
	SSamas.note_cleanup_zone(middle, 2)
	TEST_ASSERT(SSamas.blast_cable_layers[north] & CABLE_LAYER_2, "The cable in the room before the bomb was not noted.")

	// After: scrap, a belonging, a girder, and the cable gone
	var/obj/item/stack/rods/rods = allocate(/obj/item/stack/rods, middle)
	var/obj/item/shard/shard = allocate(/obj/item/shard, middle)
	var/obj/item/wrench/wrench = allocate(/obj/item/wrench, east)
	var/obj/structure/girder/girder = allocate(/obj/structure/girder, east)
	qdel(old_cable)
	TEST_ASSERT(amas_is_blast_debris(rods), "Rods the blast left were not debris.")
	TEST_ASSERT(amas_is_blast_debris(shard), "A shard the blast left was not debris.")
	TEST_ASSERT(!amas_is_blast_debris(old_iron), "Iron that lay in the room before the bomb counted as debris.")
	TEST_ASSERT(!amas_is_blast_debris(wrench), "A wrench counted as blast debris.")
	TEST_ASSERT(amas_is_blast_wreckage(girder), "A girder the blast left was not wreckage.")

	SSamas.cleanup_scan = null
	var/datum/amas_cleanup_scan/scan = SSamas.scan_cleanup()
	TEST_ASSERT(rods in scan.debris, "The cleanup scan missed the rods.")
	TEST_ASSERT(!(old_iron in scan.debris), "The cleanup scan took the old iron for debris.")
	TEST_ASSERT(girder in scan.wreckage, "The cleanup scan missed the girder.")
	TEST_ASSERT(SSamas.cable_breaks[north] & CABLE_LAYER_2, "The cable the blast cut was not put on the splicing list.")

	// Nobody leaves while there is cleanup work left
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(west, /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	var/datum/amas_brain/janitor/janitor = amas_test_responder(west, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += list(engineer.body, janitor.body)
	TEST_ASSERT(engineer.needed_for_cleanup(), "An engineer was free to leave with cleanup work left.")
	TEST_ASSERT(janitor.needed_for_cleanup(), "A janitor was free to leave with cleanup work left.")

	// The engineer takes the girder apart, and its metal becomes debris
	var/datum/amas_task/clear_wreckage/wreck_job = new(engineer)
	wreck_job.target = girder
	TEST_ASSERT(wreck_job.needs_job(girder), "The engineer would not take the girder apart.")
	wreck_job.do_job(engineer.body)
	qdel(wreck_job)
	TEST_ASSERT(QDELETED(girder), "The girder is still standing.")
	var/obj/item/stack/sheet/iron/girder_iron = locate() in east
	TEST_ASSERT_NOTNULL(girder_iron, "The girder left no metal behind.")
	TEST_ASSERT(amas_is_blast_debris(girder_iron), "The girder's metal was not debris for the janitor.")

	// The janitor bags the scrap, sheets and rods included, and leaves the wrench and the old iron
	var/obj/item/storage/bag/trash/bag = amas_trash_bag(janitor.body)
	TEST_ASSERT_NOTNULL(bag, "The janitor has no trash bag.")
	var/datum/amas_task/clear_debris/debris_job = new(janitor)
	debris_job.target = rods
	TEST_ASSERT(debris_job.needs_job(rods), "The janitor would not pick up the rods.")
	debris_job.do_job(janitor.body)
	debris_job.target = girder_iron
	debris_job.do_job(janitor.body)
	qdel(debris_job)
	TEST_ASSERT_EQUAL(rods.loc, bag, "The rods did not go in the trash bag.")
	TEST_ASSERT_EQUAL(shard.loc, bag, "The shard on the same tile did not go in the trash bag.")
	TEST_ASSERT_EQUAL(girder_iron.loc, bag, "The girder's metal did not go in the trash bag.")
	TEST_ASSERT_EQUAL(wrench.loc, east, "The janitor took the wrench.")
	TEST_ASSERT_EQUAL(old_iron.loc, west, "The janitor took iron that was there before the bomb.")

	// With the cable back, the zone has nothing left and goes once the grace is over
	var/obj/structure/cable/new_cable = allocate(/obj/structure/cable, north)
	SSamas.cable_breaks -= north
	SSamas.cleanup_zone_times[middle] = world.time - AMAS_BLAST_ZONE_GRACE - 1
	SSamas.cleanup_scan = null
	SSamas.scan_cleanup()
	var/datum/amas_cleanup_scan/left = SSamas.scan_cleanup()
	TEST_ASSERT(isnull(SSamas.cleanup_zones[middle]), "A cleaned up zone was kept. Debris [english_list(left.debris)], wreckage [english_list(left.wreckage)], floors [length(left.damaged_floors)], pipes [english_list(left.broken_pipes)].")
	TEST_ASSERT(!engineer.needed_for_cleanup(), "An engineer was held back after the cleanup was done.")
	qdel(new_cable)
	SSamas.cleanup_zones = old_zones
	SSamas.cleanup_scan = null

/// Directional windows the blueprints have go back up after a blast, facing the same way
/datum/unit_test/amas_dir_window_repair
	priority = TEST_LONGER

/datum/unit_test/amas_dir_window_repair/Run()
	var/turf/open/floor/spot = amas_test_hallway_patch()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(spot) || isnull(silo))
		TEST_NOTICE(src, "No clear station hallway or ore silo on this map.")
		return
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 5, SSmaterials.get_material(/datum/material/glass))
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 5, SSmaterials.get_material(/datum/material/iron))
	var/old_entry = SSamas.blueprint_dir_windows[spot]
	SSamas.blueprint_dir_windows[spot] = list(list(/obj/structure/window/reinforced, NORTH))
	TEST_ASSERT_EQUAL(amas_hull_fault(spot), AMAS_HULL_DIR_WINDOW, "A missing directional window was not hull work.")
	var/turf/next = get_step(spot, SOUTH)
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(next, /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	var/datum/amas_task/seal_hull/repair = new(engineer)
	repair.target = spot
	repair.fault = AMAS_HULL_DIR_WINDOW
	TEST_ASSERT(repair.needs_job(spot), "The engineer would not put the window back.")
	repair.do_job(engineer.body)
	qdel(repair)
	var/obj/structure/window/reinforced/pane = locate() in spot
	TEST_ASSERT_NOTNULL(pane, "The window was not put back.")
	TEST_ASSERT_EQUAL(pane?.dir, NORTH, "The window went back facing the wrong way.")
	TEST_ASSERT_NULL(amas_hull_fault(spot), "The tile still needed work with its window back.")
	qdel(pane)
	if(old_entry)
		SSamas.blueprint_dir_windows[spot] = old_entry
	else
		SSamas.blueprint_dir_windows -= spot

/// A sealed room gets its floor tiles back even before the air does. A room that never refilled kept bare plating for good.
/datum/unit_test/amas_refit_without_air
	priority = TEST_LONGER

/datum/unit_test/amas_refit_without_air/Run()
	var/turf/open/floor/spot = amas_test_hallway_patch()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(spot) || isnull(silo))
		TEST_NOTICE(src, "No clear station hallway or ore silo on this map.")
		return
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 5, SSmaterials.get_material(/datum/material/iron))
	var/floor_type = spot.type
	var/turf/open/floor/plating/bare = spot.ChangeTurf(/turf/open/floor/plating)
	bare.air.remove_ratio(1)
	TEST_ASSERT(!amas_spot_holds_air(bare), "The test could not empty the air.")
	SSamas.note_blast_zone(bare, 0, 1, 1)
	var/turf/next = get_step(bare, SOUTH)
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(next, /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	var/datum/amas_task/refit_hull/refit = new(engineer)
	refit.target = bare
	TEST_ASSERT(refit.needs_job(bare), "The engineer waited for air before putting the floor tile back in a sealed room.")
	refit.do_job(engineer.body)
	qdel(refit)
	TEST_ASSERT_EQUAL(bare.type, floor_type, "The floor tile did not go back.")
	SSamas.blast_zones -= bare
	SSamas.blast_zone_times -= bare
	SSamas.drop_cleanup_zone(bare)
	var/turf/open/floor/restored = bare
	restored.air.copy_from(next.return_air())

/// A janitor that cannot reach a mess leaves that room alone for a while, instead of standing there trying
/datum/unit_test/amas_janitor_room_break

/datum/unit_test/amas_janitor_room_break/Run()
	var/turf/open/floor/spot = amas_test_hallway_patch()
	if(isnull(spot))
		TEST_NOTICE(src, "No clear station hallway on this map.")
		return
	var/datum/amas_brain/janitor/janitor = amas_test_responder(spot, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	var/area/room = get_area(spot)
	TEST_ASSERT_EQUAL(amas_janitor_room(janitor), room, "The janitor did not take up the room it stands in.")
	var/datum/amas_task/clean_mess/mop_job = new(janitor)
	mop_job.target = get_step(spot, NORTH)
	mop_job.on_unreachable(janitor.body)
	qdel(mop_job)
	TEST_ASSERT_NULL(janitor.work_room, "The janitor kept working a room with a mess it could not reach.")
	TEST_ASSERT_NULL(amas_janitor_room(janitor), "The janitor took the same room straight back.")
	janitor.room_breaks[room] = world.time - 1
	TEST_ASSERT_EQUAL(amas_janitor_room(janitor), room, "The janitor never came back to the room.")

/// The waste line runs once the recycler has better parts, and not before. A janitor pulls the lever once a shift.
/datum/unit_test/amas_recycling_line
	priority = TEST_LONGER

/datum/unit_test/amas_recycling_line/Run()
	var/obj/machinery/recycler/recycler
	for(var/obj/machinery/recycler/found as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/recycler))
		if(is_station_level(found.z) && length(amas_recycler_belt_ids(found)))
			recycler = found
			break
	if(isnull(recycler))
		TEST_NOTICE(src, "No recycler on a belt on this map.")
		return
	var/turf/spot = get_turf(recycler)
	var/datum/amas_brain/janitor/janitor = amas_test_responder(spot, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	var/datum/amas_task/start_recycling/start = new(janitor)
	TEST_ASSERT(!amas_recycler_upgraded(recycler), "The recycler started the shift upgraded.")
	TEST_ASSERT(!length(start.get_candidates()), "A janitor would start a stock recycler.")
	for(var/datum/stock_part/part in recycler.component_parts)
		recycler.component_parts -= part
		recycler.component_parts += GLOB.stock_part_datums[/datum/stock_part/servo/tier2]
		break
	TEST_ASSERT(amas_recycler_upgraded(recycler), "The recycler did not count as upgraded with a better servo.")
	var/list/levers = start.get_candidates()
	TEST_ASSERT(length(levers), "A janitor would not start an upgraded recycler.")
	var/obj/machinery/conveyor_switch/lever = levers[1]
	start.target = lever
	TEST_ASSERT(start.needs_job(lever), "The janitor would not pull the recycler lever.")
	start.do_job(janitor.body)
	TEST_ASSERT(lever.position, "The recycler belt is still off.")
	// Somebody stops it again, and it stays stopped
	lever.attack_hand(janitor.body)
	TEST_ASSERT(!start.needs_job(lever), "The janitor would start the belt again after somebody stopped it.")
	qdel(start)
	SSamas.recycling_started.Cut()

/// Atmos shuts off a vent blowing into space, and turns it back on once the room is sealed again
/datum/unit_test/amas_vent_minding
	priority = TEST_LONGER

/datum/unit_test/amas_vent_minding/Run()
	// Rooms count as sealed at once here; amas_seal_settle tests the wait
	SSamas.seal_settle_time = 0
	var/obj/machinery/atmospherics/components/unary/vent_pump/vent
	var/turf/open/floor/spot
	for(var/obj/machinery/atmospherics/components/unary/vent_pump/found as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/unary/vent_pump))
		if(found.on && found.is_operational && istype(get_area(found), /area/station/hallway) && amas_room_sealed(get_turf(found)))
			for(var/turf/open/floor/near in RANGE_TURFS(2, found))
				if(near.loc == get_area(found) && near != get_turf(found) && !near.is_blocked_turf())
					spot = near
					break
		if(spot)
			vent = found
			break
	if(isnull(vent))
		TEST_NOTICE(src, "No vent in a station hallway on this map.")
		return
	var/datum/amas_brain/atmospherics/atmos = amas_test_responder(get_step(spot, SOUTH), /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += atmos.body
	var/floor_type = spot.type
	// A hole to space in the room, and the air gone
	spot.ChangeTurf(/turf/open/space)
	SSamas.sealed_room_cache.Cut()
	var/turf/open/vent_spot = get_turf(vent)
	vent_spot.air.remove_ratio(1)
	var/datum/amas_task/mind_vents/minding = new(atmos)
	TEST_ASSERT(minding.needs_job(vent), "Atmos left a vent blowing into space.")
	minding.vent = vent
	minding.target = vent
	minding.do_job(atmos.body)
	TEST_ASSERT(!vent.on, "The vent blowing into space is still on.")
	TEST_ASSERT(!minding.needs_job(vent), "Atmos would turn the vent back on with the room still open.")
	// Sealed again
	var/turf/space_spot = get_turf(spot)
	space_spot.ChangeTurf(floor_type)
	SSamas.sealed_room_cache.Cut()
	TEST_ASSERT(minding.needs_job(vent), "Atmos would not turn the vent back on in a sealed room.")
	minding.do_job(atmos.body)
	TEST_ASSERT(vent.on, "The vent did not go back on.")
	qdel(minding)
	SSamas.vents_shut.Cut()

/// With repairs waiting and the silo short, an engineer carries the station's spare iron to the silo
/datum/unit_test/amas_stock_silo
	priority = TEST_LONGER

/datum/unit_test/amas_stock_silo/Run()
	var/turf/open/floor/middle = amas_test_hallway_patch()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(middle) || isnull(silo))
		TEST_NOTICE(src, "No clear station hallway or ore silo on this map.")
		return
	var/datum/material/iron_mat = SSmaterials.get_material(/datum/material/iron)
	var/iron_before = silo.materials.get_material_amount(iron_mat)
	if(iron_before >= AMAS_SILO_LOW_SHEETS * SHEET_MATERIAL_AMOUNT)
		silo.materials.use_amount_mat(iron_before, iron_mat)
		iron_before = 0
	var/obj/item/stack/sheet/iron/stock = allocate(/obj/item/stack/sheet/iron/twenty, middle)
	// Repairs waiting somewhere else on the station
	var/turf/far_spot = get_step(get_step(middle, NORTH), NORTH)
	SSamas.blast_zones[far_spot] = 1
	SSamas.cleanup_scan = null
	SSamas.stock_sheets_at = -INFINITY
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(get_step(middle, WEST), /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	var/datum/amas_task/stock_silo/fetch = new(engineer)
	TEST_ASSERT(stock in fetch.get_candidates(), "The engineer did not see the spare iron.")
	fetch.target = stock
	TEST_ASSERT(fetch.needs_job(stock), "The engineer would not fetch spare iron for a short silo.")
	fetch.do_job(engineer.body)
	qdel(fetch)
	TEST_ASSERT(stock in engineer.carried_salvage(), "The engineer is not carrying the iron for the silo.")
	var/datum/amas_task/deposit_salvage/feed = new(engineer)
	TEST_ASSERT(silo in feed.get_candidates(), "The ore silo was not a place to feed sheets into.")
	feed.target = silo
	TEST_ASSERT(feed.needs_job(silo), "The engineer would not feed the iron into the silo.")
	feed.do_job(engineer.body)
	qdel(feed)
	TEST_ASSERT(QDELETED(stock), "The iron was not fed into the silo.")
	TEST_ASSERT(silo.materials.get_material_amount(iron_mat) >= iron_before + SHEET_MATERIAL_AMOUNT * 20, "The silo did not get the iron.")
	// An engineering cyborg carries a stack in its sheet apparatus
	silo.materials.use_amount_mat(silo.materials.get_material_amount(iron_mat), iron_mat)
	var/obj/item/stack/sheet/iron/more = allocate(/obj/item/stack/sheet/iron/twenty, middle)
	SSamas.stock_sheets_at = -INFINITY
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot/model/engineering, get_step(middle, EAST))
	var/datum/amas_brain/engineering/borg_brain = new(borg, borg.loc, null)
	borg_brain.paused = TRUE
	fetch = new(borg_brain)
	fetch.target = more
	TEST_ASSERT(fetch.needs_job(more), "The engineering cyborg would not fetch spare iron.")
	fetch.do_job(borg_brain.body)
	qdel(fetch)
	TEST_ASSERT(more in borg_brain.carried_salvage(), "The engineering cyborg is not carrying the iron.")
	feed = new(borg_brain)
	feed.target = silo
	feed.do_job(borg_brain.body)
	qdel(feed)
	TEST_ASSERT(QDELETED(more), "The cyborg did not feed its iron into the silo.")
	qdel(borg_brain)
	SSamas.blast_zones -= far_spot
	SSamas.cleanup_scan = null

/// Atmos puts back the air and disposal pipes a blast broke
/datum/unit_test/amas_blast_pipes
	priority = TEST_LONGER

/datum/unit_test/amas_blast_pipes/Run()
	var/turf/open/floor/spot
	for(var/area/station/hallway/room in GLOB.areas)
		for(var/turf/open/floor/near in room.get_turfs_from_all_zlevels())
			if((locate(/obj/structure/disposalpipe/segment) in near) && (locate(/obj/machinery/atmospherics/pipe/smart) in near))
				spot = near
				break
		if(spot)
			break
	if(isnull(spot))
		TEST_NOTICE(src, "No hallway tile with both an air pipe and a disposal pipe on this map.")
		return
	SSamas.blast_pipes -= spot
	SSamas.note_blast_pipes(spot)
	var/list/noted = SSamas.blast_pipes[spot]
	TEST_ASSERT(length(noted) >= 2, "The pipes on the tile were not written down.")
	for(var/obj/machinery/atmospherics/pipe/smart/pipe in spot)
		qdel(pipe)
	for(var/obj/structure/disposalpipe/segment/pipe in spot)
		qdel(pipe)
	TEST_ASSERT(length(amas_missing_pipes(spot)) >= 2, "The broken pipes were not missed.")
	// The neighbouring pipes settle into new pipe nets, as they would over the next moments of a round
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	SSamas.cleanup_zones[spot] = 0
	SSamas.cleanup_zone_times[spot] = world.time
	SSamas.cleanup_scan = null
	TEST_ASSERT_EQUAL(amas_air_supply_target(), ONE_ATMOSPHERE, "The air supply would go up with air pipes still broken.")
	// Long after the blast, the supply goes back up even with a pipe missing
	SSamas.cleanup_zone_times[spot] = world.time - AMAS_DISTRO_HOLD_TIME - 1
	SSamas.cleanup_scan = null
	TEST_ASSERT_EQUAL(amas_air_supply_target(), AMAS_DISTRO_PRESSURE, "The air supply was held down long after the blast.")
	SSamas.cleanup_zone_times[spot] = world.time
	var/datum/amas_brain/atmospherics/atmos = amas_test_responder(get_step(spot, SOUTH), /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += atmos.body
	var/datum/amas_task/fix_blast_pipes/fix = new(atmos)
	fix.target = spot
	TEST_ASSERT(fix.needs_job(spot), "Atmos would not lay the broken pipes.")
	// One air pipe a visit, the pipe nets settling in between
	for(var/visit in 1 to 4)
		if(!fix.needs_job(spot))
			break
		fix.do_job(atmos.body)
		while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
			SSair.process_rebuilds()
	qdel(fix)
	for(var/list/entry as anything in amas_missing_pipes(spot))
		var/list/there = list()
		for(var/obj/machinery/atmospherics/machine in spot)
			there += "[machine.type] layer [machine.piping_layer] dir [machine.dir]"
		for(var/obj/structure/disposalpipe/pipe in spot)
			there += "[pipe.type] dir [pipe.dir]"
		TEST_FAIL("Atmos left [entry[1]] (dir [entry[2]], layer [length(entry) > 2 ? entry[4] : "-"]) missing at [AREACOORD(spot)]; there now: [english_list(there)]")
	TEST_ASSERT(locate(/obj/structure/disposalpipe/segment) in spot, "The disposal pipe did not go back.")
	TEST_ASSERT(locate(/obj/machinery/atmospherics/pipe/smart) in spot, "The air pipe did not go back.")
	SSamas.cleanup_scan = null
	TEST_ASSERT_EQUAL(amas_air_supply_target(), AMAS_DISTRO_PRESSURE, "The air supply stayed down with the air pipes laid again.")
	SSamas.cleanup_zones -= spot
	SSamas.cleanup_zone_times -= spot
	SSamas.cleanup_scan = null
	SSamas.blast_pipes -= spot

/// Atmos wheels a station air canister into a room, opens it, then closes it and takes it back once the room is full
/datum/unit_test/amas_room_canister
	priority = TEST_LONGER

/datum/unit_test/amas_room_canister/Run()
	// Rooms count as sealed at once here; amas_seal_settle tests the wait
	SSamas.seal_settle_time = 0
	var/turf/open/floor/middle = amas_test_hallway_patch()
	if(isnull(middle))
		TEST_NOTICE(src, "No clear station hallway on this map.")
		return
	var/area/room = get_area(middle)
	TEST_ASSERT(!amas_room_needs_canister(room), "A room with normal air asked for a canister.")
	var/turf/home = get_step(middle, WEST)
	var/obj/machinery/portable_atmospherics/canister/air/canister = allocate(/obj/machinery/portable_atmospherics/canister/air, home)
	TEST_ASSERT(amas_spare_air_canister(canister), "A full station air canister was not counted as spare.")
	// Air with carbon dioxide in place of nitrogen is not air (Codex's review of snapshot 142)
	var/obj/machinery/portable_atmospherics/canister/air/bad = allocate(/obj/machinery/portable_atmospherics/canister/air, get_step(home, NORTH))
	var/datum/gas_mixture/bad_air = bad.return_air()
	var/bad_moles = bad_air.total_moles()
	bad_air.assert_gases(/datum/gas/oxygen, /datum/gas/nitrogen, /datum/gas/carbon_dioxide)
	bad_air.moles[/datum/gas/oxygen] = bad_moles * 0.21
	bad_air.moles[/datum/gas/nitrogen] = 0
	bad_air.moles[/datum/gas/carbon_dioxide] = bad_moles * 0.79
	TEST_ASSERT(!amas_spare_air_canister(bad), "A canister of oxygen and carbon dioxide was taken for air.")
	var/datum/amas_brain/atmospherics/atmos = amas_test_responder(get_step(home, SOUTH), /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += atmos.body
	var/datum/amas_task/refill_room/refill = new(atmos)
	SSamas.room_canisters[canister] = list(room, home, FALSE, ONE_ATMOSPHERE, null)
	atmos.body.start_pulling(canister)
	// The hallway has normal air, so the canister is no longer wanted: it goes back unopened
	TEST_ASSERT(!amas_refill_still_wanted(canister), "A canister was still wanted for a room with normal air.")
	TEST_ASSERT(refill.pick_target(), "Atmos did not plan what to do with the canister it pulls.")
	TEST_ASSERT_EQUAL(refill.step, "return", "Atmos did not plan to take the unneeded canister back.")
	TEST_ASSERT(!canister.valve_open, "The unneeded canister was opened.")
	refill.do_job(atmos.body)
	TEST_ASSERT_EQUAL(get_turf(canister), home, "The canister did not go back where it came from.")
	TEST_ASSERT(!SSamas.room_canisters[canister], "The canister is still marked as out.")
	// An open canister in a full room gets closed and taken back
	SSamas.room_canisters[canister] = list(room, home, FALSE, ONE_ATMOSPHERE, null)
	var/turf/open/floor/spot = get_step(middle, EAST)
	canister.forceMove(spot)
	amas_open_air_source(canister, atmos.body)
	TEST_ASSERT(refill.pick_target(), "Atmos did not come back for the canister in a full room.")
	TEST_ASSERT_EQUAL(refill.step, "close", "Atmos did not plan to close the canister.")
	refill.do_job(atmos.body)
	TEST_ASSERT(!canister.valve_open, "The canister was left open.")
	TEST_ASSERT_EQUAL(atmos.body.pulling, canister, "Atmos is not taking the canister back.")
	qdel(refill)
	SSamas.room_canisters -= canister

/// When the station loses a gas miner, atmos takes the gas miner beacon out of its crate and heads for where the miner stood
/datum/unit_test/amas_gas_miner_beacon
	priority = TEST_LONGER

/datum/unit_test/amas_gas_miner_beacon/Run()
	var/turf/open/floor/middle = amas_test_hallway_patch()
	if(isnull(middle))
		TEST_NOTICE(src, "No clear station hallway on this map.")
		return
	var/list/old_spots = SSamas.gas_miner_spots
	// A kind of miner the station does not have, standing for a lost one
	var/turf/open/floor/spot = get_step(get_step(middle, EAST), EAST)
	SSamas.gas_miner_spots = list(/obj/machinery/atmospherics/miner/n2o = list(spot))
	for(var/obj/machinery/atmospherics/miner/n2o/miner as anything in SSmachines.get_machines_by_type(/obj/machinery/atmospherics/miner/n2o))
		if(is_station_level(miner.z))
			SSamas.gas_miner_spots = old_spots
			TEST_NOTICE(src, "This map has a nitrous oxide miner on the station.")
			return
	TEST_ASSERT_EQUAL(amas_lost_gas_miner(), /obj/machinery/atmospherics/miner/n2o, "The lost miner was not noticed.")
	var/obj/structure/closet/crate/secure/engineering/crate = allocate(/obj/structure/closet/crate/secure/engineering, get_step(middle, WEST))
	crate.locked = FALSE
	var/obj/item/summon_beacon/gas_miner/beacon = allocate(/obj/item/summon_beacon/gas_miner, crate)
	var/datum/amas_brain/atmospherics/atmos = amas_test_responder(get_step(middle, SOUTH), /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += atmos.body
	var/datum/amas_task/plant_gas_miner/plant = new(atmos)
	TEST_ASSERT(plant.pick_target(), "Atmos did not go for the gas miner beacon.")
	TEST_ASSERT_EQUAL(plant.target, crate, "Atmos did not go to the crate with the beacon.")
	plant.do_job(atmos.body)
	TEST_ASSERT(beacon in atmos.body.get_all_contents(), "Atmos did not take the beacon from the crate.")
	TEST_ASSERT(plant.pick_target(), "Atmos did not plan where the new miner goes.")
	TEST_ASSERT_EQUAL(plant.target, spot, "Atmos did not head for where the lost miner stood.")
	qdel(plant)
	SSamas.gas_miner_spots = old_spots

/// Atmos fills a portable air pump at a port on the air tank line, and a filled pump runs out into a room like a canister
/datum/unit_test/amas_fill_air_pump
	priority = TEST_LONGER

/datum/unit_test/amas_fill_air_pump/Run()
	// Rooms count as sealed at once here; amas_seal_settle tests the wait
	SSamas.seal_settle_time = 0
	var/turf/open/floor/middle = amas_test_hallway_patch()
	if(isnull(middle))
		TEST_NOTICE(src, "No clear station hallway on this map.")
		return
	// A port of our own, on a line holding air at tank pressure
	var/turf/port_spot = get_step(middle, EAST)
	var/obj/machinery/atmospherics/components/unary/portables_connector/visible/port = allocate(/obj/machinery/atmospherics/components/unary/portables_connector/visible, port_spot)
	SSair.add_to_rebuild_queue(port)
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	var/datum/pipeline/line = port.parents[1]
	TEST_ASSERT_NOTNULL(line, "The test port has no pipe net.")
	// A lone port has no pipe volume of its own; stand in for the pipes of a real air line
	var/datum/gas_mixture/line_air = line.air
	line_air.volume = 1000
	line_air.temperature = T20C
	var/moles = (ONE_ATMOSPHERE * 20 * line_air.volume) / (R_IDEAL_GAS_EQUATION * T20C)
	line_air.assert_gases(/datum/gas/oxygen, /datum/gas/nitrogen)
	line_air.moles[/datum/gas/oxygen] = moles * 0.21
	line_air.moles[/datum/gas/nitrogen] = moles * 0.79
	TEST_ASSERT(amas_air_fill_port(port), "A port on a line of air at tank pressure was not counted as a filling port.")
	var/turf/open/start = middle
	var/obj/machinery/portable_atmospherics/pump/pump = allocate(/obj/machinery/portable_atmospherics/pump, start)
	pump.air_contents.remove_ratio(1)
	TEST_ASSERT(amas_pump_to_fill(pump), "An empty portable pump was not counted as one to fill.")
	var/datum/amas_brain/atmospherics/atmos = amas_test_responder(start, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += atmos.body
	var/datum/amas_task/fill_air_pump/fill = new(atmos)
	fill.step = "fetch"
	fill.pump = pump
	fill.port = port
	fill.target = pump
	fill.do_job(atmos.body)
	TEST_ASSERT_EQUAL(atmos.body.pulling, pump, "Atmos did not take the pump.")
	TEST_ASSERT(fill.pick_target(), "Atmos did not take the pump on to the port.")
	TEST_ASSERT_EQUAL(fill.target, port_spot, "Atmos did not head for the air port.")
	fill.do_job(atmos.body)
	TEST_ASSERT_EQUAL(pump.connected_port, port, "The pump was not put on the port.")
	fill.step = "disconnect"
	fill.target = pump
	fill.do_job(atmos.body)
	TEST_ASSERT(isnull(pump.connected_port), "The pump was not taken off the port.")
	TEST_ASSERT(!SSamas.pumps_filling[pump], "The pump is still marked as filling.")
	amas_open_air_source(pump, atmos.body)
	TEST_ASSERT(pump.on && pump.direction == PUMP_OUT, "A pump opened for a room is not running out into it.")
	amas_close_air_source(pump, atmos.body)
	TEST_ASSERT(!pump.on, "The pump was not stopped.")
	qdel(fill)

/// With no air canisters left, oxygen and nitrogen canisters mix air in a room, and cargo sells both for a request
/datum/unit_test/amas_gas_canisters

/datum/unit_test/amas_gas_canisters/Run()
	var/datum/supply_pack/oxygen_pack = amas_canister_pack(/datum/gas/oxygen)
	var/datum/supply_pack/nitrogen_pack = amas_canister_pack(/datum/gas/nitrogen)
	TEST_ASSERT_NOTNULL(oxygen_pack, "Cargo has no oxygen canister to request.")
	TEST_ASSERT_NOTNULL(nitrogen_pack, "Cargo has no nitrogen canister to request.")
	var/turf/open/floor/middle = amas_test_hallway_patch()
	if(isnull(middle))
		TEST_NOTICE(src, "No clear station hallway on this map.")
		return
	var/obj/machinery/portable_atmospherics/canister/oxygen/oxygen = allocate(/obj/machinery/portable_atmospherics/canister/oxygen, middle)
	TEST_ASSERT(amas_spare_gas_canister(oxygen, /datum/gas/oxygen), "A full oxygen canister was not counted as spare oxygen.")
	TEST_ASSERT(!amas_spare_gas_canister(oxygen, /datum/gas/nitrogen), "An oxygen canister was counted as nitrogen.")
	TEST_ASSERT(!amas_spare_air_canister(oxygen), "An oxygen canister was counted as air.")
	amas_open_air_source(oxygen, null, 30)
	TEST_ASSERT(oxygen.valve_open && oxygen.release_pressure == 30, "The oxygen canister did not open to the pressure asked for.")
	amas_close_air_source(oxygen, null)
	TEST_ASSERT(!oxygen.valve_open, "The oxygen canister was not closed.")

/// A pump is only run at full while it plainly feeds the supply from a full tank; a supply pump cut off by a blast is never taken for one
/datum/unit_test/amas_air_pump_roles

/datum/unit_test/amas_air_pump_roles/Run()
	var/obj/machinery/atmospherics/components/binary/pump/pump = allocate(/obj/machinery/atmospherics/components/binary/pump, run_loc_floor_bottom_left)
	SSair.add_to_rebuild_queue(pump)
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	// Unknown: left alone
	TEST_ASSERT_NULL(amas_air_supply_target(pump), "A pump of unknown use was given a pressure.")
	// A supply pump whose vents a blast cut off is still the supply
	SSamas.air_pump_roles[pump] = AMAS_PUMP_SUPPLY
	TEST_ASSERT(!amas_pump_feeds_vents(pump), "The test pump has vents.")
	var/wanted = amas_air_supply_target(pump)
	TEST_ASSERT(wanted != MAX_OUTPUT_PRESSURE, "A supply pump with its vents cut off was set to full.")
	// Its outlet severed at the pump: turned down. The outlet pipe net still lists the pump, so put it back after,
	// or the pump can't leave that pipe net when it is deleted.
	var/datum/pipeline/outlet = pump.parents[2]
	pump.parents[2] = null
	TEST_ASSERT_EQUAL(amas_air_supply_target(pump), ONE_ATMOSPHERE, "A supply pump with its outlet cut was not turned down.")
	pump.parents[2] = outlet
	SSair.add_to_rebuild_queue(pump)
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	// A tank feed whose tank is not full any more: left alone
	SSamas.air_pump_roles[pump] = AMAS_PUMP_FEED
	TEST_ASSERT_NULL(amas_air_supply_target(pump), "A tank feed with no full tank behind it was given a pressure.")
	SSamas.air_pump_roles -= pump

/// A machine with both sides on one pipe net moves both sides when that pipe net merges into another
/datum/unit_test/amas_pipenet_both_sides

/datum/unit_test/amas_pipenet_both_sides/Run()
	var/obj/machinery/atmospherics/components/binary/pump/pump = allocate(/obj/machinery/atmospherics/components/binary/pump, run_loc_floor_bottom_left)
	// The pump may have joined a real pipe net under the test floor. Keep those to put back, or it can't leave them on delete.
	var/list/real_parents = pump.parents.Copy()
	var/datum/pipeline/old_net = new
	var/datum/pipeline/new_net = new
	pump.parents[1] = old_net
	pump.parents[2] = old_net
	pump.replace_pipenet(old_net, new_net)
	TEST_ASSERT_EQUAL(pump.parents[1], new_net, "The pump's intake did not move to the new pipe net.")
	TEST_ASSERT_EQUAL(pump.parents[2], new_net, "The pump's outlet kept the old pipe net.")
	pump.parents = real_parents
	qdel(old_net)
	qdel(new_net)
