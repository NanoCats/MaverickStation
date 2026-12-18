/// A box reflector and a mirror both send an emitter's beam onto a tile at an angle, once AMAS works out where to turn them
/datum/unit_test/amas_angled_reflectors

/datum/unit_test/amas_angled_reflectors/Run()
	var/turf/corner = run_loc_floor_bottom_left
	var/turf/bend = locate(corner.x + 1, corner.y, corner.z)
	var/turf/goal = locate(corner.x + 4, corner.y + 2, corner.z)
	var/obj/machinery/power/emitter/emitter = allocate(/obj/machinery/power/emitter, corner)
	emitter.setDir(EAST)
	var/obj/structure/table/target = allocate(/obj/structure/table, goal)
	var/wanted = amas_angle_between(bend, goal)
	TEST_ASSERT(wanted > 0 && wanted < 90, "The angle from the bend to the goal, [wanted], is not between north and east.")

	var/obj/structure/reflector/box/box = allocate(/obj/structure/reflector/box, bend)
	box.finished = TRUE
	box.set_angle(0)
	TEST_ASSERT(!amas_beam_reaches(emitter, target), "A box pointing north counted as reaching a tile up and to the right.")
	box.set_angle(amas_reflector_angle_for(box, 90, wanted))
	TEST_ASSERT(amas_beam_reaches(emitter, target), "A box turned to [box.rotation_angle] degrees did not send the beam onto the goal.")
	qdel(box)

	var/obj/structure/reflector/double/double = allocate(/obj/structure/reflector/double, bend)
	var/facing = amas_reflector_angle_for(double, 90, wanted)
	TEST_ASSERT_NOTNULL(facing, "No angle was found for a double mirror.")
	double.set_angle(facing)
	TEST_ASSERT(abs(amas_reflected_angle(double, 90) - wanted) < 0.5, "The mirror's own maths does not bounce the beam the way AMAS planned.")
	TEST_ASSERT(amas_beam_reaches(emitter, target), "A double mirror turned to [facing] degrees did not bounce the beam onto the goal.")
	qdel(double)

	var/obj/structure/reflector/single/single = allocate(/obj/structure/reflector/single, bend)
	single.finished = TRUE
	facing = amas_reflector_angle_for(single, 90, wanted)
	TEST_ASSERT_NOTNULL(facing, "No angle was found for a one-sided mirror that can make the bounce.")
	single.set_angle(facing)
	TEST_ASSERT(amas_beam_reaches(emitter, target), "A one-sided mirror turned to [facing] degrees did not bounce the beam onto the goal.")
	qdel(single)

	// A wall in the line stops the beam
	var/turf/blocked = locate(corner.x + 2, corner.y + 1, corner.z)
	var/old_type = blocked.type
	var/list/path = amas_trace_beam(bend, wanted, /obj/machinery/power/emitter::projectile_type, goal)
	TEST_ASSERT(path && (blocked in path), "The traced line from the bend to the goal does not cross the tile beside it.")
	blocked.ChangeTurf(/turf/closed/wall)
	TEST_ASSERT_NULL(amas_trace_beam(bend, wanted, /obj/machinery/power/emitter::projectile_type, goal), "A beam went through a wall.")
	blocked.ChangeTurf(old_type)

/// AMAS paths go round lava, but only for AMAS bodies: anyone else's paths are left alone
/datum/unit_test/amas_lava_pathing

/datum/unit_test/amas_lava_pathing/Run()
	var/turf/spot = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	var/old_type = spot.type
	var/mob/living/carbon/human/consistent/walker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/turf/open/lava/lava = spot.ChangeTurf(/turf/open/lava/smooth)
	var/datum/can_pass_info/pass_info = new(walker, null)
	TEST_ASSERT(lava.CanAStarPass(NORTH, pass_info), "Lava blocked a path for someone who is not an AMAS body.")
	SSamas.automatons[walker] = TRUE
	var/blocked = !lava.CanAStarPass(NORTH, pass_info)
	SSamas.automatons -= walker
	TEST_ASSERT(blocked, "An AMAS body was allowed to path over lava.")
	lava.ChangeTurf(old_type)

/// Engineers swat mice and tidy up the bits of cable a mouse chewed off
/datum/unit_test/amas_chewed_cable

/datum/unit_test/amas_chewed_cable/Run()
	TEST_ASSERT(/datum/amas_task/exterminate in /datum/amas_brain/engineering::task_types, "Engineering cyborgs do not deal with mice.")
	TEST_ASSERT(/datum/amas_task/exterminate in /datum/amas_brain/engineering/automaton::task_types, "Engineering automatons do not deal with mice.")
	var/turf/spot = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/consistent/worker = allocate(/mob/living/carbon/human/consistent, spot)
	var/obj/item/stack/cable_coil/scrap = allocate(/obj/item/stack/cable_coil, spot, 1)
	// A spool on its own tile beside it, so the two stacks do not merge
	var/turf/next_spot = locate(spot.x + 1, spot.y, spot.z)
	var/obj/item/stack/cable_coil/spool = allocate(/obj/item/stack/cable_coil, next_spot, 30)
	TEST_ASSERT_EQUAL(amas_pick_up_cable_scraps(worker, spot), 1, "The engineer did not pick up the chewed off scrap.")
	TEST_ASSERT(QDELETED(scrap), "The chewed off scrap was left on the floor.")
	TEST_ASSERT(!QDELETED(spool), "The engineer took a whole spool of cable as if it were a scrap.")

/// The botanist has jobs for loose produce and for a surplus with nowhere to go
/datum/unit_test/amas_botany_surplus

/datum/unit_test/amas_botany_surplus/Run()
	var/list/jobs = /datum/amas_brain/botany::task_types
	TEST_ASSERT(/datum/amas_task/gather_produce in jobs, "The botanist does not pick up loose produce.")
	TEST_ASSERT(/datum/amas_task/compost_surplus in jobs, "The botanist does not compost a surplus.")

/// Killings climb by count: four stars at the first, five at the third, six at the sixth, and MaxTac waits for a lost response team
/datum/unit_test/amas_kill_ladder

/datum/unit_test/amas_kill_ladder/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/killer = amas_test_person(run_loc_floor_bottom_left, "Killer Ladder Test")
	allocated += killer
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(killer)
	entry.reinforcements_sent = TRUE // No officers in the middle of a test
	var/list/expected = list(4, 4, 5, 5, 5, 6)
	for(var/kill in 1 to length(expected))
		entry.add_charge("Murder", 4, "a test", killer)
		TEST_ASSERT_EQUAL(entry.stars, expected[kill], "Kill number [kill] left the killer at the wrong stars.")
	TEST_ASSERT(!entry.locked_on, "Six killings brought MaxTac with no response team lost.")
	// Assaults alone stop at four
	var/mob/living/carbon/human/brawler = amas_test_person(get_step(run_loc_floor_bottom_left, EAST), "Brawler Ladder Test")
	allocated += brawler
	var/datum/amas_wanted/brawler_entry = SSamas.get_or_make_wanted(brawler)
	for(var/i in 1 to 6)
		brawler_entry.add_charge("Assault on an officer", 3, "a test", brawler)
	TEST_ASSERT_EQUAL(brawler_entry.stars, AMAS_ASSAULT_STARS_MAX, "Assaults alone climbed past four stars.")
	amas_test_reset_wanted()
