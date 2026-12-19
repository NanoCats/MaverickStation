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
	for(var/key in GLOB.amas.lines)
		TEST_ASSERT(length(GLOB.amas.lines[key]), "The AMAS line pool [key] is empty.")
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	janitor.rough_talker = FALSE
	TEST_ASSERT(janitor.amas_line("witness") in GLOB.amas.lines["witness"], "A janitor's witness line did not come from the plain pool.")
	// A body that swears mixes the rough lines in (Aeri), and a sighting mixes in lines for what was seen
	janitor.rough_talker = TRUE
	var/list/rough_or_plain = GLOB.amas.lines["witness"] + GLOB.amas.lines["witness_rough"]
	var/list/heard = list()
	for(var/i in 1 to 60)
		var/line = janitor.amas_line("witness")
		TEST_ASSERT(line in rough_or_plain, "A rough talker's witness line came from somewhere else: [line]")
		heard[line] = TRUE
	var/swore = FALSE
	for(var/line in GLOB.amas.lines["witness_rough"])
		if(heard[line])
			swore = TRUE
	TEST_ASSERT(swore, "A rough talker never used a rough line in 60 tries.")
	janitor.rough_talker = FALSE
	var/list/nukie_lines = list()
	for(var/line in GLOB.amas.lines["threat_spot"] + GLOB.amas.lines["threat_spot_nukie"])
		nukie_lines += amas_fill_line(line, amas_callout_fill("NUKIE"))
	var/heard_nukie_line = FALSE
	for(var/i in 1 to 60)
		var/line = janitor.threat_line("NUKIE")
		TEST_ASSERT(line in nukie_lines, "A nukie sighting line came from somewhere else: [line]")
		if(line in GLOB.amas.lines["threat_spot_nukie"])
			heard_nukie_line = TRUE
	TEST_ASSERT(heard_nukie_line, "A nukie sighting never used a nukie line in 60 tries.")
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
	for(var/department in GLOB.amas.order_wishlists)
		for(var/pack_type in GLOB.amas.order_wishlists[department])
			TEST_ASSERT(ispath(pack_type, /datum/supply_pack), "[department]'s order wishlist holds [pack_type], which is not a supply pack.")
			TEST_ASSERT_NOTNULL(SSshuttle.supply_packs[pack_type], "[department]'s order wishlist holds [pack_type], which cargo does not sell.")
	TEST_ASSERT_NULL(amas_order_program(null), "No console still gave an order program.")

/// Units never swap places on a bump. One steps aside for the other, and they squeeze past only with no room at all.
/datum/unit_test/amas_squeeze_past

/datum/unit_test/amas_squeeze_past/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/next = locate(start.x + 1, start.y + 1, start.z)
	var/turf/side = locate(start.x + 1, start.y, start.z)
	var/datum/amas_brain/janitor/first = amas_test_responder(side, /datum/job/janitor, /datum/amas_brain/janitor)
	var/datum/amas_brain/janitor/second = amas_test_responder(next, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += list(first.body, second.body)
	first.paused = TRUE
	second.paused = TRUE

	// Walking into another unit does not swap or shove it
	first.body.Move(next, NORTH)
	TEST_ASSERT_EQUAL(get_turf(first.body), side, "A unit walked through another one on a bump.")
	TEST_ASSERT_EQUAL(get_turf(second.body), next, "A unit got shoved or swapped by another one walking into it.")

	// A unit standing at work gets walked around
	TEST_ASSERT(first.get_past(second.body, next), "The unit did nothing about the one in its way.")
	TEST_ASSERT_EQUAL(first.current_avoid_turf(), next, "The unit did not route around a unit standing still.")
	TEST_ASSERT_EQUAL(get_turf(second.body), next, "The unit standing still was moved instead of walked around.")

	// No way around: the one in the way steps aside, and nobody swaps
	first.no_detour_turf = next
	first.avoid_turf = null
	TEST_ASSERT(first.get_past(second.body, next), "The unit did not get past the one in its way.")
	TEST_ASSERT_EQUAL(get_turf(first.body), next, "The unit did not move into the spot that was made for it.")
	TEST_ASSERT(get_turf(second.body) != side && get_turf(second.body) != next, "The units swapped places instead of one stepping aside.")
	TEST_ASSERT_EQUAL(first.squeezes, 0, "The units squeezed past each other with room to step aside.")

	// Boxed in with no room for either, they squeeze past as a last resort
	second.body.forceMove(side)
	first.no_detour_turf = side
	first.body.forceMove(next)
	for(var/turf/around in (orange(1, side) | orange(1, next)))
		if(around == side || around == next || around.density)
			continue
		allocate(/obj/structure/barricade/wooden, around)
	TEST_ASSERT(first.get_past(second.body, side), "Boxed in units did nothing.")
	TEST_ASSERT_EQUAL(get_turf(first.body), side, "Boxed in units did not squeeze past as a last resort.")
	TEST_ASSERT_EQUAL(first.squeezes, 1, "The squeeze was not counted.")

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

/// An automaton's record must never hand upstream code that lists crew minds a null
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
	TEST_ASSERT_EQUAL(GLOB.amas.job_brains[/datum/job/clown], /datum/amas_brain/clown, "Clowns do not get the clown brain.")
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/clown/clown = amas_test_responder(start, /datum/job/clown, /datum/amas_brain/clown)
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_top_right, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += list(clown.body, janitor.body)
	clown.paused = TRUE
	janitor.paused = TRUE
	TEST_ASSERT(!amas_above_the_law(clown.body), "Security would leave the clown alone.")
	TEST_ASSERT(amas_above_the_law(janitor.body), "Security would go after a janitor automaton.")

	var/turf/spot = get_turf(clown.body)
	TEST_ASSERT(isopenturf(spot), "The clown is not standing on open ground but on [spot.type].")
	for(var/prank in list("graffiti", "peel", "lube"))
		clown.next_prank_at = 0
		var/datum/amas_task/prank/task = new(clown)
		task.prank = prank
		task.target = spot
		task.do_job(clown.body)
		TEST_ASSERT(clown.next_prank_at > world.time, "The clown can pull another prank ([prank]) right away.")
		qdel(task)
	TEST_ASSERT_NOTNULL(locate(/obj/effect/decal/cleanable/crayon) in spot, "The clown's graffiti is not on the floor.")
	var/turf/open/beside = locate(spot.x + 1, spot.y, spot.z)
	TEST_ASSERT(beside.GetComponent(/datum/component/wet_floor), "The clown's lube did not wet the floor next to it.")

	var/mob/living/carbon/human/bully = amas_test_person(locate(start.x + 1, start.y + 1, start.z), "Clown Bully")
	allocated += bully
	clown.turn_hostile(bully)
	TEST_ASSERT_EQUAL(SSamas.stars_on(bully), 0, "Roughing up the clown got someone charged.")
	for(var/obj/effect/decal/cleanable/crayon/drawing in spot)
		qdel(drawing)
	for(var/obj/item/grown/bananapeel/peel in range(1, spot))
		qdel(peel)
	for(var/turf/open/wet in range(1, spot))
		wet.ClearWet()
	amas_test_reset_wanted()

/// Staying out of sight long enough ends a lock-on, but the charges stand at five stars for the next officer who sees you
/datum/unit_test/amas_escape_lock_on

/datum/unit_test/amas_escape_lock_on/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/runner = amas_test_person(run_loc_floor_bottom_left, "Escape Test")
	allocated += runner
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(runner)
	entry.stars = AMAS_STARS_MAX
	entry.active = TRUE
	entry.locked_on = TRUE
	entry.reinforcements_sent = TRUE
	entry.last_seen_at = world.time
	TEST_ASSERT(!entry.escape_lock_on(), "A lock-on ended while the target was still in sight.")
	entry.last_seen_at = world.time - AMAS_BANNER_GONE_AFTER - 1
	TEST_ASSERT(entry.escape_lock_on(), "A lock-on did not end once the target got away.")
	TEST_ASSERT(!entry.locked_on, "The entry is still locked on.")
	TEST_ASSERT_EQUAL(entry.stars, AMAS_STARS_REINFORCEMENTS, "Getting away did not leave the target at five stars.")
	TEST_ASSERT_EQUAL(SSamas.find_wanted(runner), entry, "Getting away dropped the charges.")
	amas_test_reset_wanted()

/// Taking an officer's sidearm, from its hands or off the floor after knocking it loose, is a crime
/datum/unit_test/amas_sidearm_theft

/datum/unit_test/amas_sidearm_theft/Run()
	amas_test_reset_wanted()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/carbon/human/thief = amas_test_person(locate(start.x + 1, start.y, start.z), "Sidearm Thief")
	allocated += thief
	var/obj/item/melee/baton/security/loaded/baton = allocate(/obj/item/melee/baton/security/loaded, start)
	officer.body.drop_all_held_items()
	TEST_ASSERT(officer.body.put_in_hands(baton), "The officer could not hold a baton.")
	officer.body.dropItemToGround(baton)
	baton.pickup(thief)
	TEST_ASSERT_EQUAL(SSamas.stars_on(thief), 3, "Picking up an officer's dropped baton was not charged as theft.")
	amas_test_reset_wanted()

/// Officers know a real gun from a toy or a disabler, and fire the armory gun they drew when lethal force is called for
/datum/unit_test/amas_armory_guns

/datum/unit_test/amas_armory_guns/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/obj/item/gun/energy/disabler/disabler = allocate(/obj/item/gun/energy/disabler, start)
	var/obj/item/gun/energy/ionrifle/ion = allocate(/obj/item/gun/energy/ionrifle, start)
	var/obj/item/gun/energy/laser/laser = allocate(/obj/item/gun/energy/laser, start)
	var/obj/item/gun/ballistic/automatic/pistol/pistol = allocate(/obj/item/gun/ballistic/automatic/pistol, start)
	TEST_ASSERT(!amas_is_real_gun(disabler), "A disabler counted as a real gun.")
	TEST_ASSERT(!amas_is_real_gun(ion), "An ion rifle counted as a real gun.")
	TEST_ASSERT(amas_is_real_gun(laser), "A laser gun did not count as a real gun.")
	TEST_ASSERT(amas_is_real_gun(pistol), "A pistol did not count as a real gun.")

	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/carbon/human/person = officer.body
	TEST_ASSERT(istype(person.s_store, /obj/item/gun), "The officer's gun is not holstered where people can see it.")
	officer.body.drop_all_held_items()
	TEST_ASSERT(officer.body.put_in_hands(laser), "The officer could not take the laser gun.")
	officer.armory_gun_ref = WEAKREF(laser)
	officer.stow(laser)
	TEST_ASSERT_EQUAL(officer.get_gun(TRUE), laser, "The officer did not reach for its armory gun for lethal force.")
	TEST_ASSERT(officer.get_gun(FALSE) != laser, "The officer used its armory gun for a less-lethal shot.")

/// A body with nothing real to do and nobody around stands by, and anything that needs it wakes it
/datum/unit_test/amas_standby

/datum/unit_test/amas_standby/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/generic/idler = amas_test_responder(start, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += idler.body
	idler.next_order_check = world.time + 1 HOURS
	TEST_ASSERT(!idler.check_doze(), "A body stood by the moment it found itself alone.")
	TEST_ASSERT(idler.alone_since, "Being alone was not noted.")
	idler.alone_since = world.time - AMAS_DOZE_AFTER - 1
	TEST_ASSERT(idler.check_doze(), "A body alone with nothing to do did not stand by.")
	TEST_ASSERT(idler.dozing, "The body is not marked as on standby.")
	TEST_ASSERT(isnull(idler.current_task), "The body kept patrolling on standby.")

	var/mob/living/carbon/human/viewer = allocate(/mob/living/carbon/human/consistent, locate(start.x + 1, start.y, start.z))
	SEND_SIGNAL(idler.body, COMSIG_ATOM_EXAMINE, viewer, list())
	TEST_ASSERT(!idler.dozing, "Being examined did not wake the body.")

	idler.alone_since = world.time - AMAS_DOZE_AFTER - 1
	idler.check_doze()
	TEST_ASSERT(idler.dozing, "The body did not go back on standby.")
	idler.give_task(new /datum/amas_task/patrol(idler))
	TEST_ASSERT(!idler.dozing, "An order did not wake the body.")
	TEST_ASSERT(!idler.check_doze(), "A body with an order stood by.")

	var/datum/amas_brain/security/warden/warden = amas_test_responder(locate(start.x + 2, start.y, start.z), /datum/job/warden, /datum/amas_brain/security/warden)
	allocated += warden.body
	warden.alone_since = world.time - AMAS_DOZE_AFTER - 1
	TEST_ASSERT(!warden.check_doze(), "The warden stood by. Dispatch never sleeps.")

/// Measures what standby saves: a dozen idle bodies thinking awake, then on standby
/datum/unit_test/amas_standby_cost

/datum/unit_test/amas_standby_cost/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/list/datum/amas_brain/brains = list()
	for(var/i in 1 to 12)
		var/datum/amas_brain/generic/idler = amas_test_responder(locate(start.x + (i % 4), start.y + round(i / 4), start.z), /datum/job/assistant, /datum/amas_brain/generic)
		allocated += idler.body
		idler.next_order_check = world.time + 1 HOURS
		brains += idler
	for(var/datum/amas_brain/brain as anything in brains)
		brain.can_doze = FALSE
	var/started_at = TICK_USAGE_REAL
	for(var/tick in 1 to 20)
		for(var/datum/amas_brain/brain as anything in brains)
			brain.process(1)
	var/awake_ms = TICK_USAGE_TO_MS(started_at)
	for(var/datum/amas_brain/brain as anything in brains)
		brain.can_doze = TRUE
		brain.alone_since = world.time - AMAS_DOZE_AFTER - 1
		brain.check_doze()
		TEST_ASSERT(brain.dozing, "An idle body did not stand by.")
	started_at = TICK_USAGE_REAL
	for(var/tick in 1 to 20)
		for(var/datum/amas_brain/brain as anything in brains)
			brain.process(1)
	var/dozing_ms = TICK_USAGE_TO_MS(started_at)
	TEST_NOTICE(src, "AMAS standby cost: 12 idle bodies x 20 ticks took [round(awake_ms, 0.01)] ms awake and [round(dozing_ms, 0.01)] ms on standby.")
	for(var/datum/amas_brain/brain as anything in brains)
		brain.stop_moving()

/// Automatons catch fire like any synth. The android frame they are built on does not.
/datum/unit_test/amas_automaton_burns

/datum/unit_test/amas_automaton_burns/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	var/mob/living/carbon/human/body = janitor.body
	TEST_ASSERT(!HAS_TRAIT(body, TRAIT_NOFIRE), "Automatons are fireproof.")
	TEST_ASSERT(!HAS_TRAIT(body, TRAIT_RESISTHEAT), "Automatons ignore heat.")
	body.adjust_fire_stacks(5)
	body.ignite_mob()
	TEST_ASSERT(body.on_fire, "An automaton soaked in fuel did not catch fire.")
	body.extinguish_mob()

/// Badly hurt but still in the fight, a unit holds on. Nearly broken, it pulls out.
/datum/unit_test/amas_retreat_when_broken

/datum/unit_test/amas_retreat_when_broken/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/janitor/janitor = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	var/mob/living/carbon/human/bully = amas_test_person(locate(start.x + 1, start.y, start.z), "Retreat Bully")
	allocated += bully
	janitor.turn_hostile(bully)
	janitor.end_task()
	janitor.body.adjust_brute_loss(janitor.body.maxHealth * 0.55)
	janitor.next_repair_check = 0
	janitor.check_repairs()
	TEST_ASSERT(!istype(janitor.current_task, /datum/amas_task/seek_repair), "A unit left a fight for repairs while it could still fight.")
	janitor.end_task()
	// Robotic limbs cap how much one hit spreads, so wear it down a bit at a time
	for(var/i in 1 to 20)
		if(janitor.body.health < janitor.body.maxHealth * (AMAS_RETREAT_HEALTH - 0.05))
			break
		janitor.body.adjust_fire_loss(5)
	TEST_ASSERT(janitor.body.health < janitor.body.maxHealth * AMAS_RETREAT_HEALTH, "The unit is not hurt enough for the test. Health [janitor.body.health].")
	janitor.next_repair_check = 0
	janitor.check_repairs()
	TEST_ASSERT(istype(janitor.current_task, /datum/amas_task/seek_repair) || istype(janitor.current_task, /datum/amas_task/flee), "A nearly broken unit did not pull out of the fight. Task: [janitor.current_task?.type || "none"].")
	janitor.end_task()

	var/datum/amas_brain/security/enforcer/enforcer = amas_test_responder(locate(start.x + 2, start.y, start.z), /datum/job/security_officer, /datum/amas_brain/security/enforcer)
	allocated += enforcer.body
	TEST_ASSERT(enforcer.fights_to_the_end(), "Strike teams pull out of fights.")

/// Interaction telemetry writes what units decide and what players do, without errors
/datum/unit_test/amas_interaction_telemetry

/datum/unit_test/amas_interaction_telemetry/Run()
	var/was_on = SSamas.interaction_log_path
	SSamas.start_interaction_log()
	TEST_ASSERT(SSamas.interaction_log_path, "Interaction telemetry did not start.")
	var/datum/amas_brain/janitor/janitor = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.log_activity("Telemetry test line.")
	SSamas.note_snapshot()
	TEST_ASSERT(findtext(amas_note_who(janitor.body), "Janitor"), "Units are not named with their job in the log.")
	if(!was_on)
		SSamas.stop_interaction_log()
		TEST_ASSERT(isnull(SSamas.interaction_log_path), "Interaction telemetry did not stop.")

/// A strike shuttle is a fresh ferry copy that fits the ferry's dock, takes a team aboard, and puts riders off
/datum/unit_test/amas_strike_shuttle

/datum/unit_test/amas_strike_shuttle/Run()
	var/obj/docking_port/stationary/dock = SSshuttle.getDock(AMAS_STRIKE_SHUTTLE_DOCK)
	if(isnull(dock))
		TEST_NOTICE(src, "This map has no [AMAS_STRIKE_SHUTTLE_DOCK] dock. Strike teams pod in here.")
		return
	var/obj/docking_port/mobile/real_ferry = SSshuttle.getShuttle("ferry")
	var/datum/amas_strike_shuttle/run = SSamas.build_strike_shuttle()
	if(dock.get_docked())
		TEST_ASSERT(isnull(run), "A strike shuttle was built while the ferry dock was taken.")
		return
	TEST_ASSERT(run, "No ferry template fits the ferry dock.")
	TEST_ASSERT(run.shuttle != real_ferry, "The strike shuttle is the real ferry.")
	TEST_ASSERT_EQUAL(run.shuttle.canDock(dock), SHUTTLE_CAN_DOCK, "The strike shuttle does not fit the ferry dock.")
	for(var/turf/spot as anything in run.shuttle_turfs())
		TEST_ASSERT(!(locate(/obj/machinery/computer/shuttle) in spot), "The strike shuttle kept a flight console anyone could use.")

	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(amas_test_person(run_loc_floor_bottom_left, "Shuttle Target"))
	var/seat_count = length(run.free_seats())
	run.board_team(entry, 2, /datum/amas_brain/security/reinforcement, AMAS_MAXTAC_SQUAD_ROLES)
	var/list/crew = run.crew_bodies()
	TEST_ASSERT_EQUAL(length(crew), 2, "The team did not board.")
	for(var/mob/living/member as anything in crew)
		allocated += member
		TEST_ASSERT(run.is_aboard(member), "A team member is not aboard.")
		var/datum/amas_brain/brain = SSamas.brain_of(member)
		TEST_ASSERT(brain.check_doze(), "A team member did not sit tight on the way in.")
	// They ride in strapped into the seats (Aeri)
	if(seat_count >= 2)
		for(var/mob/living/member as anything in crew)
			TEST_ASSERT(istype(member.buckled, /obj/structure/chair), "A team member rode in standing with seats free.")
	else
		TEST_NOTICE(src, "This ferry has fewer than two seats, so the seating was not checked.")

	run.state = AMAS_STRIKE_DOCKED
	run.deploy_all()
	for(var/mob/living/member as anything in crew)
		TEST_ASSERT_NULL(member.buckled, "A team member stayed strapped in after the shuttle docked.")

	// A gun put down on the floor gets picked back up before going home (Aeri)
	var/mob/living/carbon/human/first_body = crew[1]
	var/datum/amas_brain/security/reinforcement/first_brain = SSamas.brain_of(first_body)
	first_brain.paused = TRUE
	var/obj/item/gun/energy/laser/dropped_gun = new(get_turf(first_body))
	allocated += dropped_gun
	first_body.put_in_hands(dropped_gun)
	first_body.dropItemToGround(dropped_gun)
	TEST_ASSERT(isturf(dropped_gun.loc), "The test could not put the gun on the floor.")
	TEST_ASSERT_EQUAL(first_brain.dropped_kit_item(), dropped_gun, "A team member lost track of a gun it put down.")
	TEST_ASSERT(first_brain.fetch_dropped_kit(), "A team member left a gun it put down lying there.")
	TEST_ASSERT(dropped_gun.loc && !isturf(dropped_gun.loc), "The gun was not picked back up.")

	// Back in a seat for the ride out
	if(seat_count >= 2)
		var/obj/structure/chair/free_chair = get_closest_atom(/obj/structure/chair, run.free_seats(first_body), first_body)
		first_body.forceMove(get_turf(free_chair))
		first_brain.leaving = TRUE
		TEST_ASSERT(first_brain.board_strike_shuttle(), "A team member next to a free seat did not take it.")
		TEST_ASSERT(istype(first_body.buckled, /obj/structure/chair), "A team member did not strap in for the ride out.")

	for(var/mob/living/member as anything in crew)
		var/datum/amas_brain/security/reinforcement/brain = SSamas.brain_of(member)
		brain.leaving = TRUE

	// Someone who walks aboard is not teleported off: the crew aboard grab them and drag them out, and the shuttle waits (Aeri)
	var/turf/stow_spot
	var/turf/grab_spot
	var/list/floors = run.free_floors()
	for(var/turf/floor as anything in floors)
		for(var/turf/next as anything in floors)
			if(next != floor && get_dist(floor, next) == 1)
				stow_spot = floor
				grab_spot = next
				break
		if(stow_spot)
			break
	TEST_ASSERT_NOTNULL(stow_spot, "The strike shuttle has no two free floors side by side for the stowaway check.")
	var/mob/living/carbon/human/stowaway = allocate(/mob/living/carbon/human/consistent, stow_spot)
	first_body.buckled?.unbuckle_mob(first_body)
	first_body.forceMove(grab_spot)
	TEST_ASSERT(!run.ready_to_leave(), "The shuttle would leave with a stowaway aboard.")
	TEST_ASSERT(first_brain.board_strike_shuttle(), "A team member aboard ignored a stowaway.")
	TEST_ASSERT_EQUAL(first_body.pulling, stowaway, "A team member did not grab the stowaway.")
	TEST_ASSERT(run.is_aboard(stowaway), "The stowaway was moved off without being dragged.")
	// Once out on the dock they are let go, and the shuttle may leave
	var/turf/dock_spot = run.find_spot_off(stowaway, run.shuttle_turfs())
	TEST_ASSERT_NOTNULL(dock_spot, "There is no floor off the strike shuttle to put a stowaway on.")
	stowaway.forceMove(dock_spot)
	first_brain.board_strike_shuttle()
	TEST_ASSERT(first_body.pulling != stowaway, "A team member kept hold of a stowaway already off the shuttle.")
	TEST_ASSERT_NULL(first_brain.evicting, "A team member did not let go of the stowaway it put off.")
	TEST_ASSERT(run.ready_to_leave(), "The shuttle would not leave with its whole team aboard.")
	qdel(run)
	TEST_ASSERT(isnull(SSamas.strike_shuttle), "The strike shuttle was not cleared.")
	amas_test_reset_wanted()

/// The macro recorder writes walks, clicks, UI changes and notes as JSON lines.
/datum/unit_test/amas_macro_recorder

/datum/unit_test/amas_macro_recorder/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/recorder = allocate(/mob/living/carbon/human/consistent, start)
	var/obj/structure/closet/box = allocate(/obj/structure/closet, locate(start.x + 4, start.y, start.z))
	var/datum/amas_macro/macro = new(null, "Test: open a closet", recorder)
	for(var/i in 1 to 3)
		recorder.Move(get_step(recorder, EAST), EAST)
	TEST_ASSERT_EQUAL(recorder.x, start.x + 3, "The test body did not walk.")
	macro.note_click(box, "left=1;shift=1")
	var/list/before = macro.flatten(list("mode" = "scrubbing", "vents" = list(list("name" = "Vent", "on" = 1, "pressure" = 101.3))))
	var/list/after = macro.flatten(list("mode" = "siphon", "vents" = list(list("name" = "Vent", "on" = 0, "pressure" = 101.3))))
	macro.note_ui(box, "mode", list("mode" = "siphon"), before, after)
	macro.add_note("Set the scrubbers to siphon.")
	var/list/speech = new /list(SPEECH_MODS)
	speech[SPEECH_MESSAGE] = "Scrubbers are on siphon."
	speech[SPEECH_MODS] = list()
	SEND_SIGNAL(recorder, COMSIG_MOB_SAY, speech)
	macro.stop(offer_download = FALSE)
	TEST_ASSERT(macro.stopped, "The recording did not stop.")
	TEST_ASSERT(fexists(macro.file_path), "No log file was written.")

	var/list/kinds = list()
	var/list/by_kind = list()
	for(var/line in macro.events)
		var/list/event = json_decode(line)
		kinds += event["ev"]
		by_kind[event["ev"]] = event
	TEST_ASSERT_EQUAL(jointext(kinds, ","), "start,move,click,ui,note,say,stop", "The events came out in the wrong order.")
	TEST_ASSERT_EQUAL(by_kind["move"]["steps"], 3, "The walk was not three steps.")
	TEST_ASSERT_EQUAL(length(by_kind["move"]["path"]), 4, "The walk path is missing tiles.")
	TEST_ASSERT(SHIFT_CLICK in by_kind["click"]["mods"], "The shift modifier was not noted.")
	TEST_ASSERT_EQUAL(by_kind["click"]["target"]["type"], "[/obj/structure/closet]", "The click target is wrong.")
	TEST_ASSERT_EQUAL(by_kind["click"]["target"]["dist"], 1, "The distance to the target is wrong.")
	var/list/changed = by_kind["ui"]["changed"]
	TEST_ASSERT(changed["mode"], "The UI mode change was not noted.")
	TEST_ASSERT(changed["vents.1.on"], "The nested vent change was not noted.")
	TEST_ASSERT(!changed["vents.1.pressure"], "An unchanged value was noted as changed.")
	TEST_ASSERT_EQUAL(by_kind["stop"]["events"]["click"], 1, "The stop summary miscounted clicks.")
	TEST_ASSERT_EQUAL(by_kind["say"]["text"], "Scrubbers are on siphon.", "What the person said was not written down.")

/// A broken down automaton in a hall gets carried to Robotics and gets a roboticist hired.
/datum/unit_test/amas_roboticist_hired

/datum/unit_test/amas_roboticist_hired/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	// On the station, so the watchdogs count it
	var/turf/station_spot = get_safe_random_station_turf_equal_weight()
	if(isnull(station_spot))
		TEST_NOTICE(src, "Skipped: this map has no safe station floor.")
		return
	var/mob/living/carbon/human/broken = create_amas_automaton(station_spot, janitor)
	allocated += broken
	var/datum/amas_brain/janitor_brain = new /datum/amas_brain/janitor(broken, run_loc_floor_bottom_left, null, janitor)
	janitor_brain.paused = TRUE
	TEST_ASSERT(!amas_needs_recovery(broken), "A working automaton needed recovery.")
	broken.set_stat(HARD_CRIT)
	TEST_ASSERT(amas_needs_recovery(broken), "An automaton out of action in a hall was left for nobody.")

	var/datum/amas_watchdog/robotics/watchdog = new
	TEST_ASSERT_EQUAL(watchdog.measure(), 0, "The robotics watchdog did not count a broken down automaton: [watchdog.status_text]")
	TEST_ASSERT(findtext(watchdog.status_text, "broken down"), "The status does not say a machine is broken down out on the station: [watchdog.status_text]")
	broken.set_stat(STABLE)
	qdel(watchdog)


/// A unit walking to work in another room says it is on the way, and a diagnostic HUD shows what it is doing.
/datum/unit_test/amas_on_the_way

/datum/unit_test/amas_on_the_way/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/generic/walker = amas_test_responder(start, /datum/job/assistant, /datum/amas_brain/generic)
	allocated += walker.body
	var/datum/amas_task/patrol/task = new(walker)
	walker.current_task = task
	task.target = locate(start.x + 3, start.y, start.z)
	walker.set_doing("Patrolling (test)")
	TEST_ASSERT(!walker.travelling(), "A unit in the same room as its work counted as on the way.")
	TEST_ASSERT_EQUAL(walker.doing_now(), "Patrolling (test)", "The activity text changed while not travelling.")
	var/area/elsewhere = GLOB.areas_by_type[/area/station/hallway/primary/central] || GLOB.areas_by_type[/area/station/commons/dorms]
	if(isnull(elsewhere))
		TEST_NOTICE(src, "Skipped the travel half: this map has no central hall or dorms.")
		return
	var/turf/far = locate(start.x + 3, start.y + 3, start.z)
	var/area/old_area = far.loc
	far.change_area(old_area, elsewhere)
	task.target = far
	TEST_ASSERT(walker.travelling(), "A unit walking to another room did not count as on the way.")
	TEST_ASSERT(findtext(walker.doing_now(), "On the way to"), "The activity text did not say the unit is on the way: [walker.doing_now()]")
	TEST_ASSERT(findtext(walker.brief_status(), "On the way"), "The brief status did not say the unit is on the way: [walker.brief_status()]")
	far.change_area(elsewhere, old_area)

	var/mob/living/carbon/human/looker = allocate(/mob/living/carbon/human/consistent, locate(start.x + 1, start.y, start.z))
	var/list/plain = list()
	walker.on_body_examined(walker.body, looker, plain)
	TEST_ASSERT(!findtext(jointext(plain, " "), "Diagnostic readout"), "Someone without a diagnostic HUD read the unit's program.")
	ADD_TRAIT(looker, TRAIT_DIAGNOSTIC_HUD, TRAIT_GENERIC)
	var/list/with_hud = list()
	walker.on_body_examined(walker.body, looker, with_hud)
	TEST_ASSERT(findtext(jointext(with_hud, " "), "Diagnostic readout"), "A diagnostic HUD did not show what the unit is doing.")
	walker.current_task = null
	qdel(task)

/// A paramedic without Robotics access leaves broken machines alone, and the roboticist fetches them instead.
/datum/unit_test/amas_roboticist_fetches

/datum/unit_test/amas_roboticist_fetches/Run()
	var/datum/job/paramedic = SSjob.get_job_type(/datum/job/paramedic)
	var/datum/job/roboticist = SSjob.get_job_type(/datum/job/roboticist)
	var/mob/living/carbon/human/medic = create_amas_automaton(run_loc_floor_bottom_left, paramedic)
	allocated += medic
	var/datum/amas_brain/paramedic/medic_brain = new(medic, run_loc_floor_bottom_left, null, paramedic)
	medic_brain.paused = TRUE
	var/mob/living/carbon/human/fixer = create_amas_automaton(get_step(run_loc_floor_bottom_left, NORTH), roboticist)
	allocated += fixer
	var/datum/amas_brain/robotics/fixer_brain = new(fixer, run_loc_floor_bottom_left, null, roboticist)
	fixer_brain.paused = TRUE

	// On the station, so the watchdogs count them
	var/turf/station_spot = get_safe_random_station_turf_equal_weight()
	if(isnull(station_spot))
		TEST_NOTICE(src, "Skipped: this map has no safe station floor.")
		return
	var/mob/living/carbon/human/broken = create_amas_automaton(station_spot, paramedic)
	allocated += broken
	broken.mind_initialize()
	broken.death()
	var/mob/living/carbon/human/dead = allocate(/mob/living/carbon/human/consistent, station_spot)
	dead.mind_initialize()
	dead.death()

	var/datum/amas_task/recover_body/medic_task = new(medic_brain)
	TEST_ASSERT(!medic_task.can_enter_robotics(), "A paramedic has Robotics access, so this test proves nothing.")
	TEST_ASSERT(!medic_task.needs_job(broken), "A paramedic who cannot get into Robotics went for a broken machine.")
	TEST_ASSERT(medic_task.needs_job(dead), "The paramedic left a dead crew member lying out.")
	qdel(medic_task)

	var/datum/amas_task/recover_body/machine/fixer_task = new(fixer_brain)
	TEST_ASSERT(fixer_task.can_enter_robotics(), "A roboticist has no Robotics access.")
	TEST_ASSERT(fixer_task.needs_job(broken), "The roboticist did not go for a broken machine.")
	TEST_ASSERT(!fixer_task.needs_job(dead), "The roboticist went to fetch an organic body.")
	qdel(fixer_task)

	var/datum/amas_watchdog/body_recovery/recovery = new
	recovery.measure()
	TEST_ASSERT(findtext(recovery.status_text, "1 person"), "Body recovery counted the broken machine as well: [recovery.status_text]")
	qdel(recovery)

/// Two clicks in one tick must keep separate identities when the first target disappears.
/datum/unit_test/amas_macro_click_order/Run()
	var/mob/living/carbon/human/recorder = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/structure/closet/first = allocate(/obj/structure/closet, get_step(recorder, EAST))
	var/obj/structure/closet/second = allocate(/obj/structure/closet, get_step(recorder, NORTH))
	var/datum/amas_macro/macro = new(null, "Click order", recorder)
	macro.note_click(first, "left=1")
	macro.note_click(second, "left=1")
	qdel(first)
	sleep(1 SECONDS)
	macro.stop(offer_download = FALSE)
	var/list/results = list()
	var/list/clicks = list()
	for(var/line in macro.events)
		var/list/event = json_decode(line)
		if(event["ev"] == "click")
			clicks += list(event)
		if(event["ev"] == "result")
			results += list(event)
	TEST_ASSERT_EQUAL(length(clicks), 2, "Expected two clicks.")
	TEST_ASSERT_NOTEQUAL(clicks[1]["action_id"], clicks[2]["action_id"], "Same-tick clicks shared an ID.")
	TEST_ASSERT_EQUAL(length(results), 1, "Only the deleted closet should produce a result.")
	TEST_ASSERT(results[1]["target_gone"], "The first closet disappeared.")
	TEST_ASSERT_EQUAL(results[1]["action_id"], clicks[1]["action_id"], "Result attributed to the wrong click.")
	TEST_ASSERT_EQUAL(results[1]["for_t"], clicks[1]["t"], "Original timestamp was lost.")
