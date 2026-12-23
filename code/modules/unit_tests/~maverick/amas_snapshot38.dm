/**
 * Snapshot 38: an arrest ends cleanly after booking. The prisoner goes to the main brig, the officer brings in the gun the
 * suspect dropped, nobody holds a grudge against someone booked, and a new charge does not read as a release.
 */
/datum/unit_test/amas_arrest_ends

/datum/unit_test/amas_arrest_ends/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/carbon/human/prisoner = amas_test_person(locate(start.x + 1, start.y, start.z), "Arrest Test")
	allocated += prisoner
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(prisoner)
	entry.add_charge("Arrest test", 2, "test", prisoner)
	officer.hostile_until[WEAKREF(prisoner)] = world.time + 5 MINUTES

	var/datum/amas_task/arrest/arrest = new(officer)
	arrest.set_suspect(prisoner)
	officer.give_task(arrest)
	var/obj/item/gun/energy/laser/gun = allocate(/obj/item/gun/energy/laser)
	prisoner.put_in_hands(gun)
	prisoner.dropItemToGround(gun)
	TEST_ASSERT(isturf(gun.loc), "The test could not put the suspect's gun on the floor.")
	prisoner.set_handcuffed(new /obj/item/restraints/handcuffs(prisoner))
	arrest.start_escort(officer.body)
	TEST_ASSERT_EQUAL(gun.loc, officer.body, "The officer left the suspect's dropped gun on the floor.")
	if(isnull(arrest.cell_turf))
		TEST_NOTICE(src, "This map has no brig cell for the officer, so booking was not checked.")
		amas_test_reset_wanted()
		return
	var/obj/machinery/status_display/door_timer/timer = arrest.cell_timer_ref?.resolve()
	if(timer)
		var/main_brig_free = FALSE
		for(var/obj/machinery/status_display/door_timer/other as anything in SSmachines.get_machines_by_type(/obj/machinery/status_display/door_timer))
			if(other.z == officer.body.z && !other.timing && !(other.machine_stat & (NOPOWER|BROKEN)) && amas_cell_inside(other) && amas_brig_cell_rank(other) == 1)
				main_brig_free = TRUE
		if(main_brig_free)
			TEST_ASSERT_EQUAL(amas_brig_cell_rank(timer), 1, "The officer took the prisoner to [timer.name] with a main brig cell free.")

	prisoner.forceMove(arrest.cell_turf)
	officer.body.forceMove(get_step(arrest.cell_turf, NORTH) || arrest.cell_turf)
	arrest.jail(officer.body)
	TEST_ASSERT(entry.jailed, "The prisoner was not booked.")
	TEST_ASSERT(gun.loc != officer.body, "The officer kept the seized gun after booking.")
	TEST_ASSERT_EQUAL(officer.priority_of(prisoner), 0, "The officer still wants a booked prisoner, so they would be cuffed and booked again.")
	entry.add_charge("Second test charge", 2, "test", prisoner)
	TEST_ASSERT(entry.jailed, "A new charge on a prisoner let them out.")
	var/datum/record/crew/record = entry.get_record()
	if(record)
		TEST_ASSERT_EQUAL(record.wanted_status, WANTED_PRISONER, "A new charge took a prisoner off the prisoner record.")
	timer?.timer_end(forced = TRUE)
	amas_test_reset_wanted()

/// A unit shut behind a door it has no access for sees the door as shut to it, and the core's opening sets it walking again
/datum/unit_test/amas_trapped_unit

/datum/unit_test/amas_trapped_unit/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/generic/assistant = amas_test_responder(start, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += assistant.body
	assistant.paused = TRUE
	var/turf/door_spot = locate(start.x + 1, start.y, start.z)
	var/obj/machinery/door/airlock/security/door = allocate(/obj/machinery/door/airlock/security, door_spot)
	door.req_access = list(ACCESS_SECURITY)
	var/list/shut = amas_doors_shut_to(start, door_spot, EAST, assistant.body)
	TEST_ASSERT(door in shut, "An assistant saw a security door as open to them.")

	var/list/old_public = SSamas.public_areas
	SSamas.public_areas = list()
	var/list/exits = amas_trapped_exits(assistant.body)
	if(isnull(exits))
		TEST_NOTICE(src, "The test room is open to more than [AMAS_TRAPPED_SEARCH_TILES] tiles, so the shut in check was not run.")
	else
		TEST_ASSERT(assistant.check_trapped(), "A unit shut in a room did not notice.")
		TEST_ASSERT(assistant.trapped_called, "A unit shut in a room did not ask to be let out.")
	SSamas.public_areas = old_public

	assistant.give_ups_in_a_row = 3
	assistant.stranded_until = world.time + 5 MINUTES
	SSamas.open_for_trapped(WEAKREF(door), WEAKREF(assistant))
	TEST_ASSERT_EQUAL(assistant.stranded_until, 0, "The unit kept waiting after its door was opened.")
	TEST_ASSERT_EQUAL(assistant.give_ups_in_a_row, 0, "The unit remembered its failed routes after its door was opened.")

/// The strike shuttle's doors open for whoever it brings: station officers sent as backup sat behind the ferry's brig door
/datum/unit_test/amas_strike_shuttle_doors

/datum/unit_test/amas_strike_shuttle_doors/Run()
	var/obj/docking_port/stationary/dock = SSshuttle.getDock(AMAS_STRIKE_SHUTTLE_DOCK)
	if(isnull(dock) || dock.get_docked())
		TEST_NOTICE(src, "No free ferry dock on this map, so the strike shuttle doors were not checked.")
		return
	var/datum/amas_strike_shuttle/run = SSamas.build_strike_shuttle()
	TEST_ASSERT(run, "No strike shuttle was built.")
	for(var/turf/spot as anything in run.shuttle_turfs())
		for(var/obj/machinery/door/door in spot)
			TEST_ASSERT(!length(door.req_access) && !length(door.req_one_access), "[door] on the strike shuttle still wants access, so a team could be shut in.")
	qdel(run)
