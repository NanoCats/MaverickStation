/// An officer going off duty leaves its weapons on the armory desk and its kit in a locker, and the warden racks the weapons
/datum/unit_test/amas_officer_off_duty
	var/list/old_areas = list()

/datum/unit_test/amas_officer_off_duty/Run()
	var/turf/corner = run_loc_floor_bottom_left
	for(var/obj/item/thing in corner)
		qdel(thing)
	var/turf/desk_turf = locate(corner.x + 2, corner.y, corner.z)
	var/turf/locker_turf = locate(corner.x, corner.y + 2, corner.z)
	var/turf/rack_turf = locate(corner.x + 4, corner.y + 2, corner.z)
	var/area/station/security/warden/office = new
	var/area/station/security/lockers/locker_room = new
	var/area/station/security/armory/armory = new
	old_areas[desk_turf] = desk_turf.loc
	old_areas[locker_turf] = locker_turf.loc
	old_areas[rack_turf] = rack_turf.loc
	set_turfs_to_area(list(desk_turf), office)
	set_turfs_to_area(list(locker_turf), locker_room)
	set_turfs_to_area(list(rack_turf), armory)
	var/obj/structure/table/desk = allocate(/obj/structure/table, desk_turf)
	var/obj/structure/closet/secure_closet/security/locker = allocate(/obj/structure/closet/secure_closet/security, locker_turf)
	for(var/obj/item/thing in locker)
		qdel(thing)
	locker.locked = FALSE
	allocate(/obj/structure/rack, rack_turf)

	var/datum/amas_brain/security/officer = amas_test_responder(locate(corner.x + 1, corner.y + 1, corner.z), /datum/job/security_officer, /datum/amas_brain/security)
	var/mob/living/carbon/human/body = officer.body
	allocated += body
	// Officers wear the security MODsuit built into their frame, which stays on; the rest of their kit goes back
	var/list/weapons = officer.weapons_to_turn_in()
	TEST_ASSERT(locate(/obj/item/gun/energy) in weapons, "The officer has no gun to turn in.")
	var/list/gear = officer.gear_to_turn_in()
	TEST_ASSERT(length(gear), "The officer has no kit to turn in.")
	for(var/obj/item/worn as anything in gear)
		var/obj/item/mod/control/suit = body.back
		TEST_ASSERT(!(istype(suit) && (worn == suit || (worn in suit.get_parts()))), "The officer would turn in \the [worn] of its built-in suit.")

	// Recalling an officer sends it to turn its kit in first
	officer.recall("test")
	TEST_ASSERT(officer.going_off_duty, "A recalled officer did not go off duty.")
	TEST_ASSERT(!officer.leaving, "A recalled officer left before turning in its gear.")
	officer.work_off_duty()
	var/datum/amas_task/turn_in_weapons/weapons_task = officer.current_task
	TEST_ASSERT(istype(weapons_task), "Off duty, the officer did not head for the armory desk.")
	TEST_ASSERT_EQUAL(weapons_task.target, desk, "The officer picked the wrong armory desk.")
	weapons_task.do_job(body)
	for(var/obj/item/weapon as anything in weapons)
		TEST_ASSERT_EQUAL(weapon.loc, desk_turf, "\The [weapon] did not end up on the armory desk.")
		TEST_ASSERT(SSamas.is_turned_in(weapon), "\The [weapon] on the desk is not marked as turned in.")
	TEST_ASSERT(!length(officer.weapons_to_turn_in()), "The officer kept a weapon.")
	officer.finish_task()

	officer.work_off_duty()
	var/datum/amas_task/turn_in_gear/gear_task = officer.current_task
	TEST_ASSERT(istype(gear_task), "Off duty, the officer did not head for a locker.")
	TEST_ASSERT_EQUAL(gear_task.target, locker, "The officer picked the wrong locker.")
	gear_task.do_job(body)
	for(var/obj/item/worn as anything in gear)
		TEST_ASSERT_EQUAL(worn.loc, locker, "\The [worn] did not end up in the locker.")
	TEST_ASSERT(!locker.opened, "The officer left the locker open.")
	officer.finish_task()

	TEST_ASSERT(officer.work_off_duty(), "With its kit turned in, the officer did not leave.")
	TEST_ASSERT(officer.leaving, "With its kit turned in, the officer is not leaving.")

	// The warden racks what was turned in
	var/datum/amas_brain/security/warden/warden = amas_test_responder(locate(corner.x + 3, corner.y + 1, corner.z), /datum/job/warden, /datum/amas_brain/security/warden)
	allocated += warden.body
	var/obj/item/gun/energy/gun = locate() in desk_turf
	TEST_ASSERT(warden.out_of_place(gun), "A turned-in gun on the desk is not out of place for the warden.")
	var/datum/amas_task/put_away/put_away = new(warden)
	put_away.target = gun
	put_away.do_job(warden.body)
	put_away.do_job(warden.body)
	qdel(put_away)
	TEST_ASSERT_EQUAL(gun.loc, rack_turf, "The warden did not rack the turned-in gun.")
	TEST_ASSERT(!SSamas.is_turned_in(gun), "A racked gun is still marked as turned in.")

/datum/unit_test/amas_officer_off_duty/Destroy()
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	old_areas = null
	SSamas.armory_turn_ins.Cut()
	return ..()

/// An AMAS officer hands over to player security: it stops making new arrests, finishes the one it is on, then goes off duty
/datum/unit_test/amas_officer_handoff

/datum/unit_test/amas_officer_handoff/Run()
	amas_test_reset_wanted()
	var/turf/corner = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(corner, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.assignment = SSamas.watchdogs[/datum/amas_watchdog/security]
	TEST_ASSERT(officer.hands_off_to_players(), "A plain AMAS officer does not hand over to player security.")

	var/mob/living/carbon/human/player_officer = amas_test_crew(locate(corner.x + 5, corner.y + 4, corner.z), "Player Officer")
	player_officer.mind.set_assigned_role(SSjob.get_job_type(/datum/job/security_officer))
	GLOB.player_list += player_officer
	var/old_delay = SSamas.security_handoff_delay
	SSamas.security_handoff_delay = 0

	// Mid-arrest, it keeps going
	var/mob/living/carbon/human/suspect = amas_test_crew(locate(corner.x + 2, corner.y, corner.z), "Suspect Test")
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Test crime", 3, "test")
	entry.seen(suspect)
	var/datum/amas_task/arrest/arrest = new(officer)
	arrest.set_suspect(suspect)
	officer.give_task(arrest)
	TEST_ASSERT(!officer.check_recall(), "The officer dropped an arrest in progress for player security.")
	TEST_ASSERT(officer.handing_off, "The officer did not start handing over to player security.")
	TEST_ASSERT_EQUAL(officer.current_task, arrest, "The officer lost its arrest while handing over.")

	// A new suspect gets left to the players
	officer.end_task()
	officer.check_danger()
	TEST_ASSERT(!istype(officer.current_task, /datum/amas_task/arrest), "An officer handing over started a new arrest.")

	// With nothing in hand it goes off duty
	TEST_ASSERT(officer.check_recall(), "The officer did not go off duty with player security aboard.")
	TEST_ASSERT(officer.going_off_duty, "The officer is not going off duty.")

	SSamas.security_handoff_delay = old_delay
	GLOB.player_list -= player_officer
	amas_test_reset_wanted()

/// Security can ask the warden for a weapon on blue alert. On green the answer is no, from amber up the armory is open.
/datum/unit_test/amas_warden_weapon_request
	var/list/old_areas = list()

/datum/unit_test/amas_warden_weapon_request/Run()
	var/turf/corner = run_loc_floor_bottom_left
	for(var/obj/item/thing in corner)
		qdel(thing)
	var/turf/desk_turf = locate(corner.x + 2, corner.y, corner.z)
	var/turf/rack_turf = locate(corner.x + 4, corner.y + 2, corner.z)
	var/area/station/security/warden/office = new
	var/area/station/security/armory/armory = new
	old_areas[desk_turf] = desk_turf.loc
	old_areas[rack_turf] = rack_turf.loc
	set_turfs_to_area(list(desk_turf), office)
	set_turfs_to_area(list(rack_turf), armory)
	allocate(/obj/structure/table, desk_turf)
	allocate(/obj/structure/rack, rack_turf)
	var/obj/item/gun/energy/laser/laser = allocate(/obj/item/gun/energy/laser, rack_turf)
	var/obj/item/gun/ballistic/shotgun/riot/shotgun = allocate(/obj/item/gun/ballistic/shotgun/riot, rack_turf)

	var/datum/amas_brain/security/warden/warden = amas_test_responder(locate(corner.x + 3, corner.y + 1, corner.z), /datum/job/warden, /datum/amas_brain/security/warden)
	allocated += warden.body
	var/mob/living/carbon/human/officer = amas_test_crew(locate(corner.x + 1, corner.y + 1, corner.z), "Officer Test")
	officer.mind.set_assigned_role(SSjob.get_job_type(/datum/job/security_officer))
	var/mob/living/carbon/human/clown = amas_test_crew(locate(corner.x + 1, corner.y + 2, corner.z), "Clown Test")

	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	TEST_ASSERT(warden.take_weapon_request(officer, "Warden, requesting a shotgun", null), "The warden ignored a weapon request on green.")
	TEST_ASSERT_NULL(warden.current_task, "The warden handed out a weapon on green.")

	SSsecurity_level.set_level(SEC_LEVEL_BLUE, FALSE)
	TEST_ASSERT(!warden.take_weapon_request(clown, "Warden, requesting a shotgun", null), "The warden took a weapon request from outside Security.")
	TEST_ASSERT(!warden.take_weapon_request(officer, "Nice weather in the bar", null), "Small talk counted as a weapon request.")
	TEST_ASSERT(warden.take_weapon_request(officer, "Warden, requesting a shotgun", null), "The warden ignored a weapon request on blue.")
	var/datum/amas_task/issue_weapon/issue = warden.current_task
	TEST_ASSERT(istype(issue), "The warden did not go to fetch a weapon on blue.")
	TEST_ASSERT_EQUAL(issue.target, shotgun, "The warden did not fetch the shotgun that was asked for.")
	issue.do_job(warden.body)
	issue.do_job(warden.body)
	TEST_ASSERT_EQUAL(shotgun.loc, desk_turf, "The shotgun did not end up on the armory desk.")
	TEST_ASSERT(!warden.out_of_place(shotgun), "The warden would rack a weapon it just handed out.")
	warden.end_task()
	TEST_ASSERT(warden.take_weapon_request(officer, "Warden, I need a gun", null), "A second request got no answer.")
	TEST_ASSERT_NULL(warden.current_task, "The warden handed the same officer a second weapon right away.")
	TEST_ASSERT_EQUAL(laser.loc, rack_turf, "The laser left the rack.")

	SSsecurity_level.set_level(SEC_LEVEL_AMBER, FALSE)
	TEST_ASSERT(amas_armory_should_open(), "The armory does not open on amber.")

/datum/unit_test/amas_warden_weapon_request/Destroy()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	old_areas = null
	return ..()
