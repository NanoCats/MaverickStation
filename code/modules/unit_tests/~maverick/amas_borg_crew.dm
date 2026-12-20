/**
 * Every standing unit on the roster names a real cyborg model and a brain, and the clown borg is the rare one.
 * Engineering comes first with two borgs, then mining. No head of staff's job is on it, so a head joining stands no
 * borg down, and atmospherics is not on it, since atmospheric technicians are automatons.
 */
/datum/unit_test/amas_standing_roster

/datum/unit_test/amas_standing_roster/Run()
	var/list/models = list()
	for(var/key in GLOB.amas.standing_units)
		var/list/entry = GLOB.amas.standing_units[key]
		TEST_ASSERT_EQUAL(length(entry), 5, "The standing unit [key] is missing part of its entry.")
		TEST_ASSERT(ispath(entry[1], /mob/living/silicon/robot/model), "The standing unit [key] has no cyborg model.")
		TEST_ASSERT(ispath(entry[2], /datum/amas_brain), "The standing unit [key] has no brain.")
		TEST_ASSERT(entry[5] >= 1, "The standing unit [key] has no baseline.")
		for(var/datum/job/job_type as anything in entry[3])
			var/datum/job/job = SSjob.get_job_type(job_type)
			TEST_ASSERT(!(job.job_flags & JOB_HEAD_OF_STAFF), "The standing unit [key] makes way for a head of staff, [job.title].")
		TEST_ASSERT(!ispath(entry[2], /datum/amas_brain/atmospherics), "The standing unit [key] is an atmospherics borg.")
		models |= entry[1]
	var/list/keys = GLOB.amas.standing_units
	TEST_ASSERT(keys[1] == "engineering" && keys[2] == "mining", "The roster does not build engineering first, then mining.")
	var/list/engineering = GLOB.amas.standing_units["engineering"]
	TEST_ASSERT_EQUAL(engineering[5], 2, "The baseline is not two engineering borgs.")
	for(var/model_type in list(/mob/living/silicon/robot/model/engineering, /mob/living/silicon/robot/model/janitor, /mob/living/silicon/robot/model/medical, /mob/living/silicon/robot/model/miner, /mob/living/silicon/robot/model/security, /mob/living/silicon/robot/model/sci, /mob/living/silicon/robot/model/service, /mob/living/silicon/robot/model/peacekeeper, /mob/living/silicon/robot/model/clown))
		TEST_ASSERT(model_type in models, "No standing unit uses the [model_type] model.")
	var/list/clown = GLOB.amas.standing_units["clown"]
	TEST_ASSERT(clown[4] < 50, "The clown borg comes on most shifts.")
	var/datum/amas_watchdog/atmos = SSamas.watchdogs[/datum/amas_watchdog/atmospherics]
	TEST_ASSERT_NULL(atmos.dispatch_unit_model, "The atmospherics watchdog sends cyborgs, not automatons.")

/// The science borg swaps better parts from its exchanger into a machine
/datum/unit_test/amas_science_upgrades_machine

/datum/unit_test/amas_science_upgrades_machine/Run()
	var/obj/machinery/autolathe/lathe = allocate(/obj/machinery/autolathe, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/sci, run_loc_floor_bottom_left)
	// The model goes on a moment after the cyborg is made
	sleep(1)
	var/datum/amas_brain/science/brain = new(unit, run_loc_floor_bottom_left, null)
	brain.paused = TRUE
	var/list/old_best = SSamas.best_stock_parts
	var/old_survey = SSamas.next_upgrade_survey
	SSamas.next_upgrade_survey = world.time + 1 HOURS
	SSamas.best_stock_parts = list(
		/obj/item/stock_parts/matter_bin = list(2, SSresearch.techweb_designs[/datum/design/adv_matter_bin]),
		/obj/item/stock_parts/servo = list(2, SSresearch.techweb_designs[/datum/design/nano_servo]),
	)
	var/list/needs = amas_machine_upgrades(lathe)
	TEST_ASSERT_EQUAL(needs[/obj/item/stock_parts/matter_bin], 3, "The autolathe does not want three better matter bins.")
	var/obj/item/storage/part_replacer/replacer = brain.part_replacer()
	TEST_ASSERT_NOTNULL(replacer, "The science borg has no part exchanger.")
	var/datum/amas_task/upgrade_machine/task = new(brain)
	var/list/to_print = task.parts_to_print(lathe)
	TEST_ASSERT_EQUAL(length(to_print), 2, "With an empty exchanger, the borg does not plan to print both kinds of part.")
	for(var/i in 1 to 3)
		replacer.atom_storage.attempt_insert(new /obj/item/stock_parts/matter_bin/adv(unit), unit, override = TRUE, force = STORAGE_SOFT_LOCKED, messages = FALSE)
	replacer.atom_storage.attempt_insert(new /obj/item/stock_parts/servo/nano(unit), unit, override = TRUE, force = STORAGE_SOFT_LOCKED, messages = FALSE)
	TEST_ASSERT(task.has_parts_for(lathe), "With the parts in its exchanger, the borg still wants to print more.")
	task.machine = lathe
	task.target = lathe
	task.printing = FALSE
	task.do_job(unit)
	TEST_ASSERT(!length(amas_machine_upgrades(lathe)), "The autolathe still takes better parts after the upgrade.")
	TEST_ASSERT(!lathe.panel_open, "The borg left the autolathe's panel open.")
	SSamas.best_stock_parts = old_best
	SSamas.next_upgrade_survey = old_survey
	qdel(task)
	qdel(brain)

/// The service borg sets a drink on the table in front of a customer
/datum/unit_test/amas_service_serves_drink

/datum/unit_test/amas_service_serves_drink/Run()
	var/turf/seat_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	var/turf/table_spot = get_step(seat_spot, NORTH)
	var/obj/structure/chair/stool/bar/stool = allocate(/obj/structure/chair/stool/bar, seat_spot)
	var/obj/structure/table/table = allocate(/obj/structure/table, table_spot)
	var/mob/living/carbon/human/consistent/customer = allocate(/mob/living/carbon/human/consistent, seat_spot)
	stool.buckle_mob(customer)
	customer.setDir(NORTH)
	TEST_ASSERT_EQUAL(amas_table_for(customer), table, "The service borg does not see the table in front of the customer.")
	TEST_ASSERT(!amas_has_drink(customer), "A customer with nothing in front of them counted as having a drink.")
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/service, run_loc_floor_bottom_left)
	var/datum/amas_brain/service/brain = new(unit, run_loc_floor_bottom_left, null)
	brain.paused = TRUE
	var/datum/amas_task/serve_drink/task = new(brain)
	task.target = table
	task.customer = customer
	task.do_job(unit)
	var/obj/item/reagent_containers/cup/glass/drinkingglass/glass = locate() in table_spot
	TEST_ASSERT_NOTNULL(glass, "No drink went on the table.")
	TEST_ASSERT(glass.reagents.total_volume > 0, "The glass went on the table empty.")
	TEST_ASSERT(amas_has_drink(customer), "With a drink in front of them, the customer still counts as waiting on one.")
	SSamas.served_at -= REF(customer)
	qdel(glass)
	qdel(task)
	qdel(brain)
