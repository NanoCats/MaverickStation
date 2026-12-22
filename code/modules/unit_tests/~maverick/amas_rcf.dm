/// Engineering wants the colonization kit while the station has no RCF, and stops wanting it once one exists. Security puts heavier guns by.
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
	var/list/security_wants = list()
	for(var/datum/amas_acquisition/acquisition as anything in SSamas.wanted_acquisitions(DEPARTMENT_SECURITY))
		security_wants += acquisition.pack_type
	TEST_ASSERT(/datum/supply_pack/security/armory/battle_rifle in security_wants, "Security does not put battle rifles by.")
	SSamas.acquired[/datum/supply_pack/security/armory/battle_rifle] = TRUE
	security_wants.Cut()
	for(var/datum/amas_acquisition/acquisition as anything in SSamas.wanted_acquisitions(DEPARTMENT_SECURITY))
		security_wants += acquisition.pack_type
	TEST_ASSERT(!(/datum/supply_pack/security/armory/battle_rifle in security_wants), "Security would buy battle rifles twice in one shift.")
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
			if(!spot.is_blocked_turf(TRUE) && amas_tidy_machine_spot(spot, null, 3))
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
	TEST_ASSERT(against_wall, "The RCF was set up in the middle of the floor.")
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
