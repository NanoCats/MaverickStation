/// The captain automaton keeps the nuclear disk, counts as holding it, and leaves its belongings behind for a real captain
/datum/unit_test/amas_captain_automaton

/datum/unit_test/amas_captain_automaton/Run()
	var/datum/job/captain_job = SSjob.get_job_type(/datum/job/captain)
	var/mob/living/carbon/human/captain = SSamas.hire_automaton(captain_job, run_loc_floor_bottom_left)
	TEST_ASSERT_NOTNULL(captain, "No captain automaton was hired.")
	var/datum/amas_brain/captain/brain = SSamas.brain_of(captain)
	TEST_ASSERT(istype(brain), "The captain automaton did not get the captain brain.")
	brain.paused = TRUE
	TEST_ASSERT(!amas_player_captain_aboard(), "A captain was counted aboard in an empty test round.")

	// Holding the disk: an AMAS body counts as keeping it, a disk on the floor does not
	var/obj/item/disk/nuclear/disk = allocate(/obj/item/disk/nuclear/fake)
	var/datum/component/keep_me_secure/security = disk.GetComponent(/datum/component/keep_me_secure)
	TEST_ASSERT_NOTNULL(security, "The disk has no security check.")
	security.min_pop_limit = 0
	disk.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT(captain.put_in_hands(disk), "The captain could not take the disk.")

	// Belongings go on the table, but the jumpsuit, shoes and ID stay on for the trip out
	var/list/belongings = brain.belongings_to_stow()
	TEST_ASSERT(disk in belongings, "The disk was not among the belongings to leave behind.")
	TEST_ASSERT(!(captain.w_uniform in belongings), "The captain automaton would leave its jumpsuit behind.")
	TEST_ASSERT(!(captain.shoes in belongings), "The captain automaton would leave its shoes behind.")
	TEST_ASSERT(!(captain.wear_id in belongings), "The captain automaton would leave its ID behind and be stuck behind the doors.")
	var/turf/table_spot = run_loc_floor_top_right
	for(var/obj/item/belonging as anything in belongings)
		brain.put_down(belonging, table_spot)
	TEST_ASSERT_EQUAL(get_turf(disk), table_spot, "The disk was not put down.")
	TEST_ASSERT_NOTNULL(captain.w_uniform, "The captain automaton lost its jumpsuit.")

/// A disk carried by an AMAS body counts as held, as it would in a player's hands
/datum/unit_test/amas_disk_held_by_unit

/datum/unit_test/amas_disk_held_by_unit/Run()
	// The real disk sends itself back to the station when it spawns off it, and the minimal map has nowhere to send it,
	// so making one there is a runtime of its own, not something this test checks.
	if(!length(GLOB.blobstart) && !(length(GLOB.the_station_areas) && get_safe_random_station_turf(GLOB.the_station_areas)))
		TEST_NOTICE(src, "No blobstart landmark on this map for the nuclear disk, so the disk check was not run.")
		return
	var/datum/job/captain_job = SSjob.get_job_type(/datum/job/captain)
	var/mob/living/carbon/human/captain = SSamas.hire_automaton(captain_job, run_loc_floor_bottom_left)
	var/datum/amas_brain/brain = SSamas.brain_of(captain)
	brain.paused = TRUE
	var/obj/item/disk/nuclear/disk = new(run_loc_floor_bottom_left)
	var/datum/component/keep_me_secure/security = disk.GetComponent(/datum/component/keep_me_secure)
	TEST_ASSERT_NOTNULL(security, "The real disk has no security check.")
	var/population = living_player_count() + amas_living_unit_count()
	if(population < MAVERICK_NUKE_DISK_MIN_POP)
		TEST_ASSERT(security.is_secured(), "With too few people aboard, the disk still counted as unsecured.")
	else
		TEST_ASSERT(!security.is_secured(), "A disk lying on the floor counted as secure.")
	captain.put_in_hands(disk)
	security.last_secured_location = null
	TEST_ASSERT(security.is_secured(), "A disk in an AMAS body's hands did not count as secure.")
	captain.dropItemToGround(disk)
	qdel(disk, TRUE) // The real disk finds its way back to the station unless forced
