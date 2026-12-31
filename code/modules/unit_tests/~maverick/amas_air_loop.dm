/// Atmos finds the air loop's feed pumps by their pipes, turns one back on, and swaps it for a volume pump
/datum/unit_test/amas_air_loop
	priority = TEST_LONGER

/datum/unit_test/amas_air_loop/Run()
	var/list/feeds = amas_air_loop_feeds()
	if(!length(feeds))
		TEST_NOTICE(src, "No air mixer with feed pumps on this map.")
		return
	var/obj/machinery/atmospherics/components/binary/pump/pump
	for(var/obj/machinery/atmospherics/components/binary/pump/found in feeds)
		if(found.on)
			pump = found
			break
	if(isnull(pump))
		TEST_NOTICE(src, "No running pressure pump feeds the air mixer on this map.")
		return
	var/turf/spot = get_turf(pump)
	var/pump_name = pump.name
	var/pump_dir = pump.dir
	var/datum/amas_brain/atmospherics/atmos = amas_test_responder(spot, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += atmos.body
	var/datum/amas_task/keep_air_loop/loop = new(atmos)
	// Turned off by somebody: back on
	pump.set_on(FALSE)
	TEST_ASSERT_EQUAL(amas_loop_feed_need(pump), "on", "A feed pump that was running and got turned off was not noticed.")
	loop.target = pump
	loop.do_job(atmos.body)
	TEST_ASSERT(pump.on, "The feed pump did not go back on.")
	// Then swapped for a volume pump
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	TEST_ASSERT_EQUAL(amas_loop_feed_need(pump), "swap", "A pressure pump feeding the air mixer was not marked for a volume pump.")
	TEST_ASSERT(loop.needs_job(pump), "Atmos would not swap the feed pump.")
	loop.do_job(atmos.body)
	TEST_ASSERT(QDELETED(pump), "The pressure pump was not taken out.")
	TEST_ASSERT(SSamas.loop_swaps[spot], "Where the pump came out was not noted.")
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	loop.target = spot
	loop.do_job(atmos.body)
	var/obj/machinery/atmospherics/components/binary/volume_pump/fitted = locate() in spot
	TEST_ASSERT_NOTNULL(fitted, "No volume pump went in.")
	TEST_ASSERT_EQUAL(fitted.name, pump_name, "The volume pump did not keep the old pump's name.")
	TEST_ASSERT_EQUAL(fitted.dir, pump_dir, "The volume pump faces another way.")
	TEST_ASSERT(fitted.on, "The volume pump is not running.")
	while(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		SSair.process_rebuilds()
	TEST_ASSERT(fitted in amas_air_loop_feeds(), "The volume pump does not feed the air mixer.")
	TEST_ASSERT_NULL(amas_loop_feed_need(fitted), "Atmos would work the new volume pump again.")
	qdel(loop)
	SSamas.loop_swaps.Cut()
	SSamas.loop_swapped.Cut()
	SSamas.loop_feeds_seen.Cut()

/// With no oxygen miner mapped, the air loop wants one in the oxygen chamber, called in from outside its window
/datum/unit_test/amas_chamber_miner
	priority = TEST_LONGER

/datum/unit_test/amas_chamber_miner/Run()
	for(var/obj/machinery/atmospherics/miner/oxygen/miner as anything in SSmachines.get_machines_by_type(/obj/machinery/atmospherics/miner/oxygen))
		if(is_station_level(miner.z))
			TEST_NOTICE(src, "This map has an oxygen miner on the station.")
			return
	var/list/chamber = amas_oxygen_chamber()
	if(!length(chamber))
		TEST_NOTICE(src, "No oxygen chamber on this map.")
		return
	var/list/old_spots = SSamas.gas_miner_spots
	SSamas.gas_miner_spots = null
	TEST_ASSERT_EQUAL(amas_lost_gas_miner(), /obj/machinery/atmospherics/miner/oxygen, "The air loop did not want an oxygen miner.")
	var/turf/middle = chamber[1]
	var/datum/amas_brain/atmospherics/atmos
	// Out in atmospherics, a few tiles from the chamber, not in the pipe space beside it
	for(var/turf/open/floor/near in RANGE_TURFS(7, middle))
		if(get_dist(near, middle) < 5 || istype(near, /turf/open/floor/engine) || !istype(near.loc, /area/station/engineering/atmos) || near.is_blocked_turf())
			continue
		if(!can_see(near, middle, 7))
			continue
		atmos = amas_test_responder(near, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
		break
	if(isnull(atmos))
		SSamas.gas_miner_spots = old_spots
		TEST_NOTICE(src, "No floor near the oxygen chamber.")
		return
	allocated += atmos.body
	var/obj/item/summon_beacon/gas_miner/beacon = allocate(/obj/item/summon_beacon/gas_miner, atmos.body)
	var/datum/amas_task/plant_gas_miner/plant = new(atmos)
	TEST_ASSERT(plant.pick_target(), "Atmos had nowhere to call the oxygen miner down.")
	TEST_ASSERT(plant.pod_spot in chamber, "The miner was not headed for the oxygen chamber.")
	TEST_ASSERT(!istype(plant.target, /turf/open/floor/engine), "Atmos would walk into the sealed chamber.")
	qdel(plant)
	qdel(beacon)
	SSamas.gas_miner_spots = old_spots
	SSamas.gas_miner_chamber = FALSE

/// A blasted room's air alarm goes to Off while it leaks, Refill once sealed, and Filtering once full
/datum/unit_test/amas_alarm_modes
	priority = TEST_LONGER

/datum/unit_test/amas_alarm_modes/Run()
	// Rooms count as sealed at once here; amas_seal_settle tests the wait
	SSamas.seal_settle_time = 0
	var/turf/open/floor/middle = amas_test_hallway_patch()
	if(isnull(middle))
		TEST_NOTICE(src, "No clear station hallway on this map.")
		return
	var/area/room = get_area(middle)
	var/obj/machinery/airalarm/alarm
	for(var/obj/machinery/airalarm/found as anything in GLOB.air_alarms)
		if(get_area(found) == room && !(found.machine_stat & (NOPOWER|BROKEN)))
			alarm = found
			break
	if(isnull(alarm) || !length(room.air_vents))
		TEST_NOTICE(src, "The hallway has no working air alarm or vent.")
		return
	TEST_ASSERT(amas_room_meant_for_air(room), "A station hallway did not count as meant for air.")
	TEST_ASSERT_NULL(amas_alarm_mode_wanted(alarm), "A normal hallway wanted a new alarm mode.")
	var/turf/hole = get_step(middle, EAST)
	var/floor_type = hole.type
	hole.ChangeTurf(/turf/open/space)
	SSamas.sealed_room_cache.Cut()
	// Not a room any blast reached
	alarm.alarm_manager.send_alarm(ALARM_ATMOS)
	TEST_ASSERT_NULL(amas_alarm_mode_wanted(alarm), "AMAS would turn off the alarm in a room no blast reached.")
	alarm.alarm_manager.clear_alarm(ALARM_ATMOS)
	SSamas.cleanup_zones[hole] = 1
	SSamas.blasted_rooms_at = -1
	// Not until the Canary shows it
	TEST_ASSERT_NULL(amas_alarm_mode_wanted(alarm), "The alarm was changed before the Canary showed the leak.")
	alarm.alarm_manager.send_alarm(ALARM_ATMOS)
	TEST_ASSERT_EQUAL(amas_alarm_mode_wanted(alarm), /datum/air_alarm_mode/off, "A leaking room's alarm was not turned off.")
	var/datum/amas_brain/atmospherics/atmos = amas_test_responder(get_step(middle, WEST), /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += atmos.body
	var/datum/amas_task/set_room_alarm/setting = new(atmos)
	setting.target = alarm
	setting.do_job(atmos.body)
	TEST_ASSERT_EQUAL(alarm.selected_mode.type, /datum/air_alarm_mode/off, "The alarm did not go to Off.")
	// Sealed again, the air thin: Refill
	hole.ChangeTurf(floor_type)
	SSamas.sealed_room_cache.Cut()
	var/turf/open/alarm_spot = get_turf(alarm)
	alarm_spot.air.remove_ratio(0.5)
	if(!amas_room_vents_can_fill(room))
		TEST_NOTICE(src, "The hallway's vents have no air behind them.")
	else
		TEST_ASSERT_EQUAL(amas_alarm_mode_wanted(alarm), /datum/air_alarm_mode/refill, "A sealed room with thin air was not refilled.")
		setting.do_job(atmos.body)
		TEST_ASSERT_EQUAL(alarm.selected_mode.type, /datum/air_alarm_mode/refill, "The alarm did not go to Refill.")
		TEST_ASSERT(setting.still_needed(), "Atmos would leave Refill running with nobody watching.")
		// Full again: Filtering
		alarm_spot.air.assert_gases(/datum/gas/oxygen, /datum/gas/nitrogen)
		alarm_spot.air.moles[/datum/gas/oxygen] = MOLES_O2STANDARD
		alarm_spot.air.moles[/datum/gas/nitrogen] = MOLES_N2STANDARD
		alarm_spot.air.temperature = T20C
		TEST_ASSERT_EQUAL(amas_alarm_mode_wanted(alarm), /datum/air_alarm_mode/filtering, "A full room was left on Refill.")
		setting.do_job(atmos.body)
		TEST_ASSERT_EQUAL(alarm.selected_mode.type, /datum/air_alarm_mode/filtering, "The alarm did not go back to Filtering.")
	// A mode a player picked is theirs
	alarm.select_mode(atmos.body, /datum/air_alarm_mode/siphon)
	alarm_spot.air.remove_ratio(0.5)
	TEST_ASSERT_NULL(amas_alarm_mode_wanted(alarm), "AMAS would override a mode somebody else picked.")
	alarm.select_mode(atmos.body, /datum/air_alarm_mode/filtering)
	alarm.alarm_manager.clear_alarm(ALARM_ATMOS)
	SSamas.cleanup_zones -= hole
	SSamas.blasted_rooms_at = -1
	// Normal air again for the tests after this one
	alarm_spot.air.assert_gases(/datum/gas/oxygen, /datum/gas/nitrogen)
	alarm_spot.air.moles[/datum/gas/oxygen] = MOLES_O2STANDARD
	alarm_spot.air.moles[/datum/gas/nitrogen] = MOLES_N2STANDARD
	alarm_spot.air.temperature = T20C
	qdel(setting)
	SSamas.alarm_modes_set.Cut()

/// A room full of foul gas gets a portable scrubber, switched off and taken back once the air is clean
/datum/unit_test/amas_portable_scrubber
	priority = TEST_LONGER

/datum/unit_test/amas_portable_scrubber/Run()
	var/turf/open/floor/middle = amas_test_hallway_patch()
	if(isnull(middle))
		TEST_NOTICE(src, "No clear station hallway on this map.")
		return
	var/area/room = get_area(middle)
	var/turf/open/spot = amas_canister_spot(room)
	if(isnull(spot))
		TEST_NOTICE(src, "No spot for a scrubber in the hallway.")
		return
	TEST_ASSERT(!amas_room_needs_scrubber(room), "A room with clean air asked for a scrubber.")
	spot.air.assert_gas(/datum/gas/carbon_dioxide)
	spot.air.moles[/datum/gas/carbon_dioxide] = spot.air.total_moles() * 0.1
	TEST_ASSERT(amas_room_needs_scrubber(room), "A room full of carbon dioxide did not ask for a scrubber.")
	var/turf/home = get_step(middle, WEST)
	var/obj/machinery/portable_atmospherics/scrubber/scrubber = allocate(/obj/machinery/portable_atmospherics/scrubber, home)
	var/datum/amas_brain/atmospherics/atmos = amas_test_responder(get_step(home, SOUTH), /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += atmos.body
	var/datum/amas_task/deploy_scrubber/scrubbing = new(atmos)
	TEST_ASSERT(scrubbing.pick_target(), "Atmos did not go for a scrubber.")
	TEST_ASSERT_EQUAL(scrubbing.target, scrubber, "Atmos did not go for the nearest scrubber.")
	scrubbing.do_job(atmos.body)
	TEST_ASSERT_EQUAL(atmos.body.pulling, scrubber, "Atmos did not take the scrubber.")
	TEST_ASSERT(scrubbing.pick_target(), "Atmos did not plan where the scrubber goes.")
	TEST_ASSERT_EQUAL(scrubbing.target, spot, "Atmos did not head for the foul room.")
	scrubbing.do_job(atmos.body)
	TEST_ASSERT(scrubber.on, "The scrubber was not switched on.")
	TEST_ASSERT_EQUAL(get_turf(scrubber), spot, "The scrubber was not set down in the room.")
	// Clean again: off, and back home
	spot.air.moles[/datum/gas/carbon_dioxide] = 0
	spot.air.garbage_collect()
	scrubber.on = TRUE
	TEST_ASSERT(scrubbing.pick_target(), "Atmos did not come back for the scrubber.")
	TEST_ASSERT_EQUAL(scrubbing.target, scrubber, "Atmos went somewhere other than the scrubber.")
	scrubbing.do_job(atmos.body)
	TEST_ASSERT(!scrubber.on, "The scrubber was left running in clean air.")
	TEST_ASSERT(scrubbing.pick_target(), "Atmos did not plan to put the scrubber away.")
	TEST_ASSERT_EQUAL(scrubbing.target, home, "Atmos did not take the scrubber back where it came from.")
	scrubbing.do_job(atmos.body)
	TEST_ASSERT_EQUAL(get_turf(scrubber), home, "The scrubber did not go back.")
	TEST_ASSERT(!SSamas.scrubbers_out[scrubber], "The scrubber was still counted as out.")
	// A full one goes to a waste port, not to a room
	scrubber.return_air().assert_gas(/datum/gas/carbon_dioxide)
	scrubber.return_air().moles[/datum/gas/carbon_dioxide] = 5000
	TEST_ASSERT(amas_scrubber_full(scrubber), "A scrubber holding 5000 moles did not count as full.")
	TEST_ASSERT(!amas_spare_scrubber(scrubber), "A full scrubber was counted as ready for a room.")
	qdel(scrubbing)
	SSamas.scrubbers_out.Cut()

/// A room has to stay sealed for a while before atmos trusts it
/datum/unit_test/amas_seal_settle/Run()
	var/turf/open/floor/middle = amas_test_hallway_patch()
	if(isnull(middle))
		TEST_NOTICE(src, "No clear station hallway on this map.")
		return
	SSamas.seal_settle_time = AMAS_ROOM_SEAL_SETTLE
	SSamas.room_sealed_since.Cut()
	TEST_ASSERT(amas_room_sealed(middle), "The hallway is not sealed.")
	TEST_ASSERT(!amas_room_sealed_steady(middle), "A room seen sealed for the first time was trusted at once.")
	var/key = "[REF(middle.loc)]|[middle.z]"
	SSamas.room_sealed_since[key] = world.time - AMAS_ROOM_SEAL_SETTLE
	TEST_ASSERT(amas_room_sealed_steady(middle), "A room sealed long enough was not trusted.")
	var/turf/hole = get_step(middle, EAST)
	var/floor_type = hole.type
	hole.ChangeTurf(/turf/open/space)
	SSamas.sealed_room_cache.Cut()
	TEST_ASSERT(!amas_room_sealed_steady(middle), "An open room was trusted as sealed.")
	TEST_ASSERT_NULL(SSamas.room_sealed_since[key], "The room kept its sealed time after it opened.")
	hole.ChangeTurf(floor_type)
	SSamas.sealed_room_cache.Cut()
	SSamas.room_sealed_since.Cut()
