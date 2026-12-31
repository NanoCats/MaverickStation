/// The automaton paramedic wears a medical MODsuit built into its frame: folded, powered, kit inside, and nobody can take it
/datum/unit_test/amas_built_in_suit_paramedic

/datum/unit_test/amas_built_in_suit_paramedic/Run()
	var/datum/amas_brain/paramedic/medic = amas_test_responder(run_loc_floor_bottom_left, /datum/job/paramedic, /datum/amas_brain/paramedic)
	var/mob/living/carbon/human/body = medic.body
	var/obj/item/mod/control/suit = body.back
	TEST_ASSERT(istype(suit, /obj/item/mod/control/pre_equipped/medical), "The paramedic automaton wears [body.back || "nothing"] on its back, not its medical suit.")
	TEST_ASSERT(amas_is_built_in_suit(suit), "The paramedic's suit is not marked as built in.")
	TEST_ASSERT(!suit.active && !amas_suit_parts_out(suit), "The paramedic's built-in suit was not folded at the start of its shift.")
	TEST_ASSERT_NOTNULL(body.shoes, "The paramedic lost its shoes to its folded suit.")
	TEST_ASSERT(istype(suit.core, /obj/item/mod/core/infinite/amas_frame), "The paramedic's suit runs off [suit.core || "nothing"], not the automaton's own power.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/defibrillator) in body.get_all_contents(), "The paramedic lost its defibrillator to the suit.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/sensor_device) in body.get_all_contents(), "The paramedic lost its crew monitor to the suit.")
	TEST_ASSERT(!body.dropItemToGround(suit), "The built-in suit could be dropped.")
	TEST_ASSERT(!body.temporarilyRemoveItemFromInventory(suit), "The built-in suit could be taken off.")
	TEST_ASSERT_EQUAL(body.back, suit, "The built-in suit came off.")
	// Torn off by force, as when the body is torn apart, it falls apart rather than go to whoever finds it
	body.temporarilyRemoveItemFromInventory(suit, force = TRUE)
	sleep(1)
	TEST_ASSERT(QDELETED(suit), "A built-in suit that came off its automaton was left lying about.")
	qdel(medic)

/// Security's medic keeps its own gear and gets no suit
/datum/unit_test/amas_brig_physician_no_suit

/datum/unit_test/amas_brig_physician_no_suit/Run()
	var/datum/amas_brain/paramedic/brig_physician/physician = amas_test_responder(run_loc_floor_bottom_left, /datum/job/security_medic, /datum/amas_brain/paramedic/brig_physician)
	var/mob/living/carbon/human/body = physician.body
	TEST_ASSERT(!istype(body.back, /obj/item/mod/control), "The brig physician got a built-in suit.")
	qdel(physician)

/// The atmos tech automaton gets the atmospherics suit, and its resin mister is its extinguisher
/datum/unit_test/amas_atmos_tech_suit

/datum/unit_test/amas_atmos_tech_suit/Run()
	TEST_ASSERT_EQUAL(GLOB.amas.job_brains[/datum/job/atmospheric_technician], /datum/amas_brain/atmospherics/automaton, "Atmos techs do not get the firefighter brain.")
	var/datum/amas_brain/atmospherics/tech = amas_test_responder(run_loc_floor_bottom_left, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics/automaton)
	var/mob/living/carbon/human/body = tech.body
	TEST_ASSERT(istype(body.back, /obj/item/mod/control/pre_equipped/atmospheric), "The atmos tech automaton wears [body.back || "nothing"] on its back, not its atmospherics suit.")
	TEST_ASSERT(amas_is_built_in_suit(body.back), "The atmos tech's suit is not marked as built in.")
	TEST_ASSERT_EQUAL(length(amas_heat_pump_frames(body)), 3, "The atmos tech does not start with three heat pumps.")
	var/datum/amas_brain/atmospherics/automaton/worker = tech
	var/obj/item/mod/control/suit = body.back
	worker.suit_safe_since = world.time - 11 SECONDS
	worker.check_atmos_suit()
	if(suit.check_retracted())
		TEST_ASSERT(!suit.active, "A retracted atmos suit remained active.")
		var/datum/amas_task/fight_fire/fire = new(worker)
		worker.current_task = fire
		worker.check_atmos_suit()
		sleep(2 SECONDS)
		TEST_ASSERT(suit.active && !suit.check_retracted(), "The suit failed to seal for a fire.")
		worker.current_task = null
		qdel(fire)
	var/obj/item/extinguisher/nozzle = tech.spray_tool()
	TEST_ASSERT_NOTNULL(nozzle, "The atmos tech has nothing to spray with.")
	TEST_ASSERT(tech.hold_tool(/obj/item/extinguisher), "The atmos tech could not take its mister in hand.")
	TEST_ASSERT(nozzle in body.held_items, "The atmos tech holds something other than its suit's mister.")
	qdel(tech)

/// The firefighter sprays a fire from a few tiles off, and says so
/datum/unit_test/amas_atmos_fights_fire

/datum/unit_test/amas_atmos_fights_fire/Run()
	var/datum/amas_brain/atmospherics/tech = amas_test_responder(run_loc_floor_bottom_left, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics/automaton)
	// The mister works only with the suit on, which the first spray asks for
	TEST_ASSERT(!tech.spray_at(locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)), "The firefighter sprayed its mister with its suit folded.")
	sleep(2 SECONDS)
	var/mob/living/carbon/human/firefighter = tech.body
	TEST_ASSERT(amas_suit_fully_out(firefighter.back), "The firefighter did not put its suit on to use its mister.")
	var/turf/open/fire_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/effect/hotspot/fire = allocate(/obj/effect/hotspot, fire_spot)
	var/datum/amas_task/fight_fire/task = new(tech)
	TEST_ASSERT(!QDELETED(fire), "The test fire went out on its own.")
	// The test room is not on a station level, where the task looks for fires, so it is handed this one
	TEST_ASSERT(task.needs_job(fire), "The firefighter does not think the fire needs it. Water: [json_encode(tech.spray_water())].")
	task.target = fire
	var/list/water_before = tech.spray_water()
	TEST_ASSERT(task.act_from_range(tech.body), "The firefighter did not spray the fire from two tiles off.")
	var/list/water_after = tech.spray_water()
	TEST_ASSERT(water_after[1] < water_before[1], "Spraying the fire used no water.")
	TEST_ASSERT(task.sprayed, "The firefighter does not know it sprayed.")
	qdel(task)
	qdel(tech)

/// The cyborg firefighter takes its safety off and sprays with its module
/datum/unit_test/amas_atmos_cyborg_sprays

/datum/unit_test/amas_atmos_cyborg_sprays/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/engineering, run_loc_floor_bottom_left)
	var/datum/amas_brain/atmospherics/tech = new(unit, run_loc_floor_bottom_left, null)
	tech.paused = TRUE
	TEST_ASSERT_EQUAL(length(amas_heat_pump_frames(unit)), 3, "The atmos cyborg does not carry three heat pumps.")
	var/turf/open/fire_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/list/water_before = tech.spray_water()
	TEST_ASSERT(water_before[1] > 0, "The atmos cyborg's extinguisher is empty.")
	tech.spray_at(fire_spot)
	var/list/water_after = tech.spray_water()
	TEST_ASSERT(water_after[1] < water_before[1], "The atmos cyborg did not spray.")
	qdel(tech)

/// An air alarm in a cold room gets a heat pump mounted on a wall nearby, running to room temperature
/datum/unit_test/amas_atmos_cold_room

/datum/unit_test/amas_atmos_cold_room/Run()
	var/turf/open/alarm_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/machinery/airalarm/alarm = allocate(/obj/machinery/airalarm, alarm_spot)
	// A wall in the room to mount on
	var/turf/wall_spot = locate(run_loc_floor_bottom_left.x + 4, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/old_wall_type = wall_spot.type
	wall_spot.ChangeTurf(/turf/closed/wall)
	// and a real floor beside it to stand on, since a heat pump only goes up from floor tiling
	var/turf/beside = get_step(wall_spot, WEST)
	var/old_floor_type = beside.type
	beside.ChangeTurf(/turf/open/floor/iron)
	var/datum/gas_mixture/air = alarm_spot.return_air()
	var/old_temperature = air.temperature
	air.temperature = T0C - 20
	var/faults = amas_air_alarm_faults(alarm)
	TEST_ASSERT(faults & AMAS_AIR_COLD, "A freezing room did not read as cold.")
	TEST_NOTICE(src, "Cold room faults: [faults], pressure [air.return_pressure()], gases [json_encode(air.moles)]")
	var/datum/amas_brain/atmospherics/tech = amas_test_responder(run_loc_floor_bottom_left, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics/automaton)
	var/datum/amas_task/fix_air_alarm/task = new(tech)
	task.alarm = alarm
	task.step = task.plan_for(alarm)
	TEST_ASSERT_EQUAL(task.step, AMAS_AIR_STEP_MOUNT, "The atmos tech did not plan to mount a heat pump in a cold room. Beside the wall: [beside.type], floor [isfloorturf(beside)], same room [get_area(beside) == get_area(alarm)], wall [wall_spot.type], wall item [check_wall_item(beside, EAST)], blocked [beside.is_blocked_turf(exclude_mobs = TRUE)], spot [amas_heat_pump_spot(alarm, tech)], frames [length(amas_heat_pump_frames(tech.body))], mounted [SSamas.heat_pumps_mounted[get_area(alarm)]], lathe [amas_heat_pump_lathe(alarm)]")
	var/turf/open/mount_spot = task.target
	TEST_ASSERT(isturf(mount_spot) && get_area(mount_spot) == get_area(alarm), "The heat pump spot is not a tile in the room.")
	TEST_ASSERT_NOTNULL(amas_heat_pump_wall(mount_spot), "The heat pump spot has no free wall beside it.")
	tech.body.forceMove(mount_spot)
	task.do_job(tech.body)
	var/obj/machinery/space_heater/heat_pump/pump = locate() in mount_spot
	TEST_ASSERT_NOTNULL(pump, "No heat pump went up.")
	TEST_ASSERT(pump.on, "The heat pump went up switched off.")
	TEST_ASSERT_EQUAL(pump.target_temperature, T20C, "The heat pump is not set to room temperature.")
	TEST_ASSERT_EQUAL(length(amas_heat_pump_frames(tech.body)), 2, "Mounting a heat pump did not use one from the kit.")
	TEST_ASSERT(!amas_pump_clearance(get_step(mount_spot, WEST), get_area(alarm)), "A second pump could be mounted right beside the first.")
	air.temperature = old_temperature
	SSamas.heat_pumps_mounted -= get_area(alarm)
	wall_spot.ChangeTurf(old_wall_type)
	beside.ChangeTurf(old_floor_type)
	qdel(task)
	qdel(tech)
	qdel(pump)

/// Bad gas sets the scrubbers to clear it, and once the air is clean the alarm goes back to filtering
/datum/unit_test/amas_atmos_bad_gas

/datum/unit_test/amas_atmos_bad_gas/Run()
	var/turf/open/alarm_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/machinery/airalarm/alarm = allocate(/obj/machinery/airalarm, alarm_spot)
	var/datum/gas_mixture/air = alarm_spot.return_air()
	air.moles[/datum/gas/plasma] += 20
	TEST_ASSERT(amas_air_alarm_faults(alarm) & AMAS_AIR_BAD_GAS, "Plasma in the air did not read as bad gas.")
	var/datum/amas_brain/atmospherics/tech = amas_test_responder(run_loc_floor_bottom_left, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics/automaton)
	var/datum/amas_task/fix_air_alarm/task = new(tech)
	task.alarm = alarm
	task.step = task.plan_for(alarm)
	TEST_ASSERT_EQUAL(task.step, AMAS_AIR_STEP_SCRUB, "The atmos tech did not plan to scrub bad gas.")
	task.do_job(tech.body)
	TEST_ASSERT(istype(alarm.selected_mode, /datum/air_alarm_mode/contaminated), "The alarm was not set to clear the air.")
	air.moles[/datum/gas/plasma] = 0
	air.garbage_collect()
	task.step = task.plan_for(alarm)
	TEST_ASSERT_EQUAL(task.step, AMAS_AIR_STEP_RESTORE, "With the air clean, the atmos tech did not plan to set the alarm back.")
	task.do_job(tech.body)
	TEST_ASSERT(istype(alarm.selected_mode, /datum/air_alarm_mode/filtering), "The alarm was not set back to filtering.")
	TEST_ASSERT(!SSamas.air_alarms_adjusted[alarm], "The alarm is still listed as changed.")
	qdel(task)
	qdel(tech)

/// Engineers and firefighters can cross closed firelocks
/datum/unit_test/amas_atmos_firelocks

/datum/unit_test/amas_atmos_firelocks/Run()
	var/datum/amas_brain/atmospherics/tech = amas_test_responder(run_loc_floor_bottom_left, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics/automaton)
	var/datum/amas_brain/paramedic/medic = amas_test_responder(run_loc_floor_bottom_left, /datum/job/paramedic, /datum/amas_brain/paramedic)
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(run_loc_floor_bottom_left, /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	TEST_ASSERT(amas_opens_firelocks(engineer.body), "The engineer cannot open firelocks.")
	var/turf/open/center = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/machinery/door/firedoor/door = allocate(/obj/machinery/door/firedoor, center)
	var/turf/open/beyond = get_step(center, EAST)
	var/datum/gas_mixture/air = beyond.return_air()
	var/old_temperature = air.temperature
	var/old_nitrogen = air.moles[/datum/gas/nitrogen]
	air.moles[/datum/gas/nitrogen] += 40
	var/pressure_hazard = door.amas_crossing_hazard()
	air.moles[/datum/gas/nitrogen] = old_nitrogen
	TEST_ASSERT(pressure_hazard, "A pressure difference across the shutter went unnoticed.")
	TEST_ASSERT(engineer.amas_crossing_protected(pressure_hazard), "A pressure-resistant engineer cannot enter a breach.")
	air.temperature = T0C + 300
	var/hazard = door.amas_crossing_hazard()
	air.temperature = old_temperature
	TEST_ASSERT(hazard, "Hot air beyond the shutter went unnoticed.")
	TEST_ASSERT(!engineer.amas_crossing_protected(hazard), "An unprotected engineer entered a fire.")
	TEST_ASSERT(!door.amas_crossing_hazard(), "A safe crossing still requires a detour.")
	qdel(engineer)
	TEST_ASSERT(amas_opens_firelocks(tech.body), "The firefighter does not open firelocks.")
	TEST_ASSERT(!amas_opens_firelocks(medic.body), "A paramedic opens firelocks.")
	qdel(tech)
	qdel(medic)

/// An atmos tech looks again before it acts: air fixed while it walked over is left alone, and a mode someone else set stays
/datum/unit_test/amas_atmos_rechecks

/datum/unit_test/amas_atmos_rechecks/Run()
	var/turf/open/alarm_spot = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/machinery/airalarm/alarm = allocate(/obj/machinery/airalarm, alarm_spot)
	var/datum/gas_mixture/air = alarm_spot.return_air()
	air.moles[/datum/gas/plasma] += 20
	var/datum/amas_brain/atmospherics/tech = amas_test_responder(run_loc_floor_bottom_left, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics/automaton)
	var/datum/amas_task/fix_air_alarm/task = new(tech)
	task.alarm = alarm
	task.target = alarm
	task.step = task.plan_for(alarm)
	TEST_ASSERT_EQUAL(task.step, AMAS_AIR_STEP_SCRUB, "The atmos tech did not plan to scrub bad gas.")
	// The plasma is cleared before the tech gets there
	air.moles[/datum/gas/plasma] = 0
	air.garbage_collect()
	TEST_ASSERT(!task.still_needed(), "The atmos tech kept walking to air that was already fixed.")
	task.do_job(tech.body)
	TEST_ASSERT(!istype(alarm.selected_mode, /datum/air_alarm_mode/contaminated), "The atmos tech scrubbed air that was already clean.")

	// It scrubs, someone then sets their own mode, and the air clears: the tech leaves their mode alone
	air.moles[/datum/gas/plasma] += 20
	task.step = task.plan_for(alarm)
	task.do_job(tech.body)
	TEST_ASSERT(istype(alarm.selected_mode, /datum/air_alarm_mode/contaminated), "The atmos tech did not scrub the air.")
	alarm.select_mode(null, /datum/air_alarm_mode/siphon)
	air.moles[/datum/gas/plasma] = 0
	air.garbage_collect()
	TEST_ASSERT_NULL(task.plan_for(alarm), "The atmos tech would undo a mode someone else set.")
	SSamas.air_alarms_adjusted -= alarm
	qdel(task)
	qdel(tech)

/datum/unit_test/amas_atmos_missing_oxygen/Run()
	var/turf/open/spot = run_loc_floor_bottom_left
	var/obj/machinery/airalarm/alarm = allocate(/obj/machinery/airalarm, spot)
	var/datum/gas_mixture/air = spot.return_air()
	var/old_oxygen = air.moles[/datum/gas/oxygen]
	var/old_nitrogen = air.moles[/datum/gas/nitrogen]
	air.moles[/datum/gas/nitrogen] += old_oxygen
	air.moles[/datum/gas/oxygen] = 0
	air.garbage_collect()
	var/faults = amas_air_alarm_faults(alarm)
	var/exchanged = amas_exchange_air(alarm)
	air.moles[/datum/gas/oxygen] = old_oxygen
	air.moles[/datum/gas/nitrogen] = old_nitrogen
	TEST_ASSERT(faults & AMAS_AIR_THIN, "Normal-pressure nitrogen passed as breathable air.")
	TEST_ASSERT(!exchanged, "Started removing nitrogen with no working supply.")
	TEST_ASSERT(!(amas_air_alarm_faults(alarm) & AMAS_AIR_THIN), "Restored oxygen still read as missing.")

/datum/unit_test/amas_atmos_filters/Run()
	var/turf/open/spot = run_loc_floor_bottom_left
	var/obj/machinery/airalarm/alarm = allocate(/obj/machinery/airalarm, spot)
	var/obj/machinery/atmospherics/components/unary/vent_scrubber/scrubber = allocate(/obj/machinery/atmospherics/components/unary/vent_scrubber, get_step(spot, NORTH))
	var/datum/gas_mixture/air = spot.return_air()
	var/old_temp = air.temperature
	air.temperature = T0C - 20
	air.moles[/datum/gas/plasma] += 20
	var/datum/amas_brain/atmospherics/tech = amas_test_responder(spot, /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics/automaton)
	var/datum/amas_task/fix_air_alarm/task = new(tech)
	task.alarm = alarm
	task.step = task.plan_for(alarm)
	TEST_ASSERT_EQUAL(task.step, AMAS_AIR_STEP_SCRUB, "Contamination did not come first.")
	task.do_job(tech.body)
	TEST_ASSERT(/datum/gas/plasma in scrubber.filter_types, "Plasma filter was not enabled.")
	scrubber.remove_filters(/datum/gas/plasma)
	var/recheck = task.plan_for(alarm)
	air.temperature = old_temp
	air.moles[/datum/gas/plasma] = 0
	air.garbage_collect()
	SSamas.air_alarms_adjusted -= alarm
	qdel(task)
	qdel(tech)
	TEST_ASSERT_EQUAL(recheck, AMAS_AIR_STEP_SCRUB, "Alarm preset masked a missing plasma filter.")

/datum/unit_test/amas_pump_distance/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/obj/machinery/space_heater/heat_pump/pump = allocate(/obj/machinery/space_heater/heat_pump, start)
	var/turf/distant = locate(start.x + 4, start.y, start.z)
	TEST_ASSERT_EQUAL(amas_pump_clearance(distant, get_area(pump)), 4, "A separated wall position was rejected.")
	TEST_ASSERT(!amas_pump_clearance(get_step(distant, WEST), get_area(pump)), "Pumps may cluster within four tiles.")
