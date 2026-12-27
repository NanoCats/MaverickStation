/// Holds every cyborg model's skin menu to Maverick's roster: culled skins gone, the roomba only on janitors,
/// Haydee on the models Maverick adds it to, and every Haydee entry pointing at a sprite that exists.
/// Models are made straight inside a cyborg and trimmed the way the skin menu trims them, without a full transform.
/datum/unit_test/borg_skin_roster

/datum/unit_test/borg_skin_roster/Run()
	var/list/model_types = list(
		/obj/item/robot_model/syndicate_medical,
		/obj/item/robot_model/saboteur,
		/obj/item/robot_model/syndicatejack,
		/obj/item/robot_model/cargo,
		/obj/item/robot_model/centcom,
		/obj/item/robot_model/tarkon,
		/obj/item/robot_model/clown,
		/obj/item/robot_model/engineering,
		/obj/item/robot_model/janitor,
		/obj/item/robot_model/medical,
		/obj/item/robot_model/miner,
		/obj/item/robot_model/syndicate,
		/obj/item/robot_model/ninja,
		/obj/item/robot_model/ninja/ninja_medical,
		/obj/item/robot_model/ninja_saboteur,
		/obj/item/robot_model/peacekeeper,
		/obj/item/robot_model/sci,
		/obj/item/robot_model/security,
		/obj/item/robot_model/service,
		/obj/item/robot_model/standard,
	)
	var/list/needs_haydee = list(
		/obj/item/robot_model/clown,
		/obj/item/robot_model/cargo,
		/obj/item/robot_model/centcom,
		/obj/item/robot_model/tarkon,
		/obj/item/robot_model/syndicate,
		/obj/item/robot_model/ninja,
		/obj/item/robot_model/ninja/ninja_medical,
		/obj/item/robot_model/ninja_saboteur,
		/obj/item/robot_model/security,
	)
	for(var/model_type in model_types)
		var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
		var/obj/item/robot_model/model = new model_type(unit)
		TEST_ASSERT(islist(model.borg_skins), "[model_type] has no skin list.")
		model.maverick_trim_skins()
		for(var/skin in GLOB.maverick_culled_borg_skins)
			TEST_ASSERT(!(skin in model.borg_skins), "[model_type] still offers the culled skin [skin].")
		for(var/skin in model.borg_skins)
			var/list/details = model.borg_skins[skin]
			var/search_text = LOWER_TEXT("[skin] [details?[SKIN_ICON_STATE]] [details?[SKIN_ICON]]")
			for(var/family in GLOB.maverick_culled_borg_skin_families)
				TEST_ASSERT(!findtext(search_text, family), "[model_type] still offers [skin] from the culled [family] family.")
		if(istype(model, /obj/item/robot_model/janitor))
			TEST_ASSERT("Zoomba" in model.borg_skins, "Janitors lost the Zoomba.")
		else
			TEST_ASSERT(!("Zoomba" in model.borg_skins), "[model_type] still offers the Zoomba.")
		var/list/haydee = model.borg_skins["Haydee"]
		if(model_type in needs_haydee)
			TEST_ASSERT(haydee, "[model_type] has no Haydee skin.")
		if(haydee)
			TEST_ASSERT(haydee[SKIN_ICON_STATE] in icon_states(haydee[SKIN_ICON]), "[model_type] Haydee points at a missing sprite.")
		switch(model_type)
			if(/obj/item/robot_model/ninja)
				TEST_ASSERT(haydee[SKIN_ICON] == 'modular_~maverick/code/modules/silicons/borgs/sprites/haydee_ninja.dmi', "Ninja Assault lost its katana.")
			if(/obj/item/robot_model/ninja/ninja_medical, /obj/item/robot_model/ninja_saboteur)
				TEST_ASSERT(haydee[SKIN_ICON] == 'modular_~maverick/code/modules/silicons/borgs/sprites/haydee_ninja_support.dmi', "[model_type] should have plain hands.")
			if(/obj/item/robot_model/syndicate)
				TEST_ASSERT(haydee[SKIN_ICON] == 'modular_~maverick/code/modules/silicons/borgs/sprites/haydee_syndicate.dmi', "Syndicate Assault lost its black armor.")
			if(/obj/item/robot_model/syndicate_medical, /obj/item/robot_model/saboteur, /obj/item/robot_model/syndicatejack)
				TEST_ASSERT(haydee && haydee[SKIN_ICON] == CYBORG_ICON_SYNDIE_HAYDEE_BUBBER, "[model_type] should keep its original Haydee sheet.")
		var/list/bluesec = model.borg_skins["Haydee - Bluesec"]
		if(model_type == /obj/item/robot_model/security)
			TEST_ASSERT(bluesec, "Security has no BlueSec Haydee skin.")
			TEST_ASSERT(bluesec[SKIN_ICON] != haydee[SKIN_ICON], "Both security palettes use the same sheet.")
			TEST_ASSERT(bluesec[SKIN_ICON_STATE] in icon_states(bluesec[SKIN_ICON]), "Missing BlueSec sprite.")
		else
			TEST_ASSERT(!bluesec, "[model_type] unexpectedly offers BlueSec Haydee.")
		// Delete the extra model's tools while the cyborg still has its own model, so their unequip checks have one to read
		for(var/obj/item/module in model.basic_modules + model.emag_modules)
			qdel(module)
		qdel(model)
