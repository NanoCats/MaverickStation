/// Drying agent clears a puddle of any liquid, not just water
/datum/unit_test/drying_agent_spills

/datum/unit_test/drying_agent_spills/Run()
	var/turf/open/spill_turf = run_loc_floor_bottom_left
	spill_turf.add_liquid(/datum/reagent/consumable/orangejuice, 5, no_react = TRUE)
	TEST_ASSERT_NOTNULL(spill_turf.liquids, "Adding juice to the floor made no puddle")
	TEST_ASSERT_EQUAL(spill_turf.liquids.liquid_state, LIQUID_STATE_PUDDLE, "5u of juice should be a puddle")

	var/datum/reagent/drying_agent/agent = GLOB.chemical_reagents_list[/datum/reagent/drying_agent]
	agent.expose_turf(spill_turf, 5)
	TEST_ASSERT(QDELETED(spill_turf.liquids), "Drying agent left the juice puddle on the floor")

/datum/unit_test/drying_agent_spills/Destroy()
	var/turf/open/spill_turf = run_loc_floor_bottom_left
	if(spill_turf?.liquids)
		qdel(spill_turf.liquids, TRUE)
	return ..()
