/// The cargo automaton drags a departmental crate to a free MULEbot, loads it and sends it off
/datum/unit_test/amas_cargo

/datum/unit_test/amas_cargo/Run()
	var/area/storage = GLOB.areas_by_type[/area/station/cargo/storage]
	TEST_ASSERT_NOTNULL(storage, "The test map has no cargo storage.")
	// Three free floor tiles in a row: automaton, crate, MULE
	var/turf/automaton_spot
	var/turf/crate_spot
	var/turf/mule_spot
	for(var/turf/open/floor/spot in storage.get_turfs_by_zlevel(storage.z))
		var/turf/open/floor/next = get_step(spot, EAST)
		var/turf/open/floor/last = get_step(next, EAST)
		if(!istype(next) || !istype(last) || get_area(next) != storage || get_area(last) != storage)
			continue
		if(spot.is_blocked_turf(exclude_mobs = TRUE) || next.is_blocked_turf(exclude_mobs = TRUE) || last.is_blocked_turf(exclude_mobs = TRUE))
			continue
		if((locate(/obj/structure) in spot) || (locate(/obj/structure) in next) || (locate(/obj/structure) in last))
			continue
		automaton_spot = spot
		crate_spot = next
		mule_spot = last
		break
	TEST_ASSERT_NOTNULL(automaton_spot, "No free row of three tiles in cargo storage.")

	var/goal = /area/station/medical/medbay
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/medical/medipen_variety]
	var/datum/supply_order/order = new(pack, "Tester", "Medical Doctor", null, "test", null, goal, manifest_can_fail = FALSE)
	var/obj/structure/closet/crate/crate = order.generate(crate_spot)
	allocated += crate
	qdel(order)
	TEST_ASSERT(amas_crate_needs_delivery(crate), "A departmental crate in cargo storage does not count as needing delivery.")

	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, mule_spot)
	TEST_ASSERT_EQUAL(amas_find_free_mule(crate, null), mule, "The free MULE was not found.")
	mule.bot_access_flags |= BOT_COVER_EMAGGED
	TEST_ASSERT(!amas_mule_is_free(mule, null), "An emagged MULE counted as free.")
	mule.bot_access_flags &= ~BOT_COVER_EMAGGED

	var/datum/job/cargo_tech = SSjob.get_job_type(/datum/job/cargo_technician)
	var/mob/living/carbon/human/automaton = create_amas_automaton(automaton_spot, cargo_tech)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/cargo(automaton, automaton_spot, null, cargo_tech)
	var/datum/amas_task/load_mule/task = new(brain)
	task.crate = crate
	task.target = crate

	task.do_job(automaton)
	TEST_ASSERT_EQUAL(automaton.pulling, crate, "The automaton did not start dragging the crate.")
	TEST_ASSERT_EQUAL(task.target, mule, "The automaton is not heading for the MULE.")
	TEST_ASSERT_EQUAL(GLOB.amas_reserved_mules[mule], brain, "The MULE was not reserved.")
	TEST_ASSERT(!amas_mule_is_free(mule, null), "A reserved MULE counted as free for another automaton.")

	task.do_job(automaton)
	TEST_ASSERT_EQUAL(mule.load, crate, "The crate was not loaded onto the MULE.")
	TEST_ASSERT(mule.auto_deliver, "The MULE was not sent off with Auto Deliver.")
	TEST_ASSERT_EQUAL(mule.mode, BOT_DELIVER, "The MULE is not delivering.")
	TEST_ASSERT_NULL(GLOB.amas_reserved_mules[mule], "The MULE reservation was not released.")
	TEST_ASSERT_NULL(automaton.pulling, "The automaton is still dragging something.")

	mule.bot_reset()
	mule.unload(0)
	qdel(task)
	qdel(brain)

	var/obj/item/storage/lockbox/order/order_case = allocate(/obj/item/storage/lockbox/order, crate_spot)
	TEST_ASSERT(order_case in GLOB.amas_private_orders, "A private order lockbox is not tracked.")
