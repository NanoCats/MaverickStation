/**
 * Snapshot 30 review: an engineer starting Delta's supermatter from cold, with a given number of diamonds in the
 * silo. Time passes the way the work takes it: each step costs its work time, and the lathe's wait between prints
 * counts down with it, so the round the first emitter goes on is a fair measure of how long the start takes. Walking
 * is not counted. Everything in the emitter room is put back where it was afterwards, for the tests after this one.
 */
/datum/amas_engine_trial
	var/datum/unit_test/test
	var/obj/machinery/power/supermatter_crystal/crystal
	var/mob/living/carbon/human/engineer
	var/datum/amas_task/start_engine/zz_test_driver/driver
	/// Every reflector and emitter in the engine, and how it stood: list(type, turf, dir or angle, anchored, welded)
	var/list/snapshot = list()
	/// The round the first emitter went on, or 0
	var/first_start_round = 0
	/// Work time, in deciseconds, until the first emitter went on
	var/first_start_time = 0
	/// Work time so far, in deciseconds
	var/elapsed = 0
	/// Prints, in order: "round:what"
	var/list/prints = list()
	var/prints_before_start = 0
	var/boxes_printed = 0
	/// The first few steps, for the notice
	var/list/steps_seen = list()

/datum/amas_engine_trial/New(datum/unit_test/test)
	src.test = test
	var/obj/machinery/engine_choice/beacon = locate() in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice)
	crystal = GLOB.main_supermatter_engine
	if(isnull(crystal) && beacon)
		beacon.do_deploy(get_turf(beacon), "Supermatter Crystal")
		crystal = GLOB.main_supermatter_engine
	if(isnull(crystal))
		return
	for(var/obj/structure/reflector/reflector in range(AMAS_ENGINE_RANGE, crystal))
		snapshot[reflector] = list(reflector.type, get_turf(reflector), reflector.rotation_angle, reflector.anchored, FALSE)
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(emitter.z == crystal.z && get_dist(emitter, crystal) <= AMAS_ENGINE_RANGE)
			snapshot[emitter] = list(emitter.type, get_turf(emitter), emitter.dir, emitter.anchored, emitter.welded)
	reset_state()
	GLOB.amas.engine_waits_for_solars = FALSE
	var/datum/job/engineer_job = SSjob.get_job_type(/datum/job/station_engineer)
	var/turf/stand = get_step(get_turf(crystal), NORTH)
	engineer = create_amas_automaton(stand, engineer_job)
	new /obj/item/stack/cable_coil(engineer, 30)
	var/datum/amas_brain/engineering/automaton/brain = new(engineer, stand, null, engineer_job)
	brain.paused = TRUE
	driver = new(brain)
	driver.crystal = crystal

/datum/amas_engine_trial/Destroy()
	restore()
	if(driver)
		var/datum/amas_brain/brain = driver.brain
		QDEL_NULL(driver)
		qdel(brain)
	QDEL_NULL(engineer)
	test = null
	crystal = null
	return ..()

/// What the engineers keep about the engine, cleared for a fresh start
/datum/amas_engine_trial/proc/reset_state()
	SSamas.forget_engine_plan()
	SSamas.engine_printed.Cut()
	SSamas.engine_placed.Cut()
	SSamas.engine_fetched.Cut()
	SSamas.engine_print_at = 0
	SSamas.engine_ramped_at = 0
	SSamas.engine_plan_checked_at = 0

/// Sets the silo to exactly this many diamonds, with plenty of iron and glass
/datum/amas_engine_trial/proc/set_diamonds(count)
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	if(isnull(silo))
		return
	var/datum/material/diamond = SSmaterials.get_material(/datum/material/diamond)
	var/have = silo.materials.get_material_amount(diamond)
	if(have)
		silo.materials.use_amount_mat(have, diamond)
	add_diamonds(count)
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 200, SSmaterials.get_material(/datum/material/iron))
	silo.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * 100, SSmaterials.get_material(/datum/material/glass))

/// A miner's delivery
/datum/amas_engine_trial/proc/add_diamonds(count)
	if(count > 0)
		GLOB.ore_silo_default?.materials.insert_amount_mat(SHEET_MATERIAL_AMOUNT * count, SSmaterials.get_material(/datum/material/diamond))

/// Lets this much work time pass for everything that counts down
/datum/amas_engine_trial/proc/pass_time(amount)
	elapsed += amount
	SSamas.engine_print_at -= amount
	SSamas.engine_ramped_at -= amount
	SSamas.engine_plan_checked_at -= amount
	SSamas.engine_test_pass_time(amount)

/// Works the engine for up to this many rounds. With normal_waits off, the lathe never makes anyone wait.
/datum/amas_engine_trial/proc/work(rounds, normal_waits = TRUE)
	var/idle = 0
	for(var/round in 1 to rounds)
		if(!normal_waits)
			SSamas.engine_print_at = 0
		var/step = driver.plan_step()
		if(isnull(step) || QDELETED(driver.target))
			pass_time(AMAS_ENGINE_STEP_TIME)
			// Waiting on the lathe is still work in progress, so only a wait with nothing left to wait on ends it
			if(SSamas.engine_print_at <= world.time && SSamas.engine_plan_checked_at + AMAS_ENGINE_REPLAN_WAIT <= world.time)
				idle++
				if(idle >= 20)
					return
			continue
		idle = 0
		if(length(steps_seen) < 40)
			steps_seen += "[round]:[step]"
		stand_next_to(driver.target)
		var/spent = step == "wire" ? AMAS_ENGINE_WIRE_TIME : AMAS_ENGINE_STEP_TIME
		if(step == "start")
			var/obj/machinery/power/emitter/emitter = driver.target
			emitter.active = TRUE
			emitter.powered = TRUE
			SSamas.engine_ramped_at = world.time
			if(!first_start_round)
				first_start_round = round
				first_start_time = elapsed + spent
			pass_time(spent)
			continue
		if(step == "print box" || step == "print emitter")
			prints += "[round]:[step]"
			if(!first_start_round)
				prints_before_start++
			if(step == "print box")
				boxes_printed++
		driver.do_job(engineer)
		pass_time(spent)

/// How many emitters fire at the crystal
/datum/amas_engine_trial/proc/firing()
	. = 0
	for(var/obj/machinery/power/emitter/emitter as anything in amas_aimed_emitters(crystal))
		if(emitter.active)
			.++

/// One line on how the trial went
/datum/amas_engine_trial/proc/report()
	var/list/entries = list()
	var/list/firing_spots = amas_engine_firing_spots(crystal)
	for(var/turf/spot as anything in firing_spots)
		var/list/on_it = list()
		for(var/atom/movable/thing in spot)
			on_it += "[thing.type]"
		entries += "[spot.x],[spot.y] [dir2text(firing_spots[spot])] ([jointext(on_it, ",")])"
	var/list/walks = list()
	var/area/chamber = get_area(crystal)
	var/datum/amas_emitter_room/room = amas_emitter_room(chamber)
	for(var/direction in GLOB.cardinals)
		var/turf/check = get_turf(crystal)
		for(var/i in 1 to AMAS_ENGINE_FIRING_RANGE)
			check = get_step(check, direction)
			if(isnull(check) || !amas_in_engine(check))
				walks += "[dir2text(direction)]: out of engine at [i]"
				break
			if(get_area(check) != chamber)
				var/list/on_it = list()
				for(var/atom/movable/thing in check)
					if(thing.density)
						on_it += "[thing.type]"
				walks += "[dir2text(direction)]: [check.x],[check.y] clear [amas_emitter_spot_clear(check)] allowed [room?.allows(check)] dense [jointext(on_it, ",")]"
				break
			if(!amas_beam_passes(check))
				walks += "[dir2text(direction)]: beam stops at [check.x],[check.y]"
				break
	return "walks [jointext(walks, " | ")], room [room?.describe()], skipped [SSamas.engine_plan_skipped], entries [jointext(entries, "; ")], damage [crystal.damage], may start [SSamas.engine_may_start(crystal)]; first emitter on at round [first_start_round], after [DisplayTimeText(first_start_time)] of work. Prints: [jointext(prints, ", ")] ([prints_before_start] before the start). Plan: [SSamas.engine_plan?.describe()], box budget [SSamas.engine_plan?.box_budget]. Aimed: [length(amas_aimed_emitters(crystal))], firing [firing()]. Steps: [jointext(steps_seen, ", ")]"

/datum/amas_engine_trial/proc/stand_next_to(atom/target)
	var/turf/target_turf = get_turf(target)
	var/atom/movable/dragged = engineer.pulling
	for(var/direction in GLOB.alldirs)
		var/turf/spot = get_step(target_turf, direction)
		if(isnull(spot) || spot.density || spot.is_blocked_turf(exclude_mobs = TRUE, source_atom = dragged))
			continue
		engineer.forceMove(spot)
		if(dragged)
			for(var/turn_dir in GLOB.alldirs)
				var/turf/behind = get_step(spot, turn_dir)
				if(behind && behind != target_turf && !behind.density && !behind.is_blocked_turf(exclude_mobs = TRUE, source_atom = dragged))
					dragged.forceMove(behind)
					engineer.start_pulling(dragged)
					break
		return
	engineer.forceMove(target_turf)

/// Puts every reflector and emitter back as it stood, takes away what was printed, and rebuilds what was taken apart
/datum/amas_engine_trial/proc/restore()
	if(isnull(crystal))
		return
	engineer?.stop_pulling()
	for(var/obj/structure/reflector/reflector in range(AMAS_ENGINE_RANGE, crystal))
		if(!snapshot[reflector])
			qdel(reflector)
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(emitter.z == crystal.z && get_dist(emitter, crystal) <= AMAS_ENGINE_RANGE && !snapshot[emitter])
			qdel(emitter)
	for(var/atom/movable/printed as anything in SSamas.engine_printed)
		if(!snapshot[printed])
			qdel(printed)
	for(var/atom/movable/thing as anything in snapshot)
		var/list/record = snapshot[thing]
		if(QDELETED(thing))
			var/path = record[1]
			thing = new path(record[2])
		thing.forceMove(record[2])
		thing.set_anchored(record[4])
		if(istype(thing, /obj/structure/reflector))
			var/obj/structure/reflector/reflector = thing
			reflector.set_angle(record[3])
		else
			var/obj/machinery/power/emitter/emitter = thing
			emitter.active = FALSE
			emitter.setDir(record[3])
			emitter.welded = record[5]
	snapshot.Cut()
	reset_state()

/// No diamonds at all: the plan uses no boxes it cannot pay for, the first emitter goes on, and nothing is printed for the expansion
/datum/unit_test/amas_cold_start_no_diamonds

/datum/unit_test/amas_cold_start_no_diamonds/Run()
	var/datum/amas_engine_trial/trial = new(src)
	if(isnull(trial.crystal))
		TEST_NOTICE(src, "This map has no supermatter.")
		qdel(trial)
		return
	trial.set_diamonds(0)
	trial.work(400)
	TEST_NOTICE(src, "No diamonds: [trial.report()]")
	TEST_ASSERT(trial.first_start_round, "With no diamonds, no emitter ever went on. [trial.report()]")
	TEST_ASSERT_EQUAL(trial.boxes_printed, 0, "Box reflectors were printed with no diamonds in the silo.")
	TEST_ASSERT_EQUAL(trial.prints_before_start, 0, "Something was printed before the first emitter went on, with emitters already in the engine. [trial.report()]")
	qdel(trial)

/// One diamond: at most one box, and the engine starts before anything is printed for the expansion
/datum/unit_test/amas_cold_start_one_diamond

/datum/unit_test/amas_cold_start_one_diamond/Run()
	var/datum/amas_engine_trial/trial = new(src)
	if(isnull(trial.crystal))
		TEST_NOTICE(src, "This map has no supermatter.")
		qdel(trial)
		return
	trial.set_diamonds(1)
	trial.work(400)
	TEST_NOTICE(src, "One diamond: [trial.report()]")
	TEST_ASSERT(trial.first_start_round, "With one diamond, no emitter ever went on. [trial.report()]")
	TEST_ASSERT(trial.boxes_printed <= 1, "More box reflectors were printed than one diamond pays for. [trial.report()]")
	TEST_ASSERT(trial.prints_before_start <= 1, "More than the box at the chamber was printed before the first emitter went on. [trial.report()]")
	qdel(trial)

/// Plenty of diamonds, with the lathe's normal wait between prints: the engine starts after one print at most, then the room grows to the full plan
/datum/unit_test/amas_cold_start_abundant

/datum/unit_test/amas_cold_start_abundant/Run()
	var/datum/amas_engine_trial/trial = new(src)
	if(isnull(trial.crystal))
		TEST_NOTICE(src, "This map has no supermatter.")
		qdel(trial)
		return
	trial.set_diamonds(8)
	trial.work(400)
	TEST_NOTICE(src, "Eight diamonds, normal waits: [trial.report()]")
	TEST_ASSERT(trial.first_start_round, "With diamonds to spare, no emitter ever went on. [trial.report()]")
	TEST_ASSERT(trial.prints_before_start <= 1, "The expansion was printed before the first emitter went on. [trial.report()]")
	TEST_ASSERT(trial.first_start_time <= 10 MINUTES, "The first emitter took more than ten minutes of work to go on. [trial.report()]")
	// The expansion, with the waits skipped so the test does not run all shift
	trial.work(800, normal_waits = FALSE)
	TEST_NOTICE(src, "Eight diamonds, grown: [trial.report()]")
	TEST_ASSERT(SSamas.engine_plan?.box_slots > 1, "With diamonds to spare, the plan never grew past one box. [trial.report()]")
	TEST_ASSERT(trial.firing() >= 2, "With diamonds to spare, fewer than two emitters fire once the room is grown. [trial.report()]")
	qdel(trial)

/// No diamonds at the start, then the miners bring some in after the engine is running: the plan grows to use them
/datum/unit_test/amas_cold_start_mining_delivery

/datum/unit_test/amas_cold_start_mining_delivery/Run()
	var/datum/amas_engine_trial/trial = new(src)
	if(isnull(trial.crystal))
		TEST_NOTICE(src, "This map has no supermatter.")
		qdel(trial)
		return
	trial.set_diamonds(0)
	trial.work(400)
	TEST_ASSERT(trial.first_start_round, "With no diamonds, no emitter ever went on. [trial.report()]")
	var/slots_before = SSamas.engine_plan?.emitter_slots
	TEST_NOTICE(src, "Before the delivery: [trial.report()]")
	trial.add_diamonds(6)
	trial.work(1200, normal_waits = FALSE)
	TEST_NOTICE(src, "After the delivery: [trial.report()]")
	TEST_ASSERT(SSamas.engine_plan?.emitter_slots > slots_before, "The plan did not grow when diamonds came in after the start: [slots_before] slots before. [trial.report()]")
	TEST_ASSERT(trial.boxes_printed >= 1, "No box reflector was printed with the delivered diamonds. [trial.report()]")
	TEST_ASSERT(trial.firing() >= 1, "The engine was left dark after the plan grew. [trial.report()]")
	qdel(trial)
