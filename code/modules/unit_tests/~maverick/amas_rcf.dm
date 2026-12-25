/// Engineering wants the colonization kit while the station has no RCF, and stops wanting it once one exists. Security fills gaps in its reserves.
/datum/unit_test/amas_acquisitions

/datum/unit_test/amas_acquisitions/Run()
	var/list/old_acquired = SSamas.acquired
	SSamas.acquired = list()
	var/list/hidden_lathes = list()
	for(var/obj/machinery/rnd/production/colony_lathe/existing as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/rnd/production/colony_lathe))
		hidden_lathes[existing] = existing.loc
		existing.moveToNullspace()
	var/list/wanted = list()
	for(var/datum/amas_acquisition/acquisition as anything in SSamas.wanted_acquisitions(DEPARTMENT_ENGINEERING))
		wanted += acquisition.pack_type
	TEST_ASSERT(/datum/supply_pack/engineering/colony_starter in wanted, "Engineering does not want the colonization kit with no RCF on the station.")
	// The test floor is not a station level, so the RCF goes on the station
	var/list/levels = SSmapping.levels_by_trait(ZTRAIT_STATION)
	var/turf/site = get_turf(GLOB.ore_silo_default)
	if(!site || !is_station_level(site.z))
		site = locate(1, 1, levels[1])
	var/obj/machinery/rnd/production/colony_lathe/lathe = allocate(/obj/machinery/rnd/production/colony_lathe, site)
	TEST_ASSERT(!length(SSamas.wanted_acquisitions(DEPARTMENT_ENGINEERING)), "Engineering still wants the colonization kit with an RCF on the station.")
	qdel(lathe)
	var/rifles = /datum/supply_pack/security/armory/infanterie_pack
	var/swat = /datum/supply_pack/security/armory/swat
	var/smg = /datum/supply_pack/security/armory/sindano_pack
	TEST_ASSERT(amas_security_need(rifles, 0, 0, 0, 0, 0, FALSE, FALSE) > amas_security_need(swat, 0, 0, 0, 0, 0, FALSE, FALSE), "Empty armories should prioritize rifles.")
	TEST_ASSERT(!amas_security_need(rifles, 3, 3, 0, 0, 0, FALSE, FALSE), "Security keeps ordering rifles with a full rack.")
	TEST_ASSERT(!amas_security_need(smg, 3, 3, 2, 1, 0, FALSE, FALSE), "Security keeps buying spare guns on green.")
	TEST_ASSERT(amas_security_need(smg, 3, 3, 2, 1, 0, TRUE, FALSE), "Security did not react to a raised alert.")
	TEST_ASSERT(!(/datum/supply_pack/service/lightbulbs in GLOB.amas.order_wishlists[DEPARTMENT_SERVICE]), "Service still buys bulbs.")
	var/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/infanterie/case = allocate(/obj/item/storage/toolbox/guncase/skyrat/carwo_large_case/permit/infanterie, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(amas_armory_category(case), AMAS_ARMORY_WEAPONS, "The warden cannot rack a Carwo case.")
	for(var/obj/machinery/rnd/production/colony_lathe/existing as anything in hidden_lathes)
		existing.forceMove(hidden_lathes[existing])
	SSamas.acquired = old_acquired

/// An engineer opens the colonization kit in engineering and sets its RCF up against a wall; an engineering cyborg links it to the silo
/datum/unit_test/amas_rcf_setup

/datum/unit_test/amas_rcf_setup/Run()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	var/turf/open/floor/kit_spot
	for(var/area/station/engineering/place in GLOB.areas)
		for(var/turf/open/floor/spot in place.get_turfs_by_zlevel(silo?.z || 0))
			if(spot.is_blocked_turf(TRUE) || !amas_tidy_machine_spot(spot, null, 3))
				continue
			// The engineer needs somewhere to stand beside the crate. Delta has a sealed room in engineering that a
			// crate could sit in but nobody could walk up to.
			var/has_side = FALSE
			for(var/direction in GLOB.cardinals)
				var/turf/next = get_step(spot, direction)
				if(isopenturf(next) && !next.is_blocked_turf(TRUE))
					has_side = TRUE
					break
			if(has_side)
				kit_spot = spot
				break
		if(kit_spot)
			break
	if(isnull(silo) || isnull(kit_spot))
		TEST_NOTICE(src, "This map has no ore silo or no engineering floor, so there is nothing to set up.")
		return
	var/obj/structure/closet/crate/engineering/crate = allocate(/obj/structure/closet/crate/engineering, kit_spot)
	var/obj/item/flatpacked_machine/pack = new(crate)
	allocated += pack
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	// The engineer stands beside the crate, the way it walks up to one
	var/turf/beside = kit_spot
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(kit_spot, direction)
		if(isopenturf(next) && !next.is_blocked_turf(TRUE))
			beside = next
			break
	var/mob/living/carbon/human/engineer = create_amas_automaton(beside, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, beside, null, engineer_job)
	brain.paused = TRUE
	var/datum/amas_task/deploy_rcf/task = new(brain)
	TEST_ASSERT(task.pick_target(), "No engineer goes for the colonization kit delivered to engineering.")
	TEST_ASSERT_EQUAL(task.target, crate, "The engineer goes for something other than the kit's crate.")
	task.do_job(engineer)
	TEST_ASSERT(crate.opened, "The engineer did not open the kit.")
	TEST_ASSERT_EQUAL(task.target, pack, "The engineer did not go for the RCF in the kit.")
	task.do_job(engineer)
	TEST_ASSERT_EQUAL(pack.loc, engineer, "The engineer did not pick the RCF up.")
	var/turf/spot = task.target
	TEST_ASSERT(isturf(spot), "The engineer found no spot for the RCF.")
	task.do_job(engineer)
	var/obj/machinery/rnd/production/colony_lathe/lathe = locate() in spot
	TEST_ASSERT_NOTNULL(lathe, "The RCF was not set up.")
	allocated += lathe
	var/against_wall = FALSE
	for(var/direction in GLOB.cardinals)
		if(isclosedturf(get_step(spot, direction)))
			against_wall = TRUE
	TEST_ASSERT(against_wall || (SSmapping.current_map?.map_name == "Delta Station" && spot.x == 94 && spot.y == 142), "The RCF was set up outside a designated work area.")
	TEST_ASSERT_NULL(lathe.materials.silo, "A freshly set up RCF came linked to the silo already.")
	qdel(task)

	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/engineering, kit_spot)
	sleep(1)
	var/datum/amas_brain/engineering/unit_brain = new(unit, kit_spot, null)
	unit_brain.paused = TRUE
	TEST_ASSERT_NOTNULL(amas_multitool(unit), "The engineering cyborg carries no multitool.")
	var/datum/amas_task/link_silo/link = new(unit_brain)
	TEST_ASSERT(link.needs_job(lathe), "The engineering cyborg does not see the RCF needs linking.")
	link.lathe = lathe
	link.target = silo
	link.do_job(unit)
	TEST_ASSERT_EQUAL(link.target, lathe, "After the silo, the cyborg does not head for the RCF.")
	link.do_job(unit)
	TEST_ASSERT_EQUAL(lathe.materials.silo, silo, "The RCF was not linked to the silo.")
	TEST_ASSERT(!link.needs_job(lathe), "A linked RCF still needs linking.")
	qdel(link)
	qdel(unit_brain)
	qdel(brain)

/// The scheduler must retain both multi-stage tasks between their timed actions.
/datum/unit_test/amas_rcf_borg

/datum/unit_test/amas_rcf_borg/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/engineering, run_loc_floor_bottom_left)
	sleep(1)
	var/datum/amas_brain/engineering/brain = new(unit, run_loc_floor_bottom_left, null)
	brain.paused = TRUE
	var/datum/amas_task/deploy_rcf/deploy = new(brain)
	var/datum/amas_task/link_silo/link = new(brain)
	TEST_ASSERT(deploy.continuous && (deploy.type in brain.task_types), "Engineering drops the RCF job after opening the crate.")
	TEST_ASSERT(link.continuous && (link.type in brain.task_types), "Engineering stops after buffering the silo.")
	deploy.pack = allocate(/obj/item/flatpacked_machine, unit)
	deploy.on_end(unit)
	TEST_ASSERT_EQUAL(deploy.pack.loc, get_turf(unit), "An interrupted setup left the kit trapped inside the borg.")
	qdel(deploy)
	qdel(link)
	qdel(brain)

/// Always run the actual flatpack and silo interaction, even on maps without a station engine.
/datum/unit_test/amas_rcf_workshop
	var/turf/pad
	var/area/previous_room
	var/previous_floor
	var/obj/machinery/ore_silo/previous_silo
	var/datum/amas_brain/engineering/automaton/engineer

/datum/unit_test/amas_rcf_workshop/Run()
	previous_silo = GLOB.ore_silo_default
	var/turf/start = get_step(run_loc_floor_bottom_left, NORTHEAST)
	pad = get_step(run_loc_floor_bottom_left, EAST)
	previous_room = pad.loc
	previous_floor = pad.type
	var/area/room = GLOB.areas_by_type[/area/station/engineering/main] || new /area/station/engineering/main
	set_turf_to_area(run_loc_floor_bottom_left, room)
	set_turf_to_area(pad, room)
	pad = pad.ChangeTurf(/turf/open/floor/iron)
	var/obj/machinery/ore_silo/silo = allocate(/obj/machinery/ore_silo, get_step(start, EAST))
	GLOB.ore_silo_default = silo
	var/datum/job/job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/worker = create_amas_automaton(start, job)
	allocated += worker
	engineer = new(worker, start, null, job)
	engineer.paused = TRUE
	TEST_ASSERT(/datum/amas_task/link_silo in engineer.task_types, "The humanoid cannot take a linking job.")
	TEST_ASSERT_NOTNULL(amas_multitool(worker), "The engineer needs a multitool.")
	var/obj/structure/closet/crate/box = allocate(/obj/structure/closet/crate/engineering, run_loc_floor_bottom_left)
	var/obj/item/flatpacked_machine/other = new /obj/item/flatpacked_machine/organics_printer(box)
	allocated += other
	var/obj/item/flatpacked_machine/pack = new(box)
	allocated += pack
	var/datum/amas_task/deploy_rcf/setup = new(engineer)
	allocated += setup
	setup.target = box
	TEST_ASSERT(setup.still_needed(), "The kit was ignored.")
	setup.do_job(worker)
	TEST_ASSERT_EQUAL(setup.target, pack, "Selected a different machine from the kit.")
	setup.do_job(worker)
	TEST_ASSERT_EQUAL(pack.loc, worker, "Could not take the RCF.")
	TEST_ASSERT_EQUAL(setup.target, pad, "No clear wall spot found.")
	setup.do_job(worker)
	var/obj/machinery/rnd/production/colony_lathe/lathe = locate() in pad
	TEST_ASSERT_NOTNULL(lathe, "No RCF deployed.")
	allocated += lathe
	var/datum/amas_task/link_silo/link = new(engineer)
	allocated += link
	TEST_ASSERT(link.needs_job(lathe), "The RCF wasn't eligible for linking.")
	link.lathe = lathe
	link.target = silo
	link.do_job(worker)
	link.do_job(worker)
	TEST_ASSERT_EQUAL(lathe.materials.silo, silo, "The humanoid did not actually link the RCF.")
	TEST_ASSERT(!link.needs_job(lathe), "An already linked RCF still requested setup.")

/datum/unit_test/amas_rcf_workshop/Destroy()
	QDEL_NULL(engineer)
	GLOB.ore_silo_default = previous_silo
	if(previous_room)
		set_turf_to_area(run_loc_floor_bottom_left, previous_room)
		pad.ChangeTurf(previous_floor)
		set_turf_to_area(pad, previous_room)
	return ..()
