// Playtest 63 follow-ups: the AMAS arrest, gear, incapacitation, brain and strike shuttle fixes Codex planned

/// The officer starts the cell timer on the way out. Until then the sentence has not begun, so it is not served either.
/datum/unit_test/amas_sentence_waits_for_timer

/datum/unit_test/amas_sentence_waits_for_timer/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/prisoner = amas_test_person(run_loc_floor_bottom_left, "Sentence Test")
	allocated += prisoner
	var/obj/machinery/status_display/door_timer/timer = allocate(/obj/machinery/status_display/door_timer, run_loc_floor_top_right)
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(prisoner)
	entry.stars = 2
	entry.jailed = TRUE
	entry.jailed_at = world.time
	entry.active = FALSE
	entry.cell_timer_ref = WEAKREF(timer)
	STOP_PROCESSING(SSprocessing, entry)
	timer.timing = FALSE

	entry.check_sentence()
	TEST_ASSERT(entry.jailed, "The sentence counted as served before the officer started the cell timer.")
	TEST_ASSERT(!SSamas.release_passes[WEAKREF(prisoner)], "The prisoner got a release pass before their sentence began.")

	timer.timing = TRUE
	entry.check_sentence()
	TEST_ASSERT(entry.jailed, "The sentence ended while the cell timer was running.")
	TEST_ASSERT(entry.sentence_started, "A running cell timer did not count as the sentence starting.")
	var/datum/amas_brain/security/officer = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/datum/amas_task/arrest/arrest = new(officer)
	arrest.set_suspect(prisoner)
	arrest.cell_timer_ref = WEAKREF(timer)
	arrest.stage = ARREST_LEAVE
	arrest.target = get_turf(officer.body)
	officer.give_task(arrest)
	var/started_at = timer.activation_time
	arrest.leave_cell(officer.body)
	TEST_ASSERT_EQUAL(timer.activation_time, started_at, "A late officer exit restarted the prisoner's sentence.")

	timer.timing = FALSE
	entry.check_sentence()
	TEST_ASSERT(!entry.jailed, "The sentence did not end when the cell timer ran out.")
	TEST_ASSERT(SSamas.release_passes[WEAKREF(prisoner)], "The served prisoner got no release pass to be walked out.")
	SSamas.release_passes -= WEAKREF(prisoner)
	amas_test_reset_wanted()

/// Less-lethal force on a hybrid taser uses the taser setting, not the disabler
/datum/unit_test/amas_hybrid_taser_mode

/datum/unit_test/amas_hybrid_taser_mode/Run()
	var/obj/item/gun/energy/e_gun/advtaser/taser = allocate(/obj/item/gun/energy/e_gun/advtaser)
	amas_set_gun_mode(taser, FALSE)
	var/obj/item/ammo_casing/energy/shot = taser.ammo_type[taser.select]
	TEST_ASSERT(istype(shot, /obj/item/ammo_casing/energy/electrode), "Less-lethal force on a hybrid taser picked [shot.type], not its taser setting.")
	var/obj/item/gun/energy/e_gun/energy_gun = allocate(/obj/item/gun/energy/e_gun)
	amas_set_gun_mode(energy_gun, FALSE)
	shot = energy_gun.ammo_type[energy_gun.select]
	TEST_ASSERT(!shot.harmful, "Less-lethal force on an energy gun picked a lethal setting.")
	amas_set_gun_mode(energy_gun, TRUE)
	shot = energy_gun.ammo_type[energy_gun.select]
	TEST_ASSERT(shot.harmful, "Lethal force on an energy gun picked a harmless setting.")

/// A lost arm leaves its hand slot empty. That is not a free hand.
/datum/unit_test/amas_missing_arm_hand

/datum/unit_test/amas_missing_arm_hand/Run()
	var/datum/amas_brain/generic/brain = amas_test_responder(run_loc_floor_bottom_left, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += brain.body
	brain.paused = TRUE
	var/mob/living/carbon/human/body = brain.body
	body.drop_all_held_items()
	var/obj/item/bodypart/arm = body.get_bodypart(BODY_ZONE_L_ARM)
	TEST_ASSERT_NOTNULL(arm, "The automaton has no left arm to lose.")
	arm.drop_limb()
	qdel(arm)
	TEST_ASSERT(brain.has_free_hand(), "An automaton with one empty hand left has no free hand.")
	var/obj/item/held = allocate(/obj/item/toy/crayon/red)
	var/last_hand
	for(var/index in body.get_empty_held_indexes())
		if(body.has_hand_for_held_index(index))
			last_hand = index
	TEST_ASSERT(last_hand && body.put_in_hand(held, last_hand, forced = TRUE), "The automaton could not hold anything in its last hand.")
	TEST_ASSERT(!brain.has_free_hand(), "The empty slot of a lost arm counted as a free hand.")

/// The brain sits in the chest, so a unit keeps going without its head, but not without its brain
/datum/unit_test/amas_automaton_brain_vital

/datum/unit_test/amas_automaton_brain_vital/Run()
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += body
	var/obj/item/organ/brain/brain = body.get_organ_slot(ORGAN_SLOT_BRAIN)
	TEST_ASSERT_NOTNULL(brain, "The automaton has no brain.")
	TEST_ASSERT(brain.organ_flags & ORGAN_VITAL, "The automaton's brain is not a vital organ.")
	TEST_ASSERT_NOTEQUAL(body.stat, DEAD, "The automaton was dead before losing its brain.")
	brain.Remove(body)
	qdel(brain)
	TEST_ASSERT_EQUAL(body.stat, DEAD, "The automaton kept going after losing its brain.")

/// A team that boards once the strike shuttle is already docked gets off it too, not just the radio call
/datum/unit_test/amas_strike_late_team

/datum/unit_test/amas_strike_late_team/Run()
	var/obj/docking_port/stationary/dock = SSshuttle.getDock(AMAS_STRIKE_SHUTTLE_DOCK)
	if(isnull(dock) || dock.get_docked())
		TEST_NOTICE(src, "No free ferry dock on this map, so a late strike team was not checked.")
		return
	amas_test_reset_wanted()
	var/datum/amas_strike_shuttle/run = SSamas.build_strike_shuttle()
	TEST_ASSERT(run, "No strike shuttle was built.")
	var/mob/living/carbon/human/target = amas_test_person(run_loc_floor_bottom_left, "Late Team Target")
	allocated += target
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(target)
	run.state = AMAS_STRIKE_DOCKED
	run.board_team(entry, AMAS_REINFORCEMENT_COUNT, /datum/amas_brain/security/reinforcement, AMAS_MAXTAC_SQUAD_ROLES)
	var/list/crew = run.crew_bodies()
	TEST_ASSERT(length(crew), "Nobody boarded the docked strike shuttle.")
	for(var/mob/living/member as anything in crew)
		allocated += member
		TEST_ASSERT(isnull(member.buckled), "[member] joined a docked strike shuttle and stayed strapped in.")
	qdel(run)
	amas_test_reset_wanted()

/// An officer can use the surviving hand and must yield custody if neither hand works.
/datum/unit_test/amas_cuff_handoff

/datum/unit_test/amas_cuff_handoff/Run()
	amas_test_reset_wanted()
	var/datum/amas_brain/security/officer = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_officer, /datum/amas_brain/security)
	var/mob/living/carbon/human/unit = officer.body
	allocated += unit
	unit.drop_all_held_items()
	var/obj/item/bodypart/arm = unit.get_bodypart(BODY_ZONE_L_ARM)
	arm.drop_limb()
	qdel(arm)
	var/obj/item/restraints/handcuffs/cuffs = officer.get_restraints()
	TEST_ASSERT(cuffs && (cuffs in unit.held_items), "A one-armed officer failed to draw cuffs.")
	qdel(cuffs)
	arm = unit.get_bodypart(BODY_ZONE_R_ARM)
	arm.drop_limb()
	qdel(arm)
	var/mob/living/carbon/human/person = amas_test_person(get_step(run_loc_floor_bottom_left, NORTH), "Cuff Test")
	allocated += person
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(person)
	entry.add_charge("Assault", 2, "test", person)
	person.Knockdown(30 SECONDS)
	var/datum/amas_task/arrest/arrest = new(officer)
	arrest.set_suspect(person)
	officer.give_task(arrest)
	arrest.stage = ARREST_CUFF
	for(var/i in 1 to 3)
		arrest.cuff(unit, person)
	TEST_ASSERT_NULL(officer.current_task, "An officer with no hands remained stuck cuffing.")
	TEST_ASSERT_EQUAL(officer.priority_of(person), 0, "The same officer immediately claimed the downed suspect again.")
	TEST_ASSERT(entry.stars, "Giving up custody cleared the charges.")
	amas_test_reset_wanted()
