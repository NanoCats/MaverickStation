/// Checks the Maverick die of fate faces that are safe to roll in a test, and the clown crate.
/datum/unit_test/die_of_fate

/datum/unit_test/die_of_fate/Run()
	check_clown_crate()
	check_gear_crate()
	check_faces()

/// Only a clown opens it. Hitting it lubes the floor, and breaking it bursts it open with glitter.
/datum/unit_test/die_of_fate/proc/check_clown_crate()
	var/turf/open/crate_turf = run_loc_floor_bottom_left
	var/obj/structure/closet/crate/clown/crate = allocate(/obj/structure/closet/crate/clown, crate_turf)
	var/mob/living/carbon/human/consistent/assistant = allocate(/mob/living/carbon/human/consistent, get_step(crate_turf, EAST))
	assistant.mind_initialize()
	assistant.mind.set_assigned_role(SSjob.get_job_type(/datum/job/assistant))
	TEST_ASSERT(!crate.open(assistant), "Someone who is not a clown opened a clown crate.")
	TEST_ASSERT(!crate.opened, "The clown crate is open after someone who is not a clown tried it.")

	var/mob/living/carbon/human/consistent/clown = allocate(/mob/living/carbon/human/consistent, get_step(crate_turf, EAST))
	clown.mind_initialize()
	clown.mind.set_assigned_role(SSjob.get_job_type(/datum/job/clown))
	TEST_ASSERT(crate.open(clown), "A clown could not open a clown crate.")
	crate.close(clown)
	TEST_ASSERT(!crate.opened, "The clown crate did not close again.")

	crate.take_damage(10, BRUTE, MELEE, FALSE)
	var/datum/component/wet_floor/lube = crate_turf.GetComponent(/datum/component/wet_floor)
	TEST_ASSERT(lube, "Hitting the clown crate did not wet the floor under it.")
	crate_turf.ClearWet()

	crate.take_damage(crate.get_integrity(), BRUTE, MELEE, FALSE)
	TEST_ASSERT(QDELETED(crate) || crate.opened, "A broken clown crate stayed shut.")

/// A roll of 4 locks your gear in a clown crate at your feet, and you keep your body.
/datum/unit_test/die_of_fate/proc/check_gear_crate()
	var/mob/living/carbon/human/consistent/roller = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	roller.equipOutfit(/datum/outfit/job/assistant/consistent)
	var/obj/item/clothing/under/uniform = roller.w_uniform
	TEST_ASSERT(uniform, "The assistant kit gave no uniform.")
	var/obj/item/dice/d20/fate/die = allocate(/obj/item/dice/d20/fate, run_loc_floor_top_right)
	var/obj/structure/closet/crate/clown/crate = die.fate_crate_gear(roller)
	TEST_ASSERT(!QDELETED(roller), "A roll of 4 deleted the roller.")
	TEST_ASSERT(istype(crate), "A roll of 4 made no clown crate.")
	TEST_ASSERT_NULL(roller.w_uniform, "A roll of 4 left the roller in their uniform.")
	TEST_ASSERT_EQUAL(uniform.loc, crate, "The roller's uniform did not go into the clown crate.")
	var/list/leftovers = crate.contents.Copy()
	QDEL_LIST(leftovers)
	qdel(crate)

/// Faces that change only the roller. None of them may delete the body.
/datum/unit_test/die_of_fate/proc/check_faces()
	var/mob/living/carbon/human/consistent/roller = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/dice/d20/fate/die = allocate(/obj/item/dice/d20/fate)
	for(var/roll in list(6, 9, 10, 19, 2, 12))
		die.fate_effect(roller, roll)
		TEST_ASSERT(!QDELETED(roller), "A roll of [roll] deleted the roller.")
	TEST_ASSERT(roller.has_movespeed_modifier(/datum/movespeed_modifier/die_of_fate), "A roll of 6 did not slow the roller.")
	TEST_ASSERT_NOTEQUAL(roller.stat, DEAD, "A roll of 12 after a roll of 2 did not bring the roller back.")
