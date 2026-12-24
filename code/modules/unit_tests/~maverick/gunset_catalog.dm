/// Holds the Carwo, Szot and Trappiste order console catalogue to the rules in gunset_catalog.dm:
/// * none of their guns is ever sold loose, only inside a gunset
/// * a Single-Pack is one gunset in Goodies, private purchase only, listed to permit holders
/// * anything else that sells a gunset is a locked crate
/datum/unit_test/gunset_catalog

/datum/unit_test/gunset_catalog/Run()
	// Every gun a maker gunset packs is a gun the catalogue governs
	var/list/governed_guns = list()
	var/list/gunset_types = list()
	for(var/case_type in subtypesof(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit))
		if(findtext("[case_type]", "/loadout"))
			continue
		var/obj/item/storage/toolbox/guncase/gunset = allocate(case_type)
		for(var/obj/item/gun/packed_gun in gunset)
			governed_guns[packed_gun.type] = TRUE
			gunset_types[case_type] = TRUE
	TEST_ASSERT(length(governed_guns), "Found no guns in any maker gunset.")

	for(var/pack_id in SSshuttle.supply_packs)
		var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_id]
		if(pack.order_flags & ORDER_INVISIBLE)
			continue
		var/gunset_count = 0
		for(var/content in pack.contains)
			if(governed_guns[content])
				TEST_FAIL("[pack.type] ([pack.name]) sells [content] loose. Maker guns ship in a gunset.")
			if(gunset_types[content])
				gunset_count += max(1, pack.contains[content])
		if(!gunset_count)
			continue

		if(pack.order_flags & ORDER_GOODY)
			TEST_ASSERT_EQUAL(gunset_count, 1, "[pack.type] ([pack.name]) is a Goodies pack with more than one gunset.")
			TEST_ASSERT(!pack.allow_non_private_purchase, "[pack.type] ([pack.name]) can be bought on the cargo budget. Single-Packs are private purchase only.")
			TEST_ASSERT(pack.access_view, "[pack.type] ([pack.name]) is listed to everyone. Single-Packs are listed to weapon permit holders.")
			TEST_ASSERT(findtext(pack.name, "Gunset Single-Pack"), "[pack.type] ([pack.name]) does not follow the Single-Pack name pattern.")
			continue

		TEST_ASSERT(pack.access, "[pack.type] ([pack.name]) sells gunsets in a crate nobody has to unlock.")
		TEST_ASSERT(ispath(pack.crate_type, /obj/structure/closet/crate/secure), "[pack.type] ([pack.name]) ships gunsets in a crate with no lock.")
		TEST_ASSERT(findtext(pack.name, "Gunset"), "[pack.type] ([pack.name]) does not have Gunset in its name, so it will not come up in a search.")
