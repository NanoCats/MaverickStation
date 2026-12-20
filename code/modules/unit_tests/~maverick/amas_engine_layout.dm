/// A start_engine task the test drives by hand: every emitter may go on, and switching one on needs no power
/datum/amas_task/start_engine/zz_test_driver

/datum/amas_task/start_engine/zz_test_driver/may_add_emitter(firing)
	return TRUE

/**
 * Snapshot 27: two engineers set Delta's supermatter up and left its emitter room full of reflectors no beam used,
 * and emitters aimed at nothing. This sets the engine up on the real map, with two engineers taking turns and the
 * power out for the first part of the shift, and checks that everything they moved ends up feeding the crystal.
 */
/datum/unit_test/amas_engine_layout_delta
	var/list/workers = list()

/datum/unit_test/amas_engine_layout_delta/Run()
	var/obj/machinery/engine_choice/beacon = locate() in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice)
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(isnull(crystal) && beacon)
		beacon.do_deploy(get_turf(beacon), "Supermatter Crystal")
		crystal = GLOB.main_supermatter_engine
	if(isnull(crystal))
		TEST_NOTICE(src, "This map has no supermatter, so there is no layout to check.")
		return
	GLOB.amas.engine_waits_for_solars = FALSE
	SSamas.forget_engine_plan()
	// The silo holds diamonds and iron, so the engineers can build the box reflectors the plan wants
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(silo)
		silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 8, SSmaterials.get_material(/datum/material/diamond))
		silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 100, SSmaterials.get_material(/datum/material/iron))
	var/area/chamber = get_area(crystal)
	var/datum/amas_emitter_room/room = amas_emitter_room(chamber)
	TEST_NOTICE(src, "Emitter room: [room?.describe()]")

	// Where everything stood before anyone touched it
	var/list/start_spots = list()
	for(var/obj/structure/reflector/reflector in range(AMAS_ENGINE_RANGE, crystal))
		start_spots[reflector] = list(get_turf(reflector), reflector.rotation_angle)
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(emitter.z == crystal.z && get_dist(emitter, crystal) <= AMAS_ENGINE_RANGE)
			start_spots[emitter] = list(get_turf(emitter), emitter.dir)

	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/list/datum/amas_task/start_engine/zz_test_driver/drivers = list()
	for(var/i in 1 to 2)
		var/turf/stand = get_step(get_turf(crystal), NORTH)
		var/mob/living/carbon/human/engineer = create_amas_automaton(stand, engineer_job)
		allocated += engineer
		workers += engineer
		new /obj/item/stack/cable_coil(engineer, 30)
		var/datum/amas_brain/engineering/automaton/brain = new(engineer, stand, null, engineer_job)
		brain.paused = TRUE
		var/datum/amas_task/start_engine/zz_test_driver/driver = new(brain)
		driver.crystal = crystal
		drivers += driver

	// One engineer works the engine at a time, as the claim on the crystal makes it. Every so often the one on it is
	// pulled away mid-job and the other picks the task up fresh, the way a real shift breaks the work up.
	// The shift starts with the engine's power out, the way Delta often does before anyone charges the SMES. After a
	// while it comes on. Whoever is pulled off the job drops what it was dragging wherever it got to.
	SSamas.engine_power_cut_for_test = TRUE
	var/list/walkway = amas_engine_walkway(crystal)
	var/list/drop_spots = list()
	for(var/turf/spot as anything in walkway)
		drop_spots += spot
	var/idle_rounds = 0
	var/list/steps_seen = list()
	var/active = 1
	for(var/round in 1 to 600)
		// The whole shift passes in this loop, so the lathe wait between prints passes with it
		SSamas.engine_print_at = 0
		if(round == 120)
			SSamas.engine_power_cut_for_test = FALSE
			idle_rounds = 0
		if(!(round % 15))
			var/datum/amas_task/start_engine/zz_test_driver/leaving = drivers[active]
			var/mob/living/leaver = leaving.brain.body
			var/atom/movable/dragged = leaver.pulling
			if(dragged && length(drop_spots))
				leaver.stop_pulling()
				for(var/offset in 0 to length(drop_spots) - 1)
					var/turf/spot = drop_spots[((round + offset * 7) % length(drop_spots)) + 1]
					if(!spot.is_blocked_turf(exclude_mobs = TRUE, source_atom = dragged))
						dragged.forceMove(spot)
						break
			leaving.on_end(leaver)
			// The loop runs within one tick, so let the time a handover stands for pass for anything left lying about
			SSamas.engine_test_pass_time(AMAS_ENGINE_HAUL_GRACE)
			var/datum/amas_brain/next_brain = drivers[3 - active].brain
			var/datum/amas_task/start_engine/zz_test_driver/fresh = new(next_brain)
			fresh.crystal = crystal
			drivers[3 - active] = fresh
			active = 3 - active
		var/datum/amas_task/start_engine/zz_test_driver/driver = drivers[active]
		var/mob/living/worker = driver.brain.body
		var/step = driver.plan_step()
		if(isnull(step) || QDELETED(driver.target))
			idle_rounds++
			if(idle_rounds >= 30 && !SSamas.engine_power_cut_for_test)
				break
			continue
		idle_rounds = 0
		steps_seen["[step]"]++
		if(length(steps_seen) < 40 && steps_seen["[step]"] <= 3)
			steps_seen += "[round]:[step]@[driver.target.x],[driver.target.y]"
		stand_next_to(worker, driver.target)
		if(step == "start")
			var/obj/machinery/power/emitter/emitter = driver.target
			emitter.active = TRUE
			emitter.powered = TRUE
			continue
		driver.do_job(worker)

	SSamas.engine_power_cut_for_test = FALSE
	// What it came to
	var/list/aimed = amas_aimed_emitters(crystal)
	var/list/used = list()
	amas_beam_tiles(aimed, crystal, used)
	var/list/stray_reflectors = list()
	for(var/obj/structure/reflector/reflector in range(AMAS_ENGINE_RANGE, crystal))
		var/list/before = start_spots[reflector]
		var/moved = isnull(before) || before[1] != get_turf(reflector) || before[2] != reflector.rotation_angle
		// A box set in its plan slot waits there for the emitters that will feed it, beam or not
		var/datum/amas_engine_slot/planned = SSamas.engine_plan?.slot_at(get_turf(reflector))
		if(planned?.kind == AMAS_ENGINE_SLOT_BOX && planned.built())
			continue
		if(moved && !used[reflector] && !(SSamas.engine_plan && (get_turf(reflector) in SSamas.engine_plan.storage)))
			var/turf/spot = get_turf(reflector)
			stray_reflectors += "[spot.x],[spot.y] at [reflector.rotation_angle]"
	var/list/stray_emitters = list()
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		var/list/before = start_spots[emitter]
		if(isnull(before) || (before[1] == get_turf(emitter) && before[2] == emitter.dir))
			continue
		if(!(emitter in aimed) && !(SSamas.engine_plan && (get_turf(emitter) in SSamas.engine_plan.storage)))
			var/turf/spot = get_turf(emitter)
			stray_emitters += "[spot.x],[spot.y] facing [dir2text(emitter.dir)]"
	var/list/aimed_where = list()
	for(var/obj/machinery/power/emitter/emitter as anything in aimed)
		aimed_where += "[emitter.x],[emitter.y] facing [dir2text(emitter.dir)]"
	TEST_NOTICE(src, "Crystal at [crystal.x],[crystal.y]. Aimed: [jointext(aimed_where, "; ")]. Layout notes: [jointext(SSamas.engine_layout, " | ")]")
	var/list/step_text = list()
	for(var/key in steps_seen)
		step_text += isnull(steps_seen[key]) ? key : "[key]=[steps_seen[key]]"
	TEST_ASSERT(length(aimed) >= 2, "The engineers got fewer than two emitters onto the crystal: [jointext(aimed_where, "; ")]. Room: [room?.describe()]. Crystal [crystal.x],[crystal.y]. Steps: [jointext(step_text, ", ")]. Layout: [jointext(SSamas.engine_layout, " | ")]. Stray reflectors: [jointext(stray_reflectors, "; ")]. Stray emitters: [jointext(stray_emitters, "; ")]")
	var/datum/amas_task/start_engine/zz_test_driver/last_driver = drivers[active]
	var/last_step = last_driver.plan_step()
	var/list/slot_report = list()
	var/list/report_spots = list()
	if(SSamas.engine_plan)
		for(var/datum/amas_engine_slot/slot as anything in SSamas.engine_plan.slots)
			report_spots[slot.spot] = slot
		for(var/datum/amas_engine_slot/slot as anything in SSamas.engine_plan.slots)
			if(slot.kind != AMAS_ENGINE_SLOT_BOX)
				continue
			var/obj/structure/reflector/box/there = locate() in slot.spot
			slot_report += "[slot.spot.x],[slot.spot.y]: built [slot.built()], chain [slot.chain_ready()], box [there ? "anchored [there.anchored] angle [there.rotation_angle] rotates [there.can_rotate] admin [there.admin]" : "none"]"
	var/obj/structure/reflector/box/found_box = last_driver.find_plan_box(report_spots)
	TEST_NOTICE(src, "Box slots: [jointext(slot_report, " | ")]. Box it would fetch: [found_box ? "[found_box.x],[found_box.y]" : "none"]. Print wait left: [SSamas.engine_print_at - world.time]. Boxes on: [SSamas.engine_build_boxes]")
	TEST_NOTICE(src, "Plan before checks: [SSamas.engine_plan?.describe()]. [jointext(SSamas.engine_plan?.notes, " | ")]. Steps: [jointext(step_text, ", ")]. Next step now: [last_step] at [last_driver.target ? "[last_driver.target.x],[last_driver.target.y]" : "nothing"]. Silo diamonds: [GLOB.ore_silo_default?.materials.get_material_amount(SSmaterials.get_material(/datum/material/diamond))]")
	TEST_ASSERT(!length(stray_reflectors), "The engineers moved or turned reflectors that no beam on the crystal uses: [jointext(stray_reflectors, "; ")].")
	TEST_ASSERT(!length(stray_emitters), "The engineers moved emitters that are not aimed at the crystal: [jointext(stray_emitters, "; ")].")

	// The plan they built to: every box in place and turned, an emitter in a slot for each emitter there was, and every
	// spare reflector stacked against a wall
	var/datum/amas_engine_plan/plan = SSamas.engine_plan
	TEST_ASSERT_NOTNULL(plan, "The engineers set the engine up without a plan for the emitter room.")
	var/list/room_now = list()
	for(var/atom/movable/thing in range(AMAS_ENGINE_RANGE, crystal))
		if(istype(thing, /obj/structure/reflector) || istype(thing, /obj/machinery/power/emitter))
			var/obj/structure/reflector/as_reflector = thing
			var/angle = istype(as_reflector) ? "[as_reflector.rotation_angle]" : dir2text(thing.dir)
			room_now += "[thing.type] [thing.x],[thing.y] [angle][thing.anchored ? " bolted" : ""]"
	var/list/storage_where = list()
	for(var/turf/spot as anything in plan.storage)
		storage_where += "[spot.x],[spot.y]"
	TEST_NOTICE(src, "Plan: [plan.describe()]. [jointext(plan.notes, " | ")]. Storage: [jointext(storage_where, " ")]. Room now: [jointext(room_now, "; ")]")
	var/list/unbuilt = list()
	for(var/datum/amas_engine_slot/slot as anything in plan.slots)
		if(slot.kind == AMAS_ENGINE_SLOT_BOX && !slot.built())
			unbuilt += "[slot.spot.x],[slot.spot.y]"
	TEST_ASSERT(!length(unbuilt), "Box reflectors in the plan were never set down: [jointext(unbuilt, "; ")]. Steps: [jointext(step_text, ", ")]")
	var/emitters_there = 0
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(emitter.z == crystal.z && get_dist(emitter, crystal) <= AMAS_ENGINE_RANGE && amas_in_engine(emitter))
			emitters_there++
	TEST_ASSERT(plan.emitters_built() >= min(plan.emitter_slots, emitters_there), "Only [plan.emitters_built()] of [plan.emitter_slots] emitter slots were filled, with [emitters_there] emitters in the engine.")
	TEST_ASSERT_EQUAL(length(aimed), plan.emitters_built(), "Not every emitter in the plan reaches the crystal.")
	var/list/loose = list()
	for(var/obj/structure/reflector/reflector in range(AMAS_ENGINE_RANGE, crystal))
		var/turf/spot = get_turf(reflector)
		if(amas_in_emitter_room(spot, chamber) && !reflector.admin && !plan.slot_at(spot) && !(spot in plan.storage))
			loose += "[spot.x],[spot.y]"
	TEST_ASSERT(!length(loose), "Spare reflectors were left lying about the emitter room: [jointext(loose, "; ")]. Storage tiles: [length(plan.storage)].")

/// Puts a worker on a free tile next to a target, and whatever it drags next to it
/datum/unit_test/amas_engine_layout_delta/proc/stand_next_to(mob/living/worker, atom/target)
	var/turf/target_turf = get_turf(target)
	var/atom/movable/dragged = worker.pulling
	for(var/direction in GLOB.alldirs)
		var/turf/spot = get_step(target_turf, direction)
		if(isnull(spot) || spot.density || spot.is_blocked_turf(exclude_mobs = TRUE, source_atom = dragged))
			continue
		worker.forceMove(spot)
		if(dragged)
			for(var/turn_dir in GLOB.alldirs)
				var/turf/behind = get_step(spot, turn_dir)
				if(behind && behind != target_turf && !behind.density && !behind.is_blocked_turf(exclude_mobs = TRUE, source_atom = dragged))
					dragged.forceMove(behind)
					worker.start_pulling(dragged)
					break
		return
	worker.forceMove(target_turf)

/datum/unit_test/amas_engine_layout_delta/Destroy()
	workers = null
	return ..()

/// With a slot in the emitter room plan still empty and no emitter to fill it, an engineer prints one once the station has it researched, and the silo pays
/datum/unit_test/amas_engine_prints_emitter

/datum/unit_test/amas_engine_prints_emitter/Run()
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	var/obj/machinery/engine_choice/beacon = locate() in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice)
	if(isnull(crystal) && beacon)
		beacon.do_deploy(get_turf(beacon), "Supermatter Crystal")
		crystal = GLOB.main_supermatter_engine
	if(isnull(silo) || isnull(crystal))
		TEST_NOTICE(src, "This map has no ore silo or no supermatter, so there is nothing to test.")
		return
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/engineer = create_amas_automaton(run_loc_floor_bottom_left, engineer_job)
	allocated += engineer
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, run_loc_floor_bottom_left, null, engineer_job)
	brain.paused = TRUE
	var/datum/amas_task/start_engine/zz_test_driver/driver = new(brain)
	driver.crystal = crystal
	var/datum/techweb/web = locate(/datum/techweb/science) in SSresearch.techwebs
	var/had_design = web.researched_designs[/datum/design/board/emitter]
	web.researched_designs -= /datum/design/board/emitter
	SSamas.engine_print_at = 0
	TEST_ASSERT_NULL(driver.emitter_lathe(), "An engineer went to print an emitter the station has not researched.")
	web.add_design(/datum/design/board/emitter)
	var/datum/material/iron = SSmaterials.get_material(/datum/material/iron)
	var/datum/material/glass = SSmaterials.get_material(/datum/material/glass)
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 10, iron)
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 10, glass)
	var/obj/machinery/rnd/production/lathe = driver.emitter_lathe()
	TEST_ASSERT_NOTNULL(lathe, "With the emitter researched and the silo stocked, no engineer would print one.")
	var/iron_before = silo.materials.get_material_amount(iron)
	driver.print_emitter(engineer, lathe)
	var/obj/machinery/power/emitter/printed
	for(var/obj/machinery/power/emitter/emitter as anything in SSamas.engine_printed)
		printed = emitter
	TEST_ASSERT_NOTNULL(printed, "Printing made no emitter.")
	TEST_ASSERT(silo.materials.get_material_amount(iron) < iron_before, "The silo paid nothing for the printed emitter.")
	TEST_ASSERT_EQUAL(driver.find_plan_emitter(list()), printed, "The engineer does not go and fetch the emitter it printed.")
	TEST_ASSERT_NULL(driver.emitter_lathe(), "The engineer would print another emitter straight away.")
	SSamas.engine_printed -= printed
	qdel(printed)
	if(!had_design)
		web.researched_designs -= /datum/design/board/emitter
	qdel(driver)
	qdel(brain)
