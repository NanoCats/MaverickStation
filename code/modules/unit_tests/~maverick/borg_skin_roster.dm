/// Holds every cyborg model's skin menu to Maverick's roster: culled skins gone, the roomba only on janitors,
/// and every Haydee entry pointing at a sprite that exists
/datum/unit_test/borg_skin_roster

/datum/unit_test/borg_skin_roster/Run()
	var/list/model_types = list(
		/obj/item/robot_model/cargo,
		/obj/item/robot_model/clown,
		/obj/item/robot_model/engineering,
		/obj/item/robot_model/janitor,
		/obj/item/robot_model/medical,
		/obj/item/robot_model/miner,
		/obj/item/robot_model/peacekeeper,
		/obj/item/robot_model/sci,
		/obj/item/robot_model/security,
		/obj/item/robot_model/service,
		/obj/item/robot_model/standard,
	)
	for(var/model_type in model_types)
		var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
		unit.model.transform_to(model_type, forced = TRUE, transform = FALSE)
		var/obj/item/robot_model/model = unit.model
		TEST_ASSERT(istype(model, model_type), "[model_type] did not load.")
		for(var/skin in GLOB.maverick_culled_borg_skins)
			TEST_ASSERT(!(skin in model.borg_skins), "[model_type] still offers the culled skin [skin].")
		if(istype(model, /obj/item/robot_model/janitor))
			TEST_ASSERT("Zoomba" in model.borg_skins, "Janitors lost the Zoomba.")
		else
			TEST_ASSERT(!("Zoomba" in model.borg_skins), "[model_type] still offers the Zoomba.")
		var/list/haydee = model.borg_skins["Haydee"]
		if(!haydee)
			continue
		TEST_ASSERT(haydee[SKIN_ICON_STATE] in icon_states(haydee[SKIN_ICON]), "[model_type] Haydee points at a missing sprite.")

	for(var/model_type in list(/obj/item/robot_model/cargo, /obj/item/robot_model/security, /obj/item/robot_model/standard, /obj/item/robot_model/ninja, /obj/item/robot_model/ninja_saboteur))
		var/mob/living/silicon/robot/haydee_unit = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
		haydee_unit.model.transform_to(model_type, forced = TRUE, transform = FALSE)
		var/list/haydee = haydee_unit.model.borg_skins["Haydee"]
		TEST_ASSERT(haydee, "[model_type] has no Haydee skin.")
		if(haydee)
			TEST_ASSERT(haydee[SKIN_ICON_STATE] in icon_states(haydee[SKIN_ICON]), "[model_type] Haydee points at a missing sprite.")
