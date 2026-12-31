/**
 * Regression tests for leadership's notes from the snapshot 74 round, and the paramedic method she showed in it.
 */
/datum/unit_test/amas_snap74
	abstract_type = /datum/unit_test/amas_snap74

/datum/unit_test/amas_snap74/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// The paramedic stops the bleeding where the patient lies, then wheels them on its roller bed instead of dragging them
/datum/unit_test/amas_snap74/paramedic_method

/datum/unit_test/amas_snap74/paramedic_method/Run()
	var/datum/amas_brain/paramedic/medic = amas_test_responder(tile(0, 0), /datum/job/paramedic, /datum/amas_brain/paramedic)
	allocated += medic.body
	medic.paused = TRUE
	TEST_ASSERT_NOTNULL(amas_roller_bed(medic.body), "The paramedic automaton has no roller bed in its kit.")
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	patient.adjust_brute_loss(100)
	var/obj/item/bodypart/chest = patient.get_bodypart(BODY_ZONE_CHEST)
	chest.force_wound_upwards(/datum/wound/slash/flesh/severe)
	TEST_ASSERT(patient.is_bleeding(), "The test patient is not bleeding.")

	var/datum/amas_task/recover_body/rescue/task = new(medic)
	task.patient = patient
	task.target = patient
	TEST_ASSERT(task.staunch_first(medic.body), "The paramedic did not stop to work on the bleeding before moving the patient.")
	for(var/i in 1 to AMAS_STAUNCH_TRIES)
		if(task.target != patient || task.work_time == 0)
			break
		task.staunch(medic.body)
	TEST_ASSERT(task.staunch_tries > 0, "The paramedic never worked on the bleeding.")

	TEST_ASSERT(task.begin_carry(medic.body), "The paramedic could not take the patient away.")
	TEST_ASSERT_NOTNULL(task.roller, "The paramedic dragged the patient instead of using its roller bed.")
	TEST_ASSERT(patient in task.roller.buckled_mobs, "The patient was not strapped onto the roller bed.")
	TEST_ASSERT(task.carrying(medic.body), "Pulling the roller bed did not count as carrying the patient.")
	task.set_down(medic.body)
	TEST_ASSERT(isnull(patient.buckled), "The patient was left strapped to the roller bed.")
	TEST_ASSERT_NOTNULL(amas_roller_bed(medic.body), "The paramedic did not fold its roller bed back into its kit.")
	qdel(task)

/// With a doctor on duty, a patient laid out in medbay is left for the doctor, and the paramedic waits at dispatch
/datum/unit_test/amas_snap74/paramedic_leaves_for_doctors

/datum/unit_test/amas_snap74/paramedic_leaves_for_doctors/Run()
	var/datum/amas_brain/paramedic/medic = amas_test_responder(tile(0, 0), /datum/job/paramedic, /datum/amas_brain/paramedic)
	allocated += medic.body
	medic.paused = TRUE
	TEST_ASSERT_EQUAL(medic.work_site_roots[1], /area/station/medical/paramedic, "The paramedic does not wait in Paramedic Dispatch between calls.")
	var/datum/amas_brain/medical/doctor = amas_test_responder(tile(2, 0), /datum/job/doctor, /datum/amas_brain/medical)
	allocated += doctor.body
	doctor.paused = TRUE
	SSamas.register_automaton(doctor.body, doctor)
	TEST_ASSERT(amas_doctors_on_duty(medic), "A doctor on duty did not count.")

/// A patrol walks only rooms the unit's own ID opens, and never has the core open doors for it on the way
/datum/unit_test/amas_snap74/patrol_no_core_doors

/datum/unit_test/amas_snap74/patrol_no_core_doors/Run()
	var/datum/amas_brain/security/guard = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += guard.body
	guard.paused = TRUE
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(3, 3))
	door.req_access = list(ACCESS_PSYCHOLOGY)
	TEST_ASSERT(!door.allowed(guard.body), "The test guard can open the Psychology door.")
	TEST_ASSERT(!guard.may_enter_area(get_area(door)), "A room with only a door the guard cannot open counted as one it may patrol.")
	guard.current_task = new /datum/amas_task/patrol(guard)
	TEST_ASSERT(!door.amas_route_access_ok(guard.body), "The core would open a door for a unit that is only walking a patrol.")
	QDEL_NULL(guard.current_task)
	guard.current_task = new /datum/amas_task/upgrade_machine(guard)
	TEST_ASSERT(!door.amas_route_access_ok(guard.body), "A routine part swap routes through a restricted shortcut.")
	guard.body.forceMove(tile(2, 3))
	guard.current_task.target = tile(4, 3)
	TEST_ASSERT(guard.request_route_door(tile(4, 3), tile(3, 3)), "A denied routine crossing kept walking into the door.")
	TEST_ASSERT(!guard.is_reachable(tile(4, 3)), "A denied task was immediately selectable again.")
	QDEL_NULL(guard.current_task)

/// The wanted stars sit over the head of a tall, short or lying body, not across its chest
/datum/unit_test/amas_snap74/star_height

/datum/unit_test/amas_snap74/star_height/Run()
	var/mob/living/carbon/human/consistent/person = allocate(/mob/living/carbon/human/consistent, tile(1, 1))
	var/normal = amas_marker_height(person)
	person.transform = matrix().Scale(1.25)
	var/tall = amas_marker_height(person)
	TEST_ASSERT(tall > normal, "A tall body did not get its stars higher ([tall] against [normal]).")
	person.transform = matrix()
	person.set_body_position(LYING_DOWN)
	TEST_ASSERT(amas_marker_height(person) < normal, "A body lying down kept its stars at standing height.")

/// A space carp loose near a unit is a danger before it picks a target, and security goes after it
/datum/unit_test/amas_snap74/carp_danger

/datum/unit_test/amas_snap74/carp_danger/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, tile(3, 0))
	carp.ai_controller?.clear_blackboard_key(BB_CURRENT_TARGET)
	TEST_ASSERT(amas_is_dangerous_wildlife(carp, loose_counts = TRUE), "A space carp between bites did not count as dangerous to security.")
	TEST_ASSERT_EQUAL(officer.closest_dangerous_wildlife(loose_counts = TRUE), carp, "Security did not see the space carp next to it as a danger.")
	var/mob/living/basic/pet/dog/corgi/dog = allocate(/mob/living/basic/pet/dog/corgi, tile(4, 0))
	TEST_ASSERT(!amas_is_dangerous_wildlife(dog, loose_counts = TRUE), "A corgi counted as a dangerous creature.")

/// A casualty event with nobody to blame gets medics and an engineer, in ERT kit, doing the station's own medical and engineering work
/datum/unit_test/amas_snap74/relief_team

/datum/unit_test/amas_snap74/relief_team/Run()
	var/mob/living/carbon/human/medic = SSamas.make_relief_member(tile(0, 0), AMAS_RELIEF_MEDIC)
	allocated += medic
	var/mob/living/carbon/human/engineer = SSamas.make_relief_member(tile(2, 0), AMAS_RELIEF_ENGINEER)
	allocated += engineer
	TEST_ASSERT(istype(SSamas.brain_of(medic), /datum/amas_brain/paramedic), "The relief team's medic does not do paramedic work.")
	TEST_ASSERT(istype(SSamas.brain_of(engineer), /datum/amas_brain/engineering), "The relief team's engineer does not do engineering work.")
	TEST_ASSERT(findtext(medic.real_name, "Medic ") == 1, "The relief team's medic is not named like a real ERT medic, \"Medic\" and a surname.")
	TEST_ASSERT(istype(medic.back, /obj/item/mod/control), "The relief team's medic did not come in ERT kit.")
	// A killer loose at five stars is the hunt's job, not the relief team's
	var/mob/living/carbon/human/killer = allocate(/mob/living/carbon/human/consistent, tile(4, 4))
	var/datum/amas_wanted/entry = new("Test Killer", killer)
	SSamas.wanted += entry
	entry.stars = AMAS_STARS_REINFORCEMENTS
	entry.active = TRUE
	TEST_ASSERT_NULL(SSamas.casualty_event_reason(), "A relief team was called while a killer was loose at five stars.")
	SSamas.wanted -= entry
	qdel(entry)

/// A damaged cyborg waits for repairs out in the room, never wedged in a gap or a doorway
/datum/unit_test/amas_snap74/repair_spot

/datum/unit_test/amas_snap74/repair_spot/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, tile(2, 2))
	var/turf/open/out_in_room = tile(3, 3)
	TEST_ASSERT_NOTNULL(amas_repair_spot_score(out_in_room, unit, null), "Open floor in the room did not count as a place to wait for repairs.")
	var/turf/open/nook = tile(0, 0)
	var/obj/structure/table/table_one = allocate(/obj/structure/table, tile(1, 0))
	var/obj/structure/table/table_two = allocate(/obj/structure/table, tile(0, 1))
	TEST_ASSERT(table_one && table_two, "The test tables did not spawn.")
	TEST_ASSERT_NULL(amas_repair_spot_score(nook, unit, null), "A corner walled in on every side counted as a place to wait for repairs.")

/// Nobody runs from a bee: one buzzing across the room is ignored, one that lands gets swatted, and security closes in
/// to swat it instead of shooting at something too quick to hit. Soak 5 had science empty for 17 minutes over bees.
/datum/unit_test/amas_snap74/bee_swat

/datum/unit_test/amas_snap74/bee_swat/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(tile(0, 0), /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	var/mob/living/basic/bee/bee = allocate(/mob/living/basic/bee, tile(4, 0))
	bee.ai_controller?.set_blackboard_key(BB_CURRENT_TARGET, janitor.body)
	TEST_ASSERT(amas_is_swarm_pest(bee), "A bee did not count as a pest to swat.")
	TEST_ASSERT(amas_is_dangerous_wildlife(bee), "An angry bee did not count as dangerous.")
	janitor.check_danger()
	TEST_ASSERT(!istype(janitor.current_task, /datum/amas_task/flee), "The janitor ran from a bee across the room.")
	bee.forceMove(tile(1, 0))
	janitor.check_danger()
	TEST_ASSERT(istype(janitor.current_task, /datum/amas_task/defend), "The janitor did not swat the bee that landed on it.")
	TEST_ASSERT(janitor.current_task.still_needed(), "Swatting the bee stopped before it stung.")
	janitor.end_task()

	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 3), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	bee.forceMove(tile(4, 3))
	var/datum/amas_task/cull_wildlife/cull = new(officer)
	cull.set_creature(bee)
	cull.act_from_range(officer.body)
	TEST_ASSERT_EQUAL(cull.attacks, 0, "Security shot at a bee from across the room.")
	qdel(cull)
	// Once given up on, a creature stays given up on for a while
	officer.skip_until[REF(bee)] = world.time + AMAS_CULL_GIVE_UP_TIME
	TEST_ASSERT_NULL(officer.closest_dangerous_wildlife(loose_counts = TRUE), "Security went straight back to a creature it had given up on.")
