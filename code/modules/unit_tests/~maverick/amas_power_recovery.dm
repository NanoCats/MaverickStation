/// Engineers build generation once it falls short of demand for a few minutes, or at once when the supermatter is gone, and stand down once it covers demand
/datum/unit_test/amas_power_recovery_trigger

/datum/unit_test/amas_power_recovery_trigger/Run()
	var/old_recovery = SSamas.power_recovery
	var/old_saw = SSamas.saw_supermatter
	var/old_handled = SSamas.engine_loss_handled
	var/old_check = SSamas.next_power_order_check
	var/old_share = SSamas.grid_apc_share
	SSamas.grid_apc_share = 1
	SSamas.power_recovery = FALSE
	SSamas.saw_supermatter = FALSE
	SSamas.engine_loss_handled = FALSE
	SSamas.power_short_since = 0
	SSamas.power_met_since = 0
	// No orders from the test: there is no cargo to answer them
	SSamas.next_power_order_check = INFINITY

	// Short for a moment with the engine running: not yet
	SSamas.judge_power(100 KILO WATTS, 200 KILO WATTS, TRUE)
	TEST_ASSERT(!SSamas.power_recovery, "Engineers started building generation the moment generation dipped.")
	// Short for four minutes, engine or no engine: keeping the power on comes first
	SSamas.power_short_since = world.time - 4 MINUTES
	SSamas.judge_power(100 KILO WATTS, 200 KILO WATTS, TRUE)
	TEST_ASSERT(SSamas.power_recovery, "Engineers did not build generation after four minutes short of demand.")
	SSamas.power_recovery = FALSE
	SSamas.power_short_since = 0
	SSamas.power_recovery_ended_at = -INFINITY

	// The engine is gone and the station draws more than it makes: straight away
	SSamas.judge_power(100 KILO WATTS, 200 KILO WATTS, FALSE)
	TEST_ASSERT(SSamas.power_recovery, "Engineers did not start building generation with the supermatter gone and demand above generation.")

	// Generation covers demand, but not for long enough yet
	SSamas.judge_power(250 KILO WATTS, 200 KILO WATTS, FALSE)
	TEST_ASSERT(SSamas.power_recovery, "Engineers stood down the moment generation covered demand.")
	// Covering it with headroom for six minutes: stand down
	SSamas.power_met_since = world.time - 6 MINUTES
	SSamas.judge_power(250 KILO WATTS, 200 KILO WATTS, FALSE)
	TEST_ASSERT(!SSamas.power_recovery, "Engineers kept building generation after it covered demand for six minutes.")

	// The same lost engine does not start a second recovery on its own
	SSamas.judge_power(100 KILO WATTS, 200 KILO WATTS, FALSE)
	TEST_ASSERT(!SSamas.power_recovery, "One lost supermatter started a second recovery straight after the first.")

	// The average evens out a storm gust
	var/list/old_readings = SSamas.generation_readings
	SSamas.generation_readings = list(list(world.time - 1 MINUTES, 100 KILO WATTS), list(world.time - 30 SECONDS, 100 KILO WATTS))
	var/average = SSamas.average_generation(400 KILO WATTS)
	TEST_ASSERT_EQUAL(average, 200 KILO WATTS, "Engineers did not average generation over recent readings.")
	SSamas.generation_readings = old_readings

	SSamas.power_recovery = old_recovery
	SSamas.saw_supermatter = old_saw
	SSamas.engine_loss_handled = old_handled
	SSamas.next_power_order_check = old_check
	SSamas.grid_apc_share = old_share
	SSamas.power_short_since = 0
	SSamas.power_met_since = 0
	SSamas.power_recovery_ended_at = -INFINITY

/**
 * An engineering unit fits plasma glass to a solar panel and pays the silo for it, then builds a new panel beside the
 * array's walkway, and never builds over lattice or next to a door.
 */
/datum/unit_test/amas_solar_building

/datum/unit_test/amas_solar_building/Run()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	var/made_silo = FALSE
	if(isnull(silo))
		silo = allocate(/obj/machinery/ore_silo, run_loc_floor_top_right)
		GLOB.ore_silo_default = silo
		made_silo = TRUE
	var/datum/material/plasma = SSmaterials.get_material(/datum/material/plasma)
	var/datum/material/glass = SSmaterials.get_material(/datum/material/glass)
	var/datum/material/iron = SSmaterials.get_material(/datum/material/iron)
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 10, plasma)
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 60, glass)
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 60, iron)

	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	var/datum/amas_brain/brain = SSamas.units[unit]
	brain.paused = TRUE

	// A console, a walkway with the array's cable on it, and one panel: the smallest array there is
	var/turf/console_spot = locate(run_loc_floor_bottom_left.x, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/turf/walkway = get_step(console_spot, EAST)
	var/turf/panel_spot = get_step(walkway, EAST)
	for(var/turf/spot as anything in list(console_spot, walkway, panel_spot))
		amas_lay_cable(spot, CABLE_LAYER_2)
	var/obj/machinery/power/solar_control/console = allocate(/obj/machinery/power/solar_control, console_spot)
	var/obj/machinery/power/solar/panel = allocate(/obj/machinery/power/solar, panel_spot)
	console.connect_to_network()
	panel.connect_to_network()
	console.search_for_connected()
	TEST_ASSERT(panel in console.connected_panels, "The test panel was not linked to its console.")
	TEST_ASSERT(walkway in amas_solar_spine(console.powernet, walkway.z), "The cabled floor between console and panel did not count as the array's walkway.")

	var/datum/amas_task/array_trip/upgrade_solars/upgrade = new(brain)
	var/list/found = upgrade.next_work(console, walkway)
	TEST_ASSERT_NOTNULL(found, "The unit found no panel to fit better glass to.")
	TEST_ASSERT_EQUAL(found?[1], panel, "The unit picked something other than the panel to upgrade.")
	var/turf/stand = found?[2]
	TEST_ASSERT(stand && get_dist(stand, panel) == 1 && amas_solar_walkway(stand), "The unit would not stand on a walkway beside the panel.")
	unit.forceMove(stand)
	var/plasma_before = silo.materials.get_material_amount(plasma)
	var/glass_before = silo.materials.get_material_amount(glass)
	upgrade.target = panel
	upgrade.work = panel
	upgrade.do_job(unit)
	TEST_ASSERT(panel.power_tier >= 3, "The panel got tier [panel.power_tier] glass with plasma to spare in the silo.")
	TEST_ASSERT_EQUAL(plasma_before - silo.materials.get_material_amount(plasma), SHEET_MATERIAL_AMOUNT, "Fitting the glass did not cost one sheet of plasma.")
	TEST_ASSERT_EQUAL(glass_before, silo.materials.get_material_amount(glass), "The old glass did not go back to the silo to cover the new glass's.")
	TEST_ASSERT(panel in console.connected_panels, "The upgraded panel fell off its console.")
	TEST_ASSERT_EQUAL(console.total_capacity, 2500 * panel.power_tier, "The console's capacity did not count the new glass.")
	qdel(upgrade)

	// A new panel goes on a free tile beside the walkway
	var/list/site = amas_solar_build_site(console.powernet, console, walkway.z, walkway)
	TEST_ASSERT_NOTNULL(site, "The unit found nowhere beside the walkway for a new panel.")
	TEST_ASSERT_EQUAL(site?[3], "panel", "The first thing to build was not a panel.")
	TEST_ASSERT_EQUAL(site?[2], walkway, "The unit would not stand on the array's walkway to build.")
	var/turf/new_spot = site[1]
	var/datum/amas_task/array_trip/expand_solars/expand = new(brain)
	expand.site_ref = WEAKREF(console)
	expand.kind = "panel"
	expand.work = new_spot
	expand.target = new_spot
	var/iron_before = silo.materials.get_material_amount(iron)
	var/rounds = 0
	while(isnull(locate(/obj/machinery/power/solar) in new_spot) && rounds++ < 5)
		expand.target = new_spot
		expand.do_job(unit)
	var/obj/machinery/power/solar/new_panel = locate() in new_spot
	TEST_ASSERT_NOTNULL(new_panel, "No panel was built after [rounds] rounds of work.")
	TEST_ASSERT(new_panel in console.connected_panels, "The new panel was not linked to the console.")
	TEST_ASSERT(new_panel.power_tier >= 3, "The new panel got tier [new_panel.power_tier] glass with plasma to spare.")
	TEST_ASSERT(iron_before - silo.materials.get_material_amount(iron) >= amas_solar_frame_cost()[/datum/material/iron], "The new panel's frame did not cost the silo its iron.")
	var/list/added = SSamas.solar_added(console)
	TEST_ASSERT_EQUAL(added[1], 1, "The new panel was not counted against the array.")
	qdel(expand)

	// Nothing goes over lattice, which is someone's way out to the array, or next to a door
	var/turf/lattice_spot = locate(panel_spot.x + 1, panel_spot.y - 1, panel_spot.z)
	var/obj/structure/lattice/lattice = allocate(/obj/structure/lattice, lattice_spot)
	TEST_ASSERT(!amas_solar_free_spot(lattice_spot, console.powernet, console), "A tile with lattice on it counted as free for a panel.")
	qdel(lattice)
	var/turf/door_side = locate(panel_spot.x + 1, panel_spot.y + 1, panel_spot.z)
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, locate(door_side.x + 1, door_side.y, door_side.z))
	TEST_ASSERT(!amas_solar_free_spot(door_side, console.powernet, console), "A tile beside a door counted as free for a panel.")
	qdel(door)

	SSamas.solar_additions -= REF(console)
	qdel(new_panel)
	qdel(unit)
	if(made_silo)
		GLOB.ore_silo_default = null
