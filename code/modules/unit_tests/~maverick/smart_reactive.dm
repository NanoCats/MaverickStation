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
