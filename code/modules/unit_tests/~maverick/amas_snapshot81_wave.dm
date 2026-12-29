/**
 * The second wave of Aeri's snapshot 81 notes: MULE drop spots, flat-packed machines for engineering and the legion.
 */
/datum/unit_test/amas_snap81_wave
	abstract_type = /datum/unit_test/amas_snap81_wave

/datum/unit_test/amas_snap81_wave/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// Snapshot 81: engineering crates on Delta went to the tech storage door, the nearest engineering door to the bay.
/datum/unit_test/amas_snap81_wave/mule_room_door

/datum/unit_test/amas_snap81_wave/mule_room_door/Run()
	var/area/test_area = get_area(tile(0, 0))
	var/area/hall = GLOB.areas_by_type[/area/station/hallway/primary/central] || new /area/station/hallway/primary/central
	var/area/tech = GLOB.areas_by_type[/area/station/engineering/storage/tech] || new /area/station/engineering/storage/tech
	var/area/lobby = GLOB.areas_by_type[/area/station/engineering/lobby] || new /area/station/engineering/lobby
	var/list/changed = list()
	for(var/dx in 0 to 4)
		var/turf/spot = tile(dx, 0)
		spot.change_area(test_area, hall)
		changed[spot] = hall
	var/turf/tech_door_spot = tile(1, 1)
	var/turf/lobby_door_spot = tile(3, 1)
	tech_door_spot.change_area(test_area, tech)
	changed[tech_door_spot] = tech
	lobby_door_spot.change_area(test_area, lobby)
	changed[lobby_door_spot] = lobby
	allocate(/obj/machinery/door/airlock, tech_door_spot)
	allocate(/obj/machinery/door/airlock, lobby_door_spot)
	var/mob/living/basic/bot/mulebot/custom/mule = allocate(/mob/living/basic/bot/mulebot/custom, tile(0, 0))
	var/turf/drop = mule_custom_door_drop(mule, list(/area/station/engineering/main, /area/station/engineering/lobby))
	for(var/turf/spot as anything in changed)
		spot.change_area(changed[spot], test_area)
	TEST_ASSERT_EQUAL(drop, tile(3, 0), "The MULE was sent to a door other than the engineering lobby's, though the lobby had one.")

/// Snapshot 81: engineering never set up the flatpacker that sat in its flatpack.
/datum/unit_test/amas_snap81_wave/flatpack_deploys

/datum/unit_test/amas_snap81_wave/flatpack_deploys/Run()
	var/obj/item/flatpack/pack = allocate(/obj/item/flatpack, tile(2, 2), new /obj/item/circuitboard/machine/flatpacker)
	TEST_ASSERT(pack in SSamas.flatpacks, "A new flatpack was not on the list of flatpacks.")
	TEST_ASSERT_EQUAL(amas_flatpack_machine(pack), /obj/machinery/flatpacker, "The flatpack did not say it holds a flatpacker.")
	var/obj/machinery/machine = amas_deploy_flatpack(pack, null)
	TEST_ASSERT(istype(machine, /obj/machinery/flatpacker), "Deploying the flatpack did not make a flatpacker.")
	TEST_ASSERT(QDELETED(pack), "The flatpack was still there after it deployed.")
	allocated += machine

/// Snapshot 81: mining cyborgs shot at a legion's skulls while the legion made more.
/datum/unit_test/amas_snap81_wave/legion_first

/datum/unit_test/amas_snap81_wave/legion_first/Run()
	var/mob/living/carbon/human/watcher = allocate(/mob/living/carbon/human/consistent, tile(0, 1))
	TEST_ASSERT(!amas_legion_in_sight(watcher), "A legion counted as in sight with none there.")
	allocate(/mob/living/basic/mining/legion, tile(4, 1))
	TEST_ASSERT(amas_legion_in_sight(watcher), "A legion in plain sight did not count as in sight.")

/// A lazy template loads whole: every floor of the wizard den and the nuke ops base has air, so whoever the event puts there can breathe
/datum/unit_test/lazy_template_air

/datum/unit_test/lazy_template_air/Run()
	for(var/key in list(LAZY_TEMPLATE_KEY_WIZARDDEN, LAZY_TEMPLATE_KEY_NUKIEBASE))
		var/datum/turf_reservation/reservation = SSmapping.lazy_load_template(key)
		TEST_ASSERT_NOTNULL(reservation, "[key] did not load.")
		var/uninitialized = 0
		var/airless = 0
		for(var/turf/open/floor in reservation.reserved_turfs)
			if(!(floor.flags_1 & INITIALIZED_1))
				uninitialized++
			if(!floor.blocks_air && isnull(floor.air))
				airless++
		TEST_ASSERT_EQUAL(uninitialized, 0, "[key] left floors uninitialized.")
		TEST_ASSERT_EQUAL(airless, 0, "[key] left floors without air.")
	// Breathing in the den must not runtime
	TEST_ASSERT(length(GLOB.wizardstart), "The wizard den loaded without a wizard start.")
	allocate(/mob/living/carbon/human/pve_wizard, get_turf(pick(GLOB.wizardstart)))
	sleep(5 SECONDS)
