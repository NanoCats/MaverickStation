/// Every NPC antagonist the storyteller runs by itself can be picked in Boss Rush
/datum/unit_test/boss_rush_roster

/datum/unit_test/boss_rush_roster/Run()
	var/list/covered = list()
	for(var/datum/boss_rush_entry/entry as anything in boss_rush_entries())
		TEST_ASSERT(ispath(entry.mob_type, /atom/movable), "Boss Rush entry [entry.type] has nothing to spawn")
		covered[entry.mob_type] = TRUE
	for(var/datum/round_event/ghost_role/event_type as anything in subtypesof(/datum/round_event/ghost_role))
		var/wild_type = initial(event_type.wild_type)
		if(wild_type)
			TEST_ASSERT(covered[wild_type], "[event_type] runs [wild_type] when no ghost takes it, but Boss Rush has no entry for it. Add a /datum/boss_rush_entry.")

/// A stand-in boss for the test, so it needs no NPC antagonist brain
/datum/boss_rush_entry/unit_test
	name = "Test boss"
	mob_type = /mob/living/basic/mouse

/// Boss Rush deploys a boss, counts who dies while it is out, and ends with a summary once every boss has had its turn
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
	TEST_ASSERT_EQUAL(length(rush.records), 1, "Boss Rush kept no record of the boss")

	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	victim.death()
	var/datum/boss_rush_record/record = rush.records[1]
	TEST_ASSERT_EQUAL(record.player_deaths, 1, "Boss Rush did not count a crew death while the boss was out")

	boss.death()
	TEST_ASSERT_NULL(rush.current_boss, "Boss Rush still waits on a dead boss")
	TEST_ASSERT(findtext(record.outcome, "killed"), "Boss Rush recorded the boss as [record.outcome], not killed")
	TEST_ASSERT(rush.next_timer, "Boss Rush lined up nothing after the boss went down")

	// Every boss has had its turn, so the next step ends the rush
	TEST_ASSERT_NULL(rush.deploy_next(run_loc_floor_bottom_left), "Boss Rush deployed a second boss with only one picked")
	TEST_ASSERT(!rush.running, "Boss Rush kept running after the last boss")
	TEST_ASSERT_NULL(rush.next_timer, "Boss Rush left a timer running after it ended")
	TEST_ASSERT(findtext(rush.last_summary, "Test boss"), "The Boss Rush summary does not name the boss")
	qdel(boss)
	qdel(rush)
	qdel(entry)

/// Crew get away from someone who is visibly an antagonist before that person lays a hand on them
/datum/unit_test/boss_rush_crew_run_from_threats

/datum/unit_test/boss_rush_crew_run_from_threats/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	var/mob/living/carbon/human/stranger = amas_test_person(locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Threat Flight Stranger")
	allocated += stranger

	janitor.check_danger()
	TEST_ASSERT(!istype(janitor.current_task, /datum/amas_task/flee), "The janitor ran from someone in plain clothes.")

	stranger.equip_to_slot_or_del(new /obj/item/clothing/suit/wizrobe(stranger), ITEM_SLOT_OCLOTHING)
	stranger.equip_to_slot_or_del(new /obj/item/clothing/head/wizard(stranger), ITEM_SLOT_HEAD)
	TEST_ASSERT(istype(amas_threat_on(stranger), /datum/amas_threat/wizard), "Wizard robes did not read as a wizard.")
	janitor.check_danger()
	var/datum/amas_task/flee/flee = janitor.current_task
	TEST_ASSERT(istype(flee), "The janitor did not get away from a wizard standing next to it. Task: [janitor.current_task?.type || "none"].")
	TEST_ASSERT_EQUAL(flee.threat_ref?.resolve(), stranger, "The janitor ran from something other than the wizard.")
	janitor.end_task()
