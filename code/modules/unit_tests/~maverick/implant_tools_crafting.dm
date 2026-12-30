/// Tools stowed in an arm implant count toward a recipe's tool requirements
/datum/unit_test/implant_tools_crafting

/datum/unit_test/implant_tools_crafting/Run()
	var/mob/living/carbon/human/consistent/crafter = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/datum/component/personal_crafting/crafting = crafter.GetComponent(/datum/component/personal_crafting)
	TEST_ASSERT_NOTNULL(crafting, "Humans should have the personal crafting component")

	var/list/surroundings = crafting.get_surroundings(crafter)
	TEST_ASSERT(!(TOOL_SCREWDRIVER in surroundings["tool_behaviour"]), "Found a screwdriver before the implant went in")

	var/obj/item/organ/cyberimp/arm/toolkit/toolset/implant = new
	implant.Insert(crafter, special = TRUE)
	surroundings = crafting.get_surroundings(crafter)
	TEST_ASSERT(TOOL_SCREWDRIVER in surroundings["tool_behaviour"], "The toolset implant's screwdriver did not count for crafting")
	TEST_ASSERT(TOOL_MULTITOOL in surroundings["tool_behaviour"], "The toolset implant's multitool did not count for crafting")
