/// Signs and flags can be hung on indestructible walls, like the ones at the Interlink.
/datum/unit_test/sign_indestructible_walls

/datum/unit_test/sign_indestructible_walls/Run()
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/turf/user_turf = run_loc_floor_bottom_left
	var/turf/wall_turf = get_step(user_turf, EAST)
	var/old_type = wall_turf.type
	wall_turf.ChangeTurf(/turf/closed/indestructible/steel)
	user.forceMove(user_turf)
	var/obj/item/sign/flag/nanotrasen/flag = allocate(/obj/item/sign/flag/nanotrasen)
	var/result = flag.interact_with_atom(wall_turf, user)
	var/obj/structure/sign/flag/hung = locate() in user_turf
	wall_turf.ChangeTurf(old_type)
	TEST_ASSERT_EQUAL(result, ITEM_INTERACT_SUCCESS, "The flag could not be hung on an indestructible wall")
	TEST_ASSERT_NOTNULL(hung, "No flag was placed")
