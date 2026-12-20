/// The careful miner: a shaft miner automaton gets the mining brain and an accelerator, fights back only at what hits it, backs off and heads home early
/datum/unit_test/amas_careful_miner

/datum/unit_test/amas_careful_miner/Run()
	TEST_ASSERT_EQUAL(GLOB.amas.job_brains[/datum/job/shaft_miner], /datum/amas_brain/mining, "Shaft miners do not get the mining brain.")
	var/datum/amas_watchdog/materials/watchdog = SSamas.watchdogs[/datum/amas_watchdog/materials]
	TEST_ASSERT_EQUAL(watchdog.dispatch_automaton_brain, /datum/amas_brain/mining, "The materials watchdog sends no shaft miner automaton when there is no factory.")

	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, run_loc_floor_bottom_left, null, miner_job)
	brain.paused = TRUE // Driven by hand below
	TEST_ASSERT_NOTNULL(brain.get_ore_satchel(), "The shaft miner automaton has no ore satchel.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/gun/energy/recharge/kinetic_accelerator) in automaton.get_all_contents(), "The shaft miner automaton has no kinetic accelerator.")

	// Wildlife that leaves us alone is no threat. Crew never count as wildlife.
	var/mob/living/basic/mouse/critter = allocate(/mob/living/basic/mouse, locate(automaton.x + 1, automaton.y, automaton.z))
	critter.ai_controller?.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(amas_is_wildlife(critter), "A mouse did not count as wildlife.")
	TEST_ASSERT(!amas_is_wildlife(automaton), "A crew member counted as wildlife.")
	TEST_ASSERT(!brain.is_threat(critter), "Wildlife that never touched the miner counted as a threat.")
	TEST_ASSERT_NULL(brain.closest_threat(), "The miner saw a threat where there was none.")

	// Once it hits us, it is a threat and any dig in progress stops
	var/datum/amas_task/mining_trip/task = new(brain)
	TEST_ASSERT(task.can_keep_working(), "The miner would stop digging with nothing hitting it.")
	SEND_SIGNAL(automaton, COMSIG_ATOM_WAS_ATTACKED, critter, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT(brain.is_threat(critter), "Wildlife that hit the miner did not count as a threat.")
	TEST_ASSERT_EQUAL(brain.closest_threat(), critter, "The miner did not spot the creature that hit it.")
	TEST_ASSERT(!task.can_keep_working(), "A dig did not stop when the miner was hit.")

	// It backs off to a tile further from the threat
	var/turf/spot = brain.find_retreat_spot(critter)
	TEST_ASSERT_NOTNULL(spot, "The miner found nowhere to back off to.")
	TEST_ASSERT(get_dist(spot, critter) > get_dist(automaton, critter), "The miner's retreat spot was no further from the threat.")

	TEST_ASSERT(ISADVANCEDTOOLUSER(automaton), "The automaton frame cannot use tools or pull a trigger.")
	// And it shoots back with the accelerator in hand. It only charges once held, so charge it here instead of waiting.
	var/obj/item/gun/energy/recharge/kinetic_accelerator/gun = brain.get_kinetic_gun()
	TEST_ASSERT_NOTNULL(gun, "The miner could not take its kinetic accelerator in hand.")
	gun.cell.give(gun.cell.maxcharge)
	gun.recharge_newshot()
	// Skip its reaction time, which is rolled at random, so the shot goes off now. A paused unit holds its fire, so unpause it for the shot.
	brain.engaged_ref = WEAKREF(critter)
	brain.engaged_last_at = world.time
	brain.attack_ready_at = world.time
	brain.paused = FALSE
	var/fired = brain.shoot_at(critter)
	brain.paused = TRUE
	TEST_ASSERT(fired, "The miner did not fire its kinetic accelerator at the creature that hit it.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/gun/energy/recharge/kinetic_accelerator) in automaton.held_items, "The miner fired without the accelerator in hand.")

	// A careful miner heads home well before it is in real danger
	task.arrived_at = world.time
	TEST_ASSERT_NULL(task.get_return_reason(), "An unhurt miner wanted to head home: [task.get_return_reason()].")
	// Robotic limbs shrug off some of the damage, so keep hitting until it is below the line
	for(var/i in 1 to 10)
		if(automaton.health < automaton.maxHealth * AMAS_MINER_RETURN_HEALTH)
			break
		automaton.adjust_brute_loss(10)
	TEST_ASSERT_EQUAL(task.get_return_reason(), "damaged", "A hurt miner did not head home.")
	TEST_ASSERT_NULL(amas_storm_on_level(automaton.z), "The test level reported a storm.")
	qdel(task)

/// A miner caught on lavaland by an ash storm waits it out indoors at the outpost instead of ending the trip
/datum/unit_test/amas_miner_storm_shelter

/datum/unit_test/amas_miner_storm_shelter/Run()
	var/obj/docking_port/stationary/outpost = amas_find_dock("mining_away")
	if(isnull(outpost) || !is_mining_level(outpost.z) || isnull(amas_mining_shuttle()) || isnull(amas_find_dock("mining_home")))
		return // This map has no working lavaland run
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/turf/start = get_turf(outpost)
	var/mob/living/carbon/human/automaton = create_amas_automaton(start, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, start, null, miner_job)
	brain.paused = TRUE // Driven by hand below
	var/datum/weather/storm = amas_storm_on_level(outpost.z)
	var/datum/weather/made_storm
	if(isnull(storm))
		made_storm = SSweather.run_weather(/datum/weather/particle/ash_storm, outpost.z)
		storm = made_storm
	var/datum/amas_task/mining_trip/task = new(brain)
	task.line_checked = TRUE // The boulder line is its own test, and a lavaland with one would come first here
	TEST_ASSERT(task.pick_target(), "A miner on lavaland in a storm found nothing to do.")
	TEST_ASSERT_NULL(task.return_reason, "A storm sent the miner home: [task.return_reason].")
	TEST_ASSERT(task.sheltering, "The miner did not take cover from the storm.")
	TEST_ASSERT_NOTNULL(task.target, "The miner found no shelter at the outpost.")
	TEST_ASSERT(!(get_area(task.target) in storm.impacted_areas), "The miner's shelter is out in the storm.")
	// Once the storm is over it goes back to digging
	for(var/datum/weather/other as anything in SSweather.processing.Copy())
		if(outpost.z in other.impacted_z_levels)
			other.end()
	task.update_target()
	TEST_ASSERT(!task.sheltering, "The miner kept sheltering after the storm ended.")
	TEST_ASSERT_NOTNULL(task.dig_spot, "The miner found no rock to dig near the outpost once the storm ended.")
	qdel(task)

/// A miner spends the points its ore earns on accelerator modkits: damage, then cooldown, then range, until the accelerator is full
/datum/unit_test/amas_miner_upgrades

/datum/unit_test/amas_miner_upgrades/Run()
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, run_loc_floor_bottom_left, null, miner_job)
	brain.paused = TRUE // Driven by hand below
	var/obj/item/gun/energy/recharge/kinetic_accelerator/gun = brain.get_kinetic_gun()
	TEST_ASSERT_NOTNULL(gun, "The miner has no kinetic accelerator to upgrade.")
	var/obj/machinery/computer/order_console/mining/console = allocate(/obj/machinery/computer/order_console/mining, get_step(automaton, EAST))
	var/datum/amas_task/upgrade_kinetic_gun/task = new(brain)
	task.target = console

	TEST_ASSERT(!length(task.get_candidates()), "A miner with no points went shopping.")
	var/damage_cost = GLOB.amas.miner_modkits[/obj/item/borg/upgrade/modkit/damage]
	brain.mining_points = damage_cost + 10
	TEST_ASSERT(console in task.get_candidates(), "A miner with enough points did not look for the mining order console.")
	task.do_job(automaton)
	TEST_ASSERT_EQUAL(length(gun.modkits), 1, "The miner did not fit the modkit it bought.")
	TEST_ASSERT(istype(gun.modkits[1], /obj/item/borg/upgrade/modkit/damage), "The first modkit was not a damage increase.")
	TEST_ASSERT_EQUAL(brain.mining_points, 10, "Buying the modkit did not spend its price.")
	task.do_job(automaton)
	TEST_ASSERT_EQUAL(length(gun.modkits), 1, "The miner bought a modkit it could not pay for.")

	brain.mining_points = 100000
	task.do_job(automaton)
	task.do_job(automaton)
	TEST_ASSERT(locate(/obj/item/borg/upgrade/modkit/cooldown) in gun.modkits, "The miner never bought a cooldown decrease.")
	TEST_ASSERT(locate(/obj/item/borg/upgrade/modkit/range) in gun.modkits, "The miner never bought a range increase.")
	TEST_ASSERT_NULL(amas_next_modkit(gun), "The miner would keep buying modkits for a full accelerator.")
	var/kits = length(gun.modkits)
	task.do_job(automaton)
	TEST_ASSERT_EQUAL(length(gun.modkits), kits, "The miner fitted a modkit with no room for it.")
	qdel(task)

/// A miner that is hurt, or just came home from a trip that found nothing, does not set straight out again, so it never rides the shuttle up and down
/datum/unit_test/amas_miner_no_shuttle_loop

/datum/unit_test/amas_miner_no_shuttle_loop/Run()
	if(isnull(amas_mining_shuttle()) || isnull(amas_find_dock("mining_home")) || isnull(amas_find_dock("mining_away")))
		return // This map has no working lavaland run
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, run_loc_floor_bottom_left, null, miner_job)
	brain.paused = TRUE // Driven by hand below
	var/datum/amas_task/mining_trip/task = new(brain)
	brain.next_trip_at = world.time + AMAS_MINER_TRIP_COOLDOWN
	TEST_ASSERT(!task.pick_target(), "A miner set out again right after a trip that found nothing.")
	brain.next_trip_at = 0
	for(var/i in 1 to 10)
		if(automaton.health < automaton.maxHealth * AMAS_MINER_RETURN_HEALTH)
			break
		automaton.adjust_brute_loss(10)
	TEST_ASSERT(!task.pick_target(), "A hurt miner set out for lavaland, only to turn straight back.")
	qdel(task)
