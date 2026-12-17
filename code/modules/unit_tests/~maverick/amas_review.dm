/// Automatic status changes leave a held status, like a death warrant, alone
/datum/unit_test/wanted_status_held

/datum/unit_test/wanted_status_held/Run()
	amas_test_reset_wanted()
	var/held = "Held for a test"
	GLOB.wanted_statuses_held += held
	var/datum/record/crew/record = new /datum/record/crew(name = "Held Test [rand(1000, 9999)]")
	record.wanted_status = held

	// A lapsed fine
	var/datum/crime/citation/citation = new(name = "Test citation", fine = 100)
	record.citations += citation
	citation.elevate_to_evasion(record)
	TEST_ASSERT_EQUAL(record.wanted_status, held, "Fine evasion replaced a held status.")

	// AMAS charging them
	var/mob/living/carbon/human/consistent/suspect = allocate(/mob/living/carbon/human/consistent)
	suspect.fully_replace_character_name(suspect.real_name, record.name)
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Test assault", 3, "test", suspect)
	TEST_ASSERT_EQUAL(record.wanted_status, held, "An AMAS charge replaced a held status.")
	entry.set_stars(2, "test")
	TEST_ASSERT_EQUAL(record.wanted_status, held, "Setting AMAS stars replaced a held status.")
	entry.clear("test")
	TEST_ASSERT_EQUAL(record.wanted_status, held, "Clearing AMAS stars replaced a held status.")

	// Once lifted, automatic changes go through again
	GLOB.wanted_statuses_held -= held
	TEST_ASSERT(set_wanted_status(record, WANTED_ARREST, "test"), "An ordinary status could not be changed.")
	TEST_ASSERT_EQUAL(record.wanted_status, WANTED_ARREST, "The status did not change.")
	qdel(record)
	amas_test_reset_wanted()

/datum/unit_test/wanted_status_held/Destroy()
	GLOB.wanted_statuses_held -= "Held for a test"
	return ..()

/// A job for one unit gets a replacement once its unit is gone, but not on the spot
/datum/unit_test/amas_lost_unit_replaced

/datum/unit_test/amas_lost_unit_replaced/Run()
	var/datum/amas_watchdog/robotics/watchdog = SSamas.watchdogs[/datum/amas_watchdog/robotics]
	TEST_ASSERT_NOTNULL(watchdog, "There is no robotics watchdog.")
	TEST_ASSERT_EQUAL(watchdog.max_bodies, 1, "Robotics no longer takes one unit, so this test proves nothing.")
	var/old_reported = watchdog.shortfall_reported
	var/old_next = watchdog.next_extra_dispatch
	watchdog.shortfall_reported = TRUE
	watchdog.next_extra_dispatch = 0

	var/mob/living/silicon/robot/model/engineering/unit = allocate(/mob/living/silicon/robot/model/engineering)
	var/datum/amas_brain/brain = new /datum/amas_brain/engineering(unit, get_turf(unit), watchdog)
	TEST_ASSERT(watchdog.shortfall_answered(), "A job with its unit at work did not count as answered.")
	unit.death()
	TEST_ASSERT(!watchdog.shortfall_answered(), "A job whose unit died still counted as answered, so nobody would replace it.")
	TEST_ASSERT_NOTEQUAL(watchdog.get_state(), "Staffed", "A job whose unit died still shows as staffed.")
	watchdog.next_extra_dispatch = world.time + 1 MINUTES
	TEST_ASSERT(watchdog.shortfall_answered(), "A unit sent a moment ago did not hold off the next one.")

	qdel(brain)
	watchdog.shortfall_reported = old_reported
	watchdog.next_extra_dispatch = old_next

/// The irredeemable mark goes on whoever did the killing, not on whoever carries the name AMAS saw
/datum/unit_test/amas_irredeemable_identity

/datum/unit_test/amas_irredeemable_identity/Run()
	amas_test_reset_wanted()
	var/kills = amas_irredeemable_kills()
	TEST_ASSERT(kills > 0, "The irredeemable murder count is off, so this test cannot run.")
	var/mob/living/carbon/human/consistent/killer = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/consistent/innocent = allocate(/mob/living/carbon/human/consistent)
	killer.mind_initialize()
	innocent.mind_initialize()
	var/shared_name = "Borrowed Name [rand(1000, 9999)]"
	// The killer wears the innocent's ID, so AMAS knows the killer by the innocent's name
	innocent.fully_replace_character_name(innocent.real_name, shared_name)
	var/datum/amas_wanted/entry = new(shared_name, killer)
	SSamas.wanted += entry
	for(var/i in 1 to kills)
		// One star each, so the test never climbs to a lock-on and a red alert that would spill into later tests
		entry.add_charge("Murder", 1, "test", killer)
	TEST_ASSERT(amas_is_irredeemable(killer), "The killer was not marked irredeemable.")
	TEST_ASSERT(!amas_is_irredeemable(innocent), "The innocent who owns the name was marked irredeemable.")

	// AMAS later sees the innocent under that name, and finds them dead
	entry.seen(innocent)
	TEST_ASSERT(!amas_leave_dead(innocent), "A brig physician would leave the innocent dead.")
	TEST_ASSERT(amas_leave_dead(killer), "A brig physician would revive the killer.")

	// An admin can take the mark off
	TEST_ASSERT(SSamas.lift_irredeemable(killer), "Lifting the mark did nothing.")
	TEST_ASSERT(!amas_is_irredeemable(killer), "The killer is still irredeemable after the mark was lifted.")
	amas_test_reset_wanted()
	qdel(find_record(shared_name))

/// A miner on lavaland switches on the outpost's boulder line before it digs: the conveyor, then the retrieval matrix
/datum/unit_test/amas_miner_boulder_line

/datum/unit_test/amas_miner_boulder_line/Run()
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, miner_job)
	allocated += automaton
	var/datum/amas_brain/mining/brain = new(automaton, run_loc_floor_bottom_left, null, miner_job)
	brain.paused = TRUE // Driven by hand below
	var/turf/spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/machinery/brm/matrix = allocate(/obj/machinery/brm, spot)
	var/obj/machinery/conveyor_switch/oneway/lever = allocate(/obj/machinery/conveyor_switch/oneway, get_step(spot, EAST))
	TEST_ASSERT(matrix.is_operational, "The boulder retrieval matrix has no power in the test room, so this test proves nothing.")

	var/datum/amas_task/mining_trip/task = new(brain)
	TEST_ASSERT_EQUAL(task.boulder_line_to_start(), lever, "The miner did not go for the boulder conveyor switch first.")
	task.start_boulder_line(automaton, lever)
	TEST_ASSERT(lever.position, "The miner did not switch the boulder conveyor on.")
	TEST_ASSERT_EQUAL(task.boulder_line_to_start(), matrix, "The miner did not go for the boulder retrieval matrix next.")
	task.start_boulder_line(automaton, matrix)
	TEST_ASSERT(matrix.toggled_on, "The miner did not switch the boulder retrieval matrix on.")
	TEST_ASSERT_NULL(task.boulder_line_to_start(), "The miner wanted to switch on something more once the line ran.")

	// Someone switching the line off again is left alone for the rest of the trip
	lever.attack_hand(automaton)
	TEST_ASSERT(!lever.position, "The switch did not go off for the test.")
	TEST_ASSERT_NULL(task.boulder_line_to_start(), "The miner switched a part of the line on twice in one trip.")
	qdel(task)
	qdel(brain)
