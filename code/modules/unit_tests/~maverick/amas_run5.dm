/// Mice are vermin, not a threat: nobody flees one or sends security after it, and a janitor stomps it and bins the remains. Pets are spared.
/datum/unit_test/amas_vermin

/datum/unit_test/amas_vermin/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent, locate(start.x + 3, start.y + 1, start.z))
	var/mob/living/basic/mouse/mouse = allocate(/mob/living/basic/mouse, locate(start.x + 1, start.y, start.z))
	mouse.ai_controller?.set_blackboard_key(BB_CURRENT_TARGET, victim)
	TEST_ASSERT(amas_is_vermin(mouse), "A mouse did not count as vermin.")
	TEST_ASSERT(!amas_is_dangerous_wildlife(mouse), "A mouse going for a crewman counted as dangerous wildlife.")
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, locate(start.x + 4, start.y, start.z))
	TEST_ASSERT(!amas_is_vermin(carp), "A carp counted as vermin.")

	var/datum/amas_brain/janitor/janitor = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	var/datum/amas_task/exterminate/task = new(janitor)
	ADD_TRAIT(mouse, TRAIT_TAMED, TRAIT_GENERIC)
	TEST_ASSERT(!task.needs_job(mouse), "The janitor went after a tamed mouse.")
	REMOVE_TRAIT(mouse, TRAIT_TAMED, TRAIT_GENERIC)
	task.target = mouse
	task.do_job(janitor.body)
	TEST_ASSERT(QDELETED(mouse) || mouse.stat == DEAD, "The janitor did not kill the mouse.")
	qdel(task)

/// Pathfinding treats a welded airlock as a wall, so nobody plans a route through one and gets stuck at it
/datum/unit_test/amas_welded_door_path

/datum/unit_test/amas_welded_door_path/Run()
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock/public, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/datum/can_pass_info/pass_info = new(null, list(ACCESS_MAINT_TUNNELS))
	TEST_ASSERT(door.CanAStarPass(EAST, pass_info), "An unlocked public airlock blocked pathing.")
	door.welded = TRUE
	TEST_ASSERT(!door.CanAStarPass(EAST, pass_info), "A welded airlock let a path through.")

/// Two janitors never work the same mess: a target one is working on is claimed, and the other skips it.
/datum/unit_test/amas_target_claims

/datum/unit_test/amas_target_claims/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/janitor/first = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	var/datum/amas_brain/janitor/second = amas_test_responder(locate(start.x, start.y + 1, start.z), /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += list(first.body, second.body)
	var/turf/near = locate(start.x + 1, start.y, start.z)
	var/datum/amas_task/clean_mess/first_task = new(first)
	first_task.target = near
	first.current_task = first_task
	TEST_ASSERT(SSamas.claimed_targets(/datum/amas_task/clean_mess, second)[near], "The second janitor did not see the first one's mess as taken.")
	TEST_ASSERT(!SSamas.claimed_targets(/datum/amas_task/clean_mess, first)[near], "The first janitor's own mess counted as taken from it.")
	var/datum/amas_task/deliver_ore/ore_task = new(first)
	TEST_ASSERT(ore_task.shared_target, "Ore deliveries should share the ore box.")
	first.current_task = null
	qdel(first_task)
	qdel(ore_task)

/// A unit has a HUD of its own, so ghosts can follow it between levels and see its modules, and it examines as a machine, not a sleeper
/datum/unit_test/amas_unit_presence

/datum/unit_test/amas_unit_presence/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	var/datum/amas_brain/brain = SSamas.units[unit]
	brain.paused = TRUE
	TEST_ASSERT_NOTNULL(unit.hud_used, "The unit has no HUD for an observer to see.")
	var/mob/living/carbon/human/onlooker = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, NORTH))
	onlooker.mind_initialize()
	var/examined = jointext(unit.examine(onlooker), "\n")
	TEST_ASSERT(findtext(examined, "control program"), "The unit's examine does not say a program drives it.")
	TEST_ASSERT(!findtext(examined, "stand-by"), "The unit still examines as being in stand-by.")
	var/list/stats = brain.orbit_stats()
	TEST_ASSERT(length(stats) >= 2, "The orbit card shows no charge and task for the unit.")
	qdel(unit)

	var/datum/amas_brain/automaton_brain = amas_test_responder(run_loc_floor_bottom_left, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += automaton_brain.body
	examined = jointext(automaton_brain.body.examine(onlooker), "\n")
	TEST_ASSERT(!findtext(examined, "totally catatonic"), "The automaton examines as catatonic.")
	TEST_ASSERT(findtext(examined, "control program"), "The automaton's examine does not say a program drives it.")

/// An officer with nothing going on puts its gun away instead of walking around with it drawn
/datum/unit_test/amas_holster

/datum/unit_test/amas_holster/Run()
	amas_test_reset_wanted()
	var/datum/amas_brain/security/officer = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/mob/living/carbon/human/body = officer.body
	var/obj/item/gun/energy/disabler/gun = new(body)
	body.drop_all_held_items()
	TEST_ASSERT(body.put_in_hands(gun), "The officer could not hold the gun.")
	officer.current_task = null
	TEST_ASSERT(officer.is_calm(), "An officer with nothing to do did not count as calm.")
	officer.holster_weapons()
	if(gun in body.held_items)
		var/list/packed = list()
		var/total = 0
		for(var/obj/item/stowed in body.back?.contents)
			packed += "[stowed.type] ([stowed.w_class])"
			total += stowed.w_class
		TEST_FAIL("The calm officer kept its gun out. Holster: [body.s_store?.type]. Pockets: [body.l_store?.type], [body.r_store?.type]. \
			Head: [body.head?.type]. Bag [body.back?.type], [total] of [body.back?.atom_storage?.max_total_storage]: [jointext(packed, ", ")]")
		return
	TEST_ASSERT(gun in body.get_all_contents(), "The officer dropped its gun instead of putting it away.")

/**
 * On Delta, the solar arrays sit on bare lattice with no cable down their spines. An engineering unit lays rods and cable
 * until every row of an array is joined to its console, sets it tracking, and walks back inside.
 */
/datum/unit_test/amas_solar_delta

/datum/unit_test/amas_solar_delta/Run()
	var/obj/machinery/power/solar_control/console
	var/list/turf/first_gap
	for(var/obj/machinery/power/solar_control/candidate as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/solar_control))
		if(!is_station_level(candidate.z) || isnull(candidate.powernet))
			continue
		var/list/turf/found = amas_find_cable_gap(candidate.powernet, amas_loose_solar_nets(candidate), eva = TRUE)
		if(length(found) && !isnull(amas_catwalk_approach(found[1])))
			console = candidate
			first_gap = found
			break
	if(isnull(console))
		TEST_NOTICE(src, "No solar array on this map needs wiring, so there is nothing to test.")
		return
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	var/datum/amas_brain/brain = SSamas.units[unit]
	brain.paused = TRUE
	new /obj/item/stack/cable_coil(unit, MAXCOIL * 3)
	new /obj/item/stack/rods(unit, 50)

	var/datum/amas_task/wire_solars/task = new(brain)
	task.set_job(console, first_gap)
	unit.forceMove(task.route[1])
	var/rounds = 0
	while(task.still_needed() && rounds++ < 1500)
		var/turf/next = length(task.route) ? task.target : (length(task.walk_back) ? task.walk_back[length(task.walk_back)] : null)
		var/obj/machinery/door/door = next && (locate(/obj/machinery/door) in next)
		// The unit lifts bolts itself. An unbolted door is opened for it, since the test drives the steps by hand.
		if(door?.density && !door.locked)
			door.open()
			continue
		if(!task.act_from_range(unit))
			task.do_job(unit)
	TEST_ASSERT(!task.still_needed(), "The unit was still wiring after [rounds] steps, at [AREACOORD(unit)], target [task.target] at [AREACOORD(task.target)], [length(task.route)] to go, [length(task.walk_back)] back. Log: [jointext(brain.activity_log, " / ")]")
	TEST_ASSERT(!length(amas_loose_solar_nets(console)), "[length(amas_loose_solar_nets(console))] rows of the array at [get_area_name(console)] were left unwired after [rounds] steps, unit at [AREACOORD(unit)]. Log: [jointext(brain.activity_log, " / ")]")
	console.search_for_connected()
	TEST_ASSERT(length(console.connected_panels) >= 10, "Only [length(console.connected_panels)] panels were linked to the console.")
	TEST_ASSERT_NOTNULL(console.connected_tracker, "The sun tracker was not linked to the console.")
	TEST_ASSERT_EQUAL(console.track, SOLAR_TRACK_AUTO, "The console was not set to track the sun automatically.")
	TEST_ASSERT(!isspaceturf(get_turf(unit)), "The unit was left out in space.")
	qdel(task)
	qdel(unit)

/// A unit standing up and alert will not let someone strip its kit. One that is down, cuffed or lying down can be stripped, and anyone can dress one.
/datum/unit_test/amas_strip_refusal

/datum/unit_test/amas_strip_refusal/Run()
	amas_test_reset_wanted()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/janitor/janitor = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	var/mob/living/carbon/human/thief = amas_test_person(get_step(start, EAST), "Strip Test")
	allocated += thief
	var/obj/item/kit = janitor.body.get_item_by_slot(ITEM_SLOT_ICLOTHING) || janitor.body.get_item_by_slot(ITEM_SLOT_FEET)
	TEST_ASSERT_NOTNULL(kit, "The janitor had nothing on to strip.")
	TEST_ASSERT(SEND_SIGNAL(janitor.body, COMSIG_BEING_STRIPPED, thief, kit) & COMPONENT_CANT_STRIP, "An alert unit let itself be stripped.")
	var/obj/item/clothing/gloves/color/black/gloves = allocate(/obj/item/clothing/gloves/color/black)
	TEST_ASSERT(!(SEND_SIGNAL(janitor.body, COMSIG_BEING_STRIPPED, thief, gloves) & COMPONENT_CANT_STRIP), "An alert unit would not let someone dress it.")
	janitor.body.set_resting(TRUE, silent = TRUE, instant = TRUE)
	TEST_ASSERT(!(SEND_SIGNAL(janitor.body, COMSIG_BEING_STRIPPED, thief, kit) & COMPONENT_CANT_STRIP), "A unit lying down, like a patient, still stopped the strip.")
	janitor.body.set_resting(FALSE, silent = TRUE, instant = TRUE)
	janitor.body.Paralyze(10 SECONDS)
	TEST_ASSERT(!(SEND_SIGNAL(janitor.body, COMSIG_BEING_STRIPPED, thief, kit) & COMPONENT_CANT_STRIP), "A unit that was down still stopped the strip.")
	amas_test_reset_wanted()

/// A unit undressed on the table waits until it is up and nobody is working on it, then puts its things back on
/datum/unit_test/amas_regear

/datum/unit_test/amas_regear/Run()
	amas_test_reset_wanted()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/janitor/janitor = amas_test_responder(start, /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	janitor.end_task()
	var/mob/living/carbon/human/doctor = amas_test_person(get_step(start, EAST), "Regear Test")
	allocated += doctor
	var/mob/living/carbon/human/body = janitor.body
	var/obj/item/shoes = body.shoes
	if(isnull(shoes))
		shoes = new /obj/item/clothing/shoes/sneakers/black(body)
		body.equip_to_slot_or_del(shoes, ITEM_SLOT_FEET)
	TEST_ASSERT_EQUAL(body.shoes, shoes, "The janitor has no shoes to take off.")

	body.set_resting(TRUE, silent = TRUE, instant = TRUE)
	TEST_ASSERT(!(SEND_SIGNAL(body, COMSIG_BEING_STRIPPED, doctor, shoes) & COMPONENT_CANT_STRIP), "A unit lying down stopped the doctor.")
	body.dropItemToGround(shoes)
	TEST_ASSERT(isturf(shoes.loc), "The shoes did not come off.")
	TEST_ASSERT(length(janitor.stripped_gear), "The unit did not note what came off it.")

	janitor.last_stripped_at = world.time - AMAS_REGEAR_DELAY
	TEST_ASSERT(!janitor.check_regear(), "The unit got up to dress while still lying on the table.")
	body.set_resting(FALSE, silent = TRUE, instant = TRUE)
	TEST_ASSERT(janitor.check_regear(), "The unit did not go for its shoes once it was up.")
	TEST_ASSERT(istype(janitor.current_task, /datum/amas_task/regear), "The unit is not getting dressed.")
	janitor.current_task.do_job(body)
	TEST_ASSERT_EQUAL(body.shoes, shoes, "The unit did not put its shoes back on.")
	TEST_ASSERT(!length(janitor.stripped_gear), "The unit still thinks its shoes are off.")
	amas_test_reset_wanted()

/// The stars over a wanted person's head are for observers. The wanted person sees their own on the screen, not over their head.
/datum/unit_test/amas_stars_hidden_from_self

/datum/unit_test/amas_stars_hidden_from_self/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/suspect = amas_test_person(run_loc_floor_bottom_left, "Stars Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.active = TRUE
	entry.stars = 3
	entry.update_observer_marker(suspect)
	var/datum/atom_hud/alternate_appearance/basic/marker = suspect.alternate_appearances?[AMAS_OBSERVER_MARKER_KEY]
	TEST_ASSERT_NOTNULL(marker, "No star marker was put over the suspect.")
	TEST_ASSERT(!marker.hud_users_all_z_levels[suspect], "The suspect can see the stars over their own head.")
	amas_test_reset_wanted()

/// A crew monitor reads the name on the ID someone wears. A stolen ID fools it.
/datum/unit_test/amas_sensor_name

/datum/unit_test/amas_sensor_name/Run()
	var/mob/living/carbon/human/wearer = amas_test_person(run_loc_floor_bottom_left, "Sensor Test")
	allocated += wearer
	TEST_ASSERT_EQUAL(amas_sensor_name(wearer), "Unknown", "Someone with no ID did not read as Unknown.")
	wearer.equip_to_slot_or_del(new /obj/item/clothing/under/color/grey(wearer), ITEM_SLOT_ICLOTHING)
	var/obj/item/card/id/advanced/card = new(wearer)
	card.registered_name = "Stolen Name"
	wearer.equip_to_slot_or_del(card, ITEM_SLOT_ID)
	TEST_ASSERT_EQUAL(amas_sensor_name(wearer), "Stolen Name", "The crew monitor did not read the worn ID.")

/// The brig physician comes with a sidearm it can draw
/datum/unit_test/amas_brig_physician_sidearm

/datum/unit_test/amas_brig_physician_sidearm/Run()
	var/datum/amas_brain/paramedic/brig_physician/physician = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_medic, /datum/amas_brain/paramedic/brig_physician)
	allocated += physician.body
	physician.paused = TRUE
	TEST_ASSERT_NOTNULL(physician.sidearm(), "The brig physician came without a working sidearm.")

/// A paramedic picks up someone down in crit and patches them up until they are out of it. With no free bed, it works where they lie.
/datum/unit_test/amas_crit_rescue

/datum/unit_test/amas_crit_rescue/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/paramedic/medic = amas_test_responder(start, /datum/job/paramedic, /datum/amas_brain/paramedic)
	allocated += medic.body
	medic.paused = TRUE
	TEST_ASSERT_EQUAL(medic.task_types[1], /datum/amas_task/recover_body/rescue, "Rescuing the living does not come first for the paramedic.")
	var/mob/living/carbon/human/patient = amas_test_person(locate(start.x + 2, start.y, start.z), "Crit Test")
	allocated += patient
	patient.mind_initialize()
	patient.adjust_oxy_loss(120)
	TEST_ASSERT(patient.stat >= SOFT_CRIT && patient.stat != DEAD, "The patient was not in crit (stat [patient.stat]).")
	TEST_ASSERT(amas_needs_rescue(patient), "Someone in crit on the floor did not need rescuing.")
	var/datum/amas_task/recover_body/rescue/task = new(medic)
	TEST_ASSERT(task.needs_job(patient), "The paramedic would not take the patient in crit.")
	task.target = patient
	task.patient = patient
	task.pick_up(medic.body)
	for(var/round in 1 to 30)
		if(isnull(task.target) || patient.stat < SOFT_CRIT)
			break
		task.do_job(medic.body)
	TEST_ASSERT(patient.stat < SOFT_CRIT, "The patient was still in crit after the paramedic worked on them.")
	medic.body.stop_pulling()
	qdel(task)

/// Six stars lock the Justice Enforcer Team on and send a squad, not only the red stars
/datum/unit_test/amas_lock_on_squad

/datum/unit_test/amas_lock_on_squad/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/suspect = amas_test_person(run_loc_floor_bottom_left, "Lock On Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	SSamas.instant_response = TRUE
	entry.set_stars(6, "unit test")
	SSamas.instant_response = FALSE
	TEST_ASSERT(entry.locked_on, "Six stars did not lock the team on.")
	var/list/squad = list()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/datum/amas_brain/security/enforcer/enforcer = brain
		if(istype(enforcer) && enforcer.get_target_entry() == entry)
			squad += enforcer.body
	TEST_ASSERT(length(squad), "Six stars sent no squad.")
	amas_test_reset_wanted()
	for(var/mob/living/member as anything in squad)
		qdel(member)
	SSamas.pending_alert_level = null
	SSsecurity_level.set_level(SEC_LEVEL_GREEN)

/// The AMAS factory's assembly sparks touch nothing, so they cannot light plasma
/datum/unit_test/amas_factory_sparks
	var/touches = 0

/datum/unit_test/amas_factory_sparks/Run()
	var/turf/spot = run_loc_floor_bottom_left
	RegisterSignal(spot, COMSIG_ATOM_TOUCHED_SPARKS, PROC_REF(on_touched))
	var/obj/effect/particle_effect/sparks/real = new(spot)
	qdel(real)
	TEST_ASSERT(touches > 0, "A real spark did not touch its tile, so this test cannot see sparks.")
	touches = 0
	var/obj/effect/particle_effect/sparks/cosmetic/shown = new(spot)
	qdel(shown)
	TEST_ASSERT_EQUAL(touches, 0, "The factory's cosmetic sparks touched their tile.")
	var/datum/effect_system/basic/spark_spread/cosmetic/spread = new(spot, 3, FALSE)
	TEST_ASSERT_EQUAL(spread.effect_type, /obj/effect/particle_effect/sparks/cosmetic, "The cosmetic spread makes real sparks.")
	qdel(spread)
	UnregisterSignal(spot, COMSIG_ATOM_TOUCHED_SPARKS)

/datum/unit_test/amas_factory_sparks/proc/on_touched(datum/source, obj/effect/particle_effect/sparks/spark)
	SIGNAL_HANDLER
	touches++
