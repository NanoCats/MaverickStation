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
		TEST_ASSERT(amas_brig_cell_rank(timer) <= 2, "The officer took the prisoner to [timer.name], a department post's holding cell.")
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
	var/obj/machinery/amas_ai_core/old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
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
	SSamas.ai_core = old_core
	TEST_ASSERT_EQUAL(assistant.stranded_until, 0, "The unit kept waiting after its door was opened.")
	TEST_ASSERT_EQUAL(assistant.give_ups_in_a_row, 0, "The unit remembered its failed routes after its door was opened.")

/**
 * The strike shuttle seats a team where it can walk off: station officers sent as backup sat behind the ferry's
 * CentCom brig door. The doors keep their access, so nothing else aboard opens up for the crew.
 */
/datum/unit_test/amas_strike_shuttle_doors

/datum/unit_test/amas_strike_shuttle_doors/Run()
	var/obj/docking_port/stationary/dock = SSshuttle.getDock(AMAS_STRIKE_SHUTTLE_DOCK)
	if(isnull(dock) || dock.get_docked())
		TEST_NOTICE(src, "No free ferry dock on this map, so the strike shuttle seating was not checked.")
		return
	var/datum/amas_strike_shuttle/run = SSamas.build_strike_shuttle()
	TEST_ASSERT(run, "No strike shuttle was built.")
	var/list/zone = run.open_zone()
	TEST_ASSERT(length(zone), "The strike shuttle has no part anyone can walk out of.")
	var/locked_doors = 0
	for(var/turf/spot as anything in run.shuttle_turfs())
		for(var/obj/machinery/door/door in spot)
			if(length(door.req_access) || length(door.req_one_access))
				locked_doors++
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(amas_test_person(run_loc_floor_bottom_left, "Seating Target"))
	run.board_team(entry, AMAS_REINFORCEMENT_COUNT, /datum/amas_brain/security/reinforcement, AMAS_MAXTAC_SQUAD_ROLES)
	for(var/mob/living/member as anything in run.crew_bodies())
		allocated += member
		TEST_ASSERT(zone[get_turf(member)], "[member] was seated behind a door they may not be able to open.")
	var/locked_after = 0
	for(var/turf/spot as anything in run.shuttle_turfs())
		for(var/obj/machinery/door/door in spot)
			if(length(door.req_access) || length(door.req_one_access))
				locked_after++
	TEST_ASSERT_EQUAL(locked_after, locked_doors, "Boarding a team changed the access on the shuttle's doors.")
	qdel(run)
	amas_test_reset_wanted()

/// The permanent brig: once booked, the prisoner stays booked. No grudge recuffs them, and a new charge does not read as a release.
/datum/unit_test/amas_perma_no_loop

/datum/unit_test/amas_perma_no_loop/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/carbon/human/prisoner = amas_test_person(locate(start.x + 1, start.y, start.z), "Perma Test")
	allocated += prisoner
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(prisoner)
	entry.add_charge("Perma test", AMAS_STARS_LETHAL, "test", prisoner)
	officer.hostile_until[WEAKREF(prisoner)] = world.time + 5 MINUTES
	var/datum/amas_task/arrest/arrest = new(officer)
	arrest.set_suspect(prisoner)
	officer.give_task(arrest)
	prisoner.set_handcuffed(new /obj/item/restraints/handcuffs(prisoner))
	arrest.start_escort(officer.body)
	if(isnull(arrest.cell_turf))
		TEST_NOTICE(src, "This map has no permanent brig, so the perma loop was not checked.")
		amas_test_reset_wanted()
		return
	TEST_ASSERT_NULL(arrest.cell_timer_ref, "A four star prisoner went to a timed cell, not the permanent brig.")
	prisoner.forceMove(arrest.cell_turf)
	officer.body.forceMove(get_step(arrest.cell_turf, NORTH) || arrest.cell_turf)
	arrest.jail(officer.body)
	TEST_ASSERT(entry.jailed, "The prisoner was not booked into the permanent brig.")
	TEST_ASSERT_EQUAL(officer.priority_of(prisoner), 0, "The officer still wants a booked perma prisoner, so they would be cuffed again.")
	entry.add_charge("Second perma charge", 2, "test", prisoner)
	entry.check_sentence()
	TEST_ASSERT(entry.jailed, "A new charge on a perma prisoner released them.")
	TEST_ASSERT(entry in SSamas.wanted, "A new charge on a perma prisoner cleared their booking.")
	amas_test_reset_wanted()

/// A humanoid unit left at reduced health once the danger is over goes in for repairs, rather than living with the damage
/datum/unit_test/amas_injured_seeks_repair

/datum/unit_test/amas_injured_seeks_repair/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	janitor.body.adjust_brute_loss(janitor.body.maxHealth * 0.3)
	var/datum/amas_task/seek_repair/probe = new(janitor)
	var/robotics_reachable = probe.pick_target()
	qdel(probe)
	if(!robotics_reachable)
		TEST_NOTICE(src, "Robotics cannot be reached from the test room on this map, so the repair trip was not checked.")
		return
	janitor.next_repair_check = 0
	janitor.check_repairs()
	TEST_ASSERT(istype(janitor.current_task, /datum/amas_task/seek_repair), "A humanoid unit at 70% health did not go for repairs.")

/**
 * Cargo's belts and blast doors: a crate queued against something solid on a running belt is stuck, not moving; plastic
 * flaps and belts in a blast doorway are part of it, and only something solid that can be moved blocks it; an empty
 * crate already aboard the supply shuttle is going out, not something to unload.
 */
/datum/unit_test/amas_cargo_belt_checks

/datum/unit_test/amas_cargo_belt_checks/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/list/belts = list()
	for(var/i in 0 to 1)
		var/obj/machinery/conveyor/belt = allocate(/obj/machinery/conveyor, locate(start.x + i, start.y, start.z), EAST, "amas_test_belt")
		// As a switch does it: the belt remembers the command, or the next power update turns it back off
		belt.last_command = 1
		belt.set_operating(1)
		belts += belt
	var/turf/second_spot = locate(start.x + 1, start.y, start.z)
	var/turf/end_spot = locate(start.x + 2, start.y, start.z)
	TEST_ASSERT(isopenturf(end_spot) && !end_spot.is_blocked_turf(), "The test room has no clear floor past the test belts.")
	var/obj/structure/closet/crate/first = allocate(/obj/structure/closet/crate, start)
	TEST_ASSERT(amas_freight_moving(first), "A crate on a running belt with a clear way ahead did not count as moving.")
	// Another crate ahead on the belt, then something solid past the end: the whole queue is stuck
	var/obj/structure/closet/crate/second = allocate(/obj/structure/closet/crate, second_spot)
	TEST_ASSERT(amas_freight_moving(first), "A crate queued behind another on a clear running belt did not count as moving.")
	var/obj/structure/table/blocker = allocate(/obj/structure/table, end_spot)
	TEST_ASSERT(!amas_freight_moving(first), "A crate queued behind a table at the end of a running belt counted as moving.")
	qdel(blocker)
	qdel(second)
	for(var/obj/machinery/conveyor/belt as anything in belts)
		belt.last_command = 0
		belt.set_operating(0)
	TEST_ASSERT(!amas_freight_moving(first), "A crate on a stopped belt counted as moving.")

	// A blast doorway: flaps and a belt are part of it, a crate in it is in the way
	var/turf/door_spot = locate(start.x + 1, start.y + 2, start.z)
	var/obj/machinery/door/poddoor/door = allocate(/obj/machinery/door/poddoor, door_spot)
	door.open()
	allocate(/obj/structure/plasticflaps, door_spot)
	TEST_ASSERT_NULL(amas_doorway_blocker(door), "Plastic flaps counted as something blocking a blast door.")
	var/obj/structure/closet/crate/stuck = allocate(/obj/structure/closet/crate, door_spot)
	TEST_ASSERT_EQUAL(amas_doorway_blocker(door), stuck, "A crate in a blast doorway did not count as blocking it.")

	// An empty crate aboard the supply shuttle is outgoing, wherever the shuttle is
	if(isnull(SSshuttle.supply))
		TEST_NOTICE(src, "This map has no supply shuttle, so outgoing crates were not checked.")
		return
	var/turf/open/floor/aboard
	for(var/turf/open/floor/spot in SSshuttle.supply.return_turfs())
		if(!spot.is_blocked_turf() && !(locate(/obj/machinery/conveyor) in spot))
			aboard = spot
			break
	if(isnull(aboard))
		TEST_NOTICE(src, "The supply shuttle has no free floor, so outgoing crates were not checked.")
		return
	var/obj/structure/closet/crate/empty = allocate(/obj/structure/closet/crate, aboard)
	TEST_ASSERT(amas_outgoing_crate(empty), "An empty crate aboard the supply shuttle did not count as going out.")
	if(!amas_supply_shuttle_ready())
		TEST_NOTICE(src, "The supply shuttle is away, so the unloading check on the outgoing crate was not run.")
		return
	var/datum/amas_brain/cargo/tech = amas_test_responder(start, /datum/job/cargo_technician, /datum/amas_brain/cargo)
	allocated += tech.body
	tech.paused = TRUE
	var/datum/amas_task/unload_supply_shuttle/unload = new(tech)
	TEST_ASSERT(!unload.needs_job(empty), "Cargo would unload an empty crate that is going out.")
	qdel(unload)

/**
 * Evidence outlasts the arrest it was picked up in: what a suspect drops is noted on their charges, so a second officer
 * picks it up after the first loses them, and evidence an officer still carries when an arrest falls through gets
 * taken to the evidence locker.
 */
/datum/unit_test/amas_evidence_survives

/datum/unit_test/amas_evidence_survives/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/first_officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += first_officer.body
	first_officer.paused = TRUE
	var/datum/amas_brain/security/second_officer = amas_test_responder(locate(start.x + 1, start.y + 1, start.z), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += second_officer.body
	second_officer.paused = TRUE
	var/mob/living/carbon/human/suspect = amas_test_person(locate(start.x + 1, start.y, start.z), "Evidence Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Evidence test", 2, "test", suspect)

	// The first officer chases them, they drop a gun, and the first officer loses them
	var/datum/amas_task/arrest/first_arrest = new(first_officer)
	first_arrest.set_suspect(suspect)
	first_officer.give_task(first_arrest)
	var/obj/item/gun/energy/laser/gun = allocate(/obj/item/gun/energy/laser)
	suspect.put_in_hands(gun)
	suspect.dropItemToGround(gun)
	TEST_ASSERT(WEAKREF(gun) in entry.dropped_evidence, "The dropped gun was not noted on the suspect's charges.")
	first_officer.end_task()

	// A second officer catches them and picks the gun up
	var/datum/amas_task/arrest/second_arrest = new(second_officer)
	second_arrest.set_suspect(suspect)
	second_officer.give_task(second_arrest)
	suspect.set_handcuffed(new /obj/item/restraints/handcuffs(suspect))
	second_arrest.collect_evidence(second_officer.body, suspect)
	TEST_ASSERT(gun in second_officer.seized_items(), "The second officer did not pick up the gun the suspect dropped while the first chased them.")

	// The arrest falls through before booking: the gun stays with the officer and goes to evidence
	second_officer.end_task()
	TEST_ASSERT(gun in second_officer.seized_items(), "Evidence was dropped when the arrest fell through.")
	var/datum/amas_task/seize_contraband/turn_in = new(second_officer)
	if(isnull(second_officer.find_evidence_locker()))
		TEST_NOTICE(src, "No evidence locker can be reached from the test room, so turning the gun in was not checked.")
	else
		TEST_ASSERT(turn_in.pick_target(), "An officer carrying evidence does not take it to the evidence locker.")
		TEST_ASSERT(turn_in.carrying, "An officer carrying evidence went looking for more instead of turning it in.")
	qdel(turn_in)
	amas_test_reset_wanted()

/**
 * The strike shuttle seats as many as it can carry. Seats under wall lockers count, a team opens its own shuttle's doors
 * (the CentCom bridge door on the Monarch included) with the key it carries and no CentCom access, everyone rides in a seat
 * or on floor they can walk out from, and nobody is left where they cannot. Then every member walks off.
 */
/datum/unit_test/amas_strike_shuttle_capacity

/datum/unit_test/amas_strike_shuttle_capacity/Run()
	var/obj/docking_port/stationary/dock = SSshuttle.getDock(AMAS_STRIKE_SHUTTLE_DOCK)
	if(isnull(dock) || dock.get_docked())
		TEST_NOTICE(src, "No free ferry dock on this map, so the strike shuttle capacity was not checked.")
		return
	var/datum/amas_strike_shuttle/run = SSamas.build_strike_shuttle()
	TEST_ASSERT(run, "No strike shuttle was built.")
	TEST_ASSERT(run.total_seats > 0, "The strike shuttle has no seats.")
	var/list/zone = run.open_zone()
	var/list/turfs = run.shuttle_turfs()
	for(var/turf/spot as anything in turfs)
		var/obj/structure/chair/seat = locate() in spot
		var/obj/structure/closet/locker = locate() in spot
		if(seat && locker?.wall_mounted)
			TEST_ASSERT(zone[spot], "A seat under a wall locker at [spot.x],[spot.y] counts as out of reach.")
	var/key_seats = length(run.free_seats())
	if(findtext(run.template_id, "ferry_skyrat"))
		TEST_ASSERT_EQUAL(key_seats, run.total_seats, "Only [key_seats] of the Monarch's [run.total_seats] seats can be used by a team with the shuttle's key.")

	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(amas_test_person(run_loc_floor_bottom_left, "Capacity Target"))
	// Station officers first: no CentCom access, only the key
	run.board_team(entry, AMAS_REINFORCEMENT_COUNT, /datum/amas_brain/security/reinforcement, AMAS_MAXTAC_SQUAD_ROLES)
	for(var/mob/living/member as anything in run.crew_bodies())
		TEST_ASSERT(!(ACCESS_CENT_GENERAL in amas_carried_access(member)), "A station officer sent as backup was given CentCom access.")
	TEST_ASSERT_EQUAL(run.usable_seats, key_seats, "A station officer could use fewer seats than the shuttle's key opens.")
	run.board_team(entry, AMAS_ENFORCER_TEAM_SIZE, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_SQUAD_ROLES)
	run.board_team(entry, AMAS_ENFORCER_TEAM_SIZE, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_SQUAD_ROLES)
	var/list/crew = run.crew_bodies()
	for(var/mob/living/member as anything in crew)
		allocated += member
	var/sent = AMAS_REINFORCEMENT_COUNT + AMAS_ENFORCER_TEAM_SIZE * 2
	TEST_ASSERT_EQUAL(length(crew) + run.podded, sent, "Members went missing while boarding: [run.report()]")
	TEST_ASSERT_EQUAL(run.assigned_seats, min(key_seats, sent), "Members rode standing with seats free: [run.report()]")
	for(var/mob/living/member as anything in crew)
		TEST_ASSERT(run.open_zone(member)[get_turf(member)], "[member] rode in where they could not walk out from.")
	TEST_NOTICE(src, "Strike shuttle: [run.report()]")

	// Docked: everyone walks out through the doors with what they carry, and steps off
	run.state = AMAS_STRIKE_DOCKED
	run.deploy_all()
	var/list/exits = run.exits()
	TEST_ASSERT(length(exits), "The strike shuttle has no way off.")
	// Nearest the door goes first, the way a team files out, so nobody walks into a teammate still standing in the aisle
	var/list/queue = list()
	for(var/mob/living/member as anything in crew)
		var/datum/amas_brain/brain = SSamas.brain_of(member)
		brain.paused = TRUE
		var/turf/exit = get_closest_atom(/turf, exits, member)
		queue[member] = get_dist(member, exit)
	sortTim(queue, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)
	for(var/mob/living/member as anything in queue)
		var/turf/exit = get_closest_atom(/turf, exits, member)
		var/list/path = get_path_to(member, exit, 30, access = amas_carried_access(member), simulated_only = FALSE)
		if(get_turf(member) != exit && !length(path))
			var/turf/here = get_turf(member)
			TEST_FAIL("[member] finds no way from [here.x],[here.y] to the airlock at [exit.x],[exit.y]. In the open zone: [!!run.open_zone(member)[here]]. Buckled [member.buckled], move type [member.movement_type], pass flags [member.pass_flags], size [member.mob_size], density [member.density]. Here: [json_encode(here.contents)]")
			continue
		for(var/turf/next as anything in path)
			for(var/obj/machinery/door/door in get_turf(member))
				if(door.density && istype(door, /obj/machinery/door/window) && door.dir == get_dir(member, next))
					TEST_ASSERT(door.allowed(member), "[door] on [member]'s way out does not open for them.")
					door.open(BYPASS_DOOR_CHECKS)
			for(var/obj/machinery/door/door in next)
				if(door.density)
					TEST_ASSERT(door.allowed(member), "[door] on [member]'s way out does not open for them.")
					door.open(BYPASS_DOOR_CHECKS)
			member.Move(next, get_dir(member, next))
		var/turf/stopped = get_turf(member)
		TEST_ASSERT_EQUAL(stopped, exit, "[member] could not walk to the airlock, stopped at [stopped.x],[stopped.y] ([json_encode(stopped.contents)]).")
		// The shuttle waits in transit space here, which throws off whatever steps into it. At a real dock the next
		// step is onto the station, so the test floor stands in for the dock.
		member.forceMove(run_loc_floor_top_right)
	run.note_disembarked()
	TEST_ASSERT_EQUAL(length(run.disembarked), length(crew), "Not every member got off the strike shuttle: [run.report()]")
	qdel(run)
	amas_test_reset_wanted()

/// Snapshot 41: a surviving team cannot suppress the next rung indefinitely.
/datum/unit_test/amas_stalled_response/Run()
	var/mob/living/carbon/human/person = amas_test_person(run_loc_floor_bottom_left, "Stalled Response Test")
	allocated += person
	var/datum/amas_wanted/entry = new("Unknown", person)
	allocated += entry
	entry.active = TRUE
	entry.stars = AMAS_STARS_REINFORCEMENTS
	SSamas.start_wave(entry, AMAS_WAVE_OFFICERS)
	TEST_ASSERT(!entry.stalled_wave("Assault"), "The team got no response window.")
	entry.next_team_at = world.time
	TEST_ASSERT(!entry.stalled_wave("Assault"), "A team that just landed got no time on the ground.")
	entry.team_since = world.time - AMAS_WAVE_RESPONSE_WINDOW
	TEST_ASSERT(!entry.stalled_wave("Theft"), "Theft bypassed the team.")
	TEST_ASSERT(entry.stalled_wave("Assault on an officer"), "Fresh violence did not qualify.")
	entry.wave = AMAS_WAVE_RESPONSE
	TEST_ASSERT(entry.stalled_wave("Destroying a security unit"), "Second team stalled.")
	entry.wave = AMAS_WAVE_SOLGOV
	TEST_ASSERT(entry.stalled_wave("Assault"), "The Terran Government team stalled the ladder.")
	person.set_handcuffed(new /obj/item/restraints/handcuffs(person))
	TEST_ASSERT(!entry.stalled_wave("Assault"), "A restrained suspect drew another team.")
	person.set_handcuffed(null)
	entry.wave = AMAS_WAVE_MAXTAC
	TEST_ASSERT(!entry.stalled_wave("Murder"), "The timer bypassed the final team loss rule.")

/datum/unit_test/amas_identified_record/Run()
	var/mob/living/carbon/human/person = amas_test_person(run_loc_floor_bottom_left, "Unmasked Test")
	allocated += person
	var/datum/record/crew/record = new(name = person.real_name)
	allocated += record
	var/datum/amas_wanted/entry = new("Unknown", person)
	allocated += entry
	entry.charges += "00:01:02 Assault (test)"
	entry.stars = 3
	entry.identify(person)
	entry.identify(person)
	TEST_ASSERT_EQUAL(length(record.crimes), 1, "Missed or duplicated the masked charge.")
	TEST_ASSERT_EQUAL(record.wanted_status, WANTED_ARREST, "The named record would clear the pursuit.")

/datum/unit_test/amas_factory_processor/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot/model/sci, /datum/amas_brain/science, null, run_loc_floor_bottom_left)
	allocated += unit
	TEST_ASSERT(istype(unit.mmi, /obj/item/brain_processor/positronic) && unit.mmi.brainmob, "Expected a functioning positronic processor.")
	var/datum/amas_brain/brain = SSamas.brain_of(unit)
	brain.paused = TRUE
	var/datum/amas_task/upgrade_machine/job = new(brain)
	allocated += job
	var/obj/machinery/holopad/pad = allocate(/obj/machinery/holopad, run_loc_floor_bottom_left)
	var/obj/machinery/autolathe/lathe = allocate(/obj/machinery/autolathe, run_loc_floor_top_right)
	TEST_ASSERT(job.candidate_cost(lathe) < job.candidate_cost(pad), "A nearby holopad outranked production.")

/datum/unit_test/amas_phasic_materials/Run()
	for(var/casing_type in list(/obj/item/ammo_casing/c357/phasic, /obj/item/ammo_casing/a223/phasic, /obj/item/ammo_casing/junk/phasic))
		var/obj/item/ammo_casing/round_item = allocate(casing_type)
		var/list/mats = round_item.get_material_composition()
		TEST_ASSERT(mats[SSmaterials.get_material(/datum/material/bluespace)] && mats[SSmaterials.get_material(/datum/material/diamond)], "[casing_type] is missing rare materials.")

/datum/unit_test/amas_recurring_damage/Run()
	var/datum/amas_task/repair_machine/task = new(null)
	allocated += task
	TEST_ASSERT(!task.repeating_damage(30), "First repair counted as a repeat.")
	for(var/pass in 1 to 3)
		TEST_ASSERT(!task.repeating_damage(30), "Gave up too early.")
	TEST_ASSERT(!task.repeating_damage(15), "Improvement did not reset the counter.")
	for(var/pass in 1 to 3)
		TEST_ASSERT(!task.repeating_damage(15), "Counter survived a successful repair.")
	TEST_ASSERT(task.repeating_damage(15), "Recurring damage monopolized the roboticist.")

/// Joining, a single action and repeated signals from one action must leave the standing unit in service.
/datum/unit_test/amas_standing_work/Run()
	var/mob/living/carbon/human/worker = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/amas_shift_work/work = worker.AddComponent(/datum/component/amas_shift_work, "mining")
	TEST_ASSERT(!work.covers_post(0), "Job assignment alone relieved a miner.")
	work.record_work(0)
	work.record_work(1 SECONDS)
	TEST_ASSERT(!work.covers_post(1 SECONDS), "One burst relieved a miner.")
	work.record_work(6 MINUTES)
	TEST_ASSERT(!work.covers_post(6 MINUTES), "Stale observations combined into coverage.")
	work.record_work(7 MINUTES)
	TEST_ASSERT(work.covers_post(7 MINUTES), "Sustained work did not relieve one miner.")
	work.record_work(15 MINUTES)
	TEST_ASSERT(work.covers_post(18 MINUTES), "Further work did not extend coverage.")
	TEST_ASSERT(!work.covers_post(25 MINUTES), "Inactive worker still counted.")
	work.record_work(26 MINUTES)
	TEST_ASSERT(!work.covers_post(26 MINUTES), "Expired coverage resumed on one action.")
	work.record_work(27 MINUTES)
	work.reset_work()
	TEST_ASSERT(!work.covers_post(27 MINUTES) && isnull(work.last_work), "Logout carried work to another player.")
	SEND_SIGNAL(worker, COMSIG_MOB_MINED, null, FALSE)
	TEST_ASSERT_EQUAL(work.last_work, world.time, "Miner did not observe drilling.")
	qdel(work)
	work = worker.AddComponent(/datum/component/amas_shift_work, "engineering")
	SEND_SIGNAL(worker, COMSIG_MOB_MINED, null, FALSE)
	TEST_ASSERT(isnull(work.last_work), "Mining counted toward engineering.")
