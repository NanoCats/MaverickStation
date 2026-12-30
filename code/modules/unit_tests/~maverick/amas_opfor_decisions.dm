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
	// Suffocation, not brute: brute on one random limb stops at that limb's cap and may not drop them
	officer.adjust_oxy_loss(officer.maxHealth * 1.3)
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

/// Snapshot 128: a medic reported the wizard and walked up to treat it the next second. Known attackers get no care until secured.
/datum/unit_test/amas_medic_withholds_care

/datum/unit_test/amas_medic_withholds_care/Run()
	var/datum/job/doctor_job = SSjob.get_job_type(/datum/job/doctor)
	var/mob/living/carbon/human/doctor = SSamas.hire_automaton(doctor_job, run_loc_floor_bottom_left)
	TEST_ASSERT_NOTNULL(doctor, "No doctor automaton was hired.")
	var/datum/amas_brain/medic = SSamas.brain_of(doctor)
	medic.paused = TRUE
	var/mob/living/carbon/human/consistent/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	TEST_ASSERT(!medic.care_withheld_from(patient), "The medic keeps its care from an ordinary patient.")
	TEST_ASSERT(patient in medic.medical_candidates(list(patient), TRUE), "The medic does not consider an ordinary patient in sight.")
	// Round two of snapshot 128: the medic recognised the nightmare, then went back to treating it two seconds later
	patient.mind_initialize()
	patient.adjust_oxy_loss(patient.maxHealth * 1.3)
	var/datum/amas_task/treat_patient/care = new(medic)
	care.target = patient
	TEST_ASSERT(care.still_needed(), "The medic does not want to treat a patient in crit, so this test proves nothing.")

	medic.hostile_until[WEAKREF(patient)] = world.time + 1 MINUTES
	TEST_ASSERT(medic.care_withheld_from(patient), "The medic would treat someone it turned hostile to.")
	TEST_ASSERT(!(patient in medic.medical_candidates(list(patient), TRUE)), "The medic still picks a known attacker as a patient.")
	TEST_ASSERT(!care.still_needed(), "The medic carries on treating someone it has just recognised as an attacker.")

	var/obj/item/restraints/handcuffs/cuffs = allocate(/obj/item/restraints/handcuffs, patient)
	patient.set_handcuffed(cuffs)
	TEST_ASSERT(!medic.care_withheld_from(patient), "The medic keeps its care from an attacker who is cuffed.")
	TEST_ASSERT(care.still_needed(), "The medic will not treat a cuffed prisoner in crit.")
	patient.set_handcuffed(null)
	qdel(care)
	qdel(doctor)

/// Sentenced prisoners go to the prisoner side of the permanent brig, never the visitation room that opens onto the hall
/datum/unit_test/amas_permabrig_not_visitation

/datum/unit_test/amas_permabrig_not_visitation/Run()
	for(var/i in 1 to 20)
		var/turf/spot = amas_permabrig_turf()
		if(isnull(spot))
			return
		TEST_ASSERT(!istype(get_area(spot), /area/station/security/prison/visit), "A prisoner was sent to the visitation room at [AREACOORD(spot)].")

/// The wizard's kit: no Four Hands, which it cannot use
/datum/unit_test/amas_pve_wizard_kit_choices

/datum/unit_test/amas_pve_wizard_kit_choices/Run()
	TEST_ASSERT(!(/datum/spellbook_entry/perks/fourhands in amas_pve_wizard_spell_pool()), "The AI wizard can still buy Four Hands.")

/**
 * Snapshot 128: a wizard with spells to spare beat a medic to death with a power cell from its kit. Crew and NPC
 * antagonists only swing a real weapon, or something improvised that beats their fists, and only from within reach.
 */
/datum/unit_test/amas_melee_choice

/datum/unit_test/amas_melee_choice/Run()
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, middle)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/fists = brain.fist_damage()
	TEST_ASSERT(fists > 0, "The wizard's fists count for nothing.")
	// Only what the test hands it: away with whatever weapons its loadout bought, and anything lying around
	for(var/obj/item/thing in wizard.get_all_contents())
		if(brain.melee_value(thing))
			qdel(thing)
	for(var/obj/item/loose in range(1, middle))
		if(isturf(loose.loc))
			qdel(loose)

	var/obj/item/stock_parts/power_store/cell/cell = allocate(/obj/item/stock_parts/power_store/cell)
	cell.forceMove(wizard)
	TEST_ASSERT_EQUAL(brain.melee_value(cell), 0, "A power cell counts as a weapon.")
	var/obj/item/pen/pen = allocate(/obj/item/pen)
	pen.forceMove(wizard)
	TEST_ASSERT_EQUAL(brain.melee_value(pen), 0, "A pen counts as a weapon.")
	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox)
	toolbox.forceMove(wizard)
	TEST_ASSERT(toolbox.force > fists, "The test's toolbox ([toolbox.force]) does not hit harder than fists ([fists]).")
	TEST_ASSERT(brain.melee_value(toolbox) > 0, "A toolbox, harder than fists, does not count as an improvised weapon.")
	var/obj/item/knife/kitchen/knife = allocate(/obj/item/knife/kitchen)
	knife.forceMove(wizard)
	TEST_ASSERT(brain.melee_value(knife) > 0, "A knife does not count as a weapon.")

	// Reach: a fire axe lying next to us counts, one across the room and a knife boxed up twice do not
	var/obj/item/fireaxe/axe = allocate(/obj/item/fireaxe, get_step(middle, NORTH))
	TEST_ASSERT(brain.melee_value(axe) > 0, "A fire axe lying next to the wizard is not within reach.")
	TEST_ASSERT_EQUAL(brain.best_melee_weapon(), axe, "The wizard did not pick the fire axe next to it over its toolbox and knife.")
	axe.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(brain.melee_value(axe), 0, "A fire axe across the room counts as within reach.")
	qdel(axe)
	var/obj/item/storage/box/box = allocate(/obj/item/storage/box)
	box.forceMove(wizard)
	var/obj/item/storage/box/inner = allocate(/obj/item/storage/box)
	inner.forceMove(box)
	var/obj/item/knife/kitchen/boxed = allocate(/obj/item/knife/kitchen)
	boxed.forceMove(inner)
	TEST_ASSERT_EQUAL(brain.melee_value(boxed), 0, "A knife in a box inside a box counts as within reach.")
	TEST_ASSERT(brain.best_melee_weapon() != cell, "The wizard reaches for a power cell to fight with.")

	// The crew choose the same way: no cell or pen when fists do better
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor = SSamas.hire_automaton(janitor_job, run_loc_floor_top_right)
	TEST_ASSERT_NOTNULL(janitor, "No janitor automaton was hired.")
	var/datum/amas_brain/crew = SSamas.brain_of(janitor)
	crew.paused = TRUE
	for(var/obj/item/loose in range(1, janitor))
		if(isturf(loose.loc))
			qdel(loose)
	for(var/obj/item/thing in janitor.get_all_contents())
		if(crew.melee_value(thing))
			qdel(thing)
	var/obj/item/stock_parts/power_store/cell/crew_cell = allocate(/obj/item/stock_parts/power_store/cell)
	crew_cell.forceMove(janitor)
	TEST_ASSERT_NULL(crew.fight_back_weapon(take = FALSE), "A janitor with nothing but a power cell would fight with it instead of its fists.")
	qdel(janitor)

/// An NPC wizard that got away hurt heals while nobody alive sees it and it is out of the fight, and never comes back from death
/datum/unit_test/amas_pve_offscreen_recovery

/datum/unit_test/amas_pve_offscreen_recovery/Run()
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, middle)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	STOP_PROCESSING(SSprocessing, brain)
	TEST_ASSERT(brain.offscreen_recovery, "The NPC wizard does not recover offscreen.")
	var/datum/amas_brain/pve/lone_operative/operative_type = /datum/amas_brain/pve/lone_operative
	TEST_ASSERT(!initial(operative_type.offscreen_recovery), "Offscreen recovery is on for the lone operative, which has not opted in.")

	wizard.apply_damage(60, BRUTE, BODY_ZONE_CHEST)
	var/obj/item/bodypart/arm = wizard.get_bodypart(BODY_ZONE_L_ARM)
	arm.force_wound_upwards(/datum/wound/blunt/bone/moderate)
	TEST_ASSERT(length(wizard.all_wounds), "The test could not break the wizard's arm.")

	// Just hit: nothing yet
	var/health_before = wizard.health
	brain.recover_offscreen(10)
	TEST_ASSERT_EQUAL(wizard.health, health_before, "The wizard healed right after taking damage.")

	// Long enough after the damage: it heals
	brain.last_damaged_at = world.time - AMAS_PVE_RECOVERY_DELAY - 1
	brain.recover_offscreen(10)
	TEST_ASSERT(wizard.health > health_before, "The wizard did not heal out of sight and out of the fight.")
	TEST_ASSERT(length(wizard.all_wounds), "The wizard's arm healed before it had been unseen long enough.")

	// Long enough unseen: wounds close
	brain.next_injury_mend_at = world.time
	brain.recover_offscreen(1)
	TEST_ASSERT(!length(wizard.all_wounds), "The wizard's broken arm never healed while it hid.")

	// A foe in sight stops it
	var/mob/living/carbon/human/consistent/hunter = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	brain.mark_foe(hunter)
	wizard.apply_damage(30, BRUTE, BODY_ZONE_CHEST)
	brain.last_damaged_at = world.time - AMAS_PVE_RECOVERY_DELAY - 1
	health_before = wizard.health
	brain.recover_offscreen(10)
	TEST_ASSERT_EQUAL(wizard.health, health_before, "The wizard healed with a foe looking right at it.")
	qdel(hunter)

	// The dead stay dead
	wizard.death()
	health_before = wizard.health
	brain.last_damaged_at = world.time - AMAS_PVE_RECOVERY_DELAY - 1
	brain.recover_offscreen(10)
	TEST_ASSERT_EQUAL(wizard.stat, DEAD, "Offscreen recovery brought a dead wizard back.")
	TEST_ASSERT_EQUAL(wizard.health, health_before, "Offscreen recovery healed a dead wizard.")

/**
 * Codex's question from the XR-0 playtest: does an iconoclast slug lodge in a carbon and in the NPC wizard, and does the
 * suppression last while it stays in? A real shot at each.
 */
/datum/unit_test/amas_iconoclast_embeds

/datum/unit_test/amas_iconoclast_embeds/Run()
	var/mob/living/carbon/human/consistent/shooter = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/turf/next_to = locate(shooter.x + 1, shooter.y, shooter.z)
	var/mob/living/carbon/human/consistent/control = allocate(/mob/living/carbon/human/consistent, next_to)
	check_lodges(shooter, control, "an unarmoured person")
	qdel(control)
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, next_to)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	// A random kit can bring warded battlemage armour, which stops the shot before it lands. That is the ward working.
	for(var/obj/item/worn in wizard.get_equipped_items(INCLUDE_HELD))
		if(worn.GetComponent(/datum/component/shielded))
			qdel(worn)
	check_lodges(shooter, wizard, "the NPC wizard")
	TEST_ASSERT(brain.silenced(), "The NPC wizard's magic is not suppressed with an iconoclast slug in it.")

/// Fires a real iconoclast slug from the shooter at the victim, the way a railgun does, and checks it lodged
/datum/unit_test/amas_iconoclast_embeds/proc/check_lodges(mob/living/shooter, mob/living/carbon/human/victim, who)
	var/health_before = victim.health
	var/obj/projectile/bullet/railgun/iconoclast/slug = new(get_turf(shooter))
	slug.firer = shooter
	slug.def_zone = BODY_ZONE_CHEST
	slug.aim_projectile(victim, shooter)
	slug.fire(get_angle(shooter, victim), victim)
	var/obj/item/shrapnel/bullet/iconoclast/lodged = locate() in victim.get_all_contents()
	TEST_ASSERT_NOTNULL(lodged, "An iconoclast slug did not lodge in [who] (health [health_before] to [victim.health], suit [victim.wear_suit?.type]).")
	TEST_ASSERT(iconoclast_lodged_in(victim), "The iconoclast slug in [who] is not in a limb.")
	TEST_ASSERT(victim.has_status_effect(/datum/status_effect/iconoclast), "[capitalize(who)] has an iconoclast slug in them and no suppression.")

/// Snapshot 128: after an admin let go of the NPC wizard, it stayed see-through with the SSD sign over it
/datum/unit_test/amas_driven_body_logout

/datum/unit_test/amas_driven_body_logout/Run()
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, middle)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	wizard.Logout()
	TEST_ASSERT_EQUAL(wizard.alpha, 255, "The NPC wizard turned see-through when a player left it.")
	TEST_ASSERT(!wizard.ssd_indicator, "The NPC wizard got the SSD sign when a player left it.")
	var/mob/living/carbon/human/consistent/onlooker = allocate(/mob/living/carbon/human/consistent, locate(middle.x + 1, middle.y, middle.z))
	onlooker.mind_initialize() // Bubber's examine reads the onlooker's mind
	var/seen = jointext(wizard.examine(onlooker), " ")
	TEST_ASSERT(!findtext(seen, "catatonic") && !findtext(seen, "absent-minded stare"), "Examining the NPC wizard calls it catatonic or logged off while its brain runs it.")
	var/mob/living/carbon/human/consistent/player_body = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	player_body.Logout()
	TEST_ASSERT(player_body.ssd_indicator, "A player's body lost its SSD sign.")

/**
 * Round two of snapshot 128 asked whether the NPC wizard skips the robe and hat that some spells need. It goes through the
 * same checks as a player: Magic Missile needs the garb, Fireball does not, for either of them.
 */
/datum/unit_test/amas_pve_wizard_garb

/datum/unit_test/amas_pve_wizard_garb/Run()
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, middle)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/datum/action/cooldown/spell/aoe/magic_missile/missile = new(wizard)
	missile.Grant(wizard)
	var/datum/action/cooldown/spell/pointed/projectile/fireball/fireball = new(wizard)
	fireball.Grant(wizard)
	// A random kit can swap the robe for battlemage armour, so dress it in the plain robe and hat
	qdel(wizard.wear_suit)
	qdel(wizard.head)
	wizard.equip_to_slot_or_del(new /obj/item/clothing/suit/wizrobe(wizard), ITEM_SLOT_OCLOTHING)
	wizard.equip_to_slot_or_del(new /obj/item/clothing/head/wizard(wizard), ITEM_SLOT_HEAD)
	TEST_ASSERT(HAS_TRAIT(wizard.wear_suit, TRAIT_CASTING_CLOTHING), "The NPC wizard does not wear a casting robe, so this test proves nothing.")
	TEST_ASSERT(missile.IsAvailable(), "The NPC wizard cannot cast Magic Missile in its robe and hat.")
	qdel(wizard.wear_suit)
	TEST_ASSERT(!missile.IsAvailable(), "The NPC wizard can cast Magic Missile without its robe.")
	TEST_ASSERT(fireball.IsAvailable(), "The NPC wizard cannot cast Fireball without its robe, which a player can.")
	qdel(missile)
	qdel(fireball)

/// Round two of snapshot 128: the wizard stood on its rune spot for 95 seconds waiting on the ritual. It waits elsewhere.
/datum/unit_test/amas_pve_wizard_ritual_wait

/datum/unit_test/amas_pve_wizard_ritual_wait/Run()
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/pve_wizard/wizard = allocate(/mob/living/carbon/human/pve_wizard, middle)
	var/datum/amas_brain/pve/wizard/brain = GLOB.amas_pve_brains[wizard]
	brain.paused = TRUE
	var/datum/action/cooldown/grand_ritual/ritual = brain.ritual()
	TEST_ASSERT_NOTNULL(ritual, "The NPC wizard has no Grand Ritual.")
	ritual.next_use_time = world.time + 2 MINUTES
	TEST_ASSERT(!brain.ritual_ready_soon(), "The wizard thinks a ritual two minutes off is ready.")
	var/datum/amas_task/wizard_draw_rune/draw = new(brain)
	TEST_ASSERT(!draw.pick_target(), "The wizard heads for its next rune while the ritual is still two minutes off.")
	ritual.next_use_time = world.time + AMAS_PVE_WIZARD_RITUAL_LEAD / 2
	TEST_ASSERT(brain.ritual_ready_soon(), "The wizard does not set off for a ritual that is ready by the time it gets there.")
	ritual.next_use_time = 0
	qdel(draw)

/// Round two of snapshot 128: the changeling climbed a kitchen counter that led nowhere and called the way clear
/datum/unit_test/amas_climb_needs_a_way_down

/datum/unit_test/amas_climb_needs_a_way_down/Run()
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor = SSamas.hire_automaton(janitor_job, run_loc_floor_bottom_left)
	TEST_ASSERT_NOTNULL(janitor, "No janitor automaton was hired.")
	var/datum/amas_brain/crew = SSamas.brain_of(janitor)
	crew.paused = TRUE
	var/turf/table_spot = locate(janitor.x + 1, janitor.y, janitor.z)
	var/obj/structure/table/table = allocate(/obj/structure/table, table_spot)
	TEST_ASSERT(crew.climb_leads_somewhere(table_spot), "A table in an open room counts as a climb to nowhere.")
	// Hem the table in: it leads nowhere unless what we want is right next to it
	var/list/hem = list()
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(table_spot, direction)
		if(beside == get_turf(janitor) || isclosedturf(beside))
			continue
		hem += allocate(/obj/structure/window/fulltile, beside)
	TEST_ASSERT(!crew.climb_leads_somewhere(table_spot), "A table with no free floor beyond it counts as a way through.")
	qdel(table)
	for(var/obj/structure/window/pane as anything in hem)
		qdel(pane)
	qdel(janitor)
