/// Makes a bare event control for the Smart Reactive tests. Not a subtype, so it never lands in the real event pools.
/proc/smart_reactive_test_event(name, track, list/tags = list(), weight = 10)
	var/datum/round_event_control/event = new
	event.name = name
	event.track = track
	event.tags = tags
	event.weight = weight
	event.earliest_start = 0
	event.min_players = 0
	event.max_occurrences = 100
	return event

/// The target follows the crew: more people and more appetite mean more, and one fighter keeps a floor under it
/datum/unit_test/smart_reactive_target

/datum/unit_test/smart_reactive_target/Run()
	var/datum/smart_reactive_reading/reading = new
	reading.headcount = 9
	reading.appetite = 1
	reading.readiness = 1
	TEST_ASSERT_EQUAL(reading.target_for(1), SMART_REACTIVE_TARGET_PER_ROOT_HEAD * 3, "Target for nine neutral, ordinary crew is wrong.")
	TEST_ASSERT_EQUAL(reading.target_for(2), SMART_REACTIVE_TARGET_PER_ROOT_HEAD * 6, "Intensity did not scale the target.")

	reading.appetite = 0
	TEST_ASSERT_EQUAL(reading.target_for(1), 0, "A crew that dislikes fighting still got a target.")
	reading.fighter_present = TRUE
	TEST_ASSERT_EQUAL(reading.target_for(1), SMART_REACTIVE_FIGHTER_FLOOR, "One player who wants fights did not keep the floor under the target.")

/// Events are sized by track and tags, and the picker only takes events near the wanted size
/datum/unit_test/smart_reactive_picks

/datum/unit_test/smart_reactive_picks/Run()
	var/datum/storyteller/smart_reactive/director = new
	var/datum/round_event_control/small = smart_reactive_test_event("small", EVENT_TRACK_MODERATE)
	var/datum/round_event_control/huge = smart_reactive_test_event("huge", EVENT_TRACK_MAJOR, list(TAG_DESTRUCTIVE))
	var/datum/round_event_control/monster = smart_reactive_test_event("monster", EVENT_TRACK_GHOSTSET)
	var/datum/round_event_control/hazard = smart_reactive_test_event("hazard", EVENT_TRACK_MAJOR)
	hazard.smart_reactive_size = SMART_REACTIVE_SIZE_GHOSTSET

	TEST_ASSERT_EQUAL(director.event_size(small), SMART_REACTIVE_SIZE_MODERATE, "A moderate event with no tags has the wrong size.")
	TEST_ASSERT(director.event_size(huge) > SMART_REACTIVE_SIZE_MAJOR, "A destructive tag did not make an event bigger.")
	TEST_ASSERT_EQUAL(director.event_size(hazard), SMART_REACTIVE_SIZE_GHOSTSET, "A hand set size was ignored.")
	TEST_ASSERT(director.is_antag_event(monster), "A ghost role event does not count as needing a taker.")

	var/list/real_pools = SSgamemode.event_pools
	SSgamemode.event_pools = list(
		EVENT_TRACK_MUNDANE = list(),
		EVENT_TRACK_MODERATE = list(small),
		EVENT_TRACK_MAJOR = list(huge, hazard),
		EVENT_TRACK_CREWSET = list(),
		EVENT_TRACK_GHOSTSET = list(monster),
	)
	for(var/i in 1 to 10)
		var/datum/round_event_control/picked = director.pick_event(SMART_REACTIVE_SIZE_MODERATE, 5)
		TEST_ASSERT_EQUAL(picked, small, "A small gap picked [picked?.name] instead of the small event.")
	TEST_ASSERT_NULL(director.pick_event(1, 2), "A tiny gap picked an event far bigger than it.")
	for(var/i in 1 to 10)
		var/datum/round_event_control/picked = director.pick_event(SMART_REACTIVE_SIZE_GHOSTSET, 10, include_antags = FALSE)
		TEST_ASSERT_EQUAL(picked, hazard, "Leaving out rolls still picked [picked?.name].")
	SSgamemode.event_pools = real_pools

/// A roll nobody takes is not dropped: its share comes back for a replacement of the same size, and it can come back later
/datum/unit_test/smart_reactive_declined_roll

/datum/unit_test/smart_reactive_declined_roll/Run()
	var/datum/storyteller/smart_reactive/director = new
	var/datum/round_event_control/declined = smart_reactive_test_event("declined", EVENT_TRACK_GHOSTSET)
	var/datum/round_event_control/taken = smart_reactive_test_event("taken", EVENT_TRACK_GHOSTSET)
	var/long_ago = world.time - SMART_REACTIVE_ANTAG_CHECK_DELAY - 1
	director.pressure_ready_at = world.time + 1 HOURS
	director.residuals += list(list("size" = 8, "at" = long_ago, "event" = declined, "antags_before" = INFINITY, "checked" = FALSE))
	director.residuals += list(list("size" = 8, "at" = long_ago, "event" = taken, "antags_before" = INFINITY, "checked" = FALSE))
	// The AI-run stand-in or a ghost took this one
	taken.smart_reactive_filled_at = world.time

	director.check_pending_antags()

	TEST_ASSERT_EQUAL(length(director.residuals), 1, "Expected only the taken roll to stay counted.")
	var/list/left = director.residuals[1]
	TEST_ASSERT_EQUAL(left["event"], taken, "The taken roll was refunded instead of the declined one.")
	TEST_ASSERT_EQUAL(director.refill_size, 8, "The declined roll's share was not kept for a replacement.")
	TEST_ASSERT(director.pressure_ready_at <= world.time, "The replacement still waits out the cooldown.")
	TEST_ASSERT(director.next_assessment <= world.time, "The replacement waits for the next scheduled look.")
	TEST_ASSERT(director.declined_until[declined] > world.time, "The declined event can be picked again straight away.")
	TEST_ASSERT(director.declined_until[declined] <= world.time + SMART_REACTIVE_DECLINED_TIME, "The declined event is left out for too long to be offered again.")
	TEST_ASSERT(!director.can_pick(declined, 100), "The declined event can still be picked during its time out.")

	// An event an admin ran is not one of ours, so nothing happens
	var/datum/round_event_control/admin_run = smart_reactive_test_event("admin run", EVENT_TRACK_GHOSTSET)
	TEST_ASSERT(!director.roll_not_taken(admin_run), "A roll the director never bought was refunded.")

	// The hook path: a roll reported taken stays counted
	director.residuals += list(list("size" = 4, "at" = world.time, "event" = admin_run, "antags_before" = INFINITY, "checked" = FALSE))
	director.roll_taken(admin_run)
	var/list/marked = director.residuals[length(director.residuals)]
	TEST_ASSERT(marked["checked"], "A taken roll was not marked as taken.")

/// A pick that is refunded because it can't run when it fires gets replaced with something of the same size
/datum/unit_test/smart_reactive_refunded_pick

/datum/unit_test/smart_reactive_refunded_pick/Run()
	var/datum/storyteller/smart_reactive/director = new
	var/datum/storyteller/old_storyteller = SSgamemode.storyteller
	SSgamemode.storyteller = director
	var/datum/round_event_control/too_big = smart_reactive_test_event("too big", EVENT_TRACK_MODERATE)
	too_big.min_players = 1000 // never enough crew, so it is refunded when it fires
	director.pressure_ready_at = world.time + 1 HOURS
	var/list/entry = list("size" = 6, "at" = world.time, "event" = too_big, "antags_before" = 0, "checked" = TRUE)
	director.residuals += list(entry)

	// An admin's own refund is left alone
	var/datum/scheduled_event/admin_refund = new(too_big, world.time, 0)
	admin_refund.smart_reactive_entry = entry
	SSgamemode.refund_scheduled_event(admin_refund)
	TEST_ASSERT_EQUAL(length(director.residuals), 1, "An admin's refund freed the pick's share of the target.")
	TEST_ASSERT_EQUAL(director.refill_size, 0, "An admin's refund asked for a replacement.")

	// A refund from a failed run frees the share and asks for a replacement right away
	var/datum/scheduled_event/failed = new(too_big, world.time, 0)
	failed.smart_reactive_entry = entry
	failed.try_fire()
	SSgamemode.storyteller = old_storyteller

	TEST_ASSERT_EQUAL(length(director.residuals), 0, "The refunded pick still counts toward the target.")
	TEST_ASSERT_EQUAL(director.refill_size, 6, "The refunded pick was not queued for a replacement of the same size.")
	TEST_ASSERT(director.next_assessment <= world.time, "The replacement waits for the next scheduled look.")
	TEST_ASSERT(director.pressure_ready_at <= world.time, "The replacement still waits out the cooldown.")

/// Players with no job (an admin who spawned themselves in) count as crew, players in a ghost role do not
/datum/unit_test/smart_reactive_counts_jobless

/datum/unit_test/smart_reactive_counts_jobless/Run()
	// The test room is on its own level, off the station, so this test works on a real station floor
	var/turf/open/here = get_safe_random_station_turf_equal_weight()
	if(isnull(here))
		TEST_NOTICE(src, "This map has no safe station floor, so the jobless headcount was not checked.")
		return
	var/mob/living/carbon/human/consistent/jobless = allocate(/mob/living/carbon/human/consistent, here)
	TEST_ASSERT(smart_reactive_is_crew(jobless), "A person with no mind was left out of the headcount.")
	jobless.mind_initialize()
	TEST_ASSERT(smart_reactive_is_crew(jobless), "A person with no job was left out of the headcount.")
	jobless.mind.set_assigned_role(SSjob.get_job_type(/datum/job/space_pirate))
	TEST_ASSERT(!smart_reactive_is_crew(jobless), "A space pirate was counted as crew.")
	jobless.mind.set_assigned_role(SSjob.get_job_type(/datum/job/assistant))
	TEST_ASSERT(smart_reactive_is_crew(jobless), "An assistant was left out of the headcount.")

/// With no ghosts to offer the role to, ghost role events are skipped unless the game can run an AI version
/datum/unit_test/smart_reactive_ghost_roles

/datum/unit_test/smart_reactive_ghost_roles/Run()
	// The boarder is opt-in on the Antagonists tab, so only ghosts who ticked it can count as takers
	TEST_ASSERT(ROLE_SYNDICATE_BOARDER in get_all_antag_flags(), "The Syndicate Boarder has no Antagonists tab checkbox, so the ghost count would not check it.")
	if(smart_reactive_ghost_count())
		return // Someone is watching, so every ghost role could find a taker
	var/datum/storyteller/smart_reactive/director = new
	var/datum/round_event_control/ghost_only = smart_reactive_test_event("ghost only", EVENT_TRACK_GHOSTSET)
	ghost_only.typepath = /datum/round_event/ghost_role/syndicate_boarder
	var/datum/round_event_control/has_ai_version = smart_reactive_test_event("has an AI version", EVENT_TRACK_GHOSTSET)
	has_ai_version.typepath = /datum/round_event/ghost_role/void_walker
	var/datum/round_event_control/not_a_ghost_role = smart_reactive_test_event("not a ghost role", EVENT_TRACK_MODERATE)
	TEST_ASSERT(!director.ghost_role_takeable(ghost_only), "A ghost role with no ghosts and no AI version was still pickable.")
	TEST_ASSERT(director.ghost_role_takeable(has_ai_version), "A ghost role with an AI version was skipped.")
	TEST_ASSERT(director.ghost_role_takeable(not_a_ghost_role), "An ordinary event was skipped as a ghost role.")

/// An event the director standby held past its start time warns admins again and waits, instead of firing at once
/datum/unit_test/smart_reactive_standby_rewarn

/datum/unit_test/smart_reactive_standby_rewarn/Run()
	var/datum/maverick_cheats/cheats = GLOB.maverick_cheats
	var/was_halted = SSgamemode.storyteller_halted
	var/datum/round_event_control/held_event = smart_reactive_test_event("held", EVENT_TRACK_MODERATE)
	var/datum/scheduled_event/scheduled = new(held_event, world.time, 0)
	SSgamemode.scheduled_events += scheduled
	cheats.enable("director")
	scheduled.try_fire()
	TEST_ASSERT(scheduled.smart_reactive_held, "The standby did not mark the event as held.")
	cheats.disable("director")
	scheduled.try_fire()
	TEST_ASSERT(scheduled in SSgamemode.scheduled_events, "A held event fired at once when the standby was lifted.")
	TEST_ASSERT(scheduled.start_time > world.time, "A held event was not given a fresh window to cancel.")
	TEST_ASSERT(!scheduled.smart_reactive_held, "A held event stayed marked as held after the new warning.")
	SSgamemode.remove_scheduled_event(scheduled)
	SSgamemode.storyteller_halted = was_halted

/// Meteor waves are used sparingly, and a family just picked is left alone for a while so big gaps get a mix
/datum/unit_test/smart_reactive_event_families

/datum/unit_test/smart_reactive_event_families/Run()
	var/datum/storyteller/smart_reactive/director = new
	var/datum/round_event_control/normal_wave = locate(/datum/round_event_control/meteor_wave) in SSgamemode.control
	var/datum/round_event_control/threatening_wave = locate(/datum/round_event_control/meteor_wave/threatening) in SSgamemode.control
	TEST_ASSERT_NOTNULL(normal_wave, "No meteor wave event to test with.")
	TEST_ASSERT_NOTNULL(threatening_wave, "No threatening meteor wave event to test with.")
	TEST_ASSERT_EQUAL(director.event_family(normal_wave), director.event_family(threatening_wave), "Two meteor waves are not one family.")
	TEST_ASSERT(director.family_weight(normal_wave) < 1, "Meteor waves are not weighted down.")
	TEST_ASSERT(director.family_ready(threatening_wave), "A meteor wave was on cooldown before any was picked.")

	var/weight_before = director.family_weight(threatening_wave)
	director.family_picks[director.event_family(normal_wave)] = list(world.time)
	var/datum/round_event_control/rod = locate(/datum/round_event_control/immovable_rod) in SSgamemode.control
	TEST_ASSERT_NOTNULL(rod, "Missing rod event.")
	TEST_ASSERT(!director.family_ready(rod), "A rod bypassed the meteor cooldown.")
	TEST_ASSERT_EQUAL(director.family_weight(rod), director.family_weight(normal_wave), "Impact events have different repeat penalties.")
	TEST_ASSERT(!director.family_ready(threatening_wave), "A threatening wave was ready right after a normal one was picked.")
	TEST_ASSERT(director.family_weight(threatening_wave) < weight_before, "A recent meteor pick did not lower the family's weight.")
	director.family_picks[director.event_family(normal_wave)] = list(world.time - SMART_REACTIVE_METEOR_COOLDOWN)
	TEST_ASSERT(director.family_ready(threatening_wave), "A meteor wave was still on cooldown after the cooldown ended.")

	var/datum/round_event_control/made_up = smart_reactive_test_event("made up", EVENT_TRACK_MODERATE)
	var/datum/round_event_control/other_made_up = smart_reactive_test_event("other made up", EVENT_TRACK_MODERATE)
	TEST_ASSERT(director.event_family(made_up) != director.event_family(other_made_up), "Two bare event controls shared a family.")

/// A reading with set numbers, for tests that should not depend on who is on the station
/proc/smart_reactive_test_reading(headcount, appetite = 1, readiness = 1, security = 1)
	var/datum/smart_reactive_reading/reading = new
	reading.headcount = headcount
	reading.amas_count = headcount
	reading.appetite = appetite
	reading.readiness = readiness
	reading.security = security
	return reading

/// Intensity 0 stays 0, fractions survive, the range is 0 to 10, and the target follows at once without buying anything
/datum/unit_test/smart_reactive_intensity_settings

/datum/unit_test/smart_reactive_intensity_settings/Run()
	var/datum/storyteller/smart_reactive/director = new
	director.reading = smart_reactive_test_reading(25)
	var/scheduled_before = length(SSgamemode.scheduled_events)

	TEST_ASSERT_EQUAL(director.set_admin_intensity(0), 0, "Setting intensity 0 did not give 0.")
	TEST_ASSERT_EQUAL(director.admin_intensity, 0, "Intensity 0 was stored as something else.")
	TEST_ASSERT_EQUAL(director.intensity_preset(), "Extended", "Intensity 0 is not the Extended preset.")
	TEST_ASSERT_EQUAL(director.target, 0, "The target did not drop to 0 with intensity 0.")

	TEST_ASSERT_EQUAL(director.set_admin_intensity("2.37"), 2.37, "A fractional intensity sent as text was changed.")
	TEST_ASSERT_EQUAL(text2num("[director.admin_intensity]"), 2.37, "A fractional intensity did not survive a round trip through text.")
	TEST_ASSERT_NULL(director.intensity_preset(), "A custom intensity matched a preset.")
	TEST_ASSERT_EQUAL(director.target, director.reading.target_for(director.intensity()), "The target was not updated when the intensity changed.")

	TEST_ASSERT_EQUAL(director.set_admin_intensity(25), SMART_REACTIVE_INTENSITY_MAX, "Intensity was not capped at the maximum.")
	TEST_ASSERT_EQUAL(director.set_admin_intensity(-3), 0, "A negative intensity was allowed.")
	TEST_ASSERT_NULL(director.set_admin_intensity("lots"), "A value that is not a number was accepted.")
	TEST_ASSERT_EQUAL(director.admin_intensity, 0, "A value that is not a number changed the intensity.")

	var/list/presets = SMART_REACTIVE_INTENSITY_PRESETS
	for(var/preset in presets)
		TEST_ASSERT_EQUAL(director.set_admin_intensity(presets[preset]), presets[preset], "The [preset] preset did not set its own value.")
		TEST_ASSERT_EQUAL(director.intensity_preset(), preset, "The [preset] preset was not recognised.")

	TEST_ASSERT_EQUAL(director.bought_count, 0, "Changing the intensity bought an event.")
	TEST_ASSERT_EQUAL(length(SSgamemode.scheduled_events), scheduled_before, "Changing the intensity scheduled an event.")

/// A gap bigger than any single event still picks something, the biggest events, instead of nothing
/datum/unit_test/smart_reactive_high_intensity

/datum/unit_test/smart_reactive_high_intensity/Run()
	var/datum/storyteller/smart_reactive/director = new
	var/datum/round_event_control/small = smart_reactive_test_event("small", EVENT_TRACK_MODERATE)
	var/datum/round_event_control/big = smart_reactive_test_event("big", EVENT_TRACK_MAJOR)
	var/datum/round_event_control/bigger = smart_reactive_test_event("bigger", EVENT_TRACK_MAJOR, list(TAG_DESTRUCTIVE))
	var/list/real_pools = SSgamemode.event_pools
	SSgamemode.event_pools = list(
		EVENT_TRACK_MUNDANE = list(),
		EVENT_TRACK_MODERATE = list(small),
		EVENT_TRACK_MAJOR = list(big, bigger),
		EVENT_TRACK_CREWSET = list(),
		EVENT_TRACK_GHOSTSET = list(),
	)
	for(var/i in 1 to 10)
		var/datum/round_event_control/picked = director.pick_event(500, 600)
		TEST_ASSERT(picked == big || picked == bigger, "A huge gap picked [picked ? picked.name : "nothing"] instead of one of the biggest events.")
	SSgamemode.event_pools = real_pools

	// Our own waiting picks are counted, so a huge gap cannot pile up events without end
	var/datum/scheduled_event/waiting = new(small, world.time + 10 MINUTES, 0)
	waiting.smart_reactive_entry = list("size" = 1)
	SSgamemode.scheduled_events += waiting
	TEST_ASSERT(director.queued_threats() >= 1, "A waiting pick of ours was not counted.")
	SSgamemode.remove_scheduled_event(waiting)

/// The advisory follows the director's numbers per head, keeps numbers and picks out of the crew's report, and only runs for Smart Reactive
/datum/unit_test/smart_reactive_advisory

/datum/unit_test/smart_reactive_advisory/Run()
	// Solo and a big AMAS crew at the same settings get the same advisory
	var/datum/smart_reactive_reading/solo = smart_reactive_test_reading(1)
	var/datum/smart_reactive_reading/crowd = smart_reactive_test_reading(60)
	var/list/solo_forecast = smart_reactive_forecast(solo, solo.target_for(1))
	var/list/crowd_forecast = smart_reactive_forecast(crowd, crowd.target_for(1))
	TEST_ASSERT_EQUAL(solo_forecast["level"], crowd_forecast["level"], "A big AMAS crew changed the advisory on its own.")
	TEST_ASSERT_EQUAL(solo_forecast["level"], SMART_REACTIVE_ADVISORY_ORANGE, "An ordinary shift is not Orange Star.")

	TEST_ASSERT_EQUAL(smart_reactive_forecast(crowd, crowd.target_for(0))["level"], SMART_REACTIVE_ADVISORY_WHITE_DWARF, "Intensity 0 is not White Dwarf.")
	TEST_ASSERT_EQUAL(smart_reactive_forecast(crowd, crowd.target_for(10))["level"], SMART_REACTIVE_ADVISORY_CERTAIN_DEATH, "Intensity 10 is not Certain Death.")
	var/list/quiet_with_antags = smart_reactive_forecast(crowd, crowd.target_for(0.1), roundstart_antags = 1)
	TEST_ASSERT_NOTEQUAL(quiet_with_antags["level"], SMART_REACTIVE_ADVISORY_GREEN, "A shift with roundstart antagonists was called Green Star.")
	for(var/level in SMART_REACTIVE_ADVISORY_BANDS)
		TEST_ASSERT(findtext(smart_reactive_advisory_text(level), level), "The advisory text for [level] does not name it.")

	// Nothing classified reaches the crew: no numbers, no event names
	var/datum/storyteller/smart_reactive/director = new
	director.reading = smart_reactive_test_reading(12, appetite = 1.4)
	var/datum/round_event_control/picked = smart_reactive_test_event("Secret Test Event", EVENT_TRACK_MAJOR)
	director.residuals += list(list("size" = 10, "at" = world.time, "event" = picked, "checked" = TRUE))
	var/regex/digits = regex(@"\d")
	var/list/plain_levels = SMART_REACTIVE_ADVISORY_BANDS + SMART_REACTIVE_ADVISORY_WHITE_DWARF + SMART_REACTIVE_ADVISORY_PULSAR
	for(var/i in 1 to 20)
		var/list/advisory = director.make_advisory()
		TEST_ASSERT(!findtext(advisory["text"], picked.name), "The advisory named an event the director picked.")
		if(advisory["level"] in plain_levels) // A station trait's joke advisory may scramble its own text
			TEST_ASSERT(!digits.Find(advisory["text"]), "The advisory showed numbers: [advisory["text"]]")
	TEST_ASSERT_NOTNULL(director.advisory, "The director did not remember its advisory.")

	// Only Smart Reactive adds an advisory
	var/datum/storyteller/real_storyteller = SSgamemode.storyteller
	SSgamemode.storyteller = new /datum/storyteller
	TEST_ASSERT_NULL(SSgamemode.maverick_advisory_section(), "Another storyteller got a Smart Reactive advisory.")
	SSgamemode.storyteller = director
	TEST_ASSERT_NOTNULL(SSgamemode.maverick_advisory_section(), "Smart Reactive got no advisory.")
	SSgamemode.storyteller = real_storyteller

	// The report goes out once a round, so station goals are not rolled twice
	var/was_sent = SSgamemode.maverick_trait_report_sent
	SSgamemode.maverick_trait_report_sent = TRUE
	var/goals_before = length(SSstation.get_station_goals())
	TEST_ASSERT_EQUAL(SSgamemode.send_trait_report(), FALSE, "The roundstart report went out a second time.")
	TEST_ASSERT_EQUAL(length(SSstation.get_station_goals()), goals_before, "A second report rolled station goals again.")
	SSgamemode.maverick_trait_report_sent = was_sent

/// With someone who wants fights, threats skip player minimums written for crews of people, and outweigh meteors and rods
/datum/unit_test/smart_reactive_solo_threats

/datum/unit_test/smart_reactive_solo_threats/Run()
	var/datum/storyteller/smart_reactive/director = new
	var/datum/smart_reactive_reading/reading = smart_reactive_test_reading(14, appetite = 1.8)
	director.reading = reading
	var/datum/round_event_control/monster = smart_reactive_test_event("monster", EVENT_TRACK_MAJOR, list(TAG_COMBAT, TAG_NPC_ANTAG))
	monster.min_players = 30
	var/datum/round_event_control/rocks = smart_reactive_test_event("rocks", EVENT_TRACK_MAJOR, list(TAG_DESTRUCTIVE, TAG_SPACE))
	rocks.min_players = 30

	reading.fighter_present = FALSE
	TEST_ASSERT(!director.can_pick(monster, 14), "A threat skipped its player minimum with nobody wanting fights.")
	reading.fighter_present = TRUE
	TEST_ASSERT(director.can_pick(monster, 14), "A threat stayed locked behind its player minimum for a crowd that wants fights.")
	TEST_ASSERT(!director.can_pick(rocks, 14), "A hazard with nobody to fight skipped its player minimum.")

	rocks.min_players = 0
	monster.smart_reactive_size = 20
	rocks.smart_reactive_size = 20
	var/datum/round_event_control/small_monster = smart_reactive_test_event("small monster", EVENT_TRACK_MODERATE, list(TAG_COMBAT))
	small_monster.smart_reactive_size = 9
	var/datum/round_event_control/small_hazard = smart_reactive_test_event("small hazard", EVENT_TRACK_MODERATE, list(TAG_DESTRUCTIVE))
	small_hazard.smart_reactive_size = 9
	var/list/real_pools = SSgamemode.event_pools
	SSgamemode.event_pools = list(
		EVENT_TRACK_MUNDANE = list(),
		EVENT_TRACK_MODERATE = list(small_monster, small_hazard),
		EVENT_TRACK_MAJOR = list(monster, rocks),
		EVENT_TRACK_CREWSET = list(),
		EVENT_TRACK_GHOSTSET = list(),
	)
	var/threats = 0
	var/small_hazards = 0
	var/small_threats = 0
	for(var/i in 1 to 100)
		var/datum/round_event_control/picked = director.pick_event(20, 25)
		if(picked == monster || picked == small_monster)
			threats++
		if(picked == small_monster)
			small_threats++
		if(picked == small_hazard)
			small_hazards++
	TEST_ASSERT(threats >= 65, "Only [threats] of 100 picks were threats for a crowd that craves blood.")
	TEST_ASSERT(small_threats > 0, "A smaller threat was never picked for a big gap, even for fighters.")
	TEST_ASSERT_EQUAL(small_hazards, 0, "A small hazard was picked for a big gap.")
	SSgamemode.event_pools = real_pools

/// The voidwalker's AI-run stand-in spawns when nobody takes the role
/datum/unit_test/amas_wild_voidwalker_spawns

/datum/unit_test/amas_wild_voidwalker_spawns/Run()
	var/datum/round_event/ghost_role/void_walker/event = new
	var/turf/spot = run_loc_floor_bottom_left
	TEST_ASSERT_EQUAL(event.spawn_wild_instead(spot), SUCCESSFUL_SPAWN, "The wild voidwalker did not spawn.")
	var/mob/living/wild = locate(/mob/living/basic/voidwalker/wild) in spot
	TEST_ASSERT_NOTNULL(wild, "No wild voidwalker stood where it was spawned.")
	TEST_ASSERT_NOTNULL(wild.ai_controller, "The wild voidwalker has no AI to run it.")
	qdel(wild)
	// A new round event puts itself on the running list and nothing takes it off, so the test does
	SSevents.running -= event
	event.spawned_mobs?.Cut()
	qdel(event)

/// Summon Events adds wizard events to Smart Reactive's picks and raises its intensity, without shutting off normal events
/datum/unit_test/smart_reactive_summon_events

/datum/unit_test/smart_reactive_summon_events/Run()
	var/was_wizardmode = SSevents.wizardmode
	var/was_upper = SSevents.frequency_upper
	var/datum/storyteller/smart_reactive/director = new
	var/datum/round_event_control/normal = smart_reactive_test_event("normal", EVENT_TRACK_MODERATE)
	var/datum/round_event_control/wizard_one = new /datum/round_event_control/wizard/magical_rain
	var/datum/round_event_control/wizard_two = new /datum/round_event_control/wizard/object_rain
	var/list/real_uncategorized = SSgamemode.uncategorized
	SSgamemode.uncategorized = list(wizard_one)

	SSevents.wizardmode = FALSE
	var/normal_before = normal.can_spawn_event(0)
	TEST_ASSERT(!wizard_one.can_spawn_event(0), "A wizard event could run without Summon Events.")
	TEST_ASSERT_EQUAL(director.summon_events_factor(), 1, "Intensity was raised without Summon Events.")
	TEST_ASSERT(!(wizard_one in director.candidate_events()), "A wizard event was in the picks without Summon Events.")

	// The first cast, as summon_events() leaves things
	SSevents.wizardmode = TRUE
	SSevents.frequency_upper = 5 MINUTES
	TEST_ASSERT_EQUAL(normal.can_spawn_event(0), normal_before, "Summon Events changed whether a normal event can run.")
	TEST_ASSERT_EQUAL(director.summon_events_factor(), SMART_REACTIVE_SUMMON_EVENTS_FIRST, "The first cast did not raise intensity.")
	TEST_ASSERT(wizard_one in director.candidate_events(), "A wizard event was not in the picks under Summon Events.")
	TEST_ASSERT(director.event_family(wizard_one) != director.event_family(wizard_two), "Two different wizard events count as one family, so only one could come up at a time.")

	// Two more casts take two minutes off the upper bound
	SSevents.frequency_upper = 3 MINUTES
	TEST_ASSERT_EQUAL(director.summon_events_factor(), SMART_REACTIVE_SUMMON_EVENTS_FIRST + 2 * SMART_REACTIVE_SUMMON_EVENTS_PER_CAST, "Further casts did not raise intensity again.")
	director.check_summon_events()
	TEST_ASSERT(findtext(director.decisions[length(director.decisions)], "Summon Events is active"), "Summon Events was not noted in the decision log.")

	SSevents.wizardmode = was_wizardmode
	SSevents.frequency_upper = was_upper
	SSgamemode.uncategorized = real_uncategorized
	// Object rain's admin setup points back at its event, and events don't clear that on delete, so it would hard delete
	wizard_two.admin_setup.Cut()
	qdel(wizard_one)
	qdel(wizard_two)

/// Smart Reactive is the storyteller even when the server's config leaves DEFAULT_STORYTELLER out, so no storyteller vote starts
/datum/unit_test/smart_reactive_skips_storyteller_vote

/datum/unit_test/smart_reactive_skips_storyteller_vote/Run()
	var/datum/config_entry/string/default_storyteller/entry_type = /datum/config_entry/string/default_storyteller
	TEST_ASSERT_EQUAL(text2path(initial(entry_type.default)), /datum/storyteller/smart_reactive, "With DEFAULT_STORYTELLER left out of the config, the roundstart storyteller vote would start instead of Smart Reactive.")
