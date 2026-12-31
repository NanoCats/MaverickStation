/// An air alarm and an APC a blast took are printed at a lathe, paid for by the silo, and built back where they hung, working
/datum/unit_test/amas_rebuild_wall_machines
	priority = TEST_LONGER

/datum/unit_test/amas_rebuild_wall_machines/Run()
	SSamas.note_blueprints()
	var/obj/machinery/airalarm/alarm
	var/obj/machinery/power/apc/apc
	for(var/obj/machinery/airalarm/candidate as anything in GLOB.air_alarms)
		var/area/room = get_area(candidate)
		if(!is_station_level(candidate.z) || !istype(room, /area/station/hallway) || QDELETED(room.apc))
			continue
		alarm = candidate
		apc = room.apc
		break
	if(isnull(alarm))
		TEST_NOTICE(src, "No station hallway with both an air alarm and an APC on this map.")
		return
	var/area/room = get_area(alarm)
	var/turf/alarm_spot = get_turf(alarm)
	var/turf/apc_spot = get_turf(apc)
	var/old_records = SSamas.blast_machines.Copy()
	SSamas.blast_machines.Cut()
	SSamas.note_blast_machines(alarm_spot)
	SSamas.note_blast_machines(apc_spot)
	TEST_ASSERT_EQUAL(length(SSamas.blast_machines), 2, "The air alarm and the APC were not both written down before the blast.")
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	TEST_ASSERT_NOTNULL(silo, "This map has no ore silo.")
	for(var/mat_type in list(/datum/material/iron, /datum/material/glass, /datum/material/gold, /datum/material/silver))
		silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 20, SSmaterials.get_material(mat_type))
	qdel(alarm)
	qdel(apc)
	TEST_ASSERT_EQUAL(length(SSamas.lost_machines()), 2, "The machines the blast took were not missed.")

	var/turf/open/floor/stand
	for(var/turf/open/floor/near in RANGE_TURFS(2, alarm_spot))
		if(!near.is_blocked_turf() && get_area(near) == room)
			stand = near
			break
	TEST_ASSERT_NOTNULL(stand, "No floor beside the air alarm to stand on.")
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
	var/obj/machinery/power/apc/new_apc = locate() in apc_spot
	TEST_ASSERT_NOTNULL(new_apc, "No APC hangs where the old one did.")
	TEST_ASSERT_EQUAL(new_apc.has_electronics, APC_ELECTRONICS_SECURED, "The rebuilt APC has no electronics.")
	TEST_ASSERT_NOTNULL(new_apc.cell, "The rebuilt APC has no cell.")
	TEST_ASSERT_NOTNULL(new_apc.terminal, "The rebuilt APC has no terminal.")
	TEST_ASSERT(new_apc.operating && new_apc.opened == APC_COVER_CLOSED && !(new_apc.machine_stat & MAINT), "The rebuilt APC is not closed up and running.")
	TEST_ASSERT_EQUAL(room.apc, new_apc, "The room does not know its rebuilt APC.")
	TEST_ASSERT_EQUAL(SSamas.machines_rebuilt["air alarm"], 1, "The rebuilt air alarm was not counted.")
	SSamas.blast_machines = old_records

/// A gas filter a blast took goes back from the pipe dispenser as it was: mirrored or not, on the same gas
/datum/unit_test/amas_rebuild_loop_filter
	priority = TEST_LONGER

/datum/unit_test/amas_rebuild_loop_filter/Run()
	var/obj/machinery/atmospherics/components/trinary/filter/old_filter
	for(var/obj/machinery/atmospherics/components/trinary/filter/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/trinary/filter))
		if(is_station_level(candidate.z) && istype(get_area(candidate), /area/station) && length(candidate.filter_type) && isfloorturf(candidate.loc))
			old_filter = candidate
			break
	if(isnull(old_filter))
		TEST_NOTICE(src, "No gas filter set to a gas on this station.")
		return
	var/turf/spot = get_turf(old_filter)
	var/filter_type = old_filter.type
	var/was_flipped = old_filter.flipped
	var/list/gases = old_filter.filter_type.Copy()
	var/old_dir = old_filter.dir
	SSamas.blast_pipes -= spot
	SSamas.note_blast_pipes(spot)
	qdel(old_filter)
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	var/list/missing = amas_missing_pipes(spot)
	TEST_ASSERT_EQUAL(length(missing), 1, "The lost filter was not missed.")
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(get_step(spot, NORTH), /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	TEST_ASSERT(amas_lay_pipe(spot, missing[1], engineer.body), "The filter would not go back on its tile.")
	var/obj/machinery/atmospherics/components/trinary/filter/new_filter = locate(filter_type) in spot
	TEST_ASSERT_NOTNULL(new_filter, "No filter of the same kind went back.")
	TEST_ASSERT_EQUAL(new_filter.flipped, was_flipped, "The filter went back mirrored the wrong way.")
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
	TEST_ASSERT_EQUAL(crate.req_access, list(ACCESS_ENGINEERING), "The shard's crate is not keyed to engineering.")
	var/obj/machinery/power/supermatter_crystal/shard/shard = locate() in crate
	TEST_ASSERT_NOTNULL(shard, "The crate holds no shard.")
	TEST_ASSERT_EQUAL(amas_replacement_shard(), shard, "The delivered shard was not found as the replacement.")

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
