/// Smart Reactive and the event population keep people, automatons and cyborgs apart, and count a downed cyborg as a casualty (Aeri)
/datum/unit_test/smart_reactive_split_counts

/datum/unit_test/smart_reactive_split_counts/Run()
	var/turf/here = run_loc_floor_bottom_left
	if(!is_station_level(here.z))
		return // The test area is off the station on this map, so the station check would fail for everyone
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(here, janitor_job)
	allocated += automaton
	var/datum/amas_brain/janitor/janitor = new(automaton, here, null, janitor_job)
	janitor.paused = TRUE
	var/model = /mob/living/silicon/robot/model/engineering
	var/datum/amas_watchdog/watchdog = SSamas.watchdog_for_model(model)
	TEST_ASSERT_NOTNULL(watchdog, "No watchdog builds engineering cyborgs.")
	var/mob/living/silicon/robot/borg = allocate(model, here)
	var/datum/amas_brain/borg_brain = new watchdog.dispatch_brain(borg, here, watchdog)
	borg_brain.paused = TRUE

	var/list/amas_bodies = list()
	amas_bodies[automaton] = janitor
	amas_bodies[borg] = borg_brain
	var/datum/smart_reactive_reading/reading = new
	reading.read_crew(amas_bodies)
	TEST_ASSERT_EQUAL(reading.amas_count, 2, "The reading did not count both AMAS units.")
	TEST_ASSERT_EQUAL(reading.automaton_count, 1, "The reading did not count the automaton as an automaton.")
	TEST_ASSERT_EQUAL(reading.cyborg_count, 1, "The reading did not count the cyborg as a cyborg.")

	SSgamemode.update_crew_infos()
	TEST_ASSERT(SSgamemode.amas_automaton_players >= 1, "The event population did not count the automaton.")
	TEST_ASSERT(SSgamemode.amas_cyborg_players >= 1, "The event population did not count the cyborg.")
	TEST_ASSERT(SSgamemode.amas_automaton_players + SSgamemode.amas_cyborg_players <= SSgamemode.active_players, "AMAS counts add up to more than the active players.")
	TEST_ASSERT(SSgamemode.amas_automaton_crew + SSgamemode.amas_cyborg_crew <= SSgamemode.active_crew, "AMAS crew counts add up to more than the active crew.")
	TEST_ASSERT(SSgamemode.amas_automaton_crew >= 1, "The automaton janitor was left out of the event population.")

	// A cyborg out of power is down, and a dead one is a recent death, like any other crew member
	var/datum/smart_reactive_reading/casualties = new
	borg.death()
	casualties.read_casualty(borg, amas_bodies)
	TEST_ASSERT_EQUAL(casualties.recent_deaths, 1, "A cyborg that just died did not count as a recent death.")
