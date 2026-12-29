/// Only the NPC antagonist brains are on the opposing force. Every other brain decides for the crew.
/datum/unit_test/amas_opfor_allegiance

/datum/unit_test/amas_opfor_allegiance/Run()
	for(var/datum/amas_brain/brain_type as anything in typesof(/datum/amas_brain))
		var/side = initial(brain_type.allegiance)
		if(ispath(brain_type, /datum/amas_brain/pve))
			TEST_ASSERT_EQUAL(side, AMAS_SIDE_OPFOR, "[brain_type] is an NPC antagonist brain that decides for the crew.")
		else
			TEST_ASSERT_EQUAL(side, AMAS_SIDE_CREW, "[brain_type] is a crew brain on another side.")

/**
 * No crew-only decision gives an NPC antagonist anything: reporting crimes and hazards, the department radio, Robotics,
 * heads' orders, vine control, the AI core opening doors. Each one refuses and is noted as a leak.
 */
/datum/unit_test/amas_opfor_crew_paths

/datum/unit_test/amas_opfor_crew_paths/Run()
	var/mob/living/carbon/human/pve_lone_operative/operative = allocate(/mob/living/carbon/human/pve_lone_operative, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/lone_operative/brain = GLOB.amas_pve_brains[operative]
	TEST_ASSERT(istype(brain), "The lone operative did not get its brain.")
	brain.paused = TRUE
	brain.end_task()
	var/mob/living/carbon/human/consistent/bystander = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	var/datum/amas_task/patrol/task = new(brain)
	SSamas.crew_leaks.Cut()

	var/list/refused = list(
		"check_recall" = brain.check_recall(),
		"check_centcom_arrival" = brain.check_centcom_arrival(),
		"survey_vines" = brain.survey_vines(),
		"vine_response" = brain.vine_response(),
		"check_danger" = brain.check_danger(),
		"check_crew_urgent" = brain.check_crew_urgent(),
		"check_repairs" = brain.check_repairs(),
		"check_head_orders" = brain.check_head_orders(),
		"check_workplace" = brain.check_workplace(),
		"report_attack_on_self" = brain.report_attack_on_self(bystander),
		"report_own_death" = brain.report_own_death(),
		"start_witness_call" = brain.start_witness_call(bystander, "Assault", 2),
		"call_out_task" = brain.call_out_task(task),
	)
	for(var/decision in refused)
		TEST_ASSERT_NULL(refused[decision], "The lone operative got something back from the crew-only [decision].")
		TEST_ASSERT(leak_noted(decision), "The crew-only [decision] did not refuse the lone operative.")
	TEST_ASSERT_NULL(brain.current_task, "A crew-only decision gave the lone operative a task ([brain.current_task?.type]).")
	TEST_ASSERT(!SSamas.stars_on(bystander), "A crew-only decision put the bystander on the wanted list for the lone operative.")

	// The crew's own channels refuse it too, so a crew habit that skips the guard still cannot reach a department
	SSamas.dispatch_radio(operative, "Requesting engineering.", RADIO_CHANNEL_ENGINEERING)
	TEST_ASSERT(leak_noted("dispatch_radio"), "The lone operative got onto the crew's dispatch radio.")
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, run_loc_floor_top_right)
	TEST_ASSERT_NULL(SSamas.report_hazard(brain, carp), "The lone operative reported a carp to security.")
	TEST_ASSERT(leak_noted("report_hazard"), "The hazard report did not refuse the lone operative.")
	TEST_ASSERT(!SSamas.let_out(brain, list()), "The AMAS core offered to open doors for the lone operative.")
	qdel(task)
	SSamas.crew_leaks.Cut()

/datum/unit_test/amas_opfor_crew_paths/proc/leak_noted(decision)
	for(var/key in SSamas.crew_leaks)
		if(findtext(key, decision))
			return TRUE
	return FALSE

/**
 * Running its ordinary loop, an NPC antagonist never reaches a crew decision, even with vines in view and nothing to
 * do. A crew brain on the same steps reaches no guard either.
 */
/datum/unit_test/amas_opfor_loop

/datum/unit_test/amas_opfor_loop/Run()
	var/mob/living/carbon/human/pve_lone_operative/operative = allocate(/mob/living/carbon/human/pve_lone_operative, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/lone_operative/brain = GLOB.amas_pve_brains[operative]
	brain.paused = TRUE
	var/obj/structure/spacevine/vine = allocate(/obj/structure/spacevine, get_step(run_loc_floor_bottom_left, EAST))
	var/vines_before = SSamas.active_vines
	SSamas.active_vines = max(SSamas.active_vines, 1)
	SSamas.crew_leaks.Cut()
	for(var/i in 1 to 3)
		brain.next_vine_survey = 0
		brain.next_foe_scan = 0
		brain.check_urgent()
		brain.think()
	brain.end_task()
	brain.go_home()
	TEST_ASSERT(!(vine in SSamas.vine_reports), "The lone operative called in vines for the crew.")
	TEST_ASSERT_NULL(brain.hold_reason, "The lone operative keeps track of crew work on hold: [brain.hold_reason].")
	TEST_ASSERT(!length(SSamas.crew_leaks), "The lone operative's loop reached crew-only decisions: [english_list(assoc_to_keys(SSamas.crew_leaks))].")

	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor = SSamas.hire_automaton(janitor_job, run_loc_floor_top_right)
	TEST_ASSERT_NOTNULL(janitor, "No janitor automaton was hired.")
	var/datum/amas_brain/crew = SSamas.brain_of(janitor)
	crew.paused = TRUE
	TEST_ASSERT(crew.is_crew(), "The janitor automaton is not crew.")
	crew.check_urgent()
	crew.survey_vines()
	crew.check_danger()
	TEST_ASSERT(!length(SSamas.crew_leaks), "A crew brain was refused its own decisions: [english_list(assoc_to_keys(SSamas.crew_leaks))].")
	SSamas.active_vines = vines_before
	SSamas.vine_reports -= vine
	qdel(janitor)

/**
 * The skills stay shared: an NPC antagonist talks to its own side on its own radio, holds on to its kit and fights
 * whoever grabs at it, and boards a shuttle only when its own objective says so.
 */
/datum/unit_test/amas_opfor_shared_skills

/datum/unit_test/amas_opfor_shared_skills/Run()
	var/mob/living/carbon/human/pve_lone_operative/operative = allocate(/mob/living/carbon/human/pve_lone_operative, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/lone_operative/brain = GLOB.amas_pve_brains[operative]
	brain.paused = TRUE
	SSamas.crew_leaks.Cut()
	TEST_ASSERT(brain.radio_own_side("Moving on the disk."), "The lone operative could not talk on its own channel.")
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, run_loc_floor_top_right)
	var/datum/amas_brain/pve/wizard/wizard_brain = GLOB.amas_pve_brains[wizard]
	wizard_brain.paused = TRUE
	TEST_ASSERT(!wizard_brain.radio_own_side("Anyone?"), "The wizard, with nobody of its own to call, talked on a radio.")
	TEST_ASSERT_NULL(brain.evac_role(), "The lone operative boards the crew's shuttle with no objective of its own that wants it.")

	// Someone grabbing at its kit is fought, not reported
	var/mob/living/carbon/human/consistent/thief = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, NORTH))
	var/obj/item/gun = brain.ready_gun()
	TEST_ASSERT_NOTNULL(gun, "The lone operative has no gun to hold on to.")
	TEST_ASSERT_EQUAL(brain.on_body_stripped(operative, thief, gun), COMPONENT_CANT_STRIP, "The lone operative let a stranger take its gun.")
	TEST_ASSERT(brain.is_foe(thief), "The lone operative did not turn on whoever grabbed its gun.")
	TEST_ASSERT(!SSamas.stars_on(thief), "The lone operative reported the theft to security like crew.")
	TEST_ASSERT(!length(SSamas.crew_leaks), "Holding on to its kit reached crew-only decisions: [english_list(assoc_to_keys(SSamas.crew_leaks))].")

	// A foe on their feet still pulls it into a fight
	brain.next_foe_scan = 0
	brain.check_urgent()
	TEST_ASSERT(istype(brain.current_task, /datum/amas_task/pve_fight), "The lone operative did not fight the thief (task: [brain.current_task?.type]).")
	brain.end_task()

/**
 * Codex's case: a wizard with one downed officer in sight finishes them off without the foe scan starting a fight it
 * drops at once. A foe still on their feet comes first, and the finisher stops if the officer gets back up.
 */
/datum/unit_test/amas_pve_wizard_downed_target

/datum/unit_test/amas_pve_wizard_downed_target/Run()
	// The middle of the room: other wizard tests check the corner floor for staffs left behind
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, middle)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/turf/officer_spot = locate(middle.x + 2, middle.y, middle.z)
	var/mob/living/carbon/human/consistent/officer = allocate(/mob/living/carbon/human/consistent, officer_spot)
	brain.mark_foe(officer)
	officer.apply_damage(officer.maxHealth * 1.3, BRUTE)
	TEST_ASSERT(IS_UNCONSCIOUS_OR_CRIT(officer) && officer.stat != DEAD, "The officer is not down and alive for the test (stat [officer.stat]).")
	TEST_ASSERT_NULL(brain.pick_foe(), "The wizard picks a fight with an officer who is already down.")

	var/datum/amas_task/wizard_finish_off/finish = new(brain)
	TEST_ASSERT(finish.pick_target(), "The wizard does not go to finish off the downed officer.")
	TEST_ASSERT_EQUAL(finish.target, officer, "The wizard went to finish off the wrong person.")
	brain.give_task(finish)
	for(var/i in 1 to 3)
		brain.next_foe_scan = 0
		brain.check_urgent()
		TEST_ASSERT_EQUAL(brain.current_task, finish, "The foe scan broke off the finisher on scan [i] (task: [brain.current_task?.type]).")

	// Someone armed on their feet comes first
	var/turf/attacker_spot = locate(middle.x - 2, middle.y + 2, middle.z)
	var/mob/living/carbon/human/consistent/attacker = allocate(/mob/living/carbon/human/consistent, attacker_spot)
	brain.mark_foe(attacker)
	brain.next_foe_scan = 0
	brain.check_urgent()
	TEST_ASSERT(istype(brain.current_task, /datum/amas_task/pve_fight), "The wizard kept finishing off the officer with a live foe in sight (task: [brain.current_task?.type]).")
	TEST_ASSERT_EQUAL(brain.current_task.target, attacker, "The wizard fought the wrong person.")
	brain.end_task()

	// The officer gets back up: no longer someone to finish off
	var/datum/amas_task/wizard_finish_off/again = new(brain)
	again.target = officer
	officer.fully_heal()
	TEST_ASSERT(!again.still_needed(), "The wizard keeps finishing off an officer who got back up.")
	qdel(again)
	for(var/obj/item/thing in middle)
		TEST_ASSERT(!istype(thing, /obj/item/gun/magic) && !istype(thing, /obj/item/mjollnir), "The wizard dropped [thing] during the test.")
