/// Leadership's notes from a round on playtest snapshot 191
/datum/unit_test/amas_snap191
	abstract_type = /datum/unit_test/amas_snap191

/datum/unit_test/amas_snap191/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/datum/unit_test/amas_snap191/proc/make_unit(dx, dy, job_type, brain_type)
	var/datum/job/job = SSjob.get_job_type(job_type)
	var/mob/living/carbon/human/automaton = create_amas_automaton(tile(dx, dy), job)
	allocated += automaton
	var/datum/amas_brain/brain = new brain_type(automaton, tile(dx, dy), null, job)
	brain.paused = TRUE
	return brain

/// A patient in a paramedic's care is not the brig physician's to take, and the other way round
/datum/unit_test/amas_snap191/care_claims

/datum/unit_test/amas_snap191/care_claims/Run()
	var/datum/amas_brain/paramedic/medic = make_unit(0, 0, /datum/job/paramedic, /datum/amas_brain/paramedic)
	var/datum/amas_brain/paramedic/brig_physician/brig = make_unit(2, 0, /datum/job/security_medic, /datum/amas_brain/paramedic/brig_physician)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human/consistent, tile(1, 1))
	var/datum/amas_task/recover_body/rescue/rescue = new(medic)
	rescue.patient = patient
	rescue.target = tile(4, 4) // On the way to a bed, the target is the bed, not the patient
	medic.current_task = rescue
	var/list/claimed = SSamas.claimed_targets(/datum/amas_task/treat_brig_patient, brig)
	TEST_ASSERT(claimed[patient], "The brig physician could take a patient the paramedic was carrying.")
	claimed = SSamas.claimed_targets(/datum/amas_task/patrol, brig)
	TEST_ASSERT(!claimed[patient], "A patient in care blocked a task that gives no care.")
	medic.current_task = null
	qdel(rescue)

/// Things a friend takes off a unit, like a roboticist stripping it for repair, are remembered to put back on
/datum/unit_test/amas_snap191/friendly_strip

/datum/unit_test/amas_snap191/friendly_strip/Run()
	var/datum/amas_brain/medical/brain = make_unit(0, 0, /datum/job/doctor, /datum/amas_brain/medical)
	var/datum/amas_brain/medical/friend = make_unit(1, 0, /datum/job/doctor, /datum/amas_brain/medical)
	var/mob/living/helper = friend.body
	TEST_ASSERT(brain.on_our_side(helper), "The two test doctors were not on the same side.")
	var/obj/item/clothing/under/uniform = brain.body:w_uniform
	TEST_ASSERT_NOTNULL(uniform, "The test doctor had no uniform.")
	brain.on_body_stripped(brain.body, helper, uniform)
	TEST_ASSERT(brain.stripped_gear[WEAKREF(uniform)], "A uniform a friend took off was forgotten.")

/// The core shuts and unbolts the doors a grey tide left open
/datum/unit_test/amas_snap191/grey_tide

/datum/unit_test/amas_snap191/grey_tide/Run()
	var/obj/machinery/amas_ai_core/old_core = SSamas.ai_core
	var/obj/machinery/amas_ai_core/core = allocate(/obj/machinery/amas_ai_core, tile(3, 3))
	SSamas.ai_core = core
	// The core only works station doors, and the test room is not on the station
	var/turf/spot = get_safe_random_station_turf()
	TEST_ASSERT_NOTNULL(spot, "No station floor for the test door.")
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock/public, spot)
	door.open()
	sleep(door.animation_segment_delay("opening") || 1 SECONDS)
	door.bolt()
	var/area/room = get_area(door)
	var/fixed = SSamas.core_fix_grey_tide(list(room.type))
	SSamas.ai_core = old_core
	if(SSamas.player_ai_on_duty())
		return
	TEST_ASSERT(fixed >= 1, "The core left the grey tide's doors open.")
	TEST_ASSERT(!door.locked, "The core left a grey tide door bolted.")

/// A science unit defuses a loose anomaly, and leaves a stabilized one alone
/datum/unit_test/amas_snap191/anomaly

/datum/unit_test/amas_snap191/anomaly/Run()
	var/datum/amas_brain/science/automaton/brain = make_unit(0, 0, /datum/job/scientist, /datum/amas_brain/science/automaton)
	var/obj/effect/anomaly/flux/anomaly = new(tile(1, 0), 5 MINUTES)
	var/datum/amas_task/defuse_anomaly/task = new(brain)
	TEST_ASSERT(task.needs_job(anomaly), "A loose anomaly did not need defusing.")
	task.target = anomaly
	task.do_job(brain.body)
	TEST_ASSERT(QDELETED(anomaly), "The anomaly was still there after the science unit defused it.")
	var/obj/effect/anomaly/flux/stable = new(tile(2, 0), 5 MINUTES)
	stable.stabilize()
	TEST_ASSERT(!task.needs_job(stable), "A stabilized anomaly was taken for defusing.")
	qdel(stable)
	qdel(task)

/// A security baton is swung as a club at an animal, since a stun does nothing to it
/datum/unit_test/amas_snap191/baton_club

/datum/unit_test/amas_snap191/baton_club/Run()
	var/mob/living/basic/bee/bee = allocate(/mob/living/basic/bee, tile(1, 0))
	var/mob/living/carbon/human/officer = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	var/obj/item/melee/baton/security/loaded/baton = allocate(/obj/item/melee/baton/security/loaded)
	officer.put_in_hands(baton)
	baton.turn_on(officer)
	var/health_before = bee.health
	baton.melee_attack_chain(officer, bee, list(RIGHT_CLICK = TRUE))
	TEST_ASSERT(bee.health < health_before || QDELETED(bee) || bee.stat == DEAD, "A baton swung as a club did not hurt a bee.")

/// Untrained crew get away from an attacker with a gun out instead of trading punches
/datum/unit_test/amas_snap191/no_brawling_gunmen

/datum/unit_test/amas_snap191/no_brawling_gunmen/Run()
	var/datum/amas_brain/medical/brain = make_unit(0, 0, /datum/job/doctor, /datum/amas_brain/medical)
	var/mob/living/carbon/human/gunman = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	var/obj/item/gun/ballistic/automatic/pistol/gun = allocate(/obj/item/gun/ballistic/automatic/pistol)
	gunman.put_in_hands(gun)
	brain.last_hit_at = world.time
	TEST_ASSERT(!brain.should_fight_back(gunman), "A doctor chose to punch someone holding a gun.")

/// Any unit clears a wooden barricade: with a crowbar it pries the planks off, without one it beats them down
/datum/unit_test/amas_snap191/barricade

/datum/unit_test/amas_snap191/barricade/Run()
	var/datum/amas_brain/medical/brain = make_unit(0, 0, /datum/job/doctor, /datum/amas_brain/medical)
	for(var/obj/item/tool in brain.body.get_all_contents())
		if(tool.tool_behaviour == TOOL_CROWBAR)
			qdel(tool)
	var/obj/structure/barricade/wooden/crude/planks = allocate(/obj/structure/barricade/wooden/crude, tile(1, 0))
	brain.obstruction = get_turf(planks)
	for(var/i in 1 to 20)
		if(QDELETED(planks))
			break
		TEST_ASSERT(brain.clear_barricade(planks), "A unit with no crowbar did nothing about a plank barricade.")
		brain.finish_obstruction_work(planks)
	TEST_ASSERT(QDELETED(planks), "A unit with no crowbar could not beat down a plank barricade.")
	var/obj/structure/barricade/wooden/sturdy = allocate(/obj/structure/barricade/wooden, tile(1, 0))
	var/obj/item/crowbar/bar = allocate(/obj/item/crowbar)
	brain.free_a_hand()
	TEST_ASSERT(brain.body.put_in_hands(bar), "The test doctor could not take the crowbar.")
	TEST_ASSERT(brain.clear_barricade(sturdy), "A unit with a crowbar did nothing about a barricade.")
	TEST_ASSERT(brain.prying_planks, "A unit with a crowbar swung at the barricade instead of prying it.")
	brain.finish_obstruction_work(sturdy)
	TEST_ASSERT(QDELETED(sturdy), "Prying did not take the barricade down.")
	brain.obstruction = null

/// A unit blocked by planks picks up a crowbar lying close by
/datum/unit_test/amas_snap191/barricade_fetch

/datum/unit_test/amas_snap191/barricade_fetch/Run()
	var/datum/amas_brain/medical/brain = make_unit(0, 0, /datum/job/doctor, /datum/amas_brain/medical)
	for(var/obj/item/tool in brain.body.get_all_contents())
		if(tool.tool_behaviour == TOOL_CROWBAR)
			qdel(tool)
	brain.free_a_hand()
	var/obj/structure/barricade/wooden/planks = allocate(/obj/structure/barricade/wooden, tile(1, 0))
	var/obj/item/crowbar/bar = allocate(/obj/item/crowbar, tile(0, 1))
	brain.obstruction = get_turf(planks)
	TEST_ASSERT_EQUAL(brain.find_loose_crowbar(), bar, "The unit did not see the crowbar lying beside it.")
	brain.fetch_barricade_bar(planks)
	TEST_ASSERT_EQUAL(bar.loc, brain.body, "The unit did not pick up the crowbar beside it.")
	TEST_ASSERT(brain.clear_barricade(planks) && brain.prying_planks, "The unit did not pry with the crowbar it picked up.")
	brain.drop_obstruction("test over")
