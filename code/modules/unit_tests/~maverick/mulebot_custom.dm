/// A custom MULE takes an Auto Deliver crate, holds a one-time pass while carrying it, drops it in the goal room and gives the pass back at home
/datum/unit_test/mulebot_custom_delivery

/datum/unit_test/mulebot_custom_delivery/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/area/goal = get_area(start)
	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, start, "TESTMULE")
	TEST_ASSERT_EQUAL(mule.id, "TESTMULE", "The mapped MULE ID was not kept.")
	TEST_ASSERT(mule in GLOB.custom_mulebots, "The custom MULE is not on the custom MULE list.")
	TEST_ASSERT(mule.can_run_jobs(), "A fresh custom MULE cannot take jobs.")

	var/turf/crate_spot = locate(start.x + 2, start.y, start.z)
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, crate_spot)
	crate.req_access = list(ACCESS_MEDICAL, ACCESS_ARMORY)
	crate.AddComponent(/datum/component/mule_auto_delivery, goal.type, "Testing", list(), TRUE, FALSE)
	var/datum/component/mule_auto_delivery/tag = crate.GetComponent(/datum/component/mule_auto_delivery)
	TEST_ASSERT(tag?.is_available(), "A switched on Auto Deliver tag is not available.")

	TEST_ASSERT(mule.start_job(crate), "The MULE did not start a job on the crate.")
	TEST_ASSERT_EQUAL(mule.job_stage, MULE_JOB_FETCH, "The MULE is not fetching the crate.")
	TEST_ASSERT(!tag.is_available(), "A claimed crate is still available to other MULEs.")
	var/turf/fetch_spot = mule.ai_controller.blackboard[BB_MULEBOT_TRAVEL_TARGET]
	TEST_ASSERT_NOTNULL(fetch_spot, "The MULE has nowhere to drive to.")
	TEST_ASSERT_EQUAL(get_dist(fetch_spot, crate), 1, "The fetch spot is not next to the crate.")

	mule.forceMove(fetch_spot)
	mule.on_job_arrival()
	TEST_ASSERT_EQUAL(mule.load, crate, "The MULE did not load the crate.")
	TEST_ASSERT_EQUAL(mule.job_stage, MULE_JOB_DELIVER, "The MULE is not delivering after loading.")
	TEST_ASSERT(length(mule.job_stops) >= 1, "The MULE found no drop-off spot in the goal room.")
	TEST_ASSERT(ACCESS_MEDICAL in mule.access_card.access, "The one-time pass is missing the crate's own access.")
	TEST_ASSERT(!(ACCESS_ARMORY in mule.access_card.access), "The one-time pass lent armory access.")

	var/atom/stop = mule.job_stops[mule.job_stop_index]
	mule.forceMove(get_turf(stop))
	mule.on_job_arrival()
	TEST_ASSERT_NULL(mule.load, "The MULE kept the crate at the drop-off.")
	TEST_ASSERT_EQUAL(get_area(crate), goal, "The crate was not dropped in the goal room.")
	TEST_ASSERT(!tag.enabled, "A delivered crate is still switched on for Auto Deliver.")
	TEST_ASSERT_EQUAL(mule.job_stage, MULE_JOB_RETURN, "The MULE is not heading home after the drop-off.")

	var/atom/home = mule.ai_controller.blackboard[BB_MULEBOT_TRAVEL_TARGET]
	TEST_ASSERT_NOTNULL(home, "The MULE has no way home.")
	mule.forceMove(get_turf(home))
	mule.on_job_arrival()
	TEST_ASSERT_EQUAL(mule.job_stage, MULE_JOB_NONE, "The MULE did not close the job at home.")
	TEST_ASSERT(!(ACCESS_MEDICAL in mule.access_card.access), "The MULE kept its one-time pass after the job.")

	crate.open(force = TRUE)
	TEST_ASSERT_NULL(crate.GetComponent(/datum/component/mule_auto_delivery), "The Auto Deliver tag stayed on an opened crate.")
	TEST_ASSERT(!(crate in GLOB.mule_auto_delivery_crates), "An opened crate is still on the Auto Deliver list.")

/// When every rung of the delivery ladder fails, the MULE brings the crate back and the crate waits before another try
/datum/unit_test/mulebot_custom_ladder

/datum/unit_test/mulebot_custom_ladder/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/area/goal = get_area(start)
	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, start)
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, locate(start.x + 1, start.y, start.z))
	crate.AddComponent(/datum/component/mule_auto_delivery, goal.type, "Testing", list(), TRUE, FALSE)
	var/datum/component/mule_auto_delivery/tag = crate.GetComponent(/datum/component/mule_auto_delivery)

	TEST_ASSERT(mule.start_job(crate), "The MULE did not start a job on the crate.")
	mule.on_job_arrival()
	TEST_ASSERT_EQUAL(mule.load, crate, "The MULE did not load the crate next to it.")
	for(var/i in 1 to length(mule.job_stops))
		mule.handle_movement_failed()
	TEST_ASSERT_EQUAL(mule.job_stage, MULE_JOB_RETURN, "The MULE did not head home after the whole ladder failed.")
	TEST_ASSERT_NOTNULL(mule.job_report, "The MULE has no reason to report.")

	mule.forceMove(start)
	mule.on_job_arrival()
	TEST_ASSERT_NULL(mule.load, "The MULE did not put the crate down at home.")
	TEST_ASSERT_EQUAL(mule.job_stage, MULE_JOB_NONE, "The MULE did not close the failed job.")
	TEST_ASSERT(tag.skip_until > world.time, "A crate that could not be delivered is tried again at once.")
	TEST_ASSERT(!tag.is_available(), "A crate that just failed is available again.")

/// Only cargo staff can switch Auto Deliver, and stopping the MULE drops its job
/datum/unit_test/mulebot_custom_controls

/datum/unit_test/mulebot_custom_controls/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/area/goal = get_area(start)
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, locate(start.x + 1, start.y, start.z))
	crate.AddComponent(/datum/component/mule_auto_delivery, goal.type, "Testing", list(), FALSE, FALSE)
	var/datum/component/mule_auto_delivery/tag = crate.GetComponent(/datum/component/mule_auto_delivery)

	var/mob/living/carbon/human/consistent/clerk = allocate(/mob/living/carbon/human/consistent, start)
	SEND_SIGNAL(crate, COMSIG_CLICK_ALT_SECONDARY, clerk)
	TEST_ASSERT(!tag.enabled, "Someone without cargo access switched on Auto Deliver.")
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced)
	card.access = list(ACCESS_CARGO)
	clerk.equip_to_slot_or_del(card, ITEM_SLOT_ID)
	SEND_SIGNAL(crate, COMSIG_CLICK_ALT_SECONDARY, clerk)
	TEST_ASSERT(tag.enabled, "Cargo staff could not switch on Auto Deliver.")

	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, locate(start.x, start.y + 1, start.z))
	TEST_ASSERT(mule.start_job(crate), "The MULE did not start a job on the crate.")
	mule.bot_reset()
	TEST_ASSERT_EQUAL(mule.job_stage, MULE_JOB_NONE, "Stopping the MULE did not drop its job.")
	TEST_ASSERT(tag.is_available(), "A crate stayed claimed after its MULE was stopped.")

	var/datum/supply_pack/mule_pack = new /datum/supply_pack/service/mule
	TEST_ASSERT(/mob/living/basic/bot/mulebot/custom in mule_pack.contains, "Ordered MULEbots are not the custom kind.")
	qdel(mule_pack)

/// An emag fully hacks a custom MULE, and a hit puts the wired motor speed back
/datum/unit_test/mulebot_custom_hacking

/datum/unit_test/mulebot_custom_hacking/Run()
	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom)
	mule.wires.cut(WIRE_MOTOR1)
	TEST_ASSERT_EQUAL(mule.speed, 1, "Cutting the first motor wire did not make the MULE fast.")
	// Upstream bots set speed without the modifier on logout, which is how hacked player MULEs lost their speed
	mule.set_varspeed(initial(mule.speed))
	var/obj/item/toy/beach_ball/ball = allocate(/obj/item/toy/beach_ball)
	mule.hitby(ball, TRUE, FALSE)
	TEST_ASSERT_EQUAL(mule.speed, 1, "Being hit did not restore the wired motor speed.")
	mule.wires.cut(WIRE_MOTOR1) // mend it again

	mule.bot_access_flags &= ~BOT_COVER_LOCKED
	mule.bot_access_flags |= BOT_COVER_MAINTS_OPEN
	mule.emag_act(null)
	TEST_ASSERT(mule.bot_access_flags & BOT_COVER_EMAGGED, "The emag did not take.")
	TEST_ASSERT(mule.wires.is_cut(WIRE_LOADCHECK), "An emagged MULE still checks its cargo.")
	TEST_ASSERT(mule.wires.is_cut(WIRE_AVOIDANCE), "An emagged MULE still avoids people.")
	TEST_ASSERT(mule.wires.is_cut(WIRE_MOTOR1) && !mule.wires.is_cut(WIRE_MOTOR2), "An emagged MULE is not at top speed.")
	TEST_ASSERT_EQUAL(mule.speed, 1, "An emagged MULE is not at top speed.")
	TEST_ASSERT(!mule.can_run_jobs(), "An emagged MULE still takes Auto Deliver jobs.")

/// The cargo automaton switches on Auto Deliver tags, and private order lockboxes are tracked for it
/datum/unit_test/amas_cargo

/datum/unit_test/amas_cargo/Run()
	var/datum/job/cargo_tech = SSjob.get_job_type(/datum/job/cargo_technician)
	TEST_ASSERT_EQUAL(amas_brain_for_job(cargo_tech), /datum/amas_brain/cargo, "Cargo technicians do not get the cargo brain.")
	var/datum/amas_watchdog/logistics/watchdog = new
	TEST_ASSERT_EQUAL(watchdog.dispatch_automaton_brain, /datum/amas_brain/cargo, "The logistics watchdog sends the wrong brain.")
	qdel(watchdog)

	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, cargo_tech)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/cargo(automaton, run_loc_floor_bottom_left, null, cargo_tech)
	brain.paused = TRUE

	var/turf/start = run_loc_floor_bottom_left
	var/area/test_area = get_area(start)
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, locate(start.x + 1, start.y, start.z))
	crate.AddComponent(/datum/component/mule_auto_delivery, test_area.type, "Testing", list(), FALSE, FALSE)
	var/datum/component/mule_auto_delivery/tag = crate.GetComponent(/datum/component/mule_auto_delivery)
	var/datum/amas_task/enable_auto_deliver/task = new(brain)
	task.target = crate
	task.do_job(automaton)
	TEST_ASSERT(tag.enabled, "The cargo automaton did not switch on Auto Deliver.")
	qdel(task)

	var/obj/item/storage/lockbox/order/order_case = allocate(/obj/item/storage/lockbox/order, start)
	TEST_ASSERT(order_case in GLOB.amas_private_orders, "A private order lockbox is not tracked.")
