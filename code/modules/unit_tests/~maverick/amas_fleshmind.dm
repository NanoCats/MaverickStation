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
