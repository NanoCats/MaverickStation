/// Signs and flags can be hung on indestructible walls, like the ones at the Interlink.
/datum/unit_test/sign_indestructible_walls

/datum/unit_test/sign_indestructible_walls/Run()
	// Pick a spot with no cable or pipe under it. Turning a turf into a wall and back cuts any cable
	// there, which would leave a dead powernet behind for the cable_powernets test to find.
	var/turf/user_turf
	var/turf/wall_turf
	for(var/turf/open/floor/candidate in block(run_loc_floor_bottom_left, run_loc_floor_top_right))
		var/turf/next = get_step(candidate, EAST)
		if(!isopenturf(next) || !(next in block(run_loc_floor_bottom_left, run_loc_floor_top_right)))
			continue
		if(locate(/obj/structure/cable) in next)
			continue
		if(locate(/obj/machinery) in next)
			continue
		user_turf = candidate
		wall_turf = next
		break
	TEST_ASSERT_NOTNULL(wall_turf, "No free floor tile to build the test wall on")

	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/old_type = wall_turf.type
	wall_turf.ChangeTurf(/turf/closed/indestructible/steel)
	user.forceMove(user_turf)
	var/obj/item/sign/flag/nanotrasen/flag = allocate(/obj/item/sign/flag/nanotrasen)
	var/result = flag.interact_with_atom(wall_turf, user)
	var/obj/structure/sign/flag/hung = locate() in user_turf
	wall_turf.ChangeTurf(old_type)
	if(hung)
		qdel(hung)
	TEST_ASSERT_EQUAL(result, ITEM_INTERACT_SUCCESS, "The flag could not be hung on an indestructible wall")
	TEST_ASSERT_NOTNULL(hung, "No flag was placed")
