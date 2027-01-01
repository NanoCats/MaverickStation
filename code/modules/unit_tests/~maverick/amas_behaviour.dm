/// An engineering automaton gets its light replacer, lights that break during the round are tracked, and the light job refits them, refilling from glass.
/datum/unit_test/amas_light_replacement

/datum/unit_test/amas_light_replacement/Run()
	var/datum/job/engineer = SSjob.get_job_type(/datum/job/station_engineer)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, engineer)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/engineering/automaton(automaton, run_loc_floor_bottom_left, null, engineer)
	TEST_ASSERT_EQUAL(brain.department, DEPARTMENT_ENGINEERING, "The engineering automaton works for [brain.department].")
	var/obj/item/lightreplacer/replacer = locate() in automaton.get_all_contents()
	TEST_ASSERT_NOTNULL(replacer, "The engineering automaton came without a light replacer.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/stack/sheet/glass) in automaton.get_all_contents(), "The engineering automaton came without glass.")

	var/obj/machinery/light/light = allocate(/obj/machinery/light, run_loc_floor_top_right)
	light.break_light_tube(skip_sound_and_sparks = TRUE)
	TEST_ASSERT(light in GLOB.amas.dark_lights, "A light broken during the round was not tracked.")

	var/datum/amas_task/replace_light/task = new(brain)
	task.target = light
	replacer.uses = 0
	task.do_job(automaton)
	TEST_ASSERT_EQUAL(light.status, LIGHT_OK, "The light job did not refit the light, even with glass to refill the replacer.")
	TEST_ASSERT(!(light in GLOB.amas.dark_lights), "A refitted light stayed on the dark light list.")
	qdel(task)

/// A medical automaton notices crew in critical condition, treats them, and leaves automatons to the roboticists
/datum/unit_test/amas_medical_treatment

/datum/unit_test/amas_medical_treatment/Run()
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	patient.mind_initialize()
	TEST_ASSERT(!amas_needs_treatment(patient), "A healthy person counted as needing treatment.")
	patient.adjust_brute_loss(80)
	patient.adjust_oxy_loss(40)
	TEST_ASSERT(patient.stat >= SOFT_CRIT, "The patient did not go critical. Stat [patient.stat], health [patient.health].")
	TEST_ASSERT(amas_needs_treatment(patient), "A critical patient did not count as needing treatment.")

	var/datum/job/doctor = SSjob.get_job_type(/datum/job/doctor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, doctor)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/medical(automaton, run_loc_floor_bottom_left, null, doctor)
	var/datum/amas_task/treat_patient/task = new(brain)
	task.target = patient
	var/damage_before = patient.get_total_damage()
	task.do_job(automaton)
	TEST_ASSERT(patient.get_total_damage() < damage_before, "Treatment healed nothing.")
	qdel(task)

	automaton.mind_initialize()
	automaton.adjust_brute_loss(80)
	automaton.adjust_oxy_loss(40)
	TEST_ASSERT(!amas_needs_treatment(automaton), "A broken automaton counted as a patient.")

/// Admin switches: orders, cancel, pause, department pause and reset all do what the control panel says they do
/datum/unit_test/amas_admin_controls

/datum/unit_test/amas_admin_controls/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left, null, janitor)

	var/datum/amas_task/move_to/order = new(brain)
	order.target = run_loc_floor_top_right
	brain.give_task(order, ordered = TRUE)
	TEST_ASSERT_EQUAL(brain.current_task, order, "The order did not become the current task.")
	TEST_ASSERT_EQUAL(brain.get_reason(), "admin order", "An ordered task gave the reason [brain.get_reason()].")
	TEST_ASSERT(findtext(brain.doing_text, "admin order"), "The doing line did not say it was an admin order: [brain.doing_text].")

	var/obj/effect/decal/cleanable/vomit/mess = allocate(/obj/effect/decal/cleanable/vomit, run_loc_floor_top_right)
	var/datum/amas_task/clean_mess/mop = new(brain)
	mop.target = mess
	brain.give_task(mop)
	TEST_ASSERT(QDELETED(order), "The old order outlived the task that replaced it.")
	brain.cancel_task()
	TEST_ASSERT_NULL(brain.current_task, "Cancelling left a task in place.")
	TEST_ASSERT(!brain.is_reachable(mess), "A cancelled task's target was not left alone.")

	brain.paused = TRUE
	TEST_ASSERT(brain.is_paused(), "A paused body did not count as paused.")
	brain.process(1)
	TEST_ASSERT_NULL(brain.current_task, "A paused body picked up a task.")
	TEST_ASSERT_EQUAL(brain.doing_text, "Paused by an admin", "A paused body said it was doing: [brain.doing_text].")
	brain.paused = FALSE

	SSamas.paused_departments[brain.department] = TRUE
	TEST_ASSERT(brain.is_paused(), "Pausing a body's department did not pause the body.")
	TEST_ASSERT(!SSamas.can_dispatch_for(brain.department), "A paused department could still be sent new staff.")
	SSamas.paused_departments -= brain.department
	TEST_ASSERT(!brain.is_paused(), "Unpausing the department left the body paused.")

	brain.unreachable[REF(run_loc_floor_top_right)] = AMAS_MAX_PATH_FAILURES
	brain.reset()
	TEST_ASSERT(brain.is_reachable(mess) && brain.is_reachable(run_loc_floor_top_right), "A reset did not clear give-ups and skips.")
	TEST_ASSERT(length(brain.activity_log), "Nothing was written to the activity log.")

/// A recalled automaton that is already home and out of sight leaves at once, and a watchdog stops counting it
/datum/unit_test/amas_recall

/datum/unit_test/amas_recall/Run()
	var/datum/amas_watchdog/cleanliness/watchdog = SSamas.watchdogs[/datum/amas_watchdog/cleanliness]
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	// Roundstart staffing may already have janitors on the station
	var/already_working = watchdog.active_body_count()
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left, watchdog, janitor)
	TEST_ASSERT(watchdog.has_active_body(), "The watchdog did not see the automaton sent for it.")
	var/old_max = watchdog.max_bodies
	watchdog.max_bodies = already_working + 1
	TEST_ASSERT_NULL(SSamas.dispatch_automaton(watchdog), "AMAS sent a janitor past the watchdog's limit.")
	watchdog.max_bodies = already_working + 2
	TEST_ASSERT_EQUAL(watchdog.active_body_count(), already_working + 1, "The watchdog miscounted its janitors.")
	TEST_ASSERT(watchdog.has_room(), "A watchdog with room for one more janitor had none.")
	watchdog.max_bodies = old_max
	TEST_ASSERT(brain in SSamas.get_staff(/datum/job/janitor), "The janitor was not counted as janitorial staff.")

	// Where the Interlink shuttle runs, the automaton walks aboard instead. amas_robo_round/interlink_departure covers that.
	if(amas_interlink_shuttle())
		brain.home = run_loc_floor_bottom_left
		brain.interlink_wait_started = world.time - AMAS_INTERLINK_WAIT_LIMIT - 1
	brain.recall("unit test")
	if(!QDELETED(automaton) && amas_interlink_shuttle())
		brain.home = run_loc_floor_bottom_left
		brain.leave_station()
	TEST_ASSERT(QDELETED(automaton), "A recalled automaton standing at home out of sight did not leave.")
	TEST_ASSERT_EQUAL(watchdog.active_body_count(), already_working, "The watchdog still counted an automaton that left.")

/// Hiring by job picks the right brain, and lowering a headcount sends the extra staff home
/datum/unit_test/amas_staffing

/datum/unit_test/amas_staffing/Run()
	var/datum/job/doctor = SSjob.get_job_type(/datum/job/doctor)
	// Roundstart staffing may already have doctors on the station
	var/already_working = length(SSamas.get_staff(/datum/job/doctor))
	var/mob/living/carbon/human/first = SSamas.hire_automaton(doctor, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/second = SSamas.hire_automaton(doctor, run_loc_floor_top_right)
	allocated += first
	allocated += second
	TEST_ASSERT(istype(SSamas.automatons[first], /datum/amas_brain/medical), "A hired doctor did not get the medical brain.")
	TEST_ASSERT_EQUAL(length(SSamas.get_staff(/datum/job/doctor)), already_working + 2, "Hired doctors were not counted as staff.")

	var/datum/job/mime = SSjob.get_job_type(/datum/job/mime)
	var/mob/living/carbon/human/filler = SSamas.hire_automaton(mime, run_loc_floor_bottom_left)
	allocated += filler
	TEST_ASSERT(istype(SSamas.automatons[filler], /datum/amas_brain/generic), "A job with no AMAS work did not get the generic brain.")

	SSamas.set_headcount(/datum/job/doctor, already_working + 1)
	SSamas.keep_headcounts()
	var/staying = length(SSamas.get_staff(/datum/job/doctor))
	TEST_ASSERT_EQUAL(staying, already_working + 1, "Lowering the doctor headcount by one left [staying] of [already_working + 2] doctors working.")
	SSamas.set_headcount(/datum/job/doctor, 0)
	TEST_ASSERT(!(/datum/job/doctor in SSamas.headcount_targets), "A headcount of 0 was not cleared.")

/// With nobody aboard, AMAS hires every job it has a watchdog for at roundstart, not only the ones with work waiting
/datum/unit_test/amas_roundstart_hires_everyone

/datum/unit_test/amas_roundstart_hires_everyone/Run()
	for(var/watchdog_type in list(/datum/amas_watchdog/robotics, /datum/amas_watchdog/body_recovery, /datum/amas_watchdog/brig_medical))
		var/datum/amas_watchdog/watchdog = SSamas.watchdogs[watchdog_type]
		TEST_ASSERT_NOTNULL(watchdog, "[watchdog_type] is missing from AMAS.")
		TEST_ASSERT(watchdog.roundstart_staffing, "[watchdog.name] is not staffed at roundstart with nobody aboard.")

/// A cyborg climbs into a charger and gets out again when the task ends
/datum/unit_test/amas_recharge

/datum/unit_test/amas_recharge/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/engineering)
	allocated += unit
	var/datum/amas_brain/brain = SSamas.units[unit]
	var/obj/machinery/recharge_station/charger = allocate(/obj/machinery/recharge_station, run_loc_floor_top_right)
	unit.cell.charge = unit.cell.maxcharge * 0.1
	TEST_ASSERT(brain.get_charge_percent() < AMAS_RECHARGE_START, "Setting the cell to 10% read as [brain.get_charge_percent()]%.")

	var/datum/amas_task/recharge/task = new(brain)
	task.target = charger
	brain.give_task(task)
	task.do_job(unit)
	TEST_ASSERT_EQUAL(unit.loc, charger, "The unit did not climb into the charger.")
	TEST_ASSERT_EQUAL(charger.occupant, unit, "The charger did not take the unit in.")
	unit.cell.charge = unit.cell.maxcharge
	TEST_ASSERT(!task.still_needed(), "A full cell still wanted charging.")
	brain.finish_task()
	TEST_ASSERT(isturf(unit.loc), "The unit stayed in the charger after charging.")

/// The control panel lists a body with what it is doing, and shows its task list and log once picked
/datum/unit_test/amas_control_panel

/datum/unit_test/amas_control_panel/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, run_loc_floor_bottom_left, null, janitor)
	brain.log_activity("Test entry.")

	var/datum/amas_panel/panel = allocate(/datum/amas_panel)
	var/list/data = panel.ui_data(null)
	var/list/row
	for(var/list/unit as anything in data["units"])
		if(unit["ref"] == REF(automaton))
			row = unit
	TEST_ASSERT_NOTNULL(row, "The panel did not list the automaton.")
	TEST_ASSERT_EQUAL(row["job"], "[janitor.title] automaton", "The panel listed the wrong occupation.")
	TEST_ASSERT(length(row["doing"]), "The panel row had no doing line.")
	TEST_ASSERT_NULL(data["selected"], "Something was selected before anyone clicked.")
	TEST_ASSERT(length(data["jobs"]), "The panel listed no jobs.")

	panel.selected_ref = REF(automaton)
	data = panel.ui_data(null)
	var/list/details = data["selected"]
	TEST_ASSERT_NOTNULL(details, "Picking the automaton did not show its details.")
	TEST_ASSERT_EQUAL(length(details["tasks"]), length(brain.task_types), "The task list did not match the brain's tasks.")
	var/found_entry = FALSE
	for(var/line in details["log"])
		if(findtext(line, "Test entry."))
			found_entry = TRUE
	TEST_ASSERT(found_entry, "The activity log in the panel was missing an entry.")

	qdel(automaton)
	data = panel.ui_data(null)
	TEST_ASSERT_NULL(data["selected"], "A deleted body stayed selected.")

/// A paramedic automaton revives a fresh body, puts a body past saving in the morgue, and leaves machines to Robotics
/datum/unit_test/amas_paramedic_recovery

/datum/unit_test/amas_paramedic_recovery/Run()
	TEST_ASSERT_EQUAL(GLOB.amas.job_brains[/datum/job/paramedic], /datum/amas_brain/paramedic, "Paramedics do not get the paramedic brain.")
	var/datum/job/paramedic = SSjob.get_job_type(/datum/job/paramedic)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, paramedic)
	allocated += automaton
	var/datum/amas_brain/paramedic/brain = new(automaton, run_loc_floor_bottom_left, null, paramedic)
	brain.paused = TRUE // Driven by hand below
	TEST_ASSERT_NOTNULL(locate(/obj/item/defibrillator) in automaton.get_all_contents(), "The paramedic came without a defibrillator.")

	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, EAST))
	patient.mind_initialize()
	patient.death()
	TEST_ASSERT_EQUAL(patient.stat, DEAD, "The patient did not die.")
	TEST_ASSERT(amas_needs_recovery(patient), "A dead crew member lying out did not need recovery.")
	TEST_ASSERT(amas_can_revive(patient), "A fresh body could not be revived (defib check [patient.can_defib()]).")
	TEST_ASSERT(!amas_needs_treatment(patient), "A dead body counted as a patient for the doctor.")
	var/datum/amas_task/recover_body/reviving = new(brain)
	reviving.patient = patient
	reviving.target = patient
	reviving.revive(automaton)
	TEST_ASSERT_NOTEQUAL(patient.stat, DEAD, "The paramedic did not bring the body back. Health [patient.health].")
	qdel(reviving)

	var/mob/living/carbon/human/lost = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	lost.mind_initialize()
	ADD_TRAIT(lost, TRAIT_DEFIB_BLACKLISTED, TRAIT_GENERIC)
	lost.death()
	TEST_ASSERT(!amas_can_revive(lost), "A body that cannot be defibrillated counted as revivable.")
	var/turf/morgue_spot = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/structure/bodycontainer/morgue/morgue = allocate(/obj/structure/bodycontainer/morgue, morgue_spot)
	morgue.setDir(EAST)
	morgue.open()
	COOLDOWN_RESET(morgue, open_close_cd)
	var/datum/amas_task/recover_body/storing = new(brain)
	storing.patient = lost
	storing.destination = morgue
	// The paramedic has carried the body to the morgue: it lies beside them
	lost.forceMove(get_step(run_loc_floor_bottom_left, NORTH))
	storing.store(automaton)
	TEST_ASSERT_EQUAL(lost.loc, morgue, "The body past saving did not end up in the morgue tray.")
	TEST_ASSERT(!amas_needs_recovery(lost), "A body in the morgue still needed recovery.")
	qdel(storing)

	var/mob/living/carbon/human/broken = create_amas_automaton(get_step(run_loc_floor_top_right, WEST), paramedic)
	allocated += broken
	broken.mind_initialize()
	broken.death()
	TEST_ASSERT(amas_is_robotic(broken), "An automaton did not count as a machine.")
	TEST_ASSERT(amas_needs_recovery(broken), "A broken automaton outside Robotics did not need recovery.")
	TEST_ASSERT(!amas_can_revive(broken), "A broken automaton counted as revivable with a defibrillator.")

/// A paramedic automaton carries a crew monitor, finds far away people only through suit sensors, and sometimes patrols the whole station
/datum/unit_test/amas_paramedic_monitor

/datum/unit_test/amas_paramedic_monitor/Run()
	var/datum/job/paramedic = SSjob.get_job_type(/datum/job/paramedic)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, paramedic)
	allocated += automaton
	var/datum/amas_brain/paramedic/brain = new(automaton, run_loc_floor_bottom_left, null, paramedic)
	brain.paused = TRUE
	TEST_ASSERT(brain.has_crew_monitor(), "The paramedic came without a crew monitor.")
	var/datum/record/crew/record = find_record(automaton.real_name)
	TEST_ASSERT_NOTNULL(record, "The automaton was not put on the crew manifest.")
	TEST_ASSERT_EQUAL(record.rank, paramedic.title, "The automaton's manifest entry has the wrong job.")

	var/mob/living/carbon/human/near = allocate(/mob/living/carbon/human/consistent, get_step(run_loc_floor_bottom_left, EAST))
	TEST_ASSERT(brain.can_locate(near), "The paramedic could not find someone standing next to it.")

	var/turf/far_spot = locate(run_loc_floor_bottom_left.x + AMAS_PARAMEDIC_SIGHT_RANGE + 5, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	TEST_ASSERT_NOTNULL(far_spot, "No turf far enough away for the test.")
	var/mob/living/carbon/human/far = allocate(/mob/living/carbon/human/consistent, far_spot)
	TEST_ASSERT(!brain.can_locate(far), "The paramedic found someone out of sight with no suit sensors.")

	var/obj/item/clothing/under/sensor_test/under = allocate(/obj/item/clothing/under/sensor_test)
	far.equip_to_slot_or_del(under, ITEM_SLOT_ICLOTHING)
	under.set_sensor_mode(SENSOR_VITALS)
	TEST_ASSERT(!brain.can_locate(far), "The paramedic found someone whose sensors do not give a location.")
	under.set_sensor_mode(SENSOR_COORDS)
	TEST_ASSERT(brain.can_locate(far), "The paramedic did not find someone with tracking sensors on its monitor.")

	var/obj/item/sensor_device/monitor = locate() in automaton.get_all_contents()
	qdel(monitor)
	TEST_ASSERT(!brain.has_crew_monitor(), "The crew monitor was not removed.")
	TEST_ASSERT(!brain.can_locate(far), "The paramedic found someone far away without its crew monitor.")
	TEST_ASSERT(brain.can_locate(near), "The paramedic lost track of someone next to it without its crew monitor.")

	var/map_has_wide_rooms = FALSE
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/hallway) || ispath(area_type, /area/station/commons) || ispath(area_type, /area/station/medical))
			continue
		if(amas_is_kept_area(GLOB.areas_by_type[area_type]))
			map_has_wide_rooms = TRUE
			break
	if(!map_has_wide_rooms)
		TEST_NOTICE(src, "Skipped the wide patrol check: this map has no other staffed rooms.")
		return
	var/list/patrol_area_types = list()
	for(var/i in 1 to 40)
		patrol_area_types |= brain.get_patrol_area_types()
	var/wide = FALSE
	for(var/area_type in patrol_area_types)
		if(!ispath(area_type, /area/station/hallway) && !ispath(area_type, /area/station/commons) && !ispath(area_type, /area/station/medical))
			wide = TRUE
			break
	TEST_ASSERT(wide, "The paramedic never patrolled outside the halls and medbay.")

/// A mining unit digs ore into its satchel, refuses paths over lava, heads home when full, and is the unit sent for materials
/datum/unit_test/amas_miner

/datum/unit_test/amas_miner/Run()
	var/datum/amas_watchdog/materials/watchdog = SSamas.watchdogs[/datum/amas_watchdog/materials]
	TEST_ASSERT_EQUAL(watchdog.dispatch_unit_model, /mob/living/silicon/robot/model/miner, "The materials watchdog does not build mining units.")
	TEST_ASSERT_EQUAL(watchdog.dispatch_brain, /datum/amas_brain/mining, "The materials watchdog does not give its units the mining brain.")

	// A plain cyborg switched over without the animation, since the model subtypes keep transforming after the test ends
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	unit.model.transform_to(/obj/item/robot_model/miner, forced = TRUE, transform = FALSE)
	TEST_ASSERT(istype(unit.model, /obj/item/robot_model/miner), "The test cyborg did not become a mining cyborg.")
	var/datum/job/miner_job = SSjob.get_job_type(/datum/job/shaft_miner)
	var/datum/amas_brain/mining/brain = new(unit, run_loc_floor_bottom_left, null, miner_job)
	TEST_ASSERT(!(/datum/amas_task/patrol in brain.task_types), "A dedicated miner could still patrol during a trip delay.")
	brain.paused = TRUE // Driven by hand below
	TEST_ASSERT_NOTNULL(brain.get_ore_satchel(), "The mining unit has no ore satchel.")
	TEST_ASSERT_EQUAL(brain.get_ore_load(), 0, "The mining unit started with ore.")

	var/turf/rock_spot = get_step(run_loc_floor_bottom_left, EAST)
	var/rock_spot_type = rock_spot.type
	var/turf/closed/mineral/iron/rock = rock_spot.ChangeTurf(/turf/closed/mineral/iron)
	TEST_ASSERT(amas_rock_is_exposed(rock, unit), "A rock next to open floor did not count as exposed.")
	var/datum/amas_mining_frontier/local_frontier = new(run_loc_floor_bottom_left)
	local_frontier.rocks = list()
	local_frontier.rocks[rock] = run_loc_floor_bottom_left
	local_frontier.rock_steps[rock] = 1
	local_frontier.built_at = world.time
	brain.note_danger(AMAS_REASON_TOO_DANGEROUS, "Unsafe worksite", run_loc_floor_bottom_left)
	TEST_ASSERT_NULL(local_frontier.pick_for(brain, list()), "A miner immediately went back to the unsafe worksite.")
	TEST_ASSERT(local_frontier.rocks[rock], "One retreat erased a rock for every miner.")
	brain.danger_until = 0
	TEST_ASSERT_NOTNULL(local_frontier.pick_for(brain, list()), "The worksite stayed closed after the danger expired.")
	qdel(local_frontier)
	var/datum/amas_task/mining_trip/task = new(brain)
	task.dig_spot = rock
	task.target = rock
	task.arrived_at = world.time
	task.dig(unit)
	var/turf/dug = get_step(run_loc_floor_bottom_left, EAST)
	TEST_ASSERT(!istype(dug, /turf/closed/mineral), "Drilling left the rock standing.")
	TEST_ASSERT(brain.get_ore_load() > 0, "Drilling an iron rock put no ore in the satchel.")
	TEST_ASSERT_NULL(task.get_return_reason(), "The unit wanted to head home after one rock: [task.get_return_reason()].")

	new /obj/item/stack/ore/iron(run_loc_floor_bottom_left, AMAS_MINER_LOAD)
	task.collect_ore(unit)
	TEST_ASSERT_NOTNULL(task.get_return_reason(), "A unit with a full load did not want to head home.")
	qdel(task)

	var/turf/lava_spot = get_step(run_loc_floor_bottom_left, NORTH)
	var/lava_spot_type = lava_spot.type
	lava_spot.ChangeTurf(/turf/open/lava/smooth)
	lava_spot = get_step(run_loc_floor_bottom_left, NORTH)
	TEST_ASSERT(!amas_turf_is_safe(lava_spot, unit), "Open lava counted as safe to walk on.")
	brain.give_up(lava_spot, hopeless = TRUE)
	TEST_ASSERT(!brain.is_reachable(lava_spot), "A target past lava was not given up on at once.")

	lava_spot.ChangeTurf(lava_spot_type)
	dug.ChangeTurf(rock_spot_type)

/// The roboticist repairs a broken automaton pass by pass and reboots it
/datum/unit_test/amas_roboticist

/datum/unit_test/amas_roboticist/Run()
	TEST_ASSERT_EQUAL(GLOB.amas.job_brains[/datum/job/roboticist], /datum/amas_brain/robotics, "Roboticists do not get the roboticist brain.")
	var/datum/job/roboticist = SSjob.get_job_type(/datum/job/roboticist)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, roboticist)
	allocated += automaton
	var/datum/amas_brain/robotics/brain = new(automaton, run_loc_floor_bottom_left, null, roboticist)
	brain.paused = TRUE // Driven by hand below

	automaton.adjust_brute_loss(50)
	var/before = amas_frame_damage(automaton)
	var/datum/amas_task/repair_machine/self_repair = new(brain)
	self_repair.target = automaton
	self_repair.do_job(automaton)
	self_repair.do_job(automaton)
	TEST_ASSERT(amas_frame_damage(automaton) < before, "The roboticist could not repair its own frame.")
	qdel(self_repair)

	var/datum/wound/muscle/robotic/moderate/fault = new
	fault.apply_wound(automaton.get_bodypart(BODY_ZONE_L_ARM), silent = TRUE)
	TEST_ASSERT_EQUAL(amas_robotic_wound(automaton), fault, "A mechanical wound was missed.")
	var/datum/amas_task/repair_machine/service = new(brain)
	service.target = automaton
	service.do_job(automaton)
	service.do_job(automaton)
	TEST_ASSERT_NULL(amas_robotic_wound(automaton), "The roboticist left a mechanical wound untreated.")
	qdel(service)

	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/broken = create_amas_automaton(get_step(run_loc_floor_bottom_left, EAST), janitor)
	allocated += broken
	var/datum/amas_brain/janitor_brain = new /datum/amas_brain/janitor(broken, run_loc_floor_bottom_left, null, janitor)
	janitor_brain.paused = TRUE
	broken.adjust_brute_loss(150)
	broken.adjust_fire_loss(100)
	if(broken.stat != DEAD)
		broken.death()
	TEST_ASSERT_EQUAL(broken.stat, DEAD, "The broken automaton did not die.")
	TEST_ASSERT(amas_can_reboot(broken), "A freshly broken automaton could not be rebooted.")
	TEST_ASSERT(!amas_needs_repair(broken), "A machine outside Robotics counted as needing the roboticist.")

	var/obj/item/defibrillator/compact/loaded/defib = new(automaton)
	automaton.put_in_hands(defib)
	var/charge_before = defib.cell.charge
	var/datum/amas_task/repair_machine/task = new(brain)
	task.target = broken
	var/list/steps_seen = list()
	for(var/pass in 1 to 40)
		task.still_needed()
		steps_seen |= task.step
		task.start_job(automaton)
		task.do_job(automaton)
		if(broken.stat != DEAD)
			break
	TEST_ASSERT_NOTEQUAL(broken.stat, DEAD, "The roboticist never rebooted the automaton. Health [broken.health], frame damage [amas_frame_damage(broken)].")
	for(var/expected in list("diagnose", "weld", "wire", "reboot"))
		TEST_ASSERT(expected in steps_seen, "The repair skipped the [expected] step. Steps: [steps_seen.Join(", ")].")
	TEST_ASSERT(defib.cell.charge < charge_before, "The reboot did not use the roboticist's defibrillator.")
	qdel(task)

	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	person.mind_initialize()
	TEST_ASSERT(!amas_needs_repair(person), "An organic crew member counted as a machine to repair.")
	// Damage on flesh is not the roboticist's to weld, so it cannot keep one at a machine forever
	var/obj/item/bodypart/flesh_arm = person.get_bodypart(BODY_ZONE_L_ARM)
	flesh_arm.receive_damage(30)
	TEST_ASSERT_EQUAL(amas_frame_damage(person), 0, "Damage on a flesh limb counted as frame damage.")
	var/obj/item/bodypart/metal_arm = broken.get_bodypart(BODY_ZONE_L_ARM)
	TEST_ASSERT(metal_arm.bodytype & BODYTYPE_ROBOTIC, "An automaton's arm is not robotic.")
	// The repairs above may leave the arm at its damage cap, so start it clean
	metal_arm.heal_damage(metal_arm.brute_dam, metal_arm.burn_dam, required_bodytype = NONE)
	var/frame_before = amas_frame_damage(broken)
	metal_arm.receive_damage(10, forced = TRUE)
	TEST_ASSERT(amas_frame_damage(broken) > frame_before, "Damage on a robotic limb did not count as frame damage. Before [frame_before], after [amas_frame_damage(broken)], arm [metal_arm.brute_dam] of [metal_arm.max_damage].")
	ADD_TRAIT(broken, TRAIT_SUICIDED, TRAIT_GENERIC)
	broken.death()
	TEST_ASSERT(!amas_can_reboot(broken), "A machine that suicided counted as rebootable.")
	qdel(brain)
	qdel(janitor_brain)

/// Admins can have AMAS keep a number of cyborgs of a model, like ten engineering cyborgs, and those do engineering work (Aeri)
/datum/unit_test/amas_unit_headcount

/datum/unit_test/amas_unit_headcount/Run()
	var/model = /mob/living/silicon/robot/model/engineering
	TEST_ASSERT(model in amas_unit_models(), "Engineering cyborgs cannot be given a headcount.")
	TEST_ASSERT_EQUAL(amas_unit_model_name(model), "engineering", "The model's name reads wrong.")
	var/datum/amas_watchdog/watchdog = SSamas.watchdog_for_model(model)
	TEST_ASSERT_NOTNULL(watchdog, "Engineering cyborgs built for a headcount would only patrol.")
	SSamas.set_unit_headcount(model, 10)
	TEST_ASSERT_EQUAL(SSamas.unit_headcount_targets[model], 10, "The cyborg headcount did not stick.")
	var/before = length(SSamas.get_units_of_model(model))
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/engineering, run_loc_floor_bottom_left)
	var/datum/amas_brain/brain = new watchdog.dispatch_brain(unit, run_loc_floor_bottom_left, watchdog)
	brain.paused = TRUE
	TEST_ASSERT_EQUAL(length(SSamas.get_units_of_model(model)), before + 1, "A new engineering cyborg did not count toward the headcount.")
	SSamas.set_unit_headcount(model, 0)
	TEST_ASSERT_NULL(SSamas.unit_headcount_targets[model], "Setting the headcount to 0 did not clear it.")
	qdel(brain)

/// A burning automaton stops, drops and rolls instead of carrying on with its job
/datum/unit_test/amas_fire_roll

/datum/unit_test/amas_fire_roll/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, janitor)
	allocated += automaton
	var/datum/amas_brain/brain = new /datum/amas_brain/janitor(automaton, run_loc_floor_bottom_left, null, janitor)
	brain.paused = TRUE // Driven by hand below

	TEST_ASSERT(!brain.put_out_fire(), "An automaton that is not burning tried to put itself out.")
	automaton.adjust_fire_stacks(5)
	automaton.ignite_mob()
	TEST_ASSERT(automaton.on_fire, "The automaton did not catch fire.")
	TEST_ASSERT(!brain.put_out_fire(), "A burning automaton rolled before its reflexes allowed.")
	brain.burning_since = world.time - 10 SECONDS
	TEST_ASSERT(brain.put_out_fire(), "A burning automaton did not stop, drop and roll.")
	TEST_ASSERT(automaton.has_status_effect(/datum/status_effect/stop_drop_roll), "The automaton is not rolling.")
	TEST_ASSERT_EQUAL(automaton.body_position, LYING_DOWN, "The rolling automaton is not on the floor.")
	TEST_ASSERT(brain.put_out_fire(), "A rolling automaton got up to do something else.")
	automaton.extinguish_mob()
	TEST_ASSERT(!brain.put_out_fire(), "An automaton that was put out still thinks it is burning.")
