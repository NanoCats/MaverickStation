/// Crates left in a room stay clear of the SMES bank and go on marked delivery tiles first, and Engineering's go to its foyer.
/datum/unit_test/mule_drop_spots

/datum/unit_test/mule_drop_spots/Run()
	var/turf/open/floor/corner = run_loc_floor_bottom_left
	var/turf/open/floor/next_to = get_step(corner, EAST)
	var/turf/open/floor/further = get_step(next_to, NORTH)
	TEST_ASSERT_NOTNULL(mule_custom_drop_spot_score(next_to, corner), "A plain free floor tile was not usable.")

	var/obj/machinery/power/smes/battery = allocate(/obj/machinery/power/smes, corner)
	TEST_ASSERT_NULL(mule_custom_drop_spot_score(next_to, corner), "A crate could be left next to an SMES.")
	qdel(battery)

	add_decal(further, "delivery")
	var/plain_score = mule_custom_drop_spot_score(next_to, corner)
	var/marked_score = mule_custom_drop_spot_score(further, corner)
	TEST_ASSERT(marked_score < plain_score, "A marked delivery tile did not beat a closer plain tile.")
	var/datum/job_department/engineering = SSjob.get_department_type(/datum/job_department/engineering)
	TEST_ASSERT_EQUAL(engineering.department_delivery_areas[1], /area/station/engineering/lobby, "Engineering's deliveries do not go to its foyer first.")
	further.RemoveElement(/datum/element/decal, 'icons/turf/decals.dmi', "delivery", SOUTH, null, TURF_DECAL_LAYER, 255, null, null, FALSE, null)

/datum/unit_test/mule_drop_spots/proc/add_decal(turf/target, icon_state)
	target.AddElement(/datum/element/decal, 'icons/turf/decals.dmi', icon_state, SOUTH, null, TURF_DECAL_LAYER, 255, null, null, FALSE, null)
