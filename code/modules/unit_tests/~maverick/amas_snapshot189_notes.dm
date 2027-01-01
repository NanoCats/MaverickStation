/// Leadership's notes from a round on playtest snapshot 189
/datum/unit_test/amas_snap189
	abstract_type = /datum/unit_test/amas_snap189

/datum/unit_test/amas_snap189/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// A janitor with a crowbar pries a dark airlock open; without one, or with the door bolted, it stays shut
/datum/unit_test/amas_snap189/pry_dark_doors

/datum/unit_test/amas_snap189/pry_dark_doors/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(tile(0, 0), janitor)
	allocated += automaton
	var/datum/amas_brain/janitor/brain = new(automaton, tile(0, 0), null, janitor)
	brain.paused = TRUE
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock/public, tile(1, 0))
	door.set_machine_stat(door.machine_stat | NOPOWER)
	TEST_ASSERT(!door.hasPower(), "The test airlock still had power.")
	for(var/obj/item/tool in automaton.get_all_contents())
		if(tool.tool_behaviour == TOOL_CROWBAR)
			qdel(tool)
	brain.pry_tool_checked_at = -INFINITY
	TEST_ASSERT(!amas_may_pry(door, automaton), "A janitor with no crowbar could pry a door.")
	var/obj/item/crowbar/bar = allocate(/obj/item/crowbar)
	automaton.put_in_hands(bar)
	brain.pry_tool_checked_at = -INFINITY
	TEST_ASSERT(amas_may_pry(door, automaton), "A janitor with a crowbar could not pry a dark public airlock.")
	door.locked = TRUE
	TEST_ASSERT(!amas_may_pry(door, automaton), "A janitor could pry a bolted door.")
	door.locked = FALSE
	door.Bumped(automaton)
	sleep(door.animation_segment_delay("opening") || 1 SECONDS)
	TEST_ASSERT(!door.density, "Walking into a dark airlock with a crowbar did not pry it open.")

/// The warden watches his monitor from the chair square in front of it, not from a corner
/datum/unit_test/amas_snap189/warden_chair

/datum/unit_test/amas_snap189/warden_chair/Run()
	var/obj/machinery/computer/crew/console = allocate(/obj/machinery/computer/crew, tile(1, 1))
	console.setDir(SOUTH)
	var/obj/structure/chair/chair = allocate(/obj/structure/chair, tile(1, 0))
	chair.setDir(NORTH)
	var/datum/amas_brain/security/warden/warden = amas_test_responder(tile(0, 0), /datum/job/warden, /datum/amas_brain/security/warden)
	allocated += warden.body
	warden.paused = TRUE
	var/datum/amas_task/man_post/post = new(warden)
	post.target = console
	TEST_ASSERT_EQUAL(post.interaction_spot(console), tile(1, 0), "The warden did not pick the chair in front of the console.")
	warden.body.forceMove(tile(1, 0))
	post.act_from_range(warden.body)
	TEST_ASSERT_EQUAL(warden.body.buckled, chair, "The warden did not sit in the chair at the console.")
	post.on_end(warden.body)
	TEST_ASSERT_NULL(warden.body.buckled, "The warden stayed in the chair after leaving the post.")
	qdel(post)

/// A room that turns a unit away keeps it away, longer each time, and fire keeps it out of the whole room
/datum/unit_test/amas_snap189/danger_room

/datum/unit_test/amas_snap189/danger_room/Run()
	var/datum/amas_brain/generic/unit = amas_test_responder(tile(0, 0), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += unit.body
	unit.paused = TRUE
	var/area/room = get_area(tile(0, 0))
	var/first = unit.note_driven_off(room)
	var/second = unit.note_driven_off(room)
	TEST_ASSERT(second > first, "A room that turned a unit away twice did not keep it away longer the second time.")
	unit.note_danger(AMAS_REASON_FIRE, "test", tile(0, 0), 1 MINUTES)
	TEST_ASSERT(unit.in_danger_zone(tile(AMAS_HAZARD_RADIUS + 2, 0)) || get_area(tile(AMAS_HAZARD_RADIUS + 2, 0)) != room, "Fire did not keep the unit out of the whole room.")
	TEST_ASSERT(unit.danger_until >= world.time + 1 MINUTES - 1, "The wait after the room turned the unit away was not kept.")

/// A crate of iron counts as silo stock, and ore the silo is short of weighs more
/datum/unit_test/amas_snap189/needed_sheets

/datum/unit_test/amas_snap189/needed_sheets/Run()
	if(QDELETED(GLOB.ore_silo_default))
		return
	var/obj/machinery/ore_silo/silo = GLOB.ore_silo_default
	var/iron_had = silo.materials.get_material_amount(/datum/material/iron)
	silo.materials.use_amount_mat(iron_had, /datum/material/iron)
	// The test room is not part of the station, and only station crates count
	var/turf/station_spot = get_safe_random_station_turf()
	if(isnull(station_spot))
		silo.materials.insert_amount_mat(iron_had, /datum/material/iron)
		return
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, station_spot)
	new /obj/item/stack/sheet/iron/fifty(crate)
	crate.close()
	TEST_ASSERT(amas_is_stock_crate(crate), "A closed crate of iron was not stock for a silo with no iron.")
	TEST_ASSERT(amas_silo_short_of_basics(), "A silo with no iron did not count as short of the basics.")
	var/list/weights = amas_needed_ore_weights(list(/obj/item/stack/ore/iron = 10, /obj/item/stack/ore/diamond = 10))
	TEST_ASSERT(weights[/obj/item/stack/ore/iron] > 10, "Iron ore did not weigh more for a silo with no iron.")
	silo.materials.insert_amount_mat(iron_had, /datum/material/iron)

/// A crew unit killed with nobody watching is still reported: the warden, or the nearest free officer, goes to look
/datum/unit_test/amas_snap189/unit_down_reported

/datum/unit_test/amas_snap189/unit_down_reported/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(2, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	for(var/datum/amas_brain/security/warden/warden in SSamas.all_brains())
		return
	SSamas.report_unit_down(victim)
	TEST_ASSERT(istype(officer.current_task, /datum/amas_task/respond), "No officer went to look where a unit went dark with nobody watching.")

/// An atmos tech comes with a holofan and puts one in an open doorway into a room with no air
/datum/unit_test/amas_snap189/doorway_holofan

/datum/unit_test/amas_snap189/doorway_holofan/Run()
	var/datum/amas_brain/atmospherics/tech = amas_test_responder(tile(0, 0), /datum/job/atmospheric_technician, /datum/amas_brain/atmospherics)
	allocated += tech.body
	tech.paused = TRUE
	TEST_ASSERT(tech.has_holofan(), "An atmos automaton started without a holofan projector.")
	var/turf/open/bad_side = tile(3, 0)
	bad_side.air.remove_ratio(1)
	TEST_ASSERT(amas_bad_air(bad_side), "A tile with its air taken out did not count as bad air.")
	TEST_ASSERT(!amas_bad_air(tile(1, 0)), "An ordinary tile counted as bad air.")

/// An EMP hits an automaton like it hits a synth: it is knocked about, not untouched
/datum/unit_test/amas_snap189/automaton_emp

/datum/unit_test/amas_snap189/automaton_emp/Run()
	var/datum/job/janitor = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/automaton = create_amas_automaton(tile(0, 0), janitor)
	allocated += automaton
	var/health_before = automaton.health
	automaton.emp_act(EMP_HEAVY)
	var/affected = automaton.health < health_before || automaton.IsKnockdown() || automaton.IsParalyzed() || automaton.IsStun() || HAS_TRAIT(automaton, TRAIT_INCAPACITATED) || length(automaton.get_disabled_limbs())
	TEST_ASSERT(affected, "A heavy EMP left an automaton untouched (health [automaton.health] of [health_before]).")

/// A solar ejection about to burst makes nearby work unsafe
/datum/unit_test/amas_snap189/cme_hazard

/datum/unit_test/amas_snap189/cme_hazard/Run()
	TEST_ASSERT_NULL(amas_cme_near(tile(0, 0)), "A spot counted as near a solar ejection with none about.")
	var/obj/effect/cme/bubble = allocate(/obj/effect/cme, tile(2, 2))
	TEST_ASSERT_EQUAL(amas_cme_near(tile(0, 0)), bubble, "A spot beside a solar ejection did not count as near it.")
	bubble.neutralized = TRUE

/// Work walled in on every side is worked from the nearest floor, only while nobody watches
/datum/unit_test/amas_snap189/boxed_in

/datum/unit_test/amas_snap189/boxed_in/Run()
	var/turf/work = tile(2, 2)
	for(var/direction in GLOB.cardinals)
		var/turf/side = get_step(work, direction)
		side.ChangeTurf(/turf/closed/wall)
	var/obj/item/thing = allocate(/obj/item/wrench, work)
	TEST_ASSERT(amas_boxed_in(work), "A tile walled in on every side did not count as boxed in.")
	var/datum/amas_brain/generic/unit = amas_test_responder(tile(0, 0), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += unit.body
	unit.paused = TRUE
	TEST_ASSERT(unit.plan_boxed_in(thing), "No plan to reach boxed-in work from nearby floor.")
	unit.body.forceMove(unit.boxed_stand)
	TEST_ASSERT(unit.reach_boxed_in(thing), "A unit at its planned floor could not reach the boxed-in work with nobody watching.")
	for(var/direction in GLOB.cardinals)
		var/turf/side = get_step(work, direction)
		side.ChangeTurf(/turf/open/floor/iron)

/// Cyborgs get more than one upgrade over a shift: each model has a plan, and a fitted upgrade is not fitted again
/datum/unit_test/amas_snap189/borg_upgrade_plan

/datum/unit_test/amas_snap189/borg_upgrade_plan/Run()
	var/mob/living/silicon/robot/model/miner/unit = allocate(/mob/living/silicon/robot/model/miner, tile(0, 0))
	var/first = amas_borg_design(unit)
	TEST_ASSERT_NOTNULL(first, "A mining cyborg had no upgrade to work toward.")
	unit.amas_upgrades_fitted[first] = TRUE
	var/second = amas_borg_design(unit)
	TEST_ASSERT_NOTNULL(second, "A mining cyborg had only one upgrade in its plan.")
	TEST_ASSERT(second != first, "A fitted upgrade came up again.")
