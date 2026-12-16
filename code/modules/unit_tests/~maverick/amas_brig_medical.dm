/// The brig physician job: killers are left dead, criminals are revived in the brig, hurt officers report to the brig infirmary
/datum/unit_test/amas_brig_physician

/datum/unit_test/amas_brig_physician/Run()
	TEST_ASSERT_EQUAL(GLOB.amas_job_brains[/datum/job/security_medic], /datum/amas_brain/paramedic/brig_physician, "Brig physicians do not get the brig physician brain.")
	TEST_ASSERT_NOTNULL(SSamas.watchdogs[/datum/amas_watchdog/brig_medical], "There is no brig medical watchdog.")

	// Enough murders make you irredeemable for the round, and nobody brings you back
	var/kills = amas_irredeemable_kills()
	TEST_ASSERT(kills > 0, "The irredeemable murder count is off, so this test cannot run.")
	var/mob/living/carbon/human/consistent/killer = allocate(/mob/living/carbon/human/consistent)
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(killer)
	entry.stars = 4
	TEST_ASSERT(amas_is_criminal(killer), "A four star suspect did not count as a criminal.")
	TEST_ASSERT(!amas_leave_dead(killer), "Someone with no murders was left dead.")
	for(var/i in 1 to kills - 1)
		entry.charges += "[round_timestamp()] Murder (test)"
	entry.charges += "[round_timestamp()] Assault (test)"
	TEST_ASSERT_EQUAL(amas_murder_count(killer), kills - 1, "Murder charges were miscounted.")
	TEST_ASSERT(!amas_leave_dead(killer), "Someone below the murder limit was left dead.")
	entry.add_charge("Murder of an officer", 3, "test")
	TEST_ASSERT(amas_is_irredeemable(killer), "Someone with [kills] murders was not marked irredeemable.")
	TEST_ASSERT(amas_leave_dead(killer), "An irredeemable killer was not left dead.")
	// It is for good: clearing their stars and charges changes nothing
	entry.clear("test")
	TEST_ASSERT(!(entry in SSamas.wanted), "The cleared wanted entry is still on the wanted list.")
	TEST_ASSERT(amas_leave_dead(killer), "Clearing an irredeemable killer's record brought them back into the fold.")
	SSamas.irredeemable_names -= killer.real_name

	var/area/infirmary = GLOB.areas_by_type[/area/station/security/medical]
	if(isnull(infirmary))
		return // This map has no brig infirmary
	var/list/free_spots = list()
	for(var/turf/open/floor/spot in infirmary.get_turfs_from_all_zlevels())
		if(!spot.is_blocked_turf())
			free_spots += spot
	TEST_ASSERT(length(free_spots) >= 3, "The brig infirmary has too little free floor.")
	var/turf/open/floor/infirmary_spot = free_spots[1]
	TEST_ASSERT(amas_in_brig_infirmary(infirmary_spot), "The brig infirmary did not count as the brig infirmary.")

	// A hurt officer walks to the brig infirmary once a brig physician is on duty
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(run_loc_floor_bottom_left, officer_job)
	allocated += officer
	var/datum/amas_brain/security/officer_brain = new(officer, run_loc_floor_bottom_left, null, officer_job)
	officer_brain.paused = TRUE
	for(var/i in 1 to 20)
		if(officer.health < officer.maxHealth * AMAS_SEC_REPORT_HEALTH)
			break
		officer.adjust_brute_loss(10)
	// It has to be aboard the station: put it just outside the brig infirmary
	var/turf/outside = infirmary_spot
	for(var/turf/open/floor/spot in RANGE_TURFS(6, infirmary_spot))
		if(!spot.is_blocked_turf() && !amas_in_brig_infirmary(spot))
			outside = spot
			break
	officer.forceMove(outside)
	var/datum/amas_task/report_for_repairs/report = new(officer_brain)
	TEST_ASSERT(!report.pick_target(), "A hurt officer went to the brig infirmary with no brig physician on duty.")
	qdel(report)

	var/datum/job/medic_job = SSjob.get_job_type(/datum/job/security_medic)
	var/mob/living/carbon/human/medic = create_amas_automaton(infirmary_spot, medic_job)
	allocated += medic
	var/datum/amas_brain/paramedic/brig_physician/medic_brain = new(medic, infirmary_spot, null, medic_job)
	medic_brain.paused = TRUE
	TEST_ASSERT(amas_brig_physician_on_duty(officer), "The brig physician automaton did not count as on duty.")
	TEST_ASSERT(locate(/obj/item/defibrillator) in medic.get_all_contents(), "The brig physician has no defibrillator.")
	report = new(officer_brain)
	TEST_ASSERT(report.pick_target(), "A hurt officer did not go to the brig infirmary with a brig physician on duty.")
	TEST_ASSERT(amas_in_brig_infirmary(report.target), "The hurt officer headed somewhere other than the brig infirmary.")
	qdel(report)

	// Once there, the brig physician welds it up
	officer.forceMove(free_spots[2])
	TEST_ASSERT(amas_needs_brig_treatment(officer), "A hurt officer in the brig infirmary did not need treatment.")
	var/datum/amas_task/treat_brig_patient/treat = new(medic_brain)
	treat.target = officer
	var/before = officer.health
	treat.do_job(medic)
	TEST_ASSERT(officer.health > before, "The brig physician did not repair the officer.")
	qdel(treat)

/// A protean whose mass is spent counts as down, gets brought in, and is fitted with a new refactory
/datum/unit_test/amas_protean_recore

/datum/unit_test/amas_protean_recore/Run()
	// On the station, in Robotics, so AMAS counts it
	var/list/free_spots = list()
	for(var/area/station/science/robotics/robotics in GLOB.areas)
		for(var/turf/open/floor/spot in robotics.get_turfs_from_all_zlevels())
			if(!spot.is_blocked_turf() && is_station_level(spot.z))
				free_spots += spot
	if(length(free_spots) < 2)
		TEST_NOTICE(src, "Skipped: this map has no Robotics with free floor.")
		return
	var/mob/living/carbon/human/consistent/protean = allocate(/mob/living/carbon/human/consistent, free_spots[1])
	protean.set_species(/datum/species/protean)
	protean.mind_initialize()
	var/obj/item/mod/control/suit = amas_protean_suit(protean)
	TEST_ASSERT_NOTNULL(suit, "The protean has no suit.")
	TEST_ASSERT(!amas_protean_downed(protean), "A healthy protean counted as down.")
	TEST_ASSERT(!amas_is_neutralized(protean), "A healthy protean counted as out of the fight.")

	// Spend its mass the way the game does
	var/obj/item/organ/brain/protean/core = amas_protean_core(protean)
	core.dead = TRUE
	qdel(protean.get_organ_slot(ORGAN_SLOT_STOMACH))
	core.go_into_suit(TRUE)
	TEST_ASSERT(amas_protean_downed(protean), "A protean stuck in its suit did not count as down.")
	TEST_ASSERT(amas_is_neutralized(protean), "A downed protean still counted as a threat.")
	TEST_ASSERT_EQUAL(protean.loc, suit, "The downed protean is not in its suit.")
	TEST_ASSERT(isturf(suit.loc), "The downed protean's suit is not on the floor.")
	TEST_ASSERT(suit in amas_downed_protean_suits(), "AMAS did not see the downed protean.")
	TEST_ASSERT(amas_protean_needs_refactory(protean), "A downed protean with no refactory did not need one.")

	// A roboticist with a part fits it
	var/datum/job/robo_job = SSjob.get_job_type(/datum/job/roboticist)
	var/mob/living/carbon/human/roboticist = create_amas_automaton(free_spots[2], robo_job)
	allocated += roboticist
	var/datum/amas_brain/robotics/brain = new(roboticist, get_turf(roboticist), null, robo_job)
	brain.paused = TRUE
	TEST_ASSERT(locate(/datum/amas_task/recore_protean) in brain.task_types, "Roboticists do not re-core proteans.")
	var/obj/item/organ/stomach/protean/part = new(get_turf(roboticist))
	TEST_ASSERT(roboticist.put_in_hands(part), "The roboticist could not hold a refactory.")
	var/datum/amas_task/recore_protean/task = new(brain)
	task.suit = suit
	task.fit(roboticist)
	TEST_ASSERT(istype(protean.get_organ_slot(ORGAN_SLOT_STOMACH), /obj/item/organ/stomach/protean), "The refactory was not fitted.")
	TEST_ASSERT(!amas_protean_needs_refactory(protean), "A re-cored protean still needed a refactory.")
	TEST_ASSERT(!(suit in amas_downed_protean_suits()), "A re-cored protean was still listed as waiting for help.")
	TEST_ASSERT(!suit.open, "The suit was left open.")
	qdel(task)
