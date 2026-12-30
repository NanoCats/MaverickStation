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

	// The metal in the bag goes into the ore silo, not down the bin
	var/list/carried = janitor.carried_salvage()
	TEST_ASSERT(rods in carried, "The janitor did not keep the rods aside for the ore silo.")
	TEST_ASSERT(!(shard in carried), "The janitor kept a shard aside for the ore silo.")
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(silo)
		var/datum/material/iron_mat = SSmaterials.get_material(/datum/material/iron)
		var/iron_before = silo.materials.get_material_amount(iron_mat)
		var/datum/amas_task/deposit_salvage/deposit = new(janitor)
		deposit.target = silo
		TEST_ASSERT(deposit.needs_job(silo), "The janitor would not feed the scrap into the ore silo.")
		deposit.do_job(janitor.body)
		qdel(deposit)
		TEST_ASSERT(QDELETED(rods), "The rods were not fed into the ore silo.")
		TEST_ASSERT(silo.materials.get_material_amount(iron_mat) > iron_before, "The ore silo got no iron from the scrap.")
		TEST_ASSERT_EQUAL(shard.loc, bag, "The shard left the trash bag with the scrap metal.")
		TEST_ASSERT(!length(janitor.carried_salvage()), "The janitor still thinks it carries scrap for the silo.")

	// With the cable back, the zone has nothing left and goes once the grace is over
	var/obj/structure/cable/new_cable = allocate(/obj/structure/cable, north)
	SSamas.cable_breaks -= north
	SSamas.cleanup_zone_times[middle] = world.time - AMAS_BLAST_ZONE_GRACE - 1
	SSamas.cleanup_scan = null
	SSamas.scan_cleanup()
	TEST_ASSERT(isnull(SSamas.cleanup_zones[middle]), "A cleaned up zone was kept.")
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

/// An engineer picks up the metal a blast left, into its bag, and feeds it into the ore silo to pay for the walls
/datum/unit_test/amas_blast_salvage
	priority = TEST_LONGER

/datum/unit_test/amas_blast_salvage/Run()
	var/turf/open/floor/middle = amas_test_hallway_patch()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(middle) || isnull(silo))
		TEST_NOTICE(src, "No clear station hallway or ore silo on this map.")
		return
	var/list/old_zones = SSamas.cleanup_zones.Copy()
	SSamas.cleanup_zones.Cut()
	var/turf/west = get_step(middle, WEST)
	var/obj/item/stack/sheet/iron/old_iron = allocate(/obj/item/stack/sheet/iron, west)
	SSamas.note_cleanup_zone(middle, 2)
	var/obj/item/stack/sheet/iron/blast_iron = allocate(/obj/item/stack/sheet/iron/five, middle)
	var/obj/item/stack/rods/rods = allocate(/obj/item/stack/rods, middle)
	var/obj/item/shard/shard = allocate(/obj/item/shard, middle)
	TEST_ASSERT(amas_is_salvage(blast_iron), "Iron the blast left was not salvage.")
	TEST_ASSERT(!amas_is_salvage(old_iron), "Iron that lay there before the bomb was salvage.")
	TEST_ASSERT(!amas_is_salvage(shard), "A shard was salvage for the silo.")

	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(west, /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	var/obj/item/pack = amas_salvage_pack(engineer.body)
	TEST_ASSERT_NOTNULL(pack, "The engineer has no bag to carry salvage in.")
	var/datum/amas_task/salvage_scrap/salvage = new(engineer)
	salvage.target = blast_iron
	TEST_ASSERT(salvage.needs_job(blast_iron), "The engineer would not pick up the blast iron.")
	salvage.do_job(engineer.body)
	qdel(salvage)
	TEST_ASSERT_EQUAL(blast_iron.loc, pack, "The blast iron did not go in the engineer's bag.")
	// Rods can join the engineer's own rods in its bag, which is just as good
	TEST_ASSERT(QDELETED(rods) || rods.loc == pack, "The rods on the same tile did not go in the engineer's bag.")
	TEST_ASSERT_EQUAL(shard.loc, middle, "The engineer took the shard.")
	TEST_ASSERT_EQUAL(old_iron.loc, west, "The engineer took iron that was there before the bomb.")

	// Nothing left to pick up, so the engineer takes the load to the silo
	var/datum/material/iron_mat = SSmaterials.get_material(/datum/material/iron)
	var/iron_before = silo.materials.get_material_amount(iron_mat)
	var/datum/amas_task/deposit_salvage/deposit = new(engineer)
	TEST_ASSERT(silo in deposit.get_candidates(), "The ore silo was not a place to feed salvage into.")
	deposit.target = silo
	TEST_ASSERT(deposit.needs_job(silo), "The engineer would not feed its salvage into the silo.")
	deposit.do_job(engineer.body)
	qdel(deposit)
	TEST_ASSERT(QDELETED(blast_iron), "The blast iron was not fed into the silo.")
	TEST_ASSERT(silo.materials.get_material_amount(iron_mat) >= iron_before + SHEET_MATERIAL_AMOUNT * 5, "The silo did not get the blast iron.")
	SSamas.drop_cleanup_zone(middle)
	SSamas.cleanup_zones = old_zones
	SSamas.cleanup_scan = null
