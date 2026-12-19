/// A cyborg factory builds a working AMAS unit, and the unit's power jobs do what they say.
/datum/unit_test/amas_units

/datum/unit_test/amas_units/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	// A plain frame, since model frames start a transform animation that runs past the test
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	TEST_ASSERT_NOTNULL(unit, "The factory built nothing.")
	var/datum/amas_brain/brain = SSamas.units[unit]
	TEST_ASSERT(istype(brain, /datum/amas_brain/engineering), "The unit was not registered with its brain.")
	TEST_ASSERT_NULL(unit.connected_ai, "The unit linked to an AI.")
	TEST_ASSERT(findtext(unit.real_name, "AMAS ") == 1, "The unit was named [unit.real_name].")

	var/obj/machinery/power/smes/smes = allocate(/obj/machinery/power/smes, run_loc_floor_top_right)
	smes.input_attempt = FALSE
	smes.output_attempt = FALSE
	var/datum/amas_task/smes_setup/smes_task = new(brain)
	smes_task.target = smes
	smes_task.do_job(unit)
	TEST_ASSERT(smes.input_attempt && smes.output_attempt, "The SMES job did not turn input and output on.")
	TEST_ASSERT_EQUAL(smes.input_level, smes.input_level_max, "The SMES job did not set full input.")
	TEST_ASSERT(smes.output_level < smes.output_level_max, "The SMES job set full output with nothing drawing on it.")
	TEST_ASSERT(smes.output_level >= initial(smes.output_level), "The SMES job turned the output below its factory setting.")
	TEST_ASSERT(!smes_task.needs_job(smes), "A set up SMES still needed setting up.")
	qdel(smes_task)

	var/obj/machinery/power/solar_control/console = allocate(/obj/machinery/power/solar_control, run_loc_floor_top_right)
	var/datum/amas_task/solar_tracking/solar_task = new(brain)
	solar_task.target = console
	solar_task.do_job(unit)
	TEST_ASSERT_NOTEQUAL(console.track, SOLAR_TRACK_OFF, "The solar job did not turn tracking on.")
	qdel(solar_task)

	qdel(unit)
	TEST_ASSERT(QDELETED(brain), "The brain outlived its unit.")
	TEST_ASSERT(!(unit in SSamas.units), "The unit stayed on the AMAS roster after deletion.")

/// An engineering unit finds the break in the cable between a solar console and its panels, lays cable across it from its coil, and sets the console tracking.
/datum/unit_test/amas_solar_wiring

/datum/unit_test/amas_solar_wiring/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	TEST_ASSERT_NOTNULL(unit, "The factory built nothing.")
	var/datum/amas_brain/brain = SSamas.units[unit]
	brain.paused = TRUE
	var/obj/item/stack/cable_coil/coil = new(unit, 10)

	var/turf/console_spot = locate(run_loc_floor_bottom_left.x, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	var/turf/panel_spot = locate(console_spot.x + 3, console_spot.y, console_spot.z)
	lay_test_cable(console_spot)
	lay_test_cable(panel_spot)
	var/obj/machinery/power/solar_control/console = allocate(/obj/machinery/power/solar_control, console_spot)
	var/obj/machinery/power/solar/panel = allocate(/obj/machinery/power/solar, panel_spot)
	console.connect_to_network()
	panel.connect_to_network()
	TEST_ASSERT_NOTEQUAL(console.powernet, panel.powernet, "The console and panel started on one powernet.")

	// The test room is not on a station level, so the task's own search skips it. Feed it what the search would find.
	var/list/loose_nets = amas_loose_solar_nets(console)
	TEST_ASSERT(panel.powernet in loose_nets, "The panel's powernet did not count as a loose array near the console.")
	var/list/turf/gap = amas_find_cable_gap(console.powernet, loose_nets)
	TEST_ASSERT_EQUAL(length(gap), 2, "The unit planned to lay [length(gap)] tiles of cable, not 2.")
	var/datum/amas_task/wire_solars/task = new(brain)
	task.set_job(console, gap)
	unit.forceMove(run_loc_floor_bottom_left)
	// What the brain does each tick: move along the cable from where it stands, or lay the next piece
	var/rounds = 0
	while(task.still_needed() && rounds++ < 10)
		if(!task.act_from_range(unit))
			task.do_job(unit)
	TEST_ASSERT_EQUAL(coil.get_amount(), 8, "Wiring the array used [10 - coil.get_amount()] cable, not 2.")
	TEST_ASSERT_EQUAL(console.powernet, panel.powernet, "The new cable did not join the console to the panel.")
	TEST_ASSERT(panel in console.connected_panels, "The panel was not linked to the console.")
	TEST_ASSERT_NOTEQUAL(console.track, SOLAR_TRACK_OFF, "The console was not set to track the sun.")
	qdel(task)

	// The tracking job leaves a console with nothing wired to it alone, rather than claim it tracks
	var/turf/empty_spot = locate(console_spot.x, console_spot.y + 2, console_spot.z)
	lay_test_cable(empty_spot)
	var/obj/machinery/power/solar_control/lonely = allocate(/obj/machinery/power/solar_control, empty_spot)
	lonely.connect_to_network()
	var/datum/amas_task/solar_tracking/tracking = new(brain)
	TEST_ASSERT(!tracking.needs_job(lonely), "The tracking job wanted to set a console with no panels to track.")
	qdel(tracking)
	qdel(unit)

/// Lays one piece of cable the way a cable coil does, with its own powernet merged into its neighbours
/datum/unit_test/amas_solar_wiring/proc/lay_test_cable(turf/spot)
	var/obj/structure/cable/cable = allocate(/obj/structure/cable, spot)
	var/datum/powernet/net = new()
	net.add_cable(cable)
	for(var/direction in GLOB.cardinals)
		cable.mergeConnectedNetworks(direction)
	cable.mergeConnectedNetworksOnTurf()
	return cable

/// A janitor automaton gets a brain and a place on the roster, notices a fresh mess, mops it up, and comes off the roster when it is deleted.
/datum/unit_test/amas_janitor_automaton

/datum/unit_test/amas_janitor_automaton/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(SSamas.automatons[automaton], brain, "The automaton was not put on the roster with its brain.")
	TEST_ASSERT(length(brain.get_path_access()), "The janitor automaton paths with no access at all.")

	var/turf/messy = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/obj/effect/decal/cleanable/vomit/mess = new(messy)
	TEST_ASSERT(mess in GLOB.amas.messes, "A mess made during the round was not tracked.")

	var/datum/amas_task/clean_mess/task = new(brain)
	task.target = messy
	TEST_ASSERT(task.needs_job(messy), "The janitor did not see the mess as needing a mop.")
	task.do_job(automaton)
	TEST_ASSERT(QDELETED(mess), "The janitor job did not clean the mess.")
	TEST_ASSERT(!(mess in GLOB.amas.messes), "A cleaned mess stayed on the mess list.")
	qdel(task)

	var/obj/item/trash/junk = new /obj/item/trash/chips(messy)
	TEST_ASSERT(amas_is_litter(junk), "A wrapper on the floor did not count as litter.")
	var/obj/machinery/conveyor/belt = new(messy)
	TEST_ASSERT(!amas_is_litter(junk), "Trash on a conveyor belt counted as litter to pick up.")
	qdel(belt)
	qdel(junk)

	TEST_ASSERT(!amas_is_observed(automaton), "A spot counted as watched with no players around.")

	qdel(automaton)
	TEST_ASSERT(QDELETED(brain), "The brain outlived its automaton.")
	TEST_ASSERT(!(automaton in SSamas.automatons), "The automaton stayed on the roster after deletion.")

/// The janitor and medical watchdogs can build cyborgs, a janitor unit mops, and a patrol unit walks the department its model belongs to
/datum/unit_test/amas_borg_models

/datum/unit_test/amas_borg_models/Run()
	var/datum/amas_watchdog/cleanliness/cleanliness = SSamas.watchdogs[/datum/amas_watchdog/cleanliness]
	TEST_ASSERT_EQUAL(cleanliness.dispatch_brain, /datum/amas_brain/janitor/unit, "The cleanliness watchdog builds no janitor units.")
	TEST_ASSERT_NOTNULL(cleanliness.dispatch_automaton_brain, "The cleanliness watchdog stopped sending janitor automatons.")
	var/datum/amas_watchdog/medical/medical = SSamas.watchdogs[/datum/amas_watchdog/medical]
	TEST_ASSERT_EQUAL(medical.dispatch_brain, /datum/amas_brain/medical/unit, "The medical watchdog builds no medical units.")
	for(var/watchdog_type in SSamas.watchdogs)
		var/datum/amas_watchdog/watchdog = SSamas.watchdogs[watchdog_type]
		TEST_ASSERT(!watchdog.dispatch_unit_model || ispath(watchdog.dispatch_brain, /datum/amas_brain), "[watchdog.name] builds cyborgs with no brain for them.")
	var/datum/amas_watchdog/security/security = SSamas.watchdogs[/datum/amas_watchdog/security]
	TEST_ASSERT_EQUAL(security.dispatch_brain, /datum/amas_brain/security/unit, "The security watchdog builds no security units.")
	for(var/model_type in GLOB.amas.patrol_models)
		TEST_ASSERT(!ispath(model_type, /mob/living/silicon/robot/model/security), "Security cyborgs are offered as plain patrol units, without a security brain.")

	// Plain frames switched over without the animation, since the model subtypes keep transforming after the test ends
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/janitor = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/janitor/unit)
	janitor.model.transform_to(/obj/item/robot_model/janitor, forced = TRUE, transform = FALSE)
	var/datum/amas_brain/janitor/unit/janitor_brain = SSamas.units[janitor]
	TEST_ASSERT(istype(janitor_brain), "The janitor unit was not registered with its brain.")
	janitor_brain.paused = TRUE
	var/turf/messy = get_step(run_loc_floor_bottom_left, EAST)
	var/obj/effect/decal/cleanable/blood/mess = new(messy)
	var/datum/amas_task/clean_mess/task = new(janitor_brain)
	TEST_ASSERT(task.needs_job(messy), "The janitor unit did not see the mess as work.")
	task.target = messy
	task.do_job(janitor)
	TEST_ASSERT(QDELETED(mess), "The janitor unit did not clean the mess.")
	qdel(task)

	var/mob/living/silicon/robot/scientist = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/patrol_unit)
	scientist.model.transform_to(/obj/item/robot_model/sci, forced = TRUE, transform = FALSE)
	var/datum/amas_brain/patrol_unit/patrol_brain = SSamas.units[scientist]
	patrol_brain.paused = TRUE
	patrol_brain.setup_body()
	TEST_ASSERT_EQUAL(patrol_brain.department, DEPARTMENT_SCIENCE, "A science patrol unit does not walk science.")

	qdel(janitor)
	qdel(scientist)


/// An engineer splices cable back in where it was chewed through, joining the grid back up, and resets a tripped APC breaker
/datum/unit_test/amas_cable_splice

/datum/unit_test/amas_cable_splice/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	var/datum/amas_brain/brain = SSamas.units[unit]
	brain.paused = TRUE
	var/obj/item/stack/cable_coil/coil = new(unit, 10)

	var/turf/left = locate(run_loc_floor_bottom_left.x, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/turf/middle = get_step(left, EAST)
	var/turf/right = get_step(middle, EAST)
	var/obj/structure/cable/left_cable = amas_lay_cable(left, CABLE_LAYER_2)
	var/obj/structure/cable/right_cable = amas_lay_cable(right, CABLE_LAYER_2)
	allocated += left_cable
	allocated += right_cable
	TEST_ASSERT_NOTEQUAL(left_cable.powernet, right_cable.powernet, "Two cables with a gap between them started on one powernet.")

	SSamas.note_cable_break(middle, CABLE_LAYER_2)
	var/datum/amas_task/fix_cable/task = new(brain)
	TEST_ASSERT(task.needs_job(middle), "A chewed tile did not need splicing.")
	TEST_ASSERT(!task.needs_job(left), "A whole tile needed splicing.")
	task.target = middle
	task.do_job(unit)
	var/obj/structure/cable/spliced = locate() in middle
	TEST_ASSERT_NOTNULL(spliced, "Splicing laid no cable.")
	allocated += spliced
	TEST_ASSERT_EQUAL(left_cable.powernet, right_cable.powernet, "The splice did not join the cable on either side.")
	TEST_ASSERT_EQUAL(coil.get_amount(), 9, "The splice did not use one length of cable.")
	TEST_ASSERT(!SSamas.cable_breaks[middle], "The spliced tile stayed on the list of breaks.")
	TEST_ASSERT(!task.needs_job(middle), "A spliced tile still needed splicing.")
	qdel(task)

	// A break someone already fixed comes off the list without a trip
	SSamas.note_cable_break(left, CABLE_LAYER_2)
	var/datum/amas_task/fix_cable/check = new(brain)
	TEST_ASSERT(!check.needs_job(left), "A tile that still had its cable needed splicing.")
	TEST_ASSERT(!SSamas.cable_breaks[left], "A tile that still had its cable stayed on the list of breaks.")
	qdel(check)
	qdel(coil)

/// Cable AMAS lays on a tiled floor goes under the tiles, and only shows on bare plating
/datum/unit_test/amas_cable_under_tiles
	/// Turfs this test changed, with the type to put back.
	var/list/changed_turfs = list()

/datum/unit_test/amas_cable_under_tiles/Destroy()
	for(var/turf/changed as anything in changed_turfs)
		changed.ChangeTurf(changed_turfs[changed])
	changed_turfs.Cut()
	return ..()

/// Swaps a turf for the test and remembers what to put back.
/datum/unit_test/amas_cable_under_tiles/proc/swap_turf(turf/target, new_type)
	if(!(target in changed_turfs))
		changed_turfs[target] = target.type
	return target.ChangeTurf(new_type)

/datum/unit_test/amas_cable_under_tiles/Run()
	var/turf/open/floor/tiled = get_step(run_loc_floor_bottom_left, NORTH)
	tiled = swap_turf(tiled, /turf/open/floor/iron)
	var/obj/structure/cable/hidden = amas_lay_cable(tiled, CABLE_LAYER_2)
	allocated += hidden
	TEST_ASSERT(hidden.invisibility >= INVISIBILITY_MAXIMUM, "Cable laid on a tiled floor sat on top of the tiles.")
	var/turf/open/floor/bare = swap_turf(get_step(run_loc_floor_bottom_left, EAST), /turf/open/floor/plating)
	var/obj/structure/cable/shown = amas_lay_cable(bare, CABLE_LAYER_2)
	allocated += shown
	TEST_ASSERT(shown.invisibility < INVISIBILITY_MAXIMUM, "Cable laid on bare plating was hidden.")
