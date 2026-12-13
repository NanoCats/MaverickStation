/// A unit someone is hitting up close hits back with the best thing it has, while it is in good shape and the hits are fresh
/datum/unit_test/amas_fight_back

/datum/unit_test/amas_fight_back/Run()
	amas_test_reset_wanted()
	var/datum/job/job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += janitor_body
	var/brain_type = GLOB.amas_job_brains[job.type] || /datum/amas_brain
	var/datum/amas_brain/janitor = new brain_type(janitor_body, run_loc_floor_bottom_left, null, job)
	janitor.paused = TRUE
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, EAST))

	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox, run_loc_floor_bottom_left)
	janitor_body.put_in_hands(toolbox)
	TEST_ASSERT_EQUAL(janitor.fight_back_weapon(take = FALSE), toolbox, "The unit did not pick the toolbox in its hand to fight with.")

	janitor.hostile_until[WEAKREF(attacker)] = world.time + 1 MINUTES
	janitor.last_hit_at = world.time
	TEST_ASSERT(janitor.should_fight_back(attacker), "A healthy unit hit just now by someone next to it did not want to fight back.")
	janitor.check_danger()
	TEST_ASSERT(istype(janitor.current_task, /datum/amas_task/defend), "The unit did not fight back, it was [janitor.current_task ? janitor.current_task.describe() : "idle"].")
	TEST_ASSERT_EQUAL(janitor.current_task.target, attacker, "The unit fought back at the wrong person.")
	TEST_ASSERT(janitor.current_task.still_needed(), "The unit gave up fighting back straight away.")

	// Hits that are old news, or someone who moved off, end it
	janitor.last_hit_at = world.time - AMAS_FIGHT_BACK_WINDOW - 1
	TEST_ASSERT(!janitor.should_fight_back(attacker), "The unit wanted to fight back long after the last hit.")
	TEST_ASSERT(!janitor.current_task.still_needed(), "The unit kept fighting long after the last hit.")
	janitor.end_task()

/// AI monkeys count as animals: an angry one gets put down by security, never booked or arrested
/datum/unit_test/amas_angry_monkey

/datum/unit_test/amas_angry_monkey/Run()
	amas_test_reset_wanted()
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, run_loc_floor_bottom_left, null, job)
	officer.paused = TRUE

	var/turf/near = locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/species/monkey/calm = allocate(/mob/living/carbon/human/species/monkey, get_step(near, NORTH))
	TEST_ASSERT(amas_is_wildlife(calm), "An AI monkey did not count as an animal.")
	TEST_ASSERT(!amas_is_dangerous_wildlife(calm), "A calm monkey counted as dangerous.")
	TEST_ASSERT(!amas_is_lawful_subject(calm), "A monkey counted as someone to arrest.")

	var/mob/living/carbon/human/species/monkey/angry/mauler = allocate(/mob/living/carbon/human/species/monkey/angry, near)
	TEST_ASSERT(amas_is_dangerous_wildlife(mauler), "An angry monkey did not count as dangerous.")
	TEST_ASSERT(!SSamas.crime_seen(mauler, "Assault", 3, officer_body), "A monkey's attack went on the record as a crime.")
	TEST_ASSERT_NULL(SSamas.find_wanted(mauler), "A monkey got a wanted entry.")
	officer.check_danger()
	TEST_ASSERT(istype(officer.current_task, /datum/amas_task/cull_wildlife), "Security did not go after the angry monkey, it was [officer.current_task ? officer.current_task.describe() : "idle"].")
	TEST_ASSERT_EQUAL(officer.current_task.target, mauler, "Security went after the wrong monkey.")
	officer.end_task()

/// Charging a named suspect with no records entry writes one up, so the charges show on the security records
/datum/unit_test/amas_new_record

/datum/unit_test/amas_new_record/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human/consistent)
	stranger.fully_replace_character_name(stranger.real_name, "Testy Stranger [rand(1000, 9999)]")
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(stranger)
	TEST_ASSERT_NULL(find_record(entry.name), "The stranger already had a record, so this test proves nothing.")
	entry.add_charge("Test trespass", 2, "test")
	var/datum/record/crew/record = find_record(entry.name)
	TEST_ASSERT_NOTNULL(record, "No record was written up for a suspect who had none.")
	TEST_ASSERT_EQUAL(record.wanted_status, WANTED_ARREST, "The new record is not marked for arrest.")
	TEST_ASSERT(length(record.crimes), "The charge did not go on the new record.")
	qdel(record)
	amas_test_reset_wanted()
