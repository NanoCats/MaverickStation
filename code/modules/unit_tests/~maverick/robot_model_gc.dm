/// A deleted cyborg's model lets go of the cyborg, so the cyborg can be collected. create_and_destroy catches a hard delete. (Aeri)
/datum/unit_test/robot_model_gc

/datum/unit_test/robot_model_gc/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot/model/engineering, run_loc_floor_bottom_left)
	var/obj/item/robot_model/model = borg.model
	TEST_ASSERT_EQUAL(model.robot, borg, "The model does not point at its cyborg.")
	qdel(borg)
	TEST_ASSERT_NULL(model.robot, "A deleted cyborg's model still points at it.")
