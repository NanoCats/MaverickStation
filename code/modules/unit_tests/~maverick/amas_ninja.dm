/// Leadership's Dec 31 ninja notes: the spider charge works in any round, and security notices a ninja's hacking
/datum/unit_test/amas_ninja
	abstract_type = /datum/unit_test/amas_ninja

/datum/unit_test/amas_ninja/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// Every ninja gets the bombing objective, so the spider charge has an area to go off in, however few crew there are
/datum/unit_test/amas_ninja/bomb_objective

/datum/unit_test/amas_ninja/bomb_objective/Run()
	var/datum/antagonist/ninja/ninja = new
	ninja.addObjectives()
	var/datum/objective/plant_explosive/bomb = locate() in ninja.objectives
	TEST_ASSERT(bomb, "A ninja in a small round got no bombing objective.")
	TEST_ASSERT(bomb.detonation_location, "The bombing objective had no area to plant the charge in.")
	TEST_ASSERT(istype(ninja.objectives[length(ninja.objectives)], /datum/objective/survive), "The survival objective was not left last.")
	QDEL_LIST(ninja.objectives)
	qdel(ninja)

/// An officer who sees someone hack a door books them once, not once per door
/datum/unit_test/amas_ninja/hack_seen

/datum/unit_test/amas_ninja/hack_seen/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/mob/living/carbon/human/consistent/hacker = allocate(/mob/living/carbon/human/consistent, tile(2, 0))
	hacker.fully_replace_character_name(hacker.real_name, "Door Hacker")
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(3, 0))
	TEST_ASSERT(SSamas.ninja_hack_seen(hacker, door), "An officer watching a door get hacked did nothing.")
	var/datum/amas_wanted/entry = SSamas.find_wanted(hacker)
	TEST_ASSERT(entry && entry.stars >= AMAS_HACK_STARS, "Hacking a door in front of an officer did not raise the stars to [AMAS_HACK_STARS].")
	TEST_ASSERT(!SSamas.ninja_hack_seen(hacker, door), "The next door straight after made a second hacking charge.")
	SSamas.hack_charge_cooldowns.Cut()
	amas_test_reset_wanted()

/// A network alert from a hacked machine sends a free officer to look, with nobody watching
/datum/unit_test/amas_ninja/hack_alert

/datum/unit_test/amas_ninja/hack_alert/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/obj/machinery/computer/records/security/console = allocate(/obj/machinery/computer/records/security, tile(4, 0))
	SSamas.hack_alerts[WEAKREF(console)] = world.time
	officer.end_task()
	officer.next_anomaly_check = INFINITY
	officer.next_hack_alert_check = 0
	officer.check_urgent()
	var/datum/amas_task/investigate_anomaly/hack/answer = officer.current_task
	TEST_ASSERT(istype(answer), "A free officer did not answer the network alert, and is [officer.current_task || "doing nothing"].")
	TEST_ASSERT_EQUAL(answer.target, console, "The officer went to the wrong place for the network alert.")
	officer.end_task()
	SSamas.hack_alerts.Cut()
