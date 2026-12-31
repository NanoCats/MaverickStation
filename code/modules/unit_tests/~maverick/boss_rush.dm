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

	// A body a person plays counts as a player, and the boss landing the last blow counts as its kill
	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	victim.mind_initialize()
	victim.mind.key = "boss_rush_test_player"
	victim.lastattacker = boss.real_name
	victim.death()
	var/datum/boss_rush_record/record = rush.records[1]
	TEST_ASSERT_EQUAL(record.player_deaths, 1, "Boss Rush did not count a player's death while the boss was out")
	TEST_ASSERT_EQUAL(record.boss_kills, 1, "Boss Rush did not credit the boss with a kill it made")

	// Snapshot 145: Pun Pun and three monkeys counted as four player deaths. Nobody plays this monkey.
	var/mob/living/carbon/human/species/monkey/monkey = allocate(/mob/living/carbon/human/species/monkey, run_loc_floor_top_right)
	monkey.death()
	TEST_ASSERT_EQUAL(record.player_deaths, 1, "Boss Rush counted a monkey nobody plays as a player")
	TEST_ASSERT_EQUAL(record.other_deaths, 1, "Boss Rush did not count the monkey among pets and NPCs")
	TEST_ASSERT_EQUAL(record.boss_kills, 1, "Boss Rush credited the boss with a death it had no hand in")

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

/// A stand-in for an entry whose own event picks the site, like Fleshmind
/datum/boss_rush_entry/unit_test/own_spot
	name = "Test outbreak"
	picks_own_spot = TRUE
	/// Where the "event" puts it
	var/turf/event_site
	/// What deploy was handed, to check Boss Rush rolled no placeholder
	var/turf/handed_spot = "unset"

/datum/boss_rush_entry/unit_test/own_spot/deploy(turf/spot, usual_way)
	handed_spot = spot
	return event_site ? new mob_type(event_site) : null

/// An entry that picks its own site deploys without a spot from Boss Rush, and one whose event fails is skipped, not stuck
/datum/unit_test/boss_rush_own_spot

/datum/unit_test/boss_rush_own_spot/Run()
	var/datum/boss_rush/rush = new
	rush.station_announcement = FALSE
	var/datum/boss_rush_entry/unit_test/own_spot/failing = new
	var/datum/boss_rush_entry/unit_test/own_spot/working = new
	working.event_site = run_loc_floor_top_right
	rush.start(list(failing), "Station hallways", null)

	TEST_ASSERT_NULL(rush.deploy_next(), "Boss Rush deployed something when the entry's event placed nothing")
	TEST_ASSERT_NULL(failing.handed_spot, "Boss Rush handed a placeholder spot to an entry that picks its own site")
	TEST_ASSERT_EQUAL(length(rush.records), 1, "Boss Rush kept no record of the skipped entry")
	var/datum/boss_rush_record/skipped = rush.records[1]
	TEST_ASSERT(findtext(skipped.outcome, "its own event"), "The skip reads as [skipped.outcome], not an event failure")
	TEST_ASSERT(rush.next_timer, "Boss Rush stalled after skipping an entry")

	rush.queue += working
	var/mob/living/boss = rush.deploy_next()
	TEST_ASSERT_NOTNULL(boss, "Boss Rush did not deploy an entry that picks its own site")
	TEST_ASSERT_EQUAL(get_turf(boss), run_loc_floor_top_right, "The boss is not where its event put it")

	// Its time runs out while it is alive: the record says so and the summary knows it is still out there
	rush.queue += failing
	rush.deploy_next()
	var/datum/boss_rush_record/timed_out = rush.records[2]
	TEST_ASSERT(timed_out.left_alive, "A boss that outlasted its time was not recorded as left alive")
	TEST_ASSERT(findtext(timed_out.summary_line(), "still out there"), "The summary does not say the boss is still out there")

	rush.stop()
	qdel(boss)
	qdel(rush)
	qdel(failing)
	qdel(working)

/// A stand-in for a boss that can get back up after it dies, like a changeling with Reviving Stasis
/datum/boss_rush_entry/unit_test/riser
	name = "Test riser"
	// A mouse deletes itself when it dies, so it could never get back up
	mob_type = /mob/living/carbon/human/consistent
	/// Whether the boss could still get up
	var/can_rise = TRUE

/datum/boss_rush_entry/unit_test/riser/may_get_back_up(mob/living/boss)
	return can_rise

/// A boss that may get back up is not counted as killed until it stays down, and the fight goes on when it rises
/datum/unit_test/boss_rush_rise

/datum/unit_test/boss_rush_rise/Run()
	var/datum/boss_rush/rush = new
	rush.station_announcement = FALSE
	var/datum/boss_rush_entry/unit_test/riser/entry = new
	rush.start(list(entry), "Station hallways", run_loc_floor_bottom_left)
	var/mob/living/boss = rush.deploy_next(run_loc_floor_bottom_left)
	var/datum/boss_rush_record/record = rush.records[1]

	boss.death()
	TEST_ASSERT_EQUAL(rush.current_boss, boss, "Boss Rush stopped waiting on a boss that could still get back up")
	TEST_ASSERT(rush.down_since, "Boss Rush did not note that the boss went down")
	TEST_ASSERT_NULL(record.ended_at, "Boss Rush closed the record of a boss that could still get back up")

	boss.revive(HEAL_ALL)
	TEST_ASSERT_EQUAL(rush.current_boss, boss, "Boss Rush lost the boss when it got back up")
	TEST_ASSERT(!rush.down_since, "Boss Rush still thinks the boss is down after it got up")
	TEST_ASSERT_EQUAL(record.times_risen, 1, "Boss Rush did not count the boss getting back up")

	// Down again. While we wait, it loses the means to get up: once we look again, it counts as killed.
	boss.death()
	TEST_ASSERT_EQUAL(rush.current_boss, boss, "Boss Rush counted the kill before checking whether the boss could rise")
	entry.can_rise = FALSE
	rush.check_rise()
	TEST_ASSERT_NULL(rush.current_boss, "Boss Rush still waits on a boss that can no longer get up")
	TEST_ASSERT(findtext(record.outcome, "killed"), "Boss Rush recorded the boss as [record.outcome], not killed")
	TEST_ASSERT(findtext(record.summary_line(), "got back up 1 time"), "The summary does not say the boss got back up")

	rush.stop()
	qdel(boss)
	qdel(rush)
	qdel(entry)
