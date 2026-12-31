/// Fleshmind creatures are AMAS monsters, units who see wireweed note it for the engineers, and engineers have the job
/datum/unit_test/amas_fleshmind

/datum/unit_test/amas_fleshmind/Run()
	var/turf/near = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/mob/living/basic/fleshmind/slicer/slicer = allocate(/mob/living/basic/fleshmind/slicer, near)
	TEST_ASSERT(istype(amas_monster_of(slicer), /datum/amas_monster/fleshmind), "A fleshmind slicer is not on the AMAS monster list.")
	TEST_ASSERT(amas_is_creature(slicer), "A fleshmind slicer does not count as a creature to put down.")
	var/datum/amas_monster/fleshmind_tyrant/tyrant_entry = locate() in GLOB.amas.monsters
	TEST_ASSERT_NOTNULL(tyrant_entry, "The Tyrant is not on the AMAS monster list.")
	TEST_ASSERT(tyrant_entry.mob_types[/mob/living/basic/fleshmind/tyrant], "The Tyrant entry does not match the Tyrant.")
	qdel(slicer)

	var/weeds_before = SSamas.active_wireweed
	var/obj/structure/fleshmind/wireweed/weed = allocate(/obj/structure/fleshmind/wireweed, near)
	TEST_ASSERT_EQUAL(SSamas.active_wireweed, weeds_before + 1, "New wireweed was not counted.")
	TEST_ASSERT(amas_fleshmind_active(), "AMAS did not notice the wireweed.")

	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor_body = create_amas_automaton(run_loc_floor_bottom_left, janitor_job)
	allocated += janitor_body
	var/datum/amas_brain/janitor/janitor = new(janitor_body, run_loc_floor_bottom_left, null, janitor_job)
	STOP_PROCESSING(SSprocessing, janitor)
	SSamas.wireweed_reports.Cut()
	janitor.survey_wireweed()
	// Units only look out for wireweed on the station. Some test maps put the test room on a level of its own.
	if(is_station_level(run_loc_floor_bottom_left.z))
		TEST_ASSERT(weed in SSamas.wireweed_reports, "A unit next to wireweed did not report it.")
	// Held inside a fleshmind mob, the unit does nothing for the crew, and gets back to work once it is out
	var/mob/living/basic/fleshmind/slicer/holder = allocate(/mob/living/basic/fleshmind/slicer, near)
	janitor_body.forceMove(holder)
	TEST_ASSERT(!janitor.can_work(), "A unit inside a fleshmind creature still works for the crew.")
	janitor.set_doing("Mopping")
	TEST_ASSERT(janitor.doing_text in GLOB.amas.lines["fleshmind_status"], "A unit the Fleshmind holds shows its normal status.")
	janitor.refresh_status()
	TEST_ASSERT_EQUAL(janitor.status_state, AMAS_STATUS_WORKING, "A unit the Fleshmind holds does not read as working.")
	TEST_ASSERT_NOTNULL(LAZYACCESS(holder.hud_list, AMAS_STATUS_HUD), "The fleshmind creature holding a unit shows no status light.")
	janitor_body.forceMove(run_loc_floor_bottom_left)
	qdel(holder)
	TEST_ASSERT(!janitor.taken_by_fleshmind(), "A unit out of the fleshmind creature still counts as taken.")
	janitor.refresh_status()
	TEST_ASSERT_NULL(janitor.fleshmind_status, "A freed unit still shows the Fleshmind's status.")
	qdel(janitor)

	// An NPC Wirepriest stands next to the same wireweed and reports nothing: it never calls in its own Fleshmind
	var/mob/living/carbon/human/consistent/priest_body = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/wire_priest/priest = new(priest_body, run_loc_floor_bottom_left)
	STOP_PROCESSING(SSprocessing, priest)
	SSamas.wireweed_reports.Cut()
	priest.survey_wireweed()
	TEST_ASSERT(!length(SSamas.wireweed_reports), "An NPC Wirepriest reported wireweed.")
	TEST_ASSERT(!priest.reports_fleshmind(), "An NPC Wirepriest counts as a Fleshmind witness.")
	qdel(priest)

	qdel(weed)
	TEST_ASSERT_EQUAL(SSamas.active_wireweed, weeds_before, "Removed wireweed was still counted.")
	TEST_ASSERT(!(weed in SSamas.wireweed_reports), "Removed wireweed stayed on the engineers' list.")

	var/list/engineering_tasks = amas_add_wireweed_task(list(/datum/amas_task/recharge, /datum/amas_task/seal_hull, /datum/amas_task/patrol))
	TEST_ASSERT_EQUAL(engineering_tasks.Find(/datum/amas_task/cut_wireweed), 3, "Engineers do not cut wireweed right after sealing hull breaches.")

	// The Spawn Wire Priest event falls back to the NPC Wirepriest when no ghost takes the role
	var/datum/round_event/ghost_role/wire_priest/summon = /datum/round_event/ghost_role/wire_priest
	TEST_ASSERT_EQUAL(initial(summon.wild_type), /mob/living/carbon/human/pve_wirepriest, "The Spawn Wire Priest event has no NPC fallback.")

	// Engineering cyborgs carry cutting jaws and an omnitool, not plain wirecutters, and can still cut wireweed
	var/mob/living/silicon/robot/model/engineering/engiborg = allocate(/mob/living/silicon/robot/model/engineering, run_loc_floor_bottom_left)
	TEST_ASSERT_NOTNULL(amas_wirecutting_tool(engiborg), "An engineering cyborg has nothing to cut wireweed with.")

	// Only a creature right next to wireweed keeps engineers off it, and a lone tile is an edge
	var/obj/structure/fleshmind/wireweed/edge_weed = allocate(/obj/structure/fleshmind/wireweed, run_loc_floor_bottom_left)
	TEST_ASSERT(amas_wireweed_edge(edge_weed), "A lone wireweed tile does not count as an edge.")
	var/mob/living/basic/fleshmind/slicer/far_slicer = allocate(/mob/living/basic/fleshmind/slicer, run_loc_floor_top_right)
	if(get_dist(edge_weed, far_slicer) > AMAS_WIREWEED_CREATURE_RANGE)
		TEST_ASSERT_NULL(amas_wireweed_guard(edge_weed), "A creature across the room keeps engineers off wireweed.")
	far_slicer.forceMove(near)
	TEST_ASSERT_NOTNULL(amas_wireweed_guard(edge_weed), "A creature right next to wireweed does not keep engineers off it.")

	// Security hunts the Fleshmind right after searching for suspects
	var/list/security_tasks = amas_add_fleshmind_sweep(list(/datum/amas_task/seize_contraband, /datum/amas_task/search, /datum/amas_task/patrol))
	TEST_ASSERT_EQUAL(security_tasks.Find(/datum/amas_task/sweep_fleshmind), 3, "Security does not hunt the Fleshmind right after searching for suspects.")
