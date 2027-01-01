/// A floor tile in the test room with something to hang a wall machine on beside it, and the way to it, as list(floor, dir).
/// Puts a window up to hang it on when no wall stands beside the start.
/proc/amas_test_floor_by_wall(turf/start, datum/unit_test/test)
	for(var/turf/open/floor/floor in RANGE_TURFS(3, start))
		if(floor.is_blocked_turf())
			continue
		for(var/direction in GLOB.cardinals)
			if(isclosedturf(get_step(floor, direction)))
				return list(floor, direction)
	var/turf/open/floor/floor = start
	var/turf/beside = get_step(floor, NORTH)
	if(!isopenturf(beside) || beside.is_blocked_turf())
		return null
	test.allocate(/obj/structure/window/fulltile, beside)
	return list(floor, NORTH)

/// An air alarm and an APC a blast took are printed at a lathe, paid for by the silo, and built back where they hung, working
/datum/unit_test/amas_rebuild_wall_machines
	priority = TEST_LONGER

/datum/unit_test/amas_rebuild_wall_machines/Run()
	var/obj/machinery/ore_silo/old_silo = GLOB.ore_silo_default
	var/obj/machinery/ore_silo/silo = old_silo
	if(isnull(silo))
		silo = allocate(/obj/machinery/ore_silo, get_step(run_loc_floor_top_right, WEST))
		GLOB.ore_silo_default = silo
	for(var/mat_type in list(/datum/material/iron, /datum/material/glass, /datum/material/gold, /datum/material/silver))
		silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 20, SSmaterials.get_material(mat_type))
	var/list/by_wall = amas_test_floor_by_wall(run_loc_floor_bottom_left, src)
	TEST_ASSERT_NOTNULL(by_wall, "No floor beside a wall in the test room.")
	var/turf/open/floor/alarm_spot = by_wall[1]
	var/alarm_path = text2path("/obj/machinery/airalarm/directional/[dir2text(by_wall[2])]")
	var/obj/machinery/airalarm/alarm = new alarm_path(alarm_spot)
	var/old_records = SSamas.blast_machines.Copy()
	SSamas.blast_machines.Cut()
	SSamas.blast_machines[WEAKREF(alarm)] = new /datum/amas_lost_machine(alarm, "air alarm")
	// The room's own APC too, when it has one on a floor
	var/area/room = get_area(alarm_spot)
	var/obj/machinery/power/apc/apc = room.apc
	var/turf/apc_spot
	if(!QDELETED(apc) && isfloorturf(apc.loc))
		apc_spot = apc.loc
		SSamas.blast_machines[WEAKREF(apc)] = new /datum/amas_lost_machine(apc, "apc")
		qdel(apc)
	qdel(alarm)
	TEST_ASSERT_EQUAL(length(SSamas.lost_machines()), apc_spot ? 2 : 1, "The machines the blast took were not missed.")

	// Somewhere to stand and somewhere for the lathe, from the test room's free floor
	var/list/free = list()
	for(var/turf/open/near in RANGE_TURFS(4, alarm_spot))
		if(near != alarm_spot && near != apc_spot && !isspaceturf(near) && !near.is_blocked_turf(exclude_mobs = TRUE))
			free += near
	TEST_ASSERT(length(free) >= 2, "The test room has no free floor to stand on and put a lathe on.")
	var/turf/open/floor/stand = free[1]
	var/turf/open/floor/lathe_spot = free[length(free)]
	allocate(/obj/machinery/autolathe, lathe_spot)
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(stand, /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	engineer.paused = TRUE
	var/datum/amas_task/rebuild_machine/task = new(engineer)
	for(var/datum/amas_lost_machine/record as anything in SSamas.lost_machines())
		task.record = record
		task.step = task.plan_for(record)
		if(isnull(task.step))
			TEST_FAIL("An engineer would not put back [record.name]: [record.held_reason].")
			continue
		TEST_ASSERT_EQUAL(task.step, "print", "The first step for [record.name] was not printing its parts.")
		task.do_job(engineer.body)
		TEST_ASSERT_NOTNULL(record.carried_kit(engineer.body), "The engineer did not get the kit for [record.name].")
		task.step = task.plan_for(record)
		TEST_ASSERT_EQUAL(task.step, "build", "With the kit in hand, the next step for [record.name] was not building it.")
		task.do_job(engineer.body)
		TEST_ASSERT(!record.lost(), "[record.name] did not go back where it stood.")
	qdel(task)

	var/obj/machinery/airalarm/new_alarm = locate() in alarm_spot
	TEST_ASSERT_NOTNULL(new_alarm, "No air alarm hangs where the old one did.")
	TEST_ASSERT_EQUAL(new_alarm.buildstage, AIR_ALARM_BUILD_COMPLETE, "The rebuilt air alarm is not finished.")
	TEST_ASSERT(!new_alarm.panel_open, "The rebuilt air alarm was left open.")
	TEST_ASSERT_EQUAL(SSamas.machines_rebuilt["air alarm"], 1, "The rebuilt air alarm was not counted.")
	allocated += new_alarm
	if(apc_spot)
		var/obj/machinery/power/apc/new_apc = locate() in apc_spot
		TEST_ASSERT_NOTNULL(new_apc, "No APC hangs where the old one did.")
		TEST_ASSERT_EQUAL(new_apc.has_electronics, APC_ELECTRONICS_SECURED, "The rebuilt APC has no electronics.")
		TEST_ASSERT_NOTNULL(new_apc.cell, "The rebuilt APC has no cell.")
		TEST_ASSERT_NOTNULL(new_apc.terminal, "The rebuilt APC has no terminal.")
		TEST_ASSERT(new_apc.operating && new_apc.opened == APC_COVER_CLOSED && !(new_apc.machine_stat & MAINT), "The rebuilt APC is not closed up and running.")
		TEST_ASSERT_EQUAL(room.apc, new_apc, "The room does not know its rebuilt APC.")
	else
		TEST_NOTICE(src, "The test room has no APC on a floor, so only the air alarm was rebuilt.")
	SSamas.machines_rebuilt.Cut()
	SSamas.blast_machines = old_records
	GLOB.ore_silo_default = old_silo

/// A gas filter a blast took goes back from the pipe dispenser as it was: mirrored, on the same gas
/datum/unit_test/amas_rebuild_loop_filter
	priority = TEST_LONGER

/datum/unit_test/amas_rebuild_loop_filter/Run()
	var/turf/open/floor/spot = run_loc_floor_bottom_left
	var/obj/machinery/atmospherics/components/trinary/filter/old_filter = new /obj/machinery/atmospherics/components/trinary/filter/atmos/flipped/n2(spot)
	var/filter_type = old_filter.type
	var/old_dir = old_filter.dir
	var/list/gases = old_filter.filter_type.Copy()
	TEST_ASSERT(old_filter.flipped, "The mapped mirrored filter is not mirrored.")
	TEST_ASSERT(length(gases), "The nitrogen filter takes out no gas.")
	SSamas.blast_pipes -= spot
	SSamas.note_blast_pipes(spot)
	qdel(old_filter)
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	var/list/missing = amas_missing_pipes(spot)
	TEST_ASSERT_EQUAL(length(missing), 1, "The lost filter was not missed.")
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(get_step(spot, NORTHEAST), /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	TEST_ASSERT(amas_lay_pipe(spot, missing[1], engineer.body), "The filter would not go back on its tile.")
	var/obj/machinery/atmospherics/components/trinary/filter/new_filter = locate(filter_type) in spot
	TEST_ASSERT_NOTNULL(new_filter, "No filter of the same kind went back.")
	allocated += new_filter
	TEST_ASSERT(new_filter.flipped, "The filter went back unmirrored.")
	TEST_ASSERT_EQUAL(new_filter.dir, old_dir, "The filter went back facing the wrong way.")
	TEST_ASSERT_EQUAL(length(new_filter.filter_type), length(gases), "The filter went back on the wrong gases.")
	for(var/gas in gases)
		TEST_ASSERT(gas in new_filter.filter_type, "The filter went back without [gas].")
	SSamas.blast_pipes -= spot

/// A lost crystal is replaced only once the chamber is whole. The shard is bought on Engineering's budget in a crate
/// engineering can open, and becomes the engine once set where the old crystal stood.
/datum/unit_test/amas_replacement_shard
	priority = TEST_LONGER

/datum/unit_test/amas_replacement_shard/Run()
	var/obj/machinery/power/supermatter_crystal/old_engine = GLOB.main_supermatter_engine
	var/turf/old_spot = SSamas.engine_spot
	var/turf/open/floor/heart = run_loc_floor_bottom_left
	SSamas.engine_spot = heart
	GLOB.main_supermatter_engine = null
	if(locate(/obj/machinery/engine_choice) in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice))
		TEST_ASSERT(!amas_engine_lost(), "The engine counted as lost with its beacon still waiting.")
	else
		TEST_ASSERT(amas_engine_lost(), "The engine did not count as lost with no crystal where it stood.")

	// Not before the chamber is whole: a machine the blast took still missing in the chamber holds the order
	var/turf/open/floor/chamber_floor
	if(old_spot)
		for(var/turf/open/floor/near in RANGE_TURFS(6, old_spot))
			if(amas_in_engine(near) && !near.is_blocked_turf())
				chamber_floor = near
				break
	if(chamber_floor)
		SSamas.engine_spot = old_spot
		var/obj/machinery/light_switch/switch_fixture = allocate(/obj/machinery/light_switch, chamber_floor)
		var/datum/amas_lost_machine/record = new(switch_fixture, "light switch")
		var/datum/weakref/key = WEAKREF(switch_fixture)
		qdel(switch_fixture)
		SSamas.blast_machines[key] = record
		TEST_ASSERT(length(amas_engine_rebuild_blockers()), "A missing machine in the chamber did not hold the shard order.")
		SSamas.blast_machines -= key
		SSamas.engine_spot = heart
	else
		TEST_NOTICE(src, "No supermatter chamber floor on this map to check the order waits for the rebuild.")

	// The order: on Engineering's budget, in a crate engineering can open
	var/datum/bank_account/department/budget = SSeconomy.get_dep_account(ACCOUNT_ENG)
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/engine/supermatter_shard]
	budget.adjust_money(pack.get_cost() * 2)
	TEST_ASSERT(SSamas.order_shard(null), "The core could not order a shard: [SSamas.shard_order_blocker].")
	var/datum/supply_order/order = SSamas.shard_order.resolve()
	TEST_ASSERT(order in SSshuttle.shopping_list, "The shard order is not on the shuttle's list.")
	TEST_ASSERT(SSamas.shard_coming(), "The shard on order did not count as coming.")
	SSshuttle.shopping_list -= order
	var/obj/structure/closet/crate/crate = order.generate(heart)
	allocated += crate
	TEST_ASSERT(length(crate.req_access) == 1 && (ACCESS_ENGINEERING in crate.req_access), "The shard's crate is not keyed to engineering: [english_list(crate.req_access)].")
	var/obj/machinery/power/supermatter_crystal/shard/shard = locate() in crate
	TEST_ASSERT_NOTNULL(shard, "The crate holds no shard.")
	TEST_ASSERT_EQUAL(amas_replacement_shard(heart.z), shard, "The delivered shard was not found as the replacement.")

	// Set in place, it is the engine
	shard.forceMove(heart)
	shard.set_anchored(TRUE)
	amas_make_main_engine(shard)
	TEST_ASSERT_EQUAL(GLOB.main_supermatter_engine, shard, "The shard set in place is not the station's engine.")
	TEST_ASSERT(shard.is_main_engine, "The shard set in place is not marked as the main engine.")
	TEST_ASSERT(!amas_engine_lost(), "The engine still counted as lost with the new shard in place.")
	TEST_ASSERT_EQUAL(SSamas.engine_trips, 0, "The new shard started with the old crystal's trips.")

	qdel(shard)
	SSamas.shard_order = null
	SSamas.shards_ordered = 0
	GLOB.main_supermatter_engine = old_engine
	SSamas.engine_spot = old_spot

/// A hole in the middle of a crater waits until the plating reaches it, unless the worker can fly (Aeri's Dec 31 delam)
/datum/unit_test/amas_hull_frontier

/datum/unit_test/amas_hull_frontier/Run()
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	var/list/spots = list(middle) + get_adjacent_open_turfs(middle)
	var/list/old_types = list()
	for(var/turf/spot as anything in spots)
		old_types[spot] = spot.type
		spot.ChangeTurf(/turf/open/space)
	TEST_ASSERT(!amas_hull_workable_from(middle, null), "A hole with open space on every side counted as workable on foot.")
	var/turf/edge = get_step(middle, NORTH)
	edge.ChangeTurf(/turf/open/floor/plating)
	TEST_ASSERT(amas_hull_workable_from(middle, null), "A hole beside plating did not count as workable.")
	for(var/turf/spot as anything in old_types)
		spot.ChangeTurf(old_types[spot])

/// A lost SMES comes back as a colony stationary battery when the station has an RCF, wired to a new terminal (Aeri, Jan 1)
/datum/unit_test/amas_rebuild_colony_battery

/datum/unit_test/amas_rebuild_colony_battery/Run()
	var/turf/spot = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	// The test floor is not a station level, so the RCF goes on the station
	var/list/levels = SSmapping.levels_by_trait(ZTRAIT_STATION)
	var/turf/site = get_turf(GLOB.ore_silo_default)
	if(!site || !is_station_level(site.z))
		site = locate(1, 1, levels[1])
	allocate(/obj/machinery/rnd/production/colony_lathe, site)
	var/datum/amas_lost_machine/record = new(null, "board") // AMAS_LOST_BOARD, defined after the tests compile
	record.spot = spot
	record.machine_type = /obj/machinery/power/smes
	record.dir = SOUTH
	record.name = "power storage unit"
	record.terminal_dir = NORTH
	TEST_ASSERT(record.colony_battery(), "A lost SMES did not go back as colony gear with an RCF on the station.")
	TEST_ASSERT_EQUAL(record.kit_type(), /obj/item/flatpacked_machine/station_battery, "The SMES's kit is not the flat-packed stationary battery.")
	TEST_ASSERT(record.printable(), "The flat-packed battery did not count as printable.")
	var/obj/machinery/power/smes/battery_pack/built = record.build(null, null)
	TEST_ASSERT(istype(built), "The rebuild did not make a stationary battery: [built ? built.type : "nothing"].")
	TEST_ASSERT_NOTNULL(built.terminal, "The stationary battery came back without a terminal.")
	TEST_ASSERT(!(built.machine_stat & BROKEN), "The stationary battery came back broken.")
	TEST_ASSERT(!record.lost(), "The stationary battery still counts as a lost SMES.")
	var/obj/machinery/power/terminal/terminal = built.terminal
	qdel(built)
	qdel(terminal)

/// A door lost in a blast goes back from airlock electronics, with its old name and access (Aeri, Jan 1)
/datum/unit_test/amas_rebuild_airlock

/datum/unit_test/amas_rebuild_airlock/Run()
	var/turf/spot = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	var/obj/machinery/door/airlock/engineering/old_door = allocate(/obj/machinery/door/airlock/engineering, spot)
	old_door.name = "Supermatter Chamber"
	old_door.req_access = list(ACCESS_ENGINEERING)
	var/datum/amas_lost_machine/record = new(old_door, "airlock") // AMAS_LOST_AIRLOCK, defined after the tests compile
	qdel(old_door)
	TEST_ASSERT_EQUAL(record.kit_type(), /obj/item/electronics/airlock, "A lost airlock's kit is not airlock electronics.")
	TEST_ASSERT(!record.wall_mounted(), "A lost airlock waits for a wall to hang on.")
	var/obj/machinery/door/airlock/built = record.build(null, null)
	TEST_ASSERT(istype(built, /obj/machinery/door/airlock/engineering), "The rebuild did not make an engineering airlock: [built ? built.type : "nothing"].")
	TEST_ASSERT_EQUAL(built.name, "Supermatter Chamber", "The rebuilt airlock lost its name.")
	TEST_ASSERT(ACCESS_ENGINEERING in built.req_access, "The rebuilt airlock lost its access.")
	qdel(built)

/// A shutter lost in a blast goes back on the same id, so its button works it again (Aeri, Jan 1)
/datum/unit_test/amas_rebuild_shutter

/datum/unit_test/amas_rebuild_shutter/Run()
	var/turf/spot = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	var/obj/machinery/door/poddoor/shutters/old_shutter = allocate(/obj/machinery/door/poddoor/shutters, spot)
	old_shutter.id = "amas_test_shutter"
	var/datum/amas_lost_machine/record = new(old_shutter, "blast door") // AMAS_LOST_BLAST_DOOR, defined after the tests compile
	qdel(old_shutter)
	TEST_ASSERT_EQUAL(record.kit_type(), /obj/item/electronics/airlock, "A lost shutter's kit is not airlock electronics.")
	TEST_ASSERT(record.cost()[/datum/material/alloy/plasteel], "A lost shutter costs no plasteel.")
	var/obj/machinery/door/poddoor/built = record.build(null, null)
	TEST_ASSERT(istype(built, /obj/machinery/door/poddoor/shutters), "The rebuild did not make a shutter: [built ? built.type : "nothing"].")
	TEST_ASSERT_EQUAL(built.id, "amas_test_shutter", "The rebuilt shutter lost its link to its buttons.")
	qdel(built)
