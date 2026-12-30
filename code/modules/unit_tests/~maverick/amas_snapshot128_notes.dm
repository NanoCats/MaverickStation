/**
 * The second snapshot 128 round: a death in custody logged as a delivery, a paramedic shut in a morgue tray, crew who
 * thought exit-only doors locked them in, bleeding that patching up never stopped, and an officer's suit left down.
 */
/datum/unit_test/amas_snap128
	abstract_type = /datum/unit_test/amas_snap128

/datum/unit_test/amas_snap128/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// A prisoner who dies on the way to the brig ends the custody as a death, never as a delivery
/datum/unit_test/amas_snap128/custody_death

/datum/unit_test/amas_snap128/custody_death/Run()
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(tile(0, 0), officer_job)
	allocated += officer
	var/datum/amas_brain/security/brain = new /datum/amas_brain/security(officer, tile(0, 0), null, officer_job)
	brain.paused = TRUE
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	var/datum/amas_task/arrest/arrest = new(brain)
	arrest.suspect_ref = WEAKREF(prisoner)
	arrest.stage = ARREST_ESCORT
	TEST_ASSERT_NULL(arrest.outcome(), "A living prisoner on the way to the brig already had an outcome.")
	prisoner.death()
	var/outcome = arrest.outcome()
	TEST_ASSERT_NOTNULL(outcome, "A prisoner dying in custody gave no outcome, so the custody would be logged as done.")
	TEST_ASSERT(findtext(outcome, "Custody ended") && findtext(outcome, "died"), "A death in custody was logged as \"[outcome]\".")
	brain.current_task = arrest
	brain.finish_task()
	var/logged_end = FALSE
	for(var/line in brain.activity_log)
		if(findtext(line, "Custody ended"))
			logged_end = TRUE
		if(findtext(line, "Done: taking"))
			TEST_FAIL("The officer logged a death in custody as done: \"[line]\".")
	TEST_ASSERT(logged_end, "The officer's log does not say the custody ended in a death: [jointext(brain.activity_log, " | ")]")

/// The paramedic steps off the tray before closing it, and never closes it on anyone but the body
/datum/unit_test/amas_snap128/morgue_tray

/datum/unit_test/amas_snap128/morgue_tray/Run()
	var/datum/job/paramedic = SSjob.get_job_type(/datum/job/paramedic)
	var/mob/living/carbon/human/medic = create_amas_automaton(tile(2, 2), paramedic)
	allocated += medic
	var/datum/amas_brain/paramedic/brain = new(medic, tile(2, 2), null, paramedic)
	brain.paused = TRUE
	var/obj/structure/bodycontainer/morgue/morgue = allocate(/obj/structure/bodycontainer/morgue, tile(1, 2))
	morgue.setDir(EAST)
	morgue.open()
	COOLDOWN_RESET(morgue, open_close_cd)
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human/consistent, tile(2, 1))
	body.death()
	// The paramedic stands on the tray with the body beside it, as at the end of a carry
	var/datum/amas_task/recover_body/storing = new(brain)
	storing.patient = body
	storing.destination = morgue
	storing.store(medic)
	TEST_ASSERT_NOTEQUAL(medic.loc, morgue, "The paramedic closed the morgue tray on itself.")
	TEST_ASSERT_EQUAL(body.loc, morgue, "The body did not go into the morgue once the paramedic stepped off the tray.")
	qdel(storing)

	// Someone else on the tray: it stays open
	morgue.open()
	COOLDOWN_RESET(morgue, open_close_cd)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human/consistent, tile(2, 2))
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human/consistent, tile(3, 2))
	second.death()
	medic.forceMove(tile(3, 3))
	storing = new(brain)
	storing.patient = second
	storing.destination = morgue
	storing.store(medic)
	TEST_ASSERT_NOTEQUAL(bystander.loc, morgue, "The paramedic closed the morgue tray on someone standing on it.")
	qdel(storing)

	// A body someone took away is not stored
	var/mob/living/carbon/human/taken = allocate(/mob/living/carbon/human/consistent, tile(4, 4))
	taken.death()
	storing = new(brain)
	storing.patient = taken
	storing.destination = morgue
	storing.store(medic)
	TEST_ASSERT_NOTEQUAL(taken.loc, morgue, "The paramedic stored a body that was no longer with it.")
	qdel(storing)

/// The paramedic takes a body to medbay's morgue over a closer one in another department
/datum/unit_test/amas_snap128/medical_morgue
	var/list/old_areas = list()

/datum/unit_test/amas_snap128/medical_morgue/Destroy()
	for(var/turf/spot as anything in old_areas)
		var/area/old_area = old_areas[spot]
		spot.change_area(spot.loc, old_area)
	return ..()

/datum/unit_test/amas_snap128/medical_morgue/Run()
	var/datum/job/paramedic = SSjob.get_job_type(/datum/job/paramedic)
	var/mob/living/carbon/human/medic = create_amas_automaton(tile(0, 0), paramedic)
	allocated += medic
	var/datum/amas_brain/paramedic/brain = new(medic, tile(0, 0), null, paramedic)
	brain.paused = TRUE
	var/obj/structure/bodycontainer/morgue/near = allocate(/obj/structure/bodycontainer/morgue, tile(0, 2))
	near.setDir(EAST)
	var/obj/structure/bodycontainer/morgue/medbay = allocate(/obj/structure/bodycontainer/morgue, tile(3, 0))
	medbay.setDir(NORTH)
	var/area/medical_area = GLOB.areas_by_type[/area/station/medical/morgue] || new /area/station/medical/morgue
	var/turf/medbay_spot = get_turf(medbay)
	old_areas[medbay_spot] = medbay_spot.loc
	medbay_spot.change_area(medbay_spot.loc, medical_area)
	var/datum/amas_task/recover_body/storing = new(brain)
	storing.patient = medic
	TEST_ASSERT_EQUAL(storing.find_morgue(medic), medbay, "The paramedic chose a morgue outside medbay over medbay's own.")
	qdel(storing)

/// Crew do not ask the core to let them into a room their own ID would not walk them out of
/datum/unit_test/amas_snap128/leave_before_entering

/datum/unit_test/amas_snap128/leave_before_entering/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/unit = create_amas_automaton(tile(2, 0), janitor)
	allocated += unit
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(2, 1))
	door.req_access = list(ACCESS_CAPTAIN)
	door.set_machine_stat(NONE)
	var/datum/amas_task/recover_body/fetch = new
	TEST_ASSERT(!amas_door_shuts_in(door, unit, fetch), "A paramedic fetching a body would not go through a door it cannot open from the far side.")
	qdel(fetch)
	// The test room leads nowhere public, so the far side of its door is a trap for anyone
	var/list/old_public = SSamas.public_areas
	SSamas.public_areas = list()
	TEST_ASSERT(amas_door_shuts_in(door, unit, null), "A unit would ask to be let through a door into a room it could not walk out of.")
	SSamas.public_areas = old_public

/// Patching up stops bleeding that comes from no wound, and does so with no damage to heal
/datum/unit_test/amas_snap128/active_bleeding

/datum/unit_test/amas_snap128/active_bleeding/Run()
	var/mob/living/carbon/human/medic = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	var/obj/item/bodypart/arm = patient.get_bodypart(BODY_ZONE_L_ARM)
	arm.adjustBleedStacks(10)
	arm.refresh_bleed_rate()
	TEST_ASSERT(patient.is_bleeding(), "The patient did not start bleeding.")
	TEST_ASSERT_EQUAL(patient.get_brute_loss() + patient.get_fire_loss(), 0, "The bleeding patient took damage, so the test no longer checks bleeding alone.")
	var/rate = amas_bleed_rate(patient)
	TEST_ASSERT(rate > 0, "The bleed rate read [rate] on a bleeding patient.")
	for(var/attempt in 1 to 3)
		if(!patient.is_bleeding())
			break
		amas_patch_up(medic, patient)
	TEST_ASSERT(!patient.is_bleeding(), "Three rounds of patching up left the patient bleeding at [amas_bleed_rate(patient)] (from [rate]).")

/// An officer whose suit was shut down or had its helmet pulled in brings it back up
/datum/unit_test/amas_snap128/officer_suit_restore

/datum/unit_test/amas_snap128/officer_suit_restore/Run()
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(tile(0, 0), officer_job)
	allocated += officer
	var/datum/amas_brain/security/brain = new /datum/amas_brain/security(officer, tile(0, 0), null, officer_job)
	brain.paused = TRUE
	var/obj/item/mod/control/suit = officer.back
	TEST_ASSERT(amas_is_built_in_suit(suit), "The officer was not built with its MODsuit.")
	TEST_ASSERT(!brain.check_officer_suit(), "The officer restored a suit that was already fine.")
	var/obj/item/helmet = suit.get_part_from_slot(ITEM_SLOT_HEAD)
	TEST_ASSERT_NOTNULL(helmet, "The security suit has no helmet.")
	suit.retract(null, helmet, instant = TRUE)
	TEST_ASSERT_EQUAL(helmet.loc, suit, "The helmet did not pull in.")
	TEST_ASSERT(brain.check_officer_suit(), "The officer did not notice its helmet was in.")
	sleep(1 SECONDS)
	TEST_ASSERT_NOTEQUAL(helmet.loc, suit, "The officer did not put its helmet back out.")
	TEST_ASSERT(suit.active, "The officer's suit is not running after it was brought back up.")
