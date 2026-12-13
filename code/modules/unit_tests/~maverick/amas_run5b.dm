/// MaxTac and other drop teams land on the station's own arrivals, never on a hallway that only shares the area type, like the Interlink's
/datum/unit_test/amas_arrivals_on_station

/datum/unit_test/amas_arrivals_on_station/Run()
	for(var/i in 1 to 10)
		var/turf/spot = amas_arrivals_turf()
		if(isnull(spot))
			return
		TEST_ASSERT(is_station_level(spot.z), "Arrivals for a drop team came out on z [spot.z], which is not a station level.")

/// Every line pool has lines, units pick their own variant, and placeholders get filled
/datum/unit_test/amas_line_pools

/datum/unit_test/amas_line_pools/Run()
	for(var/key in GLOB.amas_lines)
		TEST_ASSERT(length(GLOB.amas_lines[key]), "The AMAS line pool [key] is empty.")
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	TEST_ASSERT(janitor.amas_line("witness") in GLOB.amas_lines["witness"], "A janitor's witness line did not come from the plain pool.")
	var/datum/amas_threat/threat = new
	threat.callout = "NUCLEAR OPERATIVE"
	var/attack = janitor.threat_attack_line(threat)
	TEST_ASSERT(!findtext(attack, "%"), "A threat line kept an unfilled placeholder: [attack]")
	var/spotted = janitor.threat_line("Nuclear operative")
	TEST_ASSERT(!findtext(spotted, "%"), "A sighting line kept an unfilled placeholder: [spotted]")

/// Something knocked out of an automaton's hands, right as it is hit, is something it goes back for
/datum/unit_test/amas_knocked_loose

/datum/unit_test/amas_knocked_loose/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/obj/item/melee/baton/security/loaded/baton = allocate(/obj/item/melee/baton/security/loaded, start)
	officer.body.drop_all_held_items()
	TEST_ASSERT(officer.body.put_in_hands(baton), "The officer could not hold a baton.")
	officer.last_hit_at = world.time
	officer.body.dropItemToGround(baton)
	TEST_ASSERT_EQUAL(officer.knocked_loose_item(), baton, "The officer did not remember the baton knocked out of its hands.")
	TEST_ASSERT(officer.check_knocked_loose(), "The officer did not go back for the knocked-loose baton.")
	TEST_ASSERT(istype(officer.current_task, /datum/amas_task/retrieve_item), "Going back for the baton did not give the retrieve task.")
	officer.current_task.do_job(officer.body)
	TEST_ASSERT(officer.body.is_holding(baton), "The officer did not pick the baton back up.")
	officer.end_task()

	// Putting something down on purpose, long after a hit, is not something to chase
	officer.last_hit_at = world.time - 10 SECONDS
	officer.body.dropItemToGround(baton)
	TEST_ASSERT(isnull(officer.knocked_loose_item()), "The officer chased a baton it put down itself.")

/// Booking leaves on what is part of the prisoner: a protean is their suit, and nodrop items cannot come off
/datum/unit_test/amas_booking_keeps_body_parts

/datum/unit_test/amas_booking_keeps_body_parts/Run()
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/item/storage/backpack/pack = allocate(/obj/item/storage/backpack, run_loc_floor_bottom_left)
	TEST_ASSERT(!amas_is_part_of(pack, prisoner), "A plain backpack counted as part of the prisoner.")
	ADD_TRAIT(pack, TRAIT_NODROP, TRAIT_GENERIC)
	TEST_ASSERT(amas_is_part_of(pack, prisoner), "A nodrop item did not count as part of the prisoner.")

/// Booking puts the real name on the charges, and a jailed entry does not light back up
/datum/unit_test/amas_booking_identifies

/datum/unit_test/amas_booking_identifies/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/prisoner = amas_test_person(run_loc_floor_bottom_left, "Booked Test")
	allocated += prisoner
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(prisoner)
	entry.name = "Unknown"
	entry.stars = 2
	entry.identify(prisoner)
	TEST_ASSERT_EQUAL(entry.name, "Booked Test", "Booking did not put the prisoner's real name on the charges.")
	entry.jailed = TRUE
	entry.active = FALSE
	entry.activate()
	TEST_ASSERT(!entry.active, "A jailed prisoner's entry lit back up.")
	TEST_ASSERT(entry.matches(prisoner), "A jailed entry does not match its own prisoner.")
	amas_test_reset_wanted()

/// The alert banner says TARGET LOST once nobody has seen the target for a while, then goes away
/datum/unit_test/amas_banner_target_lost

/datum/unit_test/amas_banner_target_lost/Run()
	amas_test_reset_wanted()
	SSamas.banner_override = null
	var/mob/living/carbon/human/suspect = amas_test_person(run_loc_floor_bottom_left, "Banner Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.stars = AMAS_STARS_LETHAL
	entry.active = TRUE
	entry.last_seen_at = world.time
	SSamas.update_banner()
	TEST_ASSERT_EQUAL(SSamas.banner_state, AMAS_BANNER_ASSAULT, "A lethal chase did not show the assault banner.")
	entry.last_seen_at = world.time - AMAS_BANNER_LOST_AFTER - 1
	SSamas.update_banner()
	TEST_ASSERT_EQUAL(SSamas.banner_state, AMAS_BANNER_TARGET_LOST, "A target out of sight did not show TARGET LOST.")
	entry.last_seen_at = world.time - AMAS_BANNER_GONE_AFTER - 1
	SSamas.update_banner()
	TEST_ASSERT(SSamas.banner_state != AMAS_BANNER_TARGET_LOST && SSamas.banner_state != AMAS_BANNER_ASSAULT, "The banner stayed up long after the target got away.")
	amas_test_reset_wanted()
	SSamas.update_banner()

/// Every pack on the departmental order wishlists exists, so an automaton never tries to order nothing
/datum/unit_test/amas_order_wishlists

/datum/unit_test/amas_order_wishlists/Run()
	for(var/department in GLOB.amas_order_wishlists)
		for(var/pack_type in GLOB.amas_order_wishlists[department])
			TEST_ASSERT(ispath(pack_type, /datum/supply_pack), "[department]'s order wishlist holds [pack_type], which is not a supply pack.")
			TEST_ASSERT_NOTNULL(SSshuttle.supply_packs[pack_type], "[department]'s order wishlist holds [pack_type], which cargo does not sell.")
	TEST_ASSERT_NULL(amas_order_program(null), "No console still gave an order program.")

/// Two units stuck nose to nose squeeze past each other instead of standing there forever
/datum/unit_test/amas_squeeze_past

/datum/unit_test/amas_squeeze_past/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/next = locate(start.x + 1, start.y, start.z)
	var/datum/amas_brain/janitor/first = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	var/datum/amas_brain/janitor/second = amas_test_responder(next, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += list(first.body, second.body)
	first.paused = TRUE
	second.paused = TRUE
	TEST_ASSERT(first.get_past(second.body, next), "The unit did not get past the one in its way.")
	TEST_ASSERT_EQUAL(get_turf(first.body), next, "The unit did not move into the blocked spot.")
	TEST_ASSERT_EQUAL(get_turf(second.body), start, "The unit in the way did not swap places.")

/// A healthy unit does not go for repairs, and a damaged one with no Robotics to go to keeps working
/datum/unit_test/amas_seek_repairs

/datum/unit_test/amas_seek_repairs/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	janitor.check_repairs()
	TEST_ASSERT(!istype(janitor.current_task, /datum/amas_task/seek_repair), "A healthy unit went for repairs.")
	janitor.next_repair_check = 0
	janitor.body.adjust_brute_loss(janitor.body.maxHealth * 0.6)
	janitor.check_repairs()
	if(istype(janitor.current_task, /datum/amas_task/seek_repair))
		TEST_ASSERT_NOTNULL(janitor.current_task.target, "A damaged unit went for repairs with nowhere to go.")

/// The botanist plants the staples with no cook aboard, and pulls weeds that took over a tray instead of picking them
/datum/unit_test/amas_botanist_weeds

/datum/unit_test/amas_botanist_weeds/Run()
	var/datum/amas_brain/botany/botanist = amas_test_responder(run_loc_floor_bottom_left, /datum/job/botanist, /datum/amas_brain/botany)
	allocated += botanist.body
	botanist.paused = TRUE
	if(!amas_station_has_cook())
		TEST_ASSERT(length(botanist.get_crop_targets()), "With no cook aboard, the botanist has nothing to grow.")
	var/obj/machinery/hydroponics/constructable/tray = allocate(/obj/machinery/hydroponics/constructable, run_loc_floor_top_right)
	tray.weedinvasion()
	TEST_ASSERT(amas_tray_weedy(tray), "Weeds that took over an empty tray did not count as weeds.")
	TEST_ASSERT(!amas_tray_needs_tending(tray), "The botanist wanted to water the weeds.")
	tray.set_plant_status(HYDROTRAY_PLANT_HARVESTABLE)
	TEST_ASSERT(!amas_tray_harvestable(tray), "The botanist would harvest weeds into the fridge.")
	var/datum/amas_task/clear_dead_tray/clear = new(botanist)
	TEST_ASSERT(clear.needs_job(tray), "The botanist does not pull weeds.")
	clear.target = tray
	clear.do_job(botanist.body)
	TEST_ASSERT(amas_tray_empty(tray), "Pulling the weeds did not empty the tray.")
	qdel(clear)

	// A crop someone planted on purpose, even a nettle, is left alone
	var/obj/item/seeds/nettle/planted = new(tray)
	tray.set_seed(planted)
	TEST_ASSERT(!amas_tray_weedy(tray), "A nettle someone planted counted as weeds.")

/// An automaton on the manifest has no mind, and upstream code that lists crew minds must not trip over its record
/datum/unit_test/amas_records_no_mind

/datum/unit_test/amas_records_no_mind/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	amas_add_records(janitor.body)
	var/list/minds = get_crewmember_minds()
	TEST_ASSERT(!(null in minds), "The crew mind list picked up a null from an automaton's record.")
	GLOB.manifest.remove(janitor.body.real_name)

/// The clown automaton pulls pranks, answers to security for them, and nobody is charged for roughing it up
/datum/unit_test/amas_clown

/datum/unit_test/amas_clown/Run()
	amas_test_reset_wanted()
	TEST_ASSERT_EQUAL(GLOB.amas_job_brains[/datum/job/clown], /datum/amas_brain/clown, "Clowns do not get the clown brain.")
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/clown/clown = amas_test_responder(start, /datum/job/clown, /datum/amas_brain/clown)
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_top_right, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += list(clown.body, janitor.body)
	clown.paused = TRUE
	janitor.paused = TRUE
	TEST_ASSERT(!amas_above_the_law(clown.body), "Security would leave the clown alone.")
	TEST_ASSERT(amas_above_the_law(janitor.body), "Security would go after a janitor automaton.")

	var/turf/spot = get_turf(clown.body)
	TEST_ASSERT(isfloorturf(spot), "The clown is not standing on a floor but on [spot.type].")
	for(var/prank in list("graffiti", "peel", "lube"))
		clown.next_prank_at = 0
		var/datum/amas_task/prank/task = new(clown)
		task.prank = prank
		task.target = spot
		task.do_job(clown.body)
		TEST_ASSERT(clown.next_prank_at > world.time, "The clown can pull another prank ([prank]) right away.")
		qdel(task)
	TEST_ASSERT_NOTNULL(locate(/obj/effect/decal/cleanable/crayon) in spot, "The clown's graffiti is not on the floor.")
	var/turf/open/floor/beside = locate(spot.x + 1, spot.y, spot.z)
	TEST_ASSERT(beside.GetComponent(/datum/component/wet_floor), "The clown's lube did not wet the floor next to it.")

	var/mob/living/carbon/human/bully = amas_test_person(locate(start.x + 1, start.y + 1, start.z), "Clown Bully")
	allocated += bully
	clown.turn_hostile(bully)
	TEST_ASSERT_EQUAL(SSamas.stars_on(bully), 0, "Roughing up the clown got someone charged.")
	for(var/obj/effect/decal/cleanable/crayon/drawing in spot)
		qdel(drawing)
	for(var/obj/item/grown/bananapeel/peel in range(1, spot))
		qdel(peel)
	for(var/turf/open/floor/wet in range(1, spot))
		wet.ClearWet()
	amas_test_reset_wanted()
