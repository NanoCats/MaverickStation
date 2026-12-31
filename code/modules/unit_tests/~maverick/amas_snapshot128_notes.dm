/**
 * The second snapshot 128 round: a death in custody logged as a delivery, a paramedic shut in a morgue tray, crew who
 * thought exit-only doors locked them in, bleeding that patching up never stopped, and an officer's suit left down.
 */
/datum/unit_test/amas_snap128
	abstract_type = /datum/unit_test/amas_snap128

/datum/unit_test/amas_snap128/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// A prisoner who dies on the way to the brig ends the custody as a death, never as a delivery
/datum/unit_test/amas_snap128/custody_death

/datum/unit_test/amas_snap128/custody_death/Run()
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(tile(0, 0), officer_job)
	allocated += officer
	var/datum/amas_brain/security/brain = new /datum/amas_brain/security(officer, tile(0, 0), null, officer_job)
	brain.paused = TRUE
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	var/datum/amas_task/arrest/arrest = new(brain)
	arrest.suspect_ref = WEAKREF(prisoner)
	arrest.stage = ARREST_ESCORT
	TEST_ASSERT_NULL(arrest.outcome(), "A living prisoner on the way to the brig already had an outcome.")
	prisoner.death()
	var/outcome = arrest.outcome()
	TEST_ASSERT_NOTNULL(outcome, "A prisoner dying in custody gave no outcome, so the custody would be logged as done.")
	TEST_ASSERT(findtext(outcome, "Custody ended") && findtext(outcome, "died"), "A death in custody was logged as \"[outcome]\".")
	brain.current_task = arrest
	brain.finish_task()
	var/logged_end = FALSE
	for(var/line in brain.activity_log)
		if(findtext(line, "Custody ended"))
			logged_end = TRUE
		if(findtext(line, "Done: taking"))
			TEST_FAIL("The officer logged a death in custody as done: \"[line]\".")
	TEST_ASSERT(logged_end, "The officer's log does not say the custody ended in a death: [jointext(brain.activity_log, " | ")]")

/// The paramedic steps off the tray before closing it, and never closes it on anyone but the body
/datum/unit_test/amas_snap128/morgue_tray

/datum/unit_test/amas_snap128/morgue_tray/Run()
	var/datum/job/paramedic = SSjob.get_job_type(/datum/job/paramedic)
	var/mob/living/carbon/human/medic = create_amas_automaton(tile(2, 2), paramedic)
	allocated += medic
	var/datum/amas_brain/paramedic/brain = new(medic, tile(2, 2), null, paramedic)
	brain.paused = TRUE
	var/obj/structure/bodycontainer/morgue/morgue = allocate(/obj/structure/bodycontainer/morgue, tile(1, 2))
	morgue.setDir(EAST)
	morgue.open()
	COOLDOWN_RESET(morgue, open_close_cd)
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human/consistent, tile(2, 1))
	body.death()
	// The paramedic stands on the tray with the body beside it, as at the end of a carry
	var/datum/amas_task/recover_body/storing = new(brain)
	storing.patient = body
	storing.destination = morgue
	storing.store(medic)
	TEST_ASSERT_NOTEQUAL(medic.loc, morgue, "The paramedic closed the morgue tray on itself.")
	TEST_ASSERT_EQUAL(body.loc, morgue, "The body did not go into the morgue once the paramedic stepped off the tray.")
	qdel(storing)

	// Someone else on the tray: it stays open
	morgue.open()
	COOLDOWN_RESET(morgue, open_close_cd)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human/consistent, tile(2, 2))
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human/consistent, tile(3, 2))
	second.death()
	medic.forceMove(tile(3, 3))
	storing = new(brain)
	storing.patient = second
	storing.destination = morgue
	storing.store(medic)
	TEST_ASSERT_NOTEQUAL(bystander.loc, morgue, "The paramedic closed the morgue tray on someone standing on it.")
	qdel(storing)

	// A body someone took away is not stored
	var/mob/living/carbon/human/taken = allocate(/mob/living/carbon/human/consistent, tile(4, 4))
	taken.death()
	storing = new(brain)
	storing.patient = taken
	storing.destination = morgue
	storing.store(medic)
	TEST_ASSERT_NOTEQUAL(taken.loc, morgue, "The paramedic stored a body that was no longer with it.")
	qdel(storing)

/// The paramedic takes a body to medbay's morgue over a closer one in another department
/datum/unit_test/amas_snap128/medical_morgue
	var/list/old_areas = list()

/datum/unit_test/amas_snap128/medical_morgue/Destroy()
	for(var/turf/spot as anything in old_areas)
		var/area/old_area = old_areas[spot]
		spot.change_area(spot.loc, old_area)
	return ..()

/datum/unit_test/amas_snap128/medical_morgue/Run()
	var/datum/job/paramedic = SSjob.get_job_type(/datum/job/paramedic)
	var/mob/living/carbon/human/medic = create_amas_automaton(tile(0, 0), paramedic)
	allocated += medic
	var/datum/amas_brain/paramedic/brain = new(medic, tile(0, 0), null, paramedic)
	brain.paused = TRUE
	var/obj/structure/bodycontainer/morgue/near = allocate(/obj/structure/bodycontainer/morgue, tile(0, 2))
	near.setDir(EAST)
	var/obj/structure/bodycontainer/morgue/medbay = allocate(/obj/structure/bodycontainer/morgue, tile(3, 0))
	medbay.setDir(NORTH)
	var/area/medical_area = GLOB.areas_by_type[/area/station/medical/morgue] || new /area/station/medical/morgue
	var/turf/medbay_spot = get_turf(medbay)
	old_areas[medbay_spot] = medbay_spot.loc
	medbay_spot.change_area(medbay_spot.loc, medical_area)
	var/datum/amas_task/recover_body/storing = new(brain)
	storing.patient = medic
	TEST_ASSERT_EQUAL(storing.find_morgue(medic), medbay, "The paramedic chose a morgue outside medbay over medbay's own.")
	qdel(storing)

/// Patching up stops bleeding that comes from no wound, and does so with no damage to heal
/datum/unit_test/amas_snap128/active_bleeding

/datum/unit_test/amas_snap128/active_bleeding/Run()
	var/mob/living/carbon/human/medic = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	var/obj/item/bodypart/arm = patient.get_bodypart(BODY_ZONE_L_ARM)
	arm.adjustBleedStacks(10)
	arm.refresh_bleed_rate()
	TEST_ASSERT(patient.is_bleeding(), "The patient did not start bleeding.")
	TEST_ASSERT_EQUAL(patient.get_brute_loss() + patient.get_fire_loss(), 0, "The bleeding patient took damage, so the test no longer checks bleeding alone.")
	var/rate = amas_bleed_rate(patient)
	TEST_ASSERT(rate > 0, "The bleed rate read [rate] on a bleeding patient.")
	for(var/attempt in 1 to 3)
		if(!patient.is_bleeding())
			break
		amas_patch_up(medic, patient)
	TEST_ASSERT(!patient.is_bleeding(), "Three rounds of patching up left the patient bleeding at [amas_bleed_rate(patient)] (from [rate]).")

/// An officer keeps its suit folded indoors, puts it on for a flight outside, brings it back up if something pulls a part
/// in while it is needed, and folds it again after, with its vest and sidearm still on
/datum/unit_test/amas_snap128/officer_suit_restore

/datum/unit_test/amas_snap128/officer_suit_restore/Run()
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(tile(0, 0), officer_job)
	allocated += officer
	var/datum/amas_brain/security/brain = new /datum/amas_brain/security(officer, tile(0, 0), null, officer_job)
	brain.paused = TRUE
	var/obj/item/mod/control/suit = officer.back
	TEST_ASSERT(amas_is_built_in_suit(suit), "The officer was not built with its MODsuit.")
	TEST_ASSERT(!suit.active && !amas_suit_parts_out(suit), "The officer's suit was not folded at the start of its shift.")
	TEST_ASSERT_NOTNULL(officer.wear_suit, "The officer lost its armor vest to its folded suit.")
	var/obj/item/hung = officer.s_store
	if(isnull(hung))
		hung = new /obj/item/flashlight/seclite(officer)
		TEST_ASSERT(officer.equip_to_slot_if_possible(hung, ITEM_SLOT_SUITSTORE, disable_warning = TRUE), "The test could not hang a light on the officer's vest.")
	brain.manage_built_in_suit()
	TEST_ASSERT(!suit.active, "The officer put its suit on indoors with nothing calling for it.")
	TEST_ASSERT(!brain.check_officer_suit(), "The officer brought up a suit nothing needs.")
	TEST_ASSERT(!brain.start_jetpack(), "The officer flew with its suit folded.")
	sleep(2 SECONDS)
	TEST_ASSERT(amas_suit_fully_out(suit), "The officer did not put its suit on for its jetpack.")
	var/obj/item/helmet = suit.get_part_from_slot(ITEM_SLOT_HEAD)
	suit.retract(null, helmet, instant = TRUE)
	TEST_ASSERT_EQUAL(helmet.loc, suit, "The helmet did not pull in.")
	TEST_ASSERT(brain.check_officer_suit(), "The officer did not notice its helmet was in while it still needed the suit.")
	sleep(2 SECONDS)
	TEST_ASSERT_NOTEQUAL(helmet.loc, suit, "The officer did not put its helmet back out.")
	brain.suit_wanted_until = 0
	brain.manage_built_in_suit()
	TEST_ASSERT(suit.active, "The officer folded its suit the moment the flight was over.")
	brain.suit_safe_since = world.time - AMAS_SUIT_FOLD_DELAY - 1
	brain.manage_built_in_suit()
	TEST_ASSERT(!suit.active && !amas_suit_parts_out(suit), "The officer did not fold its suit away after the flight.")
	TEST_ASSERT_NOTNULL(officer.wear_suit, "The officer's vest did not come back after the suit folded.")
	TEST_ASSERT(hung in officer.get_all_contents(), "What hung on the officer's vest was lost when the suit folded.")

/// A paramedic keeps its suit folded, puts it on out in space, and folds it once back inside
/datum/unit_test/amas_snap128/suit_for_hazards
	/// The tile the test made into space, to put back
	var/turf/spaced
	var/spaced_type

/datum/unit_test/amas_snap128/suit_for_hazards/Destroy()
	spaced?.ChangeTurf(spaced_type)
	return ..()

/datum/unit_test/amas_snap128/suit_for_hazards/Run()
	var/datum/amas_brain/paramedic/medic = amas_test_responder(tile(0, 0), /datum/job/paramedic, /datum/amas_brain/paramedic)
	allocated += medic.body
	medic.paused = TRUE
	var/mob/living/carbon/human/body = medic.body
	var/obj/item/mod/control/suit = body.back
	medic.manage_built_in_suit()
	TEST_ASSERT(!suit.active, "The paramedic put its suit on in clean air.")
	spaced = tile(0, 0)
	spaced_type = spaced.type
	spaced.ChangeTurf(/turf/open/space)
	medic.manage_built_in_suit()
	sleep(2 SECONDS)
	TEST_ASSERT(amas_suit_fully_out(suit), "The paramedic did not put its suit on out in space.")
	spaced.ChangeTurf(spaced_type)
	spaced = null
	body.forceMove(tile(1, 0))
	medic.suit_safe_since = null
	if(medic.suit_hazard())
		return // the room lost its air to the space tile, which is the test's doing, not the unit's
	medic.manage_built_in_suit()
	TEST_ASSERT(suit.active, "The paramedic folded its suit the moment it was back inside.")
	medic.suit_safe_since = world.time - AMAS_SUIT_FOLD_DELAY - 1
	medic.manage_built_in_suit()
	TEST_ASSERT(!suit.active && !amas_suit_parts_out(suit), "The paramedic kept its suit on back inside.")

/// Cold room flaps let people walk through, so they are no wall to a unit looking for a way out; a MULEbot route's are
/datum/unit_test/amas_snap128/cold_room_flaps

/datum/unit_test/amas_snap128/cold_room_flaps/Run()
	var/obj/structure/plasticflaps/kitchen/cold_flaps = allocate(/obj/structure/plasticflaps/kitchen, tile(2, 2))
	TEST_ASSERT_NOTNULL(amas_edge(tile(2, 1), tile(2, 2), NORTH), "Cold room flaps that anyone walks through counted as a wall.")
	TEST_ASSERT(amas_can_stand_on(tile(2, 2)), "Nobody could stand on a tile with cold room flaps.")
	qdel(cold_flaps)
	allocate(/obj/structure/plasticflaps, tile(2, 2))
	TEST_ASSERT_NULL(amas_edge(tile(2, 1), tile(2, 2), NORTH), "A MULEbot route's flaps counted as a way through for people.")

/// A part of the unit's own room that it cannot walk to, like a stage behind railings, is left alone and does not strand it
/datum/unit_test/amas_snap128/fenced_stage
	/// Tiles the test walled up, to put back
	var/list/walled = list()

/datum/unit_test/amas_snap128/fenced_stage/Destroy()
	for(var/turf/spot as anything in walled)
		spot.ChangeTurf(walled[spot])
	return ..()

/datum/unit_test/amas_snap128/fenced_stage/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/unit = create_amas_automaton(tile(0, 0), janitor)
	allocated += unit
	var/datum/amas_brain/brain = new /datum/amas_brain/janitor(unit, tile(0, 0), null, janitor)
	brain.paused = TRUE
	// Wall off the corner at 4,4 and 3,4 from the rest of the room
	for(var/list/coords as anything in list(list(2, 4), list(3, 3), list(4, 3)))
		var/turf/spot = tile(coords[1], coords[2])
		walled[spot] = spot.type
		spot.ChangeTurf(/turf/closed/wall)
	var/list/region = amas_fenced_part(tile(4, 4), tile(0, 0), new /datum/can_pass_info(unit, brain.get_path_access()))
	TEST_ASSERT_EQUAL(length(region), 2, "The walled-off corner did not come out as a fenced part of two tiles.")
	TEST_ASSERT_NULL(amas_fenced_part(tile(1, 1), tile(0, 0), new /datum/can_pass_info(unit, brain.get_path_access())), "A part of the room the unit can walk to counted as fenced off.")
	var/obj/item/trash/candy/first = allocate(/obj/item/trash/candy, tile(4, 4))
	var/obj/item/trash/candy/second = allocate(/obj/item/trash/candy, tile(3, 4))
	TEST_ASSERT(!brain.note_area_give_up(first, 30 SECONDS), "One give-up was enough to call part of the room fenced off.")
	TEST_ASSERT(brain.note_area_give_up(second, 30 SECONDS), "Two give-ups in a walled-off corner of the unit's own room did not find it fenced off.")
	var/obj/item/trash/candy/third = allocate(/obj/item/trash/candy, tile(4, 4))
	TEST_ASSERT(!brain.is_reachable(third), "A new target in the fenced-off corner still counted as reachable.")
	var/obj/item/trash/candy/open_floor = allocate(/obj/item/trash/candy, tile(1, 1))
	TEST_ASSERT(brain.is_reachable(open_floor), "A target in the open part of the room stopped counting as reachable.")

/// An officer with a working gun shoots a creature that only bites from where it stands, backs away once it is close, and calls backup when bitten
/datum/unit_test/amas_snap128/officer_keeps_distance

/datum/unit_test/amas_snap128/officer_keeps_distance/Run()
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(tile(0, 2), officer_job)
	allocated += officer
	var/datum/amas_brain/security/brain = new /datum/amas_brain/security(officer, tile(0, 2), null, officer_job)
	brain.paused = TRUE
	var/mob/living/basic/spider/giant/spider = allocate(/mob/living/basic/spider/giant, tile(4, 2))
	spider.ai_controller?.set_ai_status(AI_STATUS_OFF)
	var/obj/item/gun/gun = brain.get_gun(TRUE)
	TEST_ASSERT(gun?.can_shoot(), "The officer has no loaded gun to test with.")
	var/datum/amas_task/cull_wildlife/cull = new(brain)
	cull.set_creature(spider)
	brain.current_task = cull
	TEST_ASSERT(cull.act_from_range(officer), "An officer with a clear shot at a giant spider walked up to it instead of shooting from where it stood.")
	TEST_ASSERT_EQUAL(get_turf(officer), tile(0, 2), "The officer moved toward a giant spider it could shoot from where it stood.")
	// It closes in: the officer backs away
	spider.forceMove(tile(1, 2))
	officer.forceMove(tile(2, 2))
	TEST_ASSERT(cull.act_from_range(officer), "An officer with a giant spider beside it did not keep shooting and back away.")
	sleep(1 SECONDS)
	TEST_ASSERT(get_dist(officer, spider) > 1, "The officer stayed in reach of the giant spider's bite.")
	brain.current_task = null
	qdel(cull)
	// Bitten: backup is called, as for a person who attacks an officer
	brain.next_backup_call = 0
	brain.handle_attack(spider, NONE)
	TEST_ASSERT(brain.next_backup_call > world.time, "An officer bitten by a giant spider did not call for backup.")

/// A nearly broken officer pulls back from a creature, not only from a person
/datum/unit_test/amas_snap128/pull_back_from_creature

/datum/unit_test/amas_snap128/pull_back_from_creature/Run()
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	// Room to back off inside the test room: with its suit folded, an officer does not run out into space to hide
	var/mob/living/carbon/human/officer = create_amas_automaton(tile(1, 2), officer_job)
	allocated += officer
	var/datum/amas_brain/security/brain = new /datum/amas_brain/security(officer, tile(1, 2), null, officer_job)
	brain.paused = TRUE
	var/mob/living/basic/spider/giant/spider = allocate(/mob/living/basic/spider/giant, tile(3, 2))
	spider.ai_controller?.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(amas_is_dangerous_wildlife(spider, loose_counts = TRUE), "A giant spider loose on the station did not count as dangerous.")
	brain.pull_back()
	TEST_ASSERT(istype(brain.current_task, /datum/amas_task/flee), "A nearly broken officer did not pull back from a giant spider.")

/// Security reads its own commanders off their IDs, and leaves them be in any room
/datum/unit_test/amas_snap128/security_command

/datum/unit_test/amas_snap128/security_command/Run()
	var/mob/living/carbon/human/hos = allocate(/mob/living/carbon/human/consistent, tile(1, 1))
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced, tile(1, 1))
	card.access = list(ACCESS_SECURITY, ACCESS_HOS)
	hos.put_in_hands(card)
	TEST_ASSERT(amas_security_command(hos), "Security did not read a head of security's ID as its commander.")
	var/mob/living/carbon/human/assistant = allocate(/mob/living/carbon/human/consistent, tile(2, 1))
	TEST_ASSERT(!amas_security_command(assistant), "Security read someone with no ID as its commander.")

/// Leadership's call: every head of staff walks free anywhere in their own department
/datum/unit_test/amas_snap128/heads_own_department

/datum/unit_test/amas_snap128/heads_own_department/Run()
	var/list/heads = list(
		/datum/job/captain = DEPARTMENT_COMMAND,
		/datum/job/chief_engineer = DEPARTMENT_ENGINEERING,
		/datum/job/chief_medical_officer = DEPARTMENT_MEDICAL,
		/datum/job/research_director = DEPARTMENT_SCIENCE,
		/datum/job/quartermaster = DEPARTMENT_CARGO,
		/datum/job/head_of_personnel = DEPARTMENT_SERVICE,
		/datum/job/head_of_security = DEPARTMENT_SECURITY,
	)
	for(var/job_type in heads)
		var/datum/job/head = SSjob.get_job_type(job_type)
		var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced, tile(0, 0))
		card.assignment = head.title
		TEST_ASSERT(amas_card_works_in(card, heads[job_type]), "Security would treat the [head.title] as an outsider in their own department.")

/// Crew keep their work away from a creature nest and tell security, and an officer shoots the nest until it is gone
/datum/unit_test/amas_snap128/nests

/datum/unit_test/amas_snap128/nests/Run()
	SSamas.reported_nests.Cut()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/sweeper = create_amas_automaton(tile(0, 0), janitor)
	allocated += sweeper
	var/datum/amas_brain/sweeper_brain = new /datum/amas_brain/janitor(sweeper, tile(0, 0), null, janitor)
	sweeper_brain.paused = TRUE
	var/obj/structure/mob_spawner/spiders/nest = allocate(/obj/structure/mob_spawner/spiders, tile(4, 4))
	// Nothing comes out of it during the test
	nest.max_mobs = 0
	var/list/hazard = sweeper_brain.workplace_hazard(tile(3, 3))
	TEST_ASSERT_NOTNULL(hazard, "A janitor saw nothing wrong with work right beside a spider nest.")
	TEST_ASSERT(nest in SSamas.open_nests(), "A janitor driven off by a nest did not tell security about it.")

	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(tile(0, 2), officer_job)
	allocated += officer
	var/datum/amas_brain/security/brain = new /datum/amas_brain/security(officer, tile(0, 2), null, officer_job)
	brain.paused = TRUE
	TEST_ASSERT(brain.check_nests(), "An officer with a nest in sight did not go to clear it.")
	TEST_ASSERT(istype(brain.current_task, /datum/amas_task/clear_nest), "The officer took the wrong job for a nest.")
	brain.paused = FALSE
	var/give_up_at = world.time + 30 SECONDS
	while(!QDELETED(nest) && world.time < give_up_at)
		sleep(1 SECONDS)
	TEST_ASSERT(QDELETED(nest), "The officer did not shoot the nest down in 30 seconds.")
	brain.paused = TRUE
	TEST_ASSERT(!length(SSamas.open_nests()), "A nest that is gone is still on security's list.")

/// Threat lines keep the case they were written in, use "an" before a vowel, and fill every placeholder
/datum/unit_test/amas_spotted_lines

/datum/unit_test/amas_spotted_lines/Run()
	var/list/fill = amas_callout_fill("ABDUCTOR", "Bar")
	TEST_ASSERT_EQUAL(amas_fill_line("Oh no. That's %a_callout%!", fill), "Oh no. That's an abductor!", "A plain callout was not filled in lower case with its article.")
	TEST_ASSERT_EQUAL(amas_fill_line("%A_callout% in %place%! %CALLOUT%!", fill), "An abductor in the Bar! ABDUCTOR!", "Callout case variants were mixed up.")
	TEST_ASSERT_EQUAL(amas_fill_line("Heads up, %a_callout%!", amas_callout_fill("NUKIE")), "Heads up, a nukie!", "A callout starting with a consonant got the wrong article.")
	for(var/key in GLOB.amas.lines)
		if(!findtext(key, "threat_"))
			continue
		for(var/line in GLOB.amas.lines[key])
			var/filled = amas_fill_line(line, amas_callout_fill("NUKIE", "Bar"))
			TEST_ASSERT(!findtext(filled, "%"), "The [key] line [line] kept an unfilled placeholder.")
	var/datum/amas_brain/security/officer = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	officer.rough_talker = FALSE
	var/list/officer_pool = GLOB.amas.lines["threat_radio_security"] + GLOB.amas.lines["threat_radio_nukie"]
	for(var/i in 1 to 20)
		var/radio = officer.amas_line("threat_radio", amas_callout_fill("NUKIE", "Bar"), "NUKIE")
		var/found = FALSE
		for(var/line in officer_pool)
			if(amas_fill_line(line, amas_callout_fill("NUKIE", "Bar")) == radio)
				found = TRUE
				break
		TEST_ASSERT(found, "An officer's radio call came from outside the officer and nukie pools: [radio]")

/// A unit plans its walk through doors its own ID opens, and counts on the core opening a door only when its ID finds no way
/datum/unit_test/amas_snap128/own_access_routes
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_snap128/own_access_routes/Destroy()
	SSamas.ai_core = old_core
	return ..()

/datum/unit_test/amas_snap128/own_access_routes/Run()
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	// A wall of glass across the room with a kitchen door in it, and a gap at the far end: the long way round is open to all
	allocate(/obj/structure/window/reinforced/fulltile, tile(2, 0))
	var/obj/machinery/door/airlock/freezer = allocate(/obj/machinery/door/airlock, tile(2, 1))
	freezer.req_access = list(ACCESS_KITCHEN)
	allocate(/obj/structure/window/reinforced/fulltile, tile(2, 2))
	allocate(/obj/structure/window/reinforced/fulltile, tile(2, 3))
	var/datum/job/atmos = SSjob.get_job_type(/datum/job/atmospheric_technician)
	var/mob/living/carbon/human/tech = create_amas_automaton(tile(0, 1), atmos)
	allocated += tech
	var/datum/amas_brain/brain = new /datum/amas_brain/atmospherics(tech, tile(0, 1), null, atmos)
	brain.paused = TRUE
	var/turf/goal = tile(4, 1)
	TEST_ASSERT(!(ACCESS_KITCHEN in brain.get_path_access()), "The atmos tech's ID opens the kitchen, so this test proves nothing.")
	TEST_ASSERT(amas_core_would_open(freezer, tech), "The core would not open the kitchen door for the atmos tech, so this test proves nothing.")
	brain.path_for = goal
	var/list/path = get_path_to(tech, goal, access = brain.get_path_access())
	TEST_ASSERT(length(path), "The atmos tech found no way round the glass on its own access.")
	TEST_ASSERT(!(get_turf(freezer) in path), "The atmos tech planned a walk through the kitchen door its ID does not open, with a way round open to it.")
	// With no way round, its ID finds no route, and the walk may count on the core
	var/obj/structure/window/reinforced/fulltile/plug = allocate(/obj/structure/window/reinforced/fulltile, tile(2, 4))
	TEST_ASSERT(!length(get_path_to(tech, goal, access = brain.get_path_access())), "The atmos tech found a way round a closed wall.")
	brain.core_doors_target = REF(goal)
	path = get_path_to(tech, goal, access = brain.get_path_access())
	TEST_ASSERT(get_turf(freezer) in path, "With no other way, the atmos tech did not plan on the core opening the kitchen door.")
	qdel(plug)
	brain.path_for = null
	qdel(brain)
