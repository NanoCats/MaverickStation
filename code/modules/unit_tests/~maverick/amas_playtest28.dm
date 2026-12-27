/// Makes an AMAS mining cyborg the way the cyborg factory does, named first so its brain sees its tag
/datum/unit_test/proc/amas_test_mining_unit(turf/spot)
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/miner, spot)
	unit.fully_replace_character_name(unit.real_name, "AMAS MINE-687")
	var/datum/amas_brain/mining/brain = new /datum/amas_brain/mining(unit, spot, null)
	brain.paused = TRUE
	return brain

/// A unit in a fight shows the combat indicator, and drops it a little after the fight ends
/datum/unit_test/amas_combat_indicator

/datum/unit_test/amas_combat_indicator/Run()
	var/old_flag = CONFIG_GET(flag/combat_indicator)
	CONFIG_SET(flag/combat_indicator, TRUE)
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = create_amas_automaton(run_loc_floor_bottom_left, officer_job)
	allocated += officer
	var/datum/amas_brain/brain = new /datum/amas_brain/security(officer, run_loc_floor_bottom_left, null, officer_job)
	brain.paused = TRUE

	brain.update_combat_indicator()
	TEST_ASSERT(!officer.combat_indicator, "An officer with no fight showed the combat indicator.")
	var/datum/amas_task/defend_self/fight = new(brain)
	brain.current_task = fight
	brain.update_combat_indicator()
	TEST_ASSERT(officer.combat_indicator, "An officer fighting back did not show the combat indicator.")
	brain.current_task = null
	qdel(fight)
	brain.update_combat_indicator()
	TEST_ASSERT(officer.combat_indicator, "The combat indicator dropped the moment the fight ended.")
	brain.last_fight_at = world.time - AMAS_COMBAT_INDICATOR_LINGER - 1
	brain.update_combat_indicator()
	TEST_ASSERT(!officer.combat_indicator, "The combat indicator stayed up long after the fight.")
	qdel(brain)
	CONFIG_SET(flag/combat_indicator, old_flag)

/// A mining cyborg's built in GPS goes on under its own tag
/datum/unit_test/amas_miner_gps

/datum/unit_test/amas_miner_gps/Run()
	var/datum/amas_brain/mining/brain = amas_test_mining_unit(run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = brain.body
	var/obj/item/gps/gps = locate() in unit.model.modules
	TEST_ASSERT_NOTNULL(gps, "The mining cyborg has no GPS to switch on.")
	var/datum/component/gps/item/signal = gps.GetComponent(/datum/component/gps/item)
	TEST_ASSERT_EQUAL(signal.gpstag, "MINE-687", "The mining cyborg's GPS does not carry its tag.")
	TEST_ASSERT(signal.tracking, "The mining cyborg's GPS is off.")
	qdel(brain)

/// A dented cyborg welds its own plating with the welding tool in its kit, using fuel
/datum/unit_test/amas_self_weld

/datum/unit_test/amas_self_weld/Run()
	var/datum/amas_brain/mining/brain = amas_test_mining_unit(run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = brain.body
	var/datum/amas_task/self_weld/weld = new(brain)
	TEST_ASSERT(!weld.pick_target(), "A cyborg with no dents tried to weld itself.")
	unit.adjust_brute_loss(45)
	TEST_ASSERT(weld.pick_target(), "A dented mining cyborg did not weld its own plating.")
	var/obj/item/weldingtool/welder = amas_unit_welder(unit)
	var/fuel_before = welder.get_fuel()
	var/brute_before = unit.get_brute_loss()
	weld.do_job(unit)
	TEST_ASSERT(unit.get_brute_loss() < brute_before, "Welding did not fix any dents.")
	TEST_ASSERT(welder.get_fuel() < fuel_before, "Welding used no fuel.")
	qdel(weld)
	qdel(brain)

/// A miner sheltering from a storm never stands in a doorway or beside an airlock, where it would hold the door open
/datum/unit_test/amas_shelter_not_in_airlock

/datum/unit_test/amas_shelter_not_in_airlock/Run()
	var/turf/door_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	allocate(/obj/machinery/door/airlock, door_spot)
	TEST_ASSERT(amas_by_a_door(door_spot), "A tile with an airlock on it counted as clear of doors.")
	TEST_ASSERT(amas_by_a_door(get_step(door_spot, EAST)), "A tile beside an airlock counted as clear of doors.")
	TEST_ASSERT(!amas_by_a_door(run_loc_floor_bottom_left), "A tile away from the airlock counted as by a door.")

/// An automaton has no cell, so it never goes looking for a charger
/datum/unit_test/amas_recharge_needs_cell

/datum/unit_test/amas_recharge_needs_cell/Run()
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/mob/living/carbon/human/miner = create_amas_automaton(run_loc_floor_bottom_left, miner_job)
	allocated += miner
	var/datum/amas_brain/brain = new /datum/amas_brain/mining(miner, run_loc_floor_bottom_left, null, miner_job)
	brain.paused = TRUE
	var/datum/amas_task/recharge/charge = new(brain)
	TEST_ASSERT(!charge.pick_target(), "An automaton miner with no cell went to recharge.")
	qdel(charge)
	qdel(brain)

/// Janitors never stand by: their rounds are their work
/datum/unit_test/amas_janitor_never_dozes

/datum/unit_test/amas_janitor_never_dozes/Run()
	var/datum/amas_brain/janitor/brain_type = /datum/amas_brain/janitor
	TEST_ASSERT(!initial(brain_type.can_doze), "Janitors still go on standby between messes.")
	var/datum/amas_watchdog/cleanliness/watchdog = SSamas.watchdogs[/datum/amas_watchdog/cleanliness]
	TEST_ASSERT_EQUAL(watchdog.unit_chance, 100, "Janitor dispatch still sends humanoids, not cyborgs.")

/// A mining unit fights like a miner: it never runs from a goldworm, kites a goliath while its gun charges, stands up to a basilisk while healthy and gives ground once hurt
/datum/unit_test/amas_miner_fights

/datum/unit_test/amas_miner_fights/Run()
	var/datum/amas_brain/mining/brain = amas_test_mining_unit(run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = brain.body
	var/turf/near = get_step(get_step(run_loc_floor_bottom_left, EAST), EAST)
	var/mob/living/basic/mining/goldgrub/grub = allocate(/mob/living/basic/mining/goldgrub, near)
	var/mob/living/basic/mining/goliath/goliath = allocate(/mob/living/basic/mining/goliath, near)
	var/mob/living/basic/mining/basilisk/basilisk = allocate(/mob/living/basic/mining/basilisk, near)
	TEST_ASSERT(!brain.should_back_off_from(grub, 1, FALSE), "A mining unit backed away from a goldworm, which cannot hurt it.")
	TEST_ASSERT(brain.should_back_off_from(goliath, 1, TRUE), "Firing the accelerator left a miner in melee range of a goliath.")
	TEST_ASSERT(brain.should_back_off_from(goliath, 1, FALSE), "A mining unit stood next to a goliath with its gun still charging.")
	TEST_ASSERT(!brain.should_back_off_from(basilisk, 1, FALSE), "A healthy mining unit backed away from a basilisk.")
	unit.adjust_brute_loss(unit.maxHealth * 0.7)
	TEST_ASSERT(brain.should_back_off_from(basilisk, 1, FALSE), "A badly hurt mining unit stood its ground.")
	TEST_ASSERT(!brain.should_back_off_from(grub, 1, FALSE), "A hurt mining unit backed away from a goldworm.")
	qdel(brain)

/// A mining unit spots a tendril's chest, tows it, and once home drags it to the mining office
/datum/unit_test/amas_miner_tendril_chest

/datum/unit_test/amas_miner_tendril_chest/Run()
	var/datum/amas_brain/mining/brain = amas_test_mining_unit(run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = brain.body
	var/obj/structure/closet/crate/necropolis/tendril/chest = allocate(/obj/structure/closet/crate/necropolis/tendril, get_step(run_loc_floor_bottom_left, EAST))
	var/datum/amas_task/mining_trip/trip = new(brain)
	TEST_ASSERT_EQUAL(trip.find_tendril_chest(), chest, "The mining unit did not spot the tendril's chest next to it.")
	trip.take_chest(unit, chest)
	TEST_ASSERT_EQUAL(unit.pulling, chest, "The mining unit did not take the chest in tow.")
	TEST_ASSERT(chest.amas_claimed, "A towed chest is not marked as taken, so another unit could go for it.")
	qdel(trip)
	var/datum/amas_task/deliver_chest/deliver = new(brain)
	var/list/redemptions = SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/mineral/ore_redemption)
	var/obj/machinery/mineral/ore_redemption/office
	for(var/obj/machinery/mineral/ore_redemption/machine as anything in redemptions)
		if(is_station_level(machine.z))
			office = machine
			break
		TEST_ASSERT(!deliver.needs_job(machine), "An off-station machine counted as the mining office.")
	if(!office)
		var/list/levels = SSmapping.levels_by_trait(ZTRAIT_STATION)
		office = allocate(/obj/machinery/mineral/ore_redemption, locate(1, 1, levels[1]))
	if(office)
		TEST_ASSERT(deliver.needs_job(office), "A mining unit home with a chest in tow did not take it to the mining office.")
		deliver.target = office
		deliver.do_job(unit)
		TEST_ASSERT_NULL(unit.pulling, "The mining unit kept towing the chest after delivering it.")
	qdel(deliver)
	qdel(brain)

/// Getting to the evacuation shuttle may plan a route across the whole station, past the everyday limit
/datum/unit_test/amas_evac_long_route

/datum/unit_test/amas_evac_long_route/Run()
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor = create_amas_automaton(run_loc_floor_bottom_left, janitor_job)
	allocated += janitor
	var/datum/amas_brain/brain = new /datum/amas_brain/janitor(janitor, run_loc_floor_bottom_left, null, janitor_job)
	brain.paused = TRUE
	TEST_ASSERT_EQUAL(brain.path_length_cap(), AMAS_MAX_PATH_LENGTH, "Everyday routes are not held to the usual limit.")
	var/datum/amas_task/board_evac/board = new(brain)
	brain.current_task = board
	TEST_ASSERT(brain.path_length_cap() > AMAS_MAX_PATH_LENGTH, "A unit heading for the evacuation shuttle cannot plan a route across the station.")
	brain.current_task = null
	qdel(board)
	qdel(brain)

/// A mining unit never picks a shuttle console it cannot walk up to, like Delta's, behind the mining office counter
/datum/unit_test/amas_miner_console_behind_counter

/datum/unit_test/amas_miner_console_behind_counter/Run()
	var/datum/amas_brain/mining/brain = amas_test_mining_unit(run_loc_floor_bottom_left)
	var/list/verdicts = list()
	var/workable = 0
	for(var/obj/machinery/computer/shuttle/mining/console as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/computer/shuttle/mining))
		if(console.z != run_loc_floor_bottom_left.z || console.shuttleId != "mining")
			continue
		var/open = brain.can_work_from_open_side(console)
		if(open)
			workable++
		verdicts += "[get_area_name(console, TRUE)] [console.x],[console.y]: [open ? "open" : "shut in"]"
	TEST_NOTICE(src, "Mining consoles: [jointext(verdicts, "; ")]")
	if(length(verdicts))
		TEST_ASSERT(workable > 0, "Every mining shuttle console counts as shut in: [jointext(verdicts, "; ")]")
	// The test room is a small sealed box: a console in it has nowhere to be walked up to from
	var/turf/nook = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/machinery/computer/shuttle/mining/boxed = allocate(/obj/machinery/computer/shuttle/mining, nook)
	TEST_ASSERT(!brain.can_work_from_open_side(boxed), "A console in a small sealed room counted as open to the station.")
	qdel(brain)

/datum/unit_test/amas_miner_rescue

/datum/unit_test/amas_miner_rescue/Run()
	var/datum/amas_brain/mining/miner = amas_test_mining_unit(run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = miner.body
	var/turf/near = get_step(unit, EAST)
	var/mob/living/silicon/robot/fallen = allocate(/mob/living/silicon/robot/model/miner, near)
	SSamas.register_unit(fallen, null)
	var/datum/amas_task/mining_trip/trip = new(miner)
	trip.leg = 2 // TRIP_MINING is local to mining.dm
	TEST_ASSERT(!trip.fetch_miner(), "A working miner was marked for recovery.")
	fallen.death()
	trip.next_rescue_check = 0
	TEST_ASSERT(trip.fetch_miner() && trip.target == fallen, "A recoverable miner was left behind.")
	trip.do_job(unit)
	TEST_ASSERT_EQUAL(unit.pulling, fallen, "Mining borg failed to take its partner in tow.")
	trip.on_end(unit)
	TEST_ASSERT_NULL(unit.pulling, "Interrupted rescue left a miner attached.")
	var/mob/living/basic/raptor/red/beast = allocate(/mob/living/basic/raptor/red, near)
	TEST_ASSERT(!miner.is_prey(beast), "The miner hunts unprovoked raptors.")
	miner.grudges[WEAKREF(beast)] = world.time
	TEST_ASSERT(miner.is_threat(beast), "The miner ignored a raptor that hit it.")
	TEST_ASSERT(miner.should_back_off_from(beast, 1, TRUE), "Miner stayed in beak range while firing.")
	TEST_ASSERT(!trip.fetch_miner(), "The miner went to recover a body during an attack.")
	qdel(trip)
	qdel(miner)

/datum/unit_test/amas_orbit_role

/datum/unit_test/amas_orbit_role/Run()
	var/list/roles = list(
		/mob/living/silicon/robot/model/service = list("#139e38", /datum/id_trim/job/bartender),
		/mob/living/silicon/robot/model/peacekeeper = list("#cd201d", /datum/id_trim/job/security_officer),
		/mob/living/silicon/robot/model/sci = list("#8749ba", /datum/id_trim/job/scientist),
	)
	for(var/model in roles)
		var/mob/living/silicon/robot/unit = allocate(model, run_loc_floor_bottom_left)
		var/datum/amas_brain/patrol_unit/brain = new(unit, run_loc_floor_bottom_left, null)
		brain.paused = TRUE
		var/list/entry = list()
		GLOB.orbit_menu.amas_role_display(entry, brain)
		qdel(brain)
		var/datum/id_trim/trim = roles[model][2]
		TEST_ASSERT_EQUAL(entry["amas_color"], roles[model][1], "Wrong Orbit color for [model].")
		TEST_ASSERT_EQUAL(entry["icon_state"], trim::sechud_icon_state, "Missing Orbit trim for [model].")

/datum/unit_test/maverick_alarm_listener

/datum/unit_test/maverick_alarm_listener/Run()
	var/datum/sound_token/token = allocate(/datum/sound_token, run_loc_floor_bottom_left, 'sound/machines/fire_alarm/fire_alarm1.ogg')
	TEST_ASSERT(!token.add_or_update_listener(null), "A missing alarm listener was accepted.")
	TEST_ASSERT(isnull(token.listeners[null]), "The alarm registered a missing listener.")
