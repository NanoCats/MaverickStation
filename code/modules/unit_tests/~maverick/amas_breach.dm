/// Security blows a hole through a plain wall to reach a suspect with enough stars, never through a reinforced wall or toward vacuum
/datum/unit_test/amas_breach
	/// Turfs the test changed, with what they were, to put back
	var/list/changed = list()

/datum/unit_test/amas_breach/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/datum/unit_test/amas_breach/proc/change(dx, dy, new_type)
	var/turf/spot = tile(dx, dy)
	if(isnull(changed[spot]))
		changed[spot] = spot.type
	return spot.ChangeTurf(new_type)

/datum/unit_test/amas_breach/Run()
	amas_test_reset_wanted()

	// What a charge breaks: plain walls, plain windows and grilles, not reinforced ones
	var/turf/wall_spot = change(2, 2, /turf/closed/wall)
	TEST_ASSERT(wall_spot in amas_breach_targets(wall_spot), "A plain wall was not something a breaching charge breaks.")
	change(2, 2, /turf/closed/wall/r_wall)
	TEST_ASSERT(!length(amas_breach_targets(tile(2, 2))), "A reinforced wall was something a breaching charge breaks.")
	var/obj/structure/window/fulltile/window = allocate(/obj/structure/window/fulltile, tile(3, 4))
	TEST_ASSERT(window in amas_breach_targets(tile(3, 4)), "A plain window was not something a breaching charge breaks.")
	var/obj/structure/window/reinforced/fulltile/strong_window = allocate(/obj/structure/window/reinforced/fulltile, tile(3, 3))
	TEST_ASSERT(!length(amas_breach_targets(tile(3, 3))), "A reinforced window was something a breaching charge breaks.")
	var/obj/structure/grille/grille = allocate(/obj/structure/grille, tile(1, 4))
	TEST_ASSERT(grille in amas_breach_targets(tile(1, 4)), "A grille was not something a breaching charge breaks.")
	qdel(window)
	qdel(strong_window)
	qdel(grille)

	// A plain wall splits the room
	for(var/dy in 0 to 4)
		change(2, dy, /turf/closed/wall)
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 2), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/mob/living/carbon/human/suspect = amas_test_person(tile(4, 2), "Breach Suspect")
	allocated += suspect

	TEST_ASSERT(!officer.notice_obstruction(suspect), "Security went through a wall for someone with no stars.")
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Breach test", AMAS_BREACH_STARS, "test", suspect)
	TEST_ASSERT(SSamas.stars_on(suspect) >= AMAS_BREACH_STARS, "The suspect did not get the stars.")
	TEST_ASSERT(officer.notice_obstruction(suspect), "Security found no way through the wall to a wanted suspect.")
	TEST_ASSERT(iswallturf(officer.obstruction), "Security did not pick the wall as what is in the way.")
	TEST_ASSERT_EQUAL(officer.obstruction.x, run_loc_floor_bottom_left.x + 2, "Security picked something other than the dividing wall.")
	TEST_ASSERT_NOTNULL(officer.obstruction_from, "Security did not note where to stand to blow the wall.")
	TEST_ASSERT_EQUAL(officer.obstruction_from.x, run_loc_floor_bottom_left.x + 1, "Security would blow the wall from the wrong side.")

	var/turf/breach_spot = officer.obstruction
	var/turf/stand = officer.obstruction_from
	officer.body.forceMove(stand)
	officer.work_obstruction()
	TEST_ASSERT(officer.obstruction_work_until > world.time, "Security did not plant a charge on the wall.")
	var/obj/item/breaching_charge/charge = officer.planted_charge?.resolve()
	TEST_ASSERT_NOTNULL(charge, "The charge was not stuck to the wall.")
	TEST_ASSERT_EQUAL(charge.target, breach_spot, "The charge was stuck to something other than the wall.")
	TEST_ASSERT_NOTEQUAL(get_turf(officer.body), stand, "The officer did not stand back from the charge.")
	charge.detonate()
	TEST_ASSERT(!isclosedturf(breach_spot), "The breaching charge left the plain wall standing.")
	officer.obstruction_work_until = world.time - 1
	officer.work_obstruction()
	officer.work_obstruction()
	TEST_ASSERT_NULL(officer.obstruction, "The officer did not notice the way was open.")

	// The interlock: no hole where it would let air out
	change(3, 1, /turf/open/space)
	TEST_ASSERT(!amas_breach_opens_nothing(tile(2, 1)), "A breach next to space counted as safe.")
	var/obj/item/breaching_charge/spare = allocate(/obj/item/breaching_charge, tile(0, 0))
	TEST_ASSERT(!spare.allowed(suspect), "A breaching charge armed for someone with no security ID.")
	amas_test_reset_wanted()

/datum/unit_test/amas_breach/Destroy()
	for(var/turf/spot as anything in changed)
		spot.ChangeTurf(changed[spot])
	changed = null
	return ..()

/// Someone seen overriding the shuttle console gets five stars, and the console's announcement sends officers
/datum/unit_test/amas_hijack_response
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_hijack_response/Run()
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	amas_test_reset_wanted()
	SSamas.alarm_cooldowns.Cut()

	var/turf/console_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 4, run_loc_floor_bottom_left.z)
	var/obj/machinery/computer/emergency_shuttle/console = allocate(/obj/machinery/computer/emergency_shuttle, console_spot)
	var/datum/amas_brain/security/officer = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/mob/living/carbon/human/hijacker = amas_test_person(locate(console_spot.x, console_spot.y - 1, console_spot.z), "Hijack Suspect")
	allocated += hijacker

	// Not hacking: nothing to see
	console.amas_check_hijack(WEAKREF(hijacker))
	TEST_ASSERT_EQUAL(SSamas.stars_on(hijacker), 0, "Someone standing at the shuttle console was charged with hijacking.")

	console.hijack_hacking = TRUE
	console.amas_check_hijack(WEAKREF(hijacker))
	console.hijack_hacking = FALSE
	TEST_ASSERT_EQUAL(SSamas.stars_on(hijacker), AMAS_HIJACK_STARS, "An officer who saw a hijacking did not give the hijacker the stars.")

	TEST_ASSERT(SSamas.hijack_stage_announced(console), "Nobody was sent to the shuttle console when it announced a hijack stage.")
	TEST_ASSERT(!SSamas.hijack_stage_announced(console), "Officers were sent to the shuttle console again before the cooldown.")
	SSamas.alarm_cooldowns.Cut()
	amas_test_reset_wanted()

/datum/unit_test/amas_hijack_response/Destroy()
	SSamas.ai_core = old_core
	return ..()
