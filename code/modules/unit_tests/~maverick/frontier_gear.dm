/// The full field kit holds every colony tool and the cable coil, and the empty one takes each tool back
/datum/unit_test/frontier_field_kit

/datum/unit_test/frontier_field_kit/Run()
	var/static/list/kit_contents = list(
		/obj/item/screwdriver/omni_drill,
		/obj/item/crowbar/large/colony_prybar,
		/obj/item/weldingtool/electric/arc_welder,
		/obj/item/pickaxe/drill/compact,
		/obj/item/multitool/colony,
		/obj/item/stack/cable_coil,
	)
	var/obj/item/storage/toolbox/frontier/full/full_kit = allocate(/obj/item/storage/toolbox/frontier/full)
	for(var/tool_type in kit_contents)
		TEST_ASSERT(locate(tool_type) in full_kit, "The full frontier field kit is missing [tool_type].")

	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/storage/toolbox/frontier/empty_kit = allocate(/obj/item/storage/toolbox/frontier)
	for(var/tool_type in kit_contents)
		var/obj/item/tool = allocate(tool_type)
		TEST_ASSERT(empty_kit.atom_storage.attempt_insert(tool, user, messages = FALSE), "An empty frontier field kit refused [tool_type].")
	TEST_ASSERT_EQUAL(length(empty_kit.contents), length(kit_contents), "The empty field kit did not end up holding every colony tool.")

	var/datum/design/kit_design = SSresearch.techweb_designs[/datum/design/frontier_field_kit]
	TEST_ASSERT(kit_design, "The RCF has no field kit design.")
	TEST_ASSERT(kit_design.build_type & COLONY_FABRICATOR, "The field kit design is not printable on the RCF.")

/// Every frontier crate and field kit icon state that code asks for exists
/datum/unit_test/frontier_gear_icons

/datum/unit_test/frontier_gear_icons/Run()
	for(var/state in list("frontier_crate", "frontier_crateopen", "securecrater", "securecrateg", "securecrateemag", "securecratesparks", "manifest", "welded"))
		TEST_ASSERT(icon_exists(/obj/structure/closet/crate/frontier::icon, state), "The frontier crate icon has no [state] state.")
	for(var/state in list("frontier_toolbox", "frontier_toolbox_open"))
		TEST_ASSERT(icon_exists(/obj/item/storage/toolbox/frontier::icon, state), "The field kit icon has no [state] state.")
	TEST_ASSERT(icon_exists(/obj/item/storage/toolbox/frontier::lefthand_file, "frontier_toolbox"), "The field kit has no left hand sprite.")
	TEST_ASSERT(icon_exists(/obj/item/storage/toolbox/frontier::righthand_file, "frontier_toolbox"), "The field kit has no right hand sprite.")
	TEST_ASSERT_EQUAL(/datum/supply_pack/engineering/colony_starter::crate_type, /obj/structure/closet/crate/frontier, "The colonization kit does not ship in a frontier crate.")
	TEST_ASSERT_EQUAL(/datum/supply_pack/service/frontier_kitchen::crate_type, /obj/structure/closet/crate/frontier, "The frontier kitchen does not ship in a frontier crate.")
