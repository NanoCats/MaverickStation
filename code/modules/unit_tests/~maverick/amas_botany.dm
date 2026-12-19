/// The botanist automaton hears the kitchen ask for a crop, plants it, tends it, harvests it and brings it to a fridge
/datum/unit_test/amas_botanist

/datum/unit_test/amas_botanist/Run()
	TEST_ASSERT_EQUAL(GLOB.amas.job_brains[/datum/job/botanist], /datum/amas_brain/botany, "Botanists do not get the botanist brain.")
	var/datum/job/botanist_job = SSjob.get_job_type(/datum/job/botanist)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, botanist_job)
	allocated += automaton
	var/datum/amas_brain/botany/brain = new(automaton, run_loc_floor_bottom_left, null, botanist_job)
	brain.paused = TRUE // Driven by hand below
	var/obj/item/storage/bag/plants/bag = brain.get_bag()
	TEST_ASSERT_NOTNULL(bag, "The botanist automaton has no plant bag.")

	// Who counts as asking
	TEST_ASSERT(/obj/item/seeds/tomato in amas_crops_in_message("Botany, we need tomatoes and flour please"), "Asking botany for tomatoes was not heard as a request.")
	TEST_ASSERT(/obj/item/seeds/wheat in amas_crops_in_message("Botany, we need tomatoes and flour please"), "Asking botany for flour was not heard as a request for wheat.")
	TEST_ASSERT(!length(amas_crops_in_message("I like tomatoes")), "Someone talking about tomatoes was heard as a request.")
	TEST_ASSERT(/obj/item/seeds/potato in amas_crops_in_message("need more potatoes", TRUE), "A cook asking for potatoes was not heard as a request.")
	TEST_ASSERT(!length(amas_crops_in_message("these potatoes are great", TRUE)), "A cook talking about potatoes was heard as a request.")

	// The kitchen asks by voice
	var/mob/living/carbon/human/asker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	var/list/hearing_args = list(asker, null, "Hey botany, can you grow some tomatoes?", null, null, null, list(), list(), 7)
	brain.on_hear(automaton, hearing_args)
	TEST_ASSERT(brain.requests[/obj/item/seeds/tomato] > world.time, "The botanist did not take the request for tomatoes.")
	TEST_ASSERT(brain.crop_shortfall()[/obj/item/seeds/tomato] > 0, "Tomatoes the kitchen asked for did not count as short.")

	// A seed kept back from an earlier harvest gets planted first
	var/obj/item/seeds/tomato/seed = new(automaton.drop_location())
	TEST_ASSERT(bag.atom_storage.attempt_insert(seed, automaton, override = TRUE, messages = FALSE), "Could not put a seed in the plant bag.")
	TEST_ASSERT_EQUAL(brain.pick_crop(), /obj/item/seeds/tomato, "The botanist did not choose to plant the tomatoes the kitchen asked for.")

	var/obj/machinery/hydroponics/constructable/tray = allocate(/obj/machinery/hydroponics/constructable, run_loc_floor_top_right)
	TEST_ASSERT(amas_tray_empty(tray), "A new tray did not count as empty.")
	var/datum/amas_task/plant_tray/plant = new(brain)
	plant.tray = tray
	plant.crop = /obj/item/seeds/tomato
	plant.target = tray
	plant.do_job(automaton)
	TEST_ASSERT(istype(tray.myseed, /obj/item/seeds/tomato), "The botanist did not plant the tomato seed.")
	TEST_ASSERT_EQUAL(tray.plant_status, HYDROTRAY_PLANT_GROWING, "The planted tray is not growing.")
	TEST_ASSERT_EQUAL(tray.waterlevel, tray.maxwater, "The botanist did not water the tray it planted.")
	TEST_ASSERT(isnull(brain.find_kept_seed(/obj/item/seeds/tomato)), "The seed was planted but is still in the bag.")
	qdel(plant)

	// Tending
	tray.set_waterlevel(0)
	tray.set_weedlevel(8)
	TEST_ASSERT(amas_tray_needs_tending(tray), "A dry, weedy tray did not count as needing work.")
	var/datum/amas_task/tend_tray/tend = new(brain)
	tend.target = tray
	tend.do_job(automaton)
	TEST_ASSERT_EQUAL(tray.waterlevel, tray.maxwater, "Tending did not water the tray.")
	TEST_ASSERT_EQUAL(tray.weedlevel, 0, "Tending did not weed the tray.")
	TEST_ASSERT(!amas_tray_needs_tending(tray), "A tended tray still needs work.")
	qdel(tend)

	// Harvest
	tray.set_plant_status(HYDROTRAY_PLANT_HARVESTABLE)
	TEST_ASSERT(amas_tray_harvestable(tray), "A ripe tray did not count as harvestable.")
	var/datum/amas_task/harvest_tray/harvest = new(brain)
	harvest.target = tray
	harvest.do_job(automaton)
	var/picked = length(brain.carried_produce())
	TEST_ASSERT(picked > 0, "Harvesting put nothing in the bag.")
	TEST_ASSERT(!isnull(brain.find_kept_seed(/obj/item/seeds/tomato)), "The botanist kept no seed back for replanting.")
	TEST_ASSERT(!amas_tray_harvestable(tray), "The tray was still ripe after its harvest.")
	tray.set_seed(null) // Tomatoes grow back. Clear the tray for the next part.
	qdel(harvest)

	// Delivery to a fridge
	var/obj/machinery/smartfridge/food/fridge = allocate(/obj/machinery/smartfridge/food, get_step(run_loc_floor_bottom_left, NORTH))
	var/datum/amas_task/deliver_produce/deliver = new(brain)
	deliver.target = fridge
	deliver.do_job(automaton)
	var/in_fridge = 0
	for(var/obj/item/food/grown/tomato/produce in fridge)
		in_fridge++
	TEST_ASSERT_EQUAL(in_fridge, picked, "Not every tomato went into the fridge.")
	TEST_ASSERT(!length(brain.carried_produce()), "Produce was left in the bag after delivery.")
	TEST_ASSERT(!isnull(brain.find_kept_seed(/obj/item/seeds/tomato)), "The kept seed went into the fridge with the produce.")
	qdel(deliver)

	// Dead plants get pulled
	var/obj/item/seeds/potato/dead_seed = new(tray)
	tray.set_seed(dead_seed)
	tray.plantdies()
	TEST_ASSERT(amas_tray_dead(tray), "A dead plant did not count as dead.")
	var/datum/amas_task/clear_dead_tray/clear = new(brain)
	clear.target = tray
	clear.do_job(automaton)
	TEST_ASSERT(amas_tray_empty(tray), "The dead plant was not pulled.")
	qdel(clear)
	// A request protects the same apples that were surplus a moment ago.
	var/list/targets = brain.get_crop_targets()
	for(var/i in 1 to (targets[/obj/item/seeds/apple] + 1))
		var/obj/item/food/grown/apple/apple = new(automaton.drop_location())
		TEST_ASSERT(bag.atom_storage.attempt_insert(apple, automaton, override = TRUE, messages = FALSE), "Could not bag an apple.")
	TEST_ASSERT_EQUAL(length(brain.spare_produce(bag)), 1, "Only the extra apple should be available for fuel.")
	brain.requests[/obj/item/seeds/apple] = world.time + 1 MINUTES
	TEST_ASSERT_EQUAL(length(brain.spare_produce(bag)), 0, "A kitchen request should protect the last apple.")

	// Stock checks must not materialize a replacement for stolen or dropped equipment.
	bag.forceMove(run_loc_floor_bottom_left)
	allocated += bag
	amas_kitchen_stock(brain.get_crop_targets())
	TEST_ASSERT(isnull(brain.get_bag()), "A stock check conjured a replacement bag.")
	TEST_ASSERT(!length(brain.carried_produce()), "The dropped bag was counted as carried.")
	var/datum/amas_task/harvest_tray/without_bag = new(brain)
	TEST_ASSERT(!length(without_bag.get_candidates()), "The botanist is harvesting without a bag.")
	qdel(without_bag)
	qdel(brain)
