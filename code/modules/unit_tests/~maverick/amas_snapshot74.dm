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
