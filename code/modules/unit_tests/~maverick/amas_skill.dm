/// Combat skill: rolls stay between the worst and the best, and reflexes, pace and aim follow the skill level
/datum/unit_test/amas_combat_skill
	var/list/saved_settings

/datum/unit_test/amas_combat_skill/Run()
	saved_settings = list()
	for(var/setting in list("skill_center", "skill_spread", "skill_worst_miss", "skill_best_miss"))
		saved_settings[setting] = SSamas.vars[setting]

	// Most rolls land in the middle, none past the best
	var/total = 0
	for(var/i in 1 to 300)
		var/skill = SSamas.roll_combat_skill()
		TEST_ASSERT(skill >= 0 && skill <= 1, "A skill roll of [skill] fell outside the range.")
		total += skill
	TEST_ASSERT(total / 300 > 0.4 && total / 300 < 0.6, "Skill rolls averaged [total / 300], not the middle.")
	SSamas.skill_center = 100
	SSamas.skill_spread = 100
	for(var/i in 1 to 50)
		TEST_ASSERT(SSamas.roll_combat_skill(AMAS_SKILL_ENFORCER_BIAS) <= 1, "A skill roll went past the best.")
	SSamas.skill_spread = 0
	SSamas.skill_center = 50
	TEST_ASSERT_EQUAL(SSamas.roll_combat_skill(), 0.5, "With no spread a roll did not land on the center.")
	SSamas.skill_spread = saved_settings["skill_spread"]

	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, run_loc_floor_bottom_left, null, job)
	STOP_PROCESSING(SSprocessing, officer)
	officer.combat_skill = 1
	TEST_ASSERT_EQUAL(officer.reaction_time(), SSamas.skill_best_reaction, "The best unit does not react at the best reaction time.")
	officer.combat_skill = 0
	TEST_ASSERT_EQUAL(officer.reaction_time(), SSamas.skill_worst_reaction, "The worst unit does not react at the worst reaction time.")
	TEST_ASSERT_EQUAL(officer.attack_pace(), SSamas.skill_worst_pace, "The worst unit does not attack at the worst pace.")
	// Reflexes and aim are rolled apart: quick hands do not make a good shot
	officer.combat_skill = 1
	officer.aim_skill = 0
	TEST_ASSERT_EQUAL(officer.reaction_time(), SSamas.skill_best_reaction, "Aim changed how quickly a unit reacts.")
	TEST_ASSERT_EQUAL(officer.miss_chance(), SSamas.skill_worst_miss, "Reflexes changed how often a unit misses.")
	officer.combat_skill = 0

	// A slow unit takes a beat before its first blow, then waits its pace between blows
	var/mob/living/carbon/human/suspect = amas_test_person(locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Skill Test")
	allocated += suspect
	TEST_ASSERT(!officer.strike(suspect), "A slow unit struck the moment it saw someone.")
	TEST_ASSERT_EQUAL(suspect.get_stamina_loss(), 0, "The first strike landed before the unit reacted.")
	officer.attack_ready_at = world.time
	TEST_ASSERT(officer.strike(suspect), "The unit did not strike once it had reacted.")
	TEST_ASSERT(suspect.get_stamina_loss() > 0, "The strike did not land.")
	TEST_ASSERT(!officer.strike(suspect), "The unit struck again without waiting its pace.")

	// A quick unit's reaction is timed to the moment, not rounded up to its next think
	officer.combat_skill = 1
	officer.engaged_ref = null
	var/mob/living/carbon/human/second = amas_test_person(locate(run_loc_floor_bottom_left.x, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z), "Quick Skill Test")
	allocated += second
	var/obj/item/melee/baton/security/baton = officer.get_baton()
	baton.cooldown_check = 0
	TEST_ASSERT(officer.strike(second), "A quick unit did not commit to a strike due before its next think.")
	TEST_ASSERT_NOTNULL(officer.attack_timer, "The quick strike was not timed.")
	sleep(SSamas.skill_best_reaction + 2)
	TEST_ASSERT(second.get_stamina_loss() > 0, "The timed strike did not land.")

	// Aim: up close nobody misses; at range a bad shot goes wide to a tile next to the target
	officer.aim_skill = 0
	SSamas.skill_worst_miss = 100
	TEST_ASSERT_EQUAL(officer.aim_at(suspect), suspect, "A unit missed someone right next to it.")
	var/mob/living/carbon/human/far = amas_test_person(locate(run_loc_floor_bottom_left.x + 4, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z), "Far Skill Test")
	allocated += far
	var/atom/aimed = officer.aim_at(far)
	TEST_ASSERT(isturf(aimed) && aimed != get_turf(far) && get_dist(aimed, far) == 1, "A shot that should go wide went to [aimed].")
	SSamas.skill_worst_miss = 0
	TEST_ASSERT_EQUAL(officer.aim_at(far), far, "A unit that never misses aimed off target.")

	// NPC antagonists roll on the same curve, a little higher, and never past the best
	SSamas.skill_center = 50
	SSamas.skill_spread = 50
	var/npc_total = 0
	for(var/i in 1 to 300)
		var/skill = SSamas.roll_combat_skill(AMAS_SKILL_NPC_ANTAG_BIAS)
		TEST_ASSERT(skill >= 0 && skill <= 1, "An NPC antagonist roll of [skill] fell outside the range.")
		npc_total += skill
	TEST_ASSERT(npc_total / 300 > 0.5 && npc_total / 300 < 0.7, "NPC antagonist rolls averaged [npc_total / 300], not a little above the middle.")
	var/datum/amas_brain/pve/npc_type = /datum/amas_brain/pve
	TEST_ASSERT_EQUAL(initial(npc_type.skill_bias), AMAS_SKILL_NPC_ANTAG_BIAS, "NPC antagonists do not roll with their own bias.")

/datum/unit_test/amas_combat_skill/Destroy()
	for(var/setting in saved_settings)
		SSamas.vars[setting] = saved_settings[setting]
	return ..()

/// Combat telemetry: reaction times, pace and percentiles come out right
/datum/unit_test/amas_combat_telemetry

/datum/unit_test/amas_combat_telemetry/Run()
	TEST_ASSERT_EQUAL(amas_percentile(list(5, 1, 4, 2, 3), 50), 3, "The median of 1 to 5 was not 3.")
	TEST_ASSERT_EQUAL(amas_percentile(list(5, 1, 4, 2, 3), 0), 1, "The lowest of 1 to 5 was not 1.")
	var/was_running = !!GLOB.amas.telemetry
	var/datum/amas_telemetry/telemetry = amas_telemetry_start()
	var/mob/living/carbon/human/fighter = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human/consistent, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/datum/amas_fighter_stats/stats = telemetry.stats_for(fighter)
	stats.look(fighter)
	TEST_ASSERT_NOTNULL(stats.first_seen[REF(target)], "Telemetry did not see someone in plain view.")
	stats.first_seen[REF(target)] = world.time - 4
	stats.note_attack(target)
	TEST_ASSERT_EQUAL(length(stats.reactions), 1, "The first attack did not count as a reaction.")
	TEST_ASSERT_EQUAL(stats.reactions[1], 4, "The reaction time was [stats.reactions[1]], not 4.")
	var/list/engagement = stats.engagements[REF(target)]
	engagement[2] = world.time - 7
	stats.note_attack(target)
	TEST_ASSERT_EQUAL(length(stats.reactions), 1, "A follow-up attack counted as a new reaction.")
	TEST_ASSERT_EQUAL(stats.gaps[1], 7, "The time between attacks was [stats.gaps[1]], not 7.")
	target.Paralyze(5 SECONDS)
	stats.look(fighter)
	TEST_ASSERT_EQUAL(length(stats.downs), 1, "Putting the target down was not counted.")
	TEST_ASSERT(findtext(stats.summary(), "reaction median 0.4s"), "The summary did not show the reaction: [stats.summary()]")
	if(!was_running)
		amas_telemetry_stop()

/// Chasing: a unit notices when the person it is after steps off the end of its route, and plans again after its reaction time
/datum/unit_test/amas_chase_keeps_up

/datum/unit_test/amas_chase_keeps_up/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(start, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, start, null, job)
	STOP_PROCESSING(SSprocessing, officer)
	var/mob/living/carbon/human/runner = amas_test_person(locate(start.x + 1, start.y, start.z), "Chase Test")
	allocated += runner
	var/datum/amas_task/chase = new(officer)
	chase.target = runner
	officer.current_task = chase
	officer.watch_quarry(runner)

	// They step out of arm's reach of a unit standing next to them: it goes after them once it reacts
	runner.forceMove(locate(start.x + 3, start.y, start.z))
	TEST_ASSERT(officer.quarry_slipped, "Stepping out of reach was not noticed.")
	TEST_ASSERT_NOTNULL(officer.keep_up_timer, "The unit did not get ready to follow someone who stepped away.")
	deltimer(officer.keep_up_timer)
	officer.keep_up()
	TEST_ASSERT_NOTNULL(officer.move_loop, "The unit did not start after someone who stepped away.")
	TEST_ASSERT_EQUAL(officer.path_for, runner, "The unit set off after something else.")

	// Its route ends next to them: on track. They move on past it: the route is stale, so it plans again.
	officer.move_loop.is_pathing = FALSE
	officer.move_loop.movement_path = list(locate(start.x + 2, start.y, start.z))
	TEST_ASSERT(officer.on_track(runner), "A route that ends next to them did not count as on track.")
	runner.forceMove(locate(start.x + 4, start.y + 3, start.z))
	TEST_ASSERT_NOTNULL(officer.keep_up_timer, "The unit did not notice its route went stale.")
	deltimer(officer.keep_up_timer)
	officer.keep_up()
	TEST_ASSERT(officer.move_loop?.is_pathing, "The unit did not plan a fresh route to where they went.")

	// A unit that stopped to shoot at range meant to stop: their steps do not set it walking
	officer.stop_moving()
	officer.quarry_slipped = FALSE
	runner.forceMove(locate(start.x + 4, start.y + 4, start.z))
	TEST_ASSERT_NULL(officer.keep_up_timer, "A unit standing off at range was set walking.")

	// Once the job is about someone else, their steps are no longer watched
	officer.current_task = null
	runner.forceMove(locate(start.x + 3, start.y + 4, start.z))
	TEST_ASSERT_NULL(officer.quarry_ref, "The unit kept watching someone it no longer goes after.")
	qdel(chase)
