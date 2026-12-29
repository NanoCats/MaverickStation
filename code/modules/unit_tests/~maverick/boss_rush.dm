/// Every NPC antagonist the storyteller runs by itself can be picked in Boss Rush
/datum/unit_test/boss_rush_roster

/datum/unit_test/boss_rush_roster/Run()
	var/list/covered = list()
	for(var/datum/boss_rush_entry/entry as anything in boss_rush_entries())
		TEST_ASSERT(ispath(entry.mob_type, /mob/living), "Boss Rush entry [entry.type] has no mob to spawn")
		covered[entry.mob_type] = TRUE
	for(var/datum/round_event/ghost_role/event_type as anything in subtypesof(/datum/round_event/ghost_role))
		var/wild_type = initial(event_type.wild_type)
		if(wild_type)
			TEST_ASSERT(covered[wild_type], "[event_type] runs [wild_type] when no ghost takes it, but Boss Rush has no entry for it. Add a /datum/boss_rush_entry.")

/// A stand-in boss for the test, so it needs no NPC antagonist brain
/datum/boss_rush_entry/unit_test
	name = "Test boss"
	mob_type = /mob/living/basic/mouse

/// Boss Rush deploys a boss, waits while it lives, and lines up the next one once it dies
/datum/unit_test/boss_rush_cycle

/datum/unit_test/boss_rush_cycle/Run()
	var/datum/boss_rush/rush = new
	rush.station_announcement = FALSE
	var/datum/boss_rush_entry/unit_test/entry = new
	rush.start(list(entry), "Station hallways", run_loc_floor_bottom_left)
	TEST_ASSERT(rush.running, "Boss Rush did not start")

	var/mob/living/boss = rush.deploy_next(run_loc_floor_bottom_left)
	TEST_ASSERT_NOTNULL(boss, "Boss Rush deployed nothing")
	TEST_ASSERT(istype(boss, /mob/living/basic/mouse), "Boss Rush deployed [boss.type], not the entry's mob")
	TEST_ASSERT_EQUAL(rush.current_boss, boss, "Boss Rush is not watching the boss it deployed")
	TEST_ASSERT_EQUAL(rush.deployed, 1, "Boss Rush did not count the deployment")

	boss.death()
	TEST_ASSERT_NULL(rush.current_boss, "Boss Rush still waits on a dead boss")
	TEST_ASSERT_EQUAL(rush.defeated, 1, "Boss Rush did not count the boss as down")
	TEST_ASSERT(rush.next_timer, "Boss Rush lined up no next boss after the first went down")

	rush.stop()
	TEST_ASSERT(!rush.running, "Boss Rush did not stop")
	TEST_ASSERT_NULL(rush.next_timer, "Boss Rush left a timer running after it stopped")
	qdel(boss)
	qdel(rush)
	qdel(entry)
