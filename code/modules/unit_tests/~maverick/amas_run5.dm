/// Mice are vermin, not a threat: nobody flees one or sends security after it, and a janitor stomps it and bins the remains. Pets are spared.
/datum/unit_test/amas_vermin

/datum/unit_test/amas_vermin/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent, locate(start.x + 3, start.y + 1, start.z))
	var/mob/living/basic/mouse/mouse = allocate(/mob/living/basic/mouse, locate(start.x + 1, start.y, start.z))
	mouse.ai_controller?.set_blackboard_key(BB_CURRENT_TARGET, victim)
	TEST_ASSERT(amas_is_vermin(mouse), "A mouse did not count as vermin.")
	TEST_ASSERT(!amas_is_dangerous_wildlife(mouse), "A mouse going for a crewman counted as dangerous wildlife.")
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, locate(start.x + 4, start.y, start.z))
	TEST_ASSERT(!amas_is_vermin(carp), "A carp counted as vermin.")

	var/datum/amas_brain/janitor/janitor = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	var/datum/amas_task/exterminate/task = new(janitor)
	ADD_TRAIT(mouse, TRAIT_TAMED, TRAIT_GENERIC)
	TEST_ASSERT(!task.needs_job(mouse), "The janitor went after a tamed mouse.")
	REMOVE_TRAIT(mouse, TRAIT_TAMED, TRAIT_GENERIC)
	task.target = mouse
	task.do_job(janitor.body)
	TEST_ASSERT(QDELETED(mouse) || mouse.stat == DEAD, "The janitor did not kill the mouse.")
	qdel(task)

/// Pathfinding treats a welded airlock as a wall, so nobody plans a route through one and gets stuck at it
/datum/unit_test/amas_welded_door_path

/datum/unit_test/amas_welded_door_path/Run()
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock/public, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/datum/can_pass_info/pass_info = new(null, list(ACCESS_MAINT_TUNNELS))
	TEST_ASSERT(door.CanAStarPass(EAST, pass_info), "An unlocked public airlock blocked pathing.")
	door.welded = TRUE
	TEST_ASSERT(!door.CanAStarPass(EAST, pass_info), "A welded airlock let a path through.")

/// Two janitors never work the same mess. The second takes the next one along.
/datum/unit_test/amas_target_claims

/datum/unit_test/amas_target_claims/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/janitor/first = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	var/datum/amas_brain/janitor/second = amas_test_responder(locate(start.x, start.y + 1, start.z), /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += list(first.body, second.body)
	var/turf/near = locate(start.x + 1, start.y, start.z)
	var/turf/far = locate(start.x + 3, start.y + 1, start.z)
	allocate(/obj/effect/decal/cleanable/vomit, near)
	var/datum/amas_task/clean_mess/first_task = new(first)
	TEST_ASSERT(first_task.pick_target(), "The first janitor found no mess.")
	first.current_task = first_task
	var/datum/amas_task/clean_mess/second_task = new(second)
	TEST_ASSERT(!second_task.pick_target() || second_task.target != first_task.target, "Both janitors took the same mess.")
	qdel(second_task)
	allocate(/obj/effect/decal/cleanable/vomit, far)
	second_task = new(second)
	TEST_ASSERT(second_task.pick_target(), "The second janitor ignored the free mess.")
	TEST_ASSERT_NOTEQUAL(second_task.target, first_task.target, "Both janitors took the same mess.")
	first.current_task = null
	qdel(first_task)
	qdel(second_task)

/// A unit has a HUD of its own, so ghosts can follow it between levels and see its modules, and it examines as a machine, not a sleeper
/datum/unit_test/amas_unit_presence

/datum/unit_test/amas_unit_presence/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	var/datum/amas_brain/brain = SSamas.units[unit]
	brain.paused = TRUE
	TEST_ASSERT_NOTNULL(unit.hud_used, "The unit has no HUD for an observer to see.")
	var/mob/living/carbon/human/onlooker = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, NORTH))
	var/examined = jointext(unit.examine(onlooker), "\n")
	TEST_ASSERT(findtext(examined, "control program"), "The unit's examine does not say a program drives it.")
	TEST_ASSERT(!findtext(examined, "stand-by"), "The unit still examines as being in stand-by.")
	var/list/stats = brain.orbit_stats()
	TEST_ASSERT(length(stats) >= 2, "The orbit card shows no charge and task for the unit.")
	qdel(unit)

	var/datum/amas_brain/automaton_brain = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += automaton_brain.body
	examined = jointext(automaton_brain.body.examine(onlooker), "\n")
	TEST_ASSERT(!findtext(examined, "totally catatonic"), "The automaton examines as catatonic.")
	TEST_ASSERT(findtext(examined, "control program"), "The automaton's examine does not say a program drives it.")

/// An officer with nothing going on puts its gun away instead of walking around with it drawn
/datum/unit_test/amas_holster

/datum/unit_test/amas_holster/Run()
	amas_test_reset_wanted()
	var/datum/amas_brain/security/officer = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/mob/living/carbon/human/body = officer.body
	var/obj/item/gun/energy/disabler/gun = new(body)
	body.drop_all_held_items()
	TEST_ASSERT(body.put_in_hands(gun), "The officer could not hold the gun.")
	officer.current_task = null
	TEST_ASSERT(officer.is_calm(), "An officer with nothing to do did not count as calm.")
	officer.holster_weapons()
	TEST_ASSERT(!(gun in body.held_items), "The calm officer kept its gun out.")
	TEST_ASSERT(gun in body.get_all_contents(), "The officer dropped its gun instead of putting it away.")

/**
 * On Delta, the solar arrays sit on bare lattice with no cable down their spines. An engineering unit lays rods and cable
 * until every row of an array is joined to its console, sets it tracking, and walks back inside.
 */
/datum/unit_test/amas_solar_delta

/datum/unit_test/amas_solar_delta/Run()
	var/obj/machinery/power/solar_control/console
	var/list/turf/first_gap
	for(var/obj/machinery/power/solar_control/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(!is_station_level(candidate.z) || isnull(candidate.powernet))
			continue
		var/list/turf/found = amas_find_cable_gap(candidate.powernet, amas_loose_solar_nets(candidate), eva = TRUE)
		if(length(found) && !isnull(amas_catwalk_approach(found[1])))
			console = candidate
			first_gap = found
			break
	if(isnull(console))
		TEST_NOTICE(src, "No solar array on this map needs wiring, so there is nothing to test.")
		return
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	var/datum/amas_brain/brain = SSamas.units[unit]
	brain.paused = TRUE
	new /obj/item/stack/cable_coil(unit, MAXCOIL * 3)
	new /obj/item/stack/rods(unit, 50)

	var/datum/amas_task/wire_solars/task = new(brain)
	task.set_job(console, first_gap)
	unit.forceMove(task.route[1])
	var/rounds = 0
	while(task.still_needed() && rounds++ < 1500)
		var/turf/next = length(task.route) ? task.target : (length(task.walk_back) ? task.walk_back[length(task.walk_back)] : null)
		var/obj/machinery/door/door = next && (locate(/obj/machinery/door) in next)
		if(door?.density)
			door.open()
			continue
		if(!task.act_from_range(unit))
			task.do_job(unit)
	TEST_ASSERT(!task.still_needed(), "The unit was still wiring after [rounds] steps.")
	TEST_ASSERT(!length(amas_loose_solar_nets(console)), "[length(amas_loose_solar_nets(console))] rows of the array at [get_area_name(console)] were left unwired.")
	console.search_for_connected()
	TEST_ASSERT(length(console.connected_panels) >= 10, "Only [length(console.connected_panels)] panels were linked to the console.")
	TEST_ASSERT_NOTNULL(console.connected_tracker, "The sun tracker was not linked to the console.")
	TEST_ASSERT_EQUAL(console.track, SOLAR_TRACK_AUTO, "The console was not set to track the sun automatically.")
	TEST_ASSERT(!isspaceturf(get_turf(unit)), "The unit was left out in space.")
	qdel(task)
	qdel(unit)
