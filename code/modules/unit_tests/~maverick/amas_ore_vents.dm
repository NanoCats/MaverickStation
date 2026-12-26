/**
 * Ore vents: the miners judge a vent's odds before they tap it, pick vents by what the silo lacks, ask the core for more
 * miners when that would make the odds good, and start the drill without the question a player is asked.
 */
/datum/unit_test/amas_ore_vents
	abstract_type = /datum/unit_test/amas_ore_vents

/datum/unit_test/amas_ore_vents/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/datum/unit_test/amas_ore_vents/proc/make_miner(dx, dy)
	var/datum/amas_brain/mining/miner = amas_test_responder(tile(dx, dy), /datum/job/shaft_miner, /datum/amas_brain/mining)
	allocated += miner.body
	miner.paused = TRUE
	return miner

/// More miners give better odds, a bigger vent gives worse, and a fresh miner from the core counts like one on hand
/datum/unit_test/amas_ore_vents/odds

/datum/unit_test/amas_ore_vents/odds/Run()
	var/obj/structure/ore_vent/small = allocate(/obj/structure/ore_vent, tile(4, 4))
	small.boulder_size = BOULDER_SIZE_SMALL
	small.wave_timer = WAVE_DURATION_SMALL
	var/obj/structure/ore_vent/large = allocate(/obj/structure/ore_vent, tile(4, 1))
	large.boulder_size = BOULDER_SIZE_LARGE
	large.wave_timer = WAVE_DURATION_LARGE
	var/list/team = list(make_miner(0, 0))
	var/one = amas_vent_odds(small, team)
	var/datum/amas_vent_operation/operation = new(small, team, 1)
	TEST_ASSERT_EQUAL(operation.present_odds(), 0, "An off-shift miner counted as a defender at drill start.")
	qdel(operation)
	team += make_miner(1, 0)
	team += make_miner(2, 0)
	var/three = amas_vent_odds(small, team)
	TEST_ASSERT(three > one, "Three miners did not have better odds at a vent than one ([three] against [one]).")
	TEST_ASSERT(amas_vent_odds(large, team) < three, "A large vent did not count as harder than a small one.")
	var/one_plus_two = amas_vent_odds(small, list(team[1]), 2)
	TEST_ASSERT(abs(one_plus_two - three) < 0.05, "Two fresh miners from the core did not count like two on hand ([one_plus_two] against [three]).")
	TEST_ASSERT(one < AMAS_VENT_ODDS_NEEDED, "One fresh miner had very good odds at a vent ([one]), so the team never asks for help.")

/// A vent with what the silo lacks is worth more than one with what it has plenty of
/datum/unit_test/amas_ore_vents/need

/datum/unit_test/amas_ore_vents/need/Run()
	var/obj/structure/ore_vent/diamonds = allocate(/obj/structure/ore_vent, tile(4, 4))
	diamonds.mineral_breakdown = list(SSmaterials.get_material(/datum/material/diamond) = 10)
	var/obj/structure/ore_vent/iron = allocate(/obj/structure/ore_vent, tile(4, 1))
	iron.mineral_breakdown = list(SSmaterials.get_material(/datum/material/iron) = 10)
	var/list/shortfall = list(/datum/material/diamond = 1)
	TEST_ASSERT(amas_vent_need(diamonds, shortfall) > AMAS_VENT_MIN_NEED, "A diamond vent did not help a silo short of diamond.")
	TEST_ASSERT_EQUAL(amas_vent_need(iron, shortfall), 0, "An iron vent counted as helping a silo with all the iron it wants.")

/// A unit scans a vent to see what it holds, and starts the drill on it without being asked a question
/datum/unit_test/amas_ore_vents/drill

/datum/unit_test/amas_ore_vents/drill/Run()
	var/obj/structure/ore_vent/vent = allocate(/obj/structure/ore_vent, tile(2, 2))
	vent.mineral_breakdown = list(SSmaterials.get_material(/datum/material/iron) = 10)
	var/datum/amas_brain/mining/miner = make_miner(1, 2)
	TEST_ASSERT_NOTNULL(amas_vent_scanner(miner.body), "A shaft miner automaton has no mining scanner to scan vents with.")
	vent.amas_discover(miner.body)
	TEST_ASSERT(vent.discovered, "Scanning a vent did not show what it holds.")
	TEST_ASSERT(vent.pre_wave_defense(miner.body), "A unit could not start the drill on a vent.")
	TEST_ASSERT_NOTNULL(vent.node, "Starting the drill brought up no node drone.")
	var/mob/living/basic/node_drone/drone = vent.node
	vent.reset_drone(success = FALSE)
	if(!QDELETED(drone))
		qdel(drone)

/// Short of miners for good odds, the team asks the core for more, up to a full team
/datum/unit_test/amas_ore_vents/petition

/datum/unit_test/amas_ore_vents/petition/Run()
	var/datum/amas_watchdog/materials/materials = SSamas.watchdogs[/datum/amas_watchdog/materials]
	TEST_ASSERT_NOTNULL(materials, "There is no materials watchdog to ask for miners.")
	var/obj/structure/ore_vent/vent = allocate(/obj/structure/ore_vent, tile(2, 2))
	materials.petition_for_vent(AMAS_VENT_TEAM_MAX + 3, vent)
	TEST_ASSERT_EQUAL(materials.petition_bodies, AMAS_VENT_TEAM_MAX, "The miners asked for more than a full team.")
	TEST_ASSERT(materials.petition_until > world.time, "The ask for miners did not stand.")
	materials.petition_bodies = 0
	materials.petition_until = 0

/// Cargo builds the express supply console beside the supply console, in the same row, facing the room
/datum/unit_test/amas_ore_vents/express_console

/datum/unit_test/amas_ore_vents/express_console/Run()
	var/obj/machinery/computer/cargo/supply = allocate(/obj/machinery/computer/cargo, tile(2, 0))
	var/datum/amas_brain/cargo/tech = amas_test_responder(tile(2, 3), /datum/job/cargo_technician, /datum/amas_brain/cargo)
	allocated += tech.body
	tech.paused = TRUE
	TEST_ASSERT_EQUAL(amas_supply_console(supply.z), supply, "Cargo did not find the supply console.")
	var/datum/amas_task/build_express_console/task = new(tech)
	var/turf/spot = task.find_build_spot()
	TEST_ASSERT_NOTNULL(spot, "Cargo found no place for the express console beside the supply console.")
	TEST_ASSERT(get_dist(spot, supply) <= AMAS_EXPRESS_BUILD_RANGE, "The express console spot is far from the supply console.")
	TEST_ASSERT(!isopenturf(get_step(spot, REVERSE_DIR(task.build_dir))) || (locate(/obj/machinery/computer) in get_step(spot, REVERSE_DIR(task.build_dir))), "The express console would not have a wall or console behind it.")
	task.build_spot = spot
	task.frame = new /obj/structure/frame/computer(spot)
	task.board = new /obj/item/circuitboard/computer/cargo/express(spot)
	var/obj/machinery/computer/cargo/express/console = task.build_console(tech.body)
	TEST_ASSERT_NOTNULL(console, "Cargo did not build an express console.")
	allocated += console
	TEST_ASSERT(amas_has_express_console() || !is_station_level(console.z), "The new express console did not count as the station's.")
	SSamas.next_express_build = 0
	qdel(task)
