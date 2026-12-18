/// AMAS engineers order the supermatter, set it up for a nitrogen start, start it only once the chamber is safe, and shut it off when it runs hot
/datum/unit_test/amas_engine
	priority = TEST_LONGER

/datum/unit_test/amas_engine/Destroy()
	GLOB.amas_engine_waits_for_solars = TRUE
	return ..()

/datum/unit_test/amas_engine/Run()
	var/obj/machinery/engine_choice/beacon = locate() in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice)
	if(isnull(beacon))
		TEST_NOTICE(src, "This map has no engine choice beacon, so there is no supermatter to start.")
		return
	var/turf/center = get_turf(beacon)

	// An engineering unit standing in the engine room
	var/turf/open/floor/start_spot
	for(var/turf/open/floor/spot in RANGE_TURFS(6, center))
		if(!spot.is_blocked_turf() && amas_in_engine(spot) && get_area(spot) != get_area(center))
			start_spot = spot
			break
	TEST_ASSERT_NOTNULL(start_spot, "There is no free floor in the engine room.")
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(start_spot, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, start_spot, null, engineer_job)
	brain.paused = TRUE
	brain.setup_body()
	TEST_ASSERT(amas_may_run_engine(), "AMAS thinks engineering has players in a unit test.")

	// Ordering the crystal at the beacon
	var/datum/amas_task/choose_engine/order = new(brain)
	order.target = beacon
	order.start_job(engineer)
	order.do_job(engineer)
	TEST_ASSERT(beacon.deployment_timer_id, "The engine order did not start the beacon's countdown.")
	TEST_ASSERT(!order.needs_job(beacon), "The beacon still wanted an order while counting down.")
	qdel(order)
	deltimer(beacon.deployment_timer_id)
	beacon.deployment_timer_id = null
	beacon.do_deploy(center, "Supermatter Crystal")
	var/obj/machinery/power/supermatter_crystal/crystal = locate() in center
	TEST_ASSERT_NOTNULL(crystal, "The beacon did not deploy a supermatter crystal.")
	TEST_ASSERT_EQUAL(GLOB.main_supermatter_engine, crystal, "The deployed crystal is not the main engine.")

	// Setting it up, step by step, until all that is left is waiting for the chamber
	var/datum/amas_task/start_engine/setup = new(brain)
	TEST_ASSERT(setup.pick_target(), "The engineer found nothing to do on a fresh supermatter.")
	var/list/steps_seen = list()
	for(var/i in 1 to 120)
		if(!setup.still_needed())
			break
		steps_seen[setup.step] = TRUE
		stand_next_to(engineer, setup.target)
		setup.start_job(engineer)
		setup.do_job(engineer)
		SSair.process_rebuilds()
	TEST_ASSERT(!setup.still_needed(), "The engine setup never finished. Last step: [setup.step].")
	TEST_ASSERT(steps_seen["canister"], "No nitrogen canister was connected.")
	TEST_ASSERT(steps_seen["swap"], "No loop pump was swapped for a valve.")
	TEST_ASSERT(steps_seen["weld"], "No emitter was welded down.")
	TEST_ASSERT(!length(amas_chamber_air_to_set(get_area(crystal))), "The chamber vents and scrubbers were not set up the way engineers run them.")
	var/area/chamber = get_area(crystal)
	for(var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber as anything in chamber.air_scrubbers)
		TEST_ASSERT_EQUAL(scrubber.scrubbing, ATMOS_DIRECTION_SIPHONING, "A chamber scrubber is not siphoning.")
		TEST_ASSERT(scrubber.widenet, "A chamber scrubber is not on extended range.")
	for(var/obj/machinery/atmospherics/components/trinary/filter/loop_filter in range(AMAS_ENGINE_RANGE, crystal))
		if(amas_in_engine(loop_filter))
			TEST_ASSERT(loop_filter.on && loop_filter.transfer_rate >= MAX_TRANSFER_RATE, "[loop_filter] is not on at full rate.")

	// Loop pumps became open digital valves, feed pumps volume pumps at full rate, and station air stays out
	var/list/devices = list()
	for(var/obj/machinery/atmospherics/components/binary/device in range(AMAS_ENGINE_RANGE, crystal))
		if(amas_in_engine(device))
			devices[device.name] = device
	for(var/loop_name in list("Gas to Chamber", "Chamber to Cooling", "Gas to Cooling", "Cooling to Filters"))
		var/obj/machinery/atmospherics/components/binary/device = devices[loop_name]
		if(isnull(device))
			continue
		TEST_ASSERT(istype(device, /obj/machinery/atmospherics/components/binary/valve/digital), "[loop_name] is still \a [device.type], not a digital valve.")
		TEST_ASSERT(device.on, "[loop_name] was swapped for a valve that is closed.")
	for(var/station_name in list("Atmos to Loop", "Port Mix to Engine"))
		var/obj/machinery/atmospherics/components/binary/pump/station_air = devices[station_name]
		if(istype(station_air))
			TEST_ASSERT(!station_air.on, "Station air was pumped into the engine loop through [station_name].")
		else if(!isnull(station_air))
			TEST_FAIL("[station_name] was swapped out, letting station air into the engine loop.")
	for(var/obj/machinery/atmospherics/components/binary/volume_pump/feed in range(AMAS_ENGINE_RANGE, crystal))
		if(amas_in_engine(feed) && feed.on)
			TEST_ASSERT(feed.transfer_rate >= MAX_TRANSFER_RATE, "[feed] runs below full rate.")
	TEST_ASSERT(length(devices), "The engine has no pumps or valves at all.")

	var/obj/machinery/power/emitter/emitter
	for(var/obj/machinery/power/emitter/aimed as anything in amas_aimed_emitters(crystal))
		if(aimed.welded)
			emitter = aimed
			break
	TEST_ASSERT_NOTNULL(emitter, "No emitter was set up aimed at the crystal.")
	TEST_ASSERT(emitter.welded, "The emitter on the crystal was not welded down.")
	TEST_ASSERT_NOTNULL(emitter.powernet, "The emitter on the crystal is not wired in.")

	// The chamber starts as air: not enough nitrogen to start on
	var/turf/open/crystal_turf = get_turf(crystal)
	var/datum/gas_mixture/chamber_air = crystal_turf.return_air()
	chamber_air.moles.Cut()
	chamber_air.assert_gases(/datum/gas/nitrogen, /datum/gas/oxygen)
	chamber_air.moles[/datum/gas/nitrogen] = 60
	chamber_air.moles[/datum/gas/oxygen] = 40
	chamber_air.temperature = T20C
	TEST_ASSERT(!amas_engine_safe_to_start(crystal), "A chamber full of oxygen counted as safe to start.")
	TEST_ASSERT(!emitter.active, "The emitter went on before the chamber was safe.")

	// Once it is nitrogen, the engineer starts it
	chamber_air.moles[/datum/gas/nitrogen] = 120
	chamber_air.moles[/datum/gas/oxygen] = 0
	TEST_ASSERT(amas_engine_safe_to_start(crystal), "A cool nitrogen chamber did not count as safe to start.")
	// Unwired solars would hold the start back, as they should. This test is about the engine.
	GLOB.amas_engine_waits_for_solars = FALSE
	TEST_ASSERT(setup.still_needed(), "The engineer did not go back to start a safe engine.")
	TEST_ASSERT_EQUAL(setup.target, emitter, "The engineer went to start something other than the emitter.")
	stand_next_to(engineer, emitter)
	setup.start_job(engineer)
	setup.do_job(engineer)
	TEST_ASSERT(emitter.active, "The engineer did not turn the emitter on.")
	TEST_ASSERT_EQUAL(SSamas.engine_ref?.resolve(), crystal, "AMAS is not watching the crystal it started.")
	TEST_ASSERT(!setup.may_add_emitter(1), "AMAS would add a second emitter straight after the first, before the engine settled.")

	// A loose box reflector gets set down off the straight lines, turned onto the crystal, and an emitter feeding it hits the crystal
	var/list/aimed = amas_aimed_emitters(crystal)
	var/obj/structure/reflector/box/box = allocate(/obj/structure/reflector/box, start_spot)
	box.finished = TRUE
	var/turf/mirror_spot = amas_reflector_placement(crystal, aimed, box)
	TEST_ASSERT_NOTNULL(mirror_spot, "There was nowhere in the engine room to set a reflector down on an angle to the crystal.")
	var/turf/crystal_spot = get_turf(crystal)
	TEST_ASSERT(mirror_spot.x != crystal_spot.x && mirror_spot.y != crystal_spot.y, "A reflector was set down on a straight line the emitters use.")
	box.forceMove(mirror_spot)
	box.set_anchored(TRUE)
	var/list/bounced = amas_reflector_firing_spots(crystal, aimed)
	var/turf/feed
	var/list/plan
	for(var/turf/spot as anything in bounced)
		var/list/option = bounced[spot]
		if(option[2] == box)
			feed = spot
			plan = option
			break
	TEST_ASSERT_NOTNULL(feed, "No emitter spot feeds the reflector that was set down for it.")
	TEST_ASSERT_NOTNULL(plan[3], "A reflector pointing north counted as already turned onto the crystal.")
	box.set_angle(plan[3])
	var/obj/machinery/power/emitter/bounced_emitter = allocate(/obj/machinery/power/emitter, feed)
	bounced_emitter.setDir(plan[1])
	TEST_ASSERT(amas_beam_reaches(bounced_emitter, crystal), "An emitter feeding the reflector at [plan[3]] degrees does not hit the crystal.")
	qdel(bounced_emitter)
	qdel(box)
	qdel(setup)

	// It runs hot, and AMAS shuts it off and raises a power alarm
	crystal.damage = 5
	SSamas.watch_engine()
	TEST_ASSERT(!emitter.active, "AMAS left the emitter on with the crystal taking damage.")
	TEST_ASSERT_EQUAL(SSamas.engine_trips, 1, "The shutdown was not counted.")
	TEST_ASSERT_NOTNULL(SSamas.engine_alarm, "No power alarm went up when AMAS shut the engine off.")
	TEST_ASSERT(!SSamas.engine_may_start(crystal), "AMAS may start the engine again straight after shutting it off.")

	// Leave the station as we found it, minus the beacon
	SSamas.engine_trips = 0
	SSamas.engine_tripped_at = 0
	SSamas.engine_ref = null
	SSamas.engine_ramped_at = 0
	QDEL_NULL(SSamas.engine_alarm)
	emitter.active = FALSE
	qdel(crystal)

/// Puts the engineer on a free tile next to something, bringing along whatever it is dragging
/datum/unit_test/amas_engine/proc/stand_next_to(mob/living/engineer, atom/thing)
	var/atom/movable/pulled = engineer.pulling
	var/turf/thing_turf = get_turf(thing)
	for(var/turf/open/floor/spot in orange(1, thing_turf))
		if(spot.is_blocked_turf(exclude_mobs = TRUE))
			continue
		engineer.forceMove(spot)
		break
	if(isnull(pulled))
		return
	for(var/turf/open/floor/spot in orange(1, engineer))
		if(spot != thing_turf && !spot.is_blocked_turf(exclude_mobs = TRUE))
			pulled.forceMove(spot)
			break
	if(engineer.pulling != pulled)
		engineer.start_pulling(pulled)

