/// AMAS units count toward the population that random events and antagonists check before they roll
/datum/unit_test/amas_event_population

/datum/unit_test/amas_event_population/Run()
	var/turf/open/spot
	for(var/i in 1 to 20)
		var/turf/open/candidate = get_safe_random_station_turf_equal_weight()
		if(candidate && !engaged_role_play_check(candidate, station = TRUE, dorms = TRUE))
			spot = candidate
			break
	if(isnull(spot))
		TEST_NOTICE(src, "This map has no station floor outside the dorms, so there is nothing to test.")
		return
	SSgamemode.update_crew_infos()
	var/players_before = SSgamemode.active_players
	var/crew_before = SSgamemode.active_crew
	var/security_before = SSgamemode.sec_crew

	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/body = create_amas_automaton(spot, job)
	allocated += body
	var/datum/amas_brain/security/officer = new(body, spot, null, job)
	STOP_PROCESSING(SSprocessing, officer)
	SSgamemode.update_crew_infos()
	TEST_ASSERT_EQUAL(SSgamemode.active_players, players_before + 1, "An AMAS officer did not count as an active player for events.")
	TEST_ASSERT_EQUAL(SSgamemode.active_crew, crew_before + 1, "An AMAS officer on the station did not count as active crew for events.")
	TEST_ASSERT_EQUAL(SSgamemode.sec_crew, security_before + 1, "An AMAS officer did not count as security for events.")

	body.death()
	SSgamemode.update_crew_infos()
	TEST_ASSERT_EQUAL(SSgamemode.active_players, players_before, "A dead AMAS officer still counted for events.")

/// Crew who see a voidwalker scream and run, call it in and ask for blue alert. Security goes after it. Out in space, unseen, nobody reacts.
/datum/unit_test/amas_monster_sighting
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_monster_sighting/Run()
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.clear_pending_alert()
	SSamas.monster_callouts.Cut()
	amas_test_reset_wanted()

	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/janitor_body = create_amas_automaton(run_loc_floor_bottom_left, janitor_job)
	allocated += janitor_body
	var/datum/amas_brain/janitor/janitor = new(janitor_body, run_loc_floor_bottom_left, null, janitor_job)
	STOP_PROCESSING(SSprocessing, janitor)

	var/turf/near = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/mob/living/basic/voidwalker/walker = allocate(/mob/living/basic/voidwalker, near)
	TEST_ASSERT_EQUAL(amas_hazard_description(walker), "a voidwalker", "The radio disclosed the voidwalker's personal name.")
	TEST_ASSERT(istype(amas_monster_of(walker), /datum/amas_monster/voidwalker), "A voidwalker is not on the AMAS monster list.")
	TEST_ASSERT(amas_is_creature(walker), "A voidwalker does not count as a creature to put down.")
	TEST_ASSERT(!amas_is_lawful_subject(walker), "A voidwalker counted as someone to arrest.")

	// Hidden: nobody reacts
	walker.alpha = 0
	TEST_ASSERT(!amas_is_dangerous_wildlife(walker), "A see-through voidwalker counted as dangerous.")
	janitor.check_danger()
	TEST_ASSERT(!istype(janitor.current_task, /datum/amas_task/flee), "The janitor ran from a voidwalker it could not see.")
	TEST_ASSERT(isnull(SSamas.monster_callouts[REF(walker)]), "A voidwalker nobody could see was called in.")

	// In plain sight: the janitor runs and calls it in, and the core raises blue
	walker.alpha = 255
	TEST_ASSERT(amas_is_dangerous_wildlife(walker), "A voidwalker in plain sight did not count as dangerous.")
	janitor.check_danger()
	var/datum/amas_task/flee/flee = janitor.current_task
	TEST_ASSERT(istype(flee), "The janitor did not run from a voidwalker, it was [janitor.current_task ? janitor.current_task.describe() : "idle"].")
	TEST_ASSERT_EQUAL(flee.threat_ref?.resolve(), walker, "The janitor ran from something other than the voidwalker.")
	TEST_ASSERT(flee.still_needed(), "The janitor stopped running straight away.")
	TEST_ASSERT_NOTNULL(SSamas.monster_callouts[REF(walker)], "The janitor did not call in the voidwalker.")
	TEST_ASSERT(SSsecurity_level.get_current_level_as_number() >= SEC_LEVEL_BLUE || SSamas.pending_alert_level >= SEC_LEVEL_BLUE, "Nobody asked for blue alert after a voidwalker was sighted.")

	// Security goes after it
	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/turf/post = locate(run_loc_floor_bottom_left.x, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(post, officer_job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, post, null, officer_job)
	STOP_PROCESSING(SSprocessing, officer)
	officer.check_danger()
	TEST_ASSERT(istype(officer.current_task, /datum/amas_task/cull_wildlife), "The officer did not go after the voidwalker, it was [officer.current_task ? officer.current_task.describe() : "idle"].")
	TEST_ASSERT_EQUAL(officer.current_task.target, walker, "The officer went after the wrong thing.")

	// It takes someone with an AMAS unit watching: amber alert, never red
	SSamas.manual_alert_at = null
	SSamas.clear_pending_alert()
	SSsecurity_level.set_level(SEC_LEVEL_BLUE, FALSE)
	SSamas.manual_alert_at = null
	SSamas.monster_struck(walker, janitor_body, "took")
	TEST_ASSERT(SSsecurity_level.get_current_level_as_number() >= SEC_LEVEL_AMBER || SSamas.pending_alert_level >= SEC_LEVEL_AMBER, "Nobody asked for amber alert after a voidwalker took someone in sight of AMAS.")
	TEST_ASSERT(SSsecurity_level.get_current_level_as_number() < SEC_LEVEL_RED && !(SSamas.pending_alert_level >= SEC_LEVEL_RED), "A voidwalker taking someone went all the way to red alert.")

/datum/unit_test/amas_monster_sighting/Destroy()
	SSamas.ai_core = old_core
	SSamas.clear_pending_alert()
	SSamas.manual_alert_at = null
	SSamas.monster_callouts.Cut()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	return ..()

/// The voidwalker the game runs by itself picks someone near space, drags them out through a window once they are down, and takes them
/datum/unit_test/amas_wild_voidwalker
	/// Turfs the test made into space, to put back
	var/list/spaced = list()

/datum/unit_test/amas_wild_voidwalker/proc/make_space(dx, dy)
	var/turf/spot = locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)
	spaced[spot] = spot.type
	return spot.ChangeTurf(/turf/open/space)

/datum/unit_test/amas_wild_voidwalker/proc/floor_at(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// Sets the walker on someone, as if it had just picked them
/datum/unit_test/amas_wild_voidwalker/proc/hunt(datum/ai_controller/basic_controller/wild_monster/voidwalker/brain, mob/living/carbon/human/prey)
	brain.prey_ref = WEAKREF(prey)
	brain.hunting_since = world.time
	brain.next_prey_scan = world.time + 1 MINUTES

/// Thinks, with its attack ready as if time had passed
/datum/unit_test/amas_wild_voidwalker/proc/think(datum/ai_controller/basic_controller/wild_monster/voidwalker/brain)
	var/mob/living/walker = brain.pawn
	walker.next_move = 0
	walker.next_click = 0
	brain.think()

/// Thinks, then takes steps until the walk ends or runs long
/datum/unit_test/amas_wild_voidwalker/proc/walk_out(datum/ai_controller/basic_controller/wild_monster/voidwalker/brain)
	think(brain)
	var/steps = 0
	while(length(brain.path) && steps++ < 10)
		brain.take_step()

/datum/unit_test/amas_wild_voidwalker/Run()
	// Row 0: a victim on the floor, open floor, then space
	var/turf/open/space/first_space = make_space(3, 0)
	make_space(4, 0)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent, floor_at(0, 0))
	var/mob/living/basic/voidwalker/wild/walker = allocate(/mob/living/basic/voidwalker/wild, floor_at(1, 0))
	var/datum/ai_controller/basic_controller/wild_monster/voidwalker/brain = walker.ai_controller
	TEST_ASSERT(istype(brain), "The wild voidwalker has no controller of its own.")

	// It picks someone with space close by
	TEST_ASSERT(brain.is_prey(victim), "Someone next to a voidwalker did not count as prey.")
	TEST_ASSERT_EQUAL(brain.space_near(get_turf(victim), AMAS_VOIDWALKER_EXIT_RANGE), first_space, "The voidwalker did not find the space next to its prey.")
	TEST_ASSERT_NOTNULL(brain.pick_prey(), "The voidwalker picked nobody with prey right next to it.")

	// Awake and next to it: it swings
	hunt(brain, victim)
	var/oxy_before = victim.get_oxy_loss()
	think(brain)
	TEST_ASSERT(victim.get_oxy_loss() > oxy_before, "The voidwalker did not hit someone awake next to it.")

	// Someone who does not breathe, like a synth, gets hit for real instead of choked
	ADD_TRAIT(victim, TRAIT_NOBREATH, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!amas_can_be_choked(victim), "Someone who does not breathe still counted as someone the voidwalker could choke.")
	var/brute_before = victim.get_brute_loss()
	think(brain)
	TEST_ASSERT(victim.get_brute_loss() > brute_before, "The voidwalker did not hit someone who does not breathe for real damage.")
	REMOVE_TRAIT(victim, TRAIT_NOBREATH, TRAIT_SOURCE_UNIT_TESTS)
	victim.set_brute_loss(0)

	// Down, but on the floor: it drags them out to space, one step past them
	victim.set_oxy_loss(0)
	victim.Unconscious(2 MINUTES)
	TEST_ASSERT(IS_UNCONSCIOUS_OR_CRIT(victim), "The test could not knock the victim out.")
	think(brain)
	TEST_ASSERT_EQUAL(walker.pulling, victim, "The voidwalker did not grab someone knocked out next to it.")
	walk_out(brain)
	TEST_ASSERT(isspaceturf(get_turf(walker)), "The voidwalker did not head out to space with its prey.")
	walk_out(brain)
	TEST_ASSERT(isspaceturf(get_turf(victim)), "The voidwalker did not pull its prey out into space, they are at [get_turf(victim)].")

	// Out in space: it lets go and takes them
	think(brain)
	TEST_ASSERT(isnull(walker.pulling), "The voidwalker kept dragging someone it could take.")
	TEST_ASSERT(walker.kidnapping, "The voidwalker did not take someone out in space.")
	walker.kidnapping = FALSE

	// Row 2: a window between the prey and space. It pulls them through.
	victim.forceMove(floor_at(0, 2))
	walker.forceMove(floor_at(1, 2))
	allocate(/obj/structure/grille, floor_at(2, 2))
	allocate(/obj/structure/window/fulltile, floor_at(2, 2))
	make_space(3, 2)
	make_space(4, 2)
	brain.drop_prey()
	hunt(brain, victim)
	think(brain)
	TEST_ASSERT_EQUAL(walker.pulling, victim, "The voidwalker did not grab someone knocked out next to it by a window.")
	walk_out(brain)
	walk_out(brain)
	TEST_ASSERT(isspaceturf(get_turf(victim)), "The voidwalker did not pull its prey out through the window, they are at [get_turf(victim)].")

	// Badly hurt, it drops everything and goes back to space
	victim.forceMove(floor_at(0, 4))
	walker.forceMove(floor_at(1, 4))
	brain.drop_prey()
	hunt(brain, victim)
	walker.apply_damage(walker.maxHealth * 0.8, BRUTE)
	think(brain)
	TEST_ASSERT(brain.retreating, "A badly hurt voidwalker did not fall back.")
	TEST_ASSERT_NULL(brain.prey_ref, "A badly hurt voidwalker kept after its prey.")
	TEST_ASSERT(length(brain.path), "A badly hurt voidwalker did not head for space.")

	// Out in space, it looks for somewhere well away from the fight, and a spot by the station or close by will not do
	TEST_ASSERT(!brain.is_hideout(floor_at(0, 4), 1, floor_at(4, 2)), "A spot a few tiles from the fight counted as a place to hide and heal.")
	TEST_ASSERT(!brain.is_hideout(floor_at(4, 4), 1, floor_at(0, 0)), "A spot on the station floor counted as a place to hide and heal.")

	// Ghosts can find and follow it, though nobody plays it
	var/datum/orbit_menu/menu = new
	var/datum/point_of_interest/mob_poi/poi = new(walker)
	TEST_ASSERT(menu.validate_mob_poi(poi), "Ghosts could not find the wild voidwalker in the orbit menu.")
	qdel(poi)
	qdel(menu)

/datum/unit_test/amas_wild_voidwalker/Destroy()
	for(var/turf/spot as anything in spaced)
		spot.ChangeTurf(spaced[spot])
	spaced = null
	return ..()

/// Monsters the game runs head straight for where they are going, so a long trip does not run out of search budget
/datum/unit_test/amas_wild_monster_route

/datum/unit_test/amas_wild_monster_route/Run()
	var/mob/living/basic/voidwalker/wild/walker = allocate(/mob/living/basic/voidwalker/wild, run_loc_floor_bottom_left)
	var/datum/ai_controller/basic_controller/wild_monster/voidwalker/brain = walker.ai_controller
	var/list/route = brain.find_route(run_loc_floor_bottom_left, run_loc_floor_top_right)
	var/shortest = abs(run_loc_floor_top_right.x - run_loc_floor_bottom_left.x) + abs(run_loc_floor_top_right.y - run_loc_floor_bottom_left.y)
	TEST_ASSERT_EQUAL(length(route), shortest, "The route across the test room is not the shortest one.")
	TEST_ASSERT_EQUAL(route[length(route)], run_loc_floor_top_right, "The route does not end where it was going.")
	var/list/beside = brain.find_route(run_loc_floor_bottom_left, run_loc_floor_top_right, adjacent = TRUE)
	TEST_ASSERT_EQUAL(length(beside), shortest - 1, "The route to beside the far corner is not one step shorter.")
	TEST_ASSERT(brain.go_to(run_loc_floor_top_right), "The voidwalker found no way across the test room.")
	brain.stop_walking()

/// Round two of snapshot 128: a hurt voidwalker with no way out to space stood still and died. Cornered, it fights back.
/datum/unit_test/amas_wild_voidwalker_cornered

/datum/unit_test/amas_wild_voidwalker_cornered/Run()
	var/turf/middle = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/basic/voidwalker/wild/walker = allocate(/mob/living/basic/voidwalker/wild, middle)
	var/datum/ai_controller/basic_controller/wild_monster/voidwalker/brain = walker.ai_controller
	if(brain.space_near(middle, AMAS_VOIDWALKER_HUNT_RANGE))
		TEST_NOTICE(src, "This map's test room opens onto space, so the voidwalker is never cornered here.")
		return
	var/mob/living/carbon/human/consistent/guard = allocate(/mob/living/carbon/human/consistent, locate(middle.x + 1, middle.y, middle.z))
	walker.apply_damage(walker.maxHealth * 0.8, BRUTE)
	walker.next_move = 0
	walker.next_click = 0
	var/oxy_before = guard.get_oxy_loss()
	brain.think()
	TEST_ASSERT(brain.retreating, "A badly hurt voidwalker did not try to fall back.")
	TEST_ASSERT(guard.get_oxy_loss() > oxy_before, "A hurt voidwalker with no way out to space did not fight the guard next to it.")

/// A wild voidwalker with nobody by a window turns the hull next to them into glass, and the windows it passed through
/// firm up again even if it dies before they do
/datum/unit_test/amas_wild_voidwalker_breach
	/// Turfs the test changed, to put back
	var/list/changed = list()

/datum/unit_test/amas_wild_voidwalker_breach/proc/floor_at(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/datum/unit_test/amas_wild_voidwalker_breach/proc/change(dx, dy, new_type)
	var/turf/spot = floor_at(dx, dy)
	if(!changed[spot])
		changed[spot] = spot.type
	return spot.ChangeTurf(new_type)

/datum/unit_test/amas_wild_voidwalker_breach/Run()
	// A wall down column 3 with space outside it in column 4
	for(var/dy in 0 to 4)
		change(3, dy, /turf/closed/wall)
		change(4, dy, /turf/open/space)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent, floor_at(2, 2))
	var/mob/living/basic/voidwalker/wild/walker = allocate(/mob/living/basic/voidwalker/wild, floor_at(2, 1))
	var/datum/ai_controller/basic_controller/wild_monster/voidwalker/brain = walker.ai_controller
	walker.can_do_abductions = TRUE
	walker.conversions_remaining = 1
	COOLDOWN_RESET(walker, wall_conversion)

	// Nobody is by a window, but it can break through the hull next to them
	TEST_ASSERT(brain.can_breach(), "The test could not ready the voidwalker to turn a wall into glass.")
	TEST_ASSERT_NULL(brain.space_near(get_turf(victim), AMAS_VOIDWALKER_EXIT_RANGE), "The test room let the voidwalker reach space without breaking a wall.")
	TEST_ASSERT_EQUAL(brain.pick_prey(), victim, "The voidwalker did not pick someone it could reach by breaking the hull.")
	TEST_ASSERT(istype(brain.breach_wall, /turf/closed/wall) && brain.outside_of(brain.breach_wall), "The voidwalker did not pick a hull wall to break through, it picked [brain.breach_wall].")

	// Beside the wall, it turns it to glass
	var/turf/closed/wall/target = floor_at(3, 1)
	brain.breach_wall = target
	brain.prey_ref = WEAKREF(victim)
	brain.hunting_since = world.time
	brain.next_prey_scan = world.time + 1 MINUTES
	walker.next_move = 0
	brain.think()
	TEST_ASSERT(brain.converting, "A voidwalker beside the hull wall did not start turning it into glass.")
	var/waited = 0
	while(brain.converting && waited++ < 150)
		sleep(1)
	TEST_ASSERT(!brain.converting, "The voidwalker never finished turning the wall into glass.")
	TEST_ASSERT(locate(/obj/structure/window) in floor_at(3, 1), "The voidwalker did not leave a window where the wall was.")
	TEST_ASSERT_NULL(brain.breach_wall, "The voidwalker kept the wall it already broke as its target.")

	// It passes through a window, which goes soft, then dies before it firms up. The window still firms up.
	var/obj/structure/window/window = locate(/obj/structure/window) in floor_at(3, 1)
	var/datum/component/glass_passer/passer = walker.GetComponent(/datum/component/glass_passer)
	TEST_ASSERT_NOTNULL(passer, "The voidwalker cannot pass through glass.")
	passer.blomperize(window)
	TEST_ASSERT(!window.density, "A window the voidwalker passed through did not go soft.")
	qdel(walker)
	maverick_firm_up_glass_ref(REF(window))
	TEST_ASSERT(window.density, "A window stayed soft after the voidwalker that passed through it was gone.")

/datum/unit_test/amas_wild_voidwalker_breach/Destroy()
	for(var/turf/spot as anything in changed)
		for(var/obj/structure/thing in spot)
			if(istype(thing, /obj/structure/window) || istype(thing, /obj/structure/grille))
				qdel(thing)
		spot.ChangeTurf(changed[spot])
	changed = null
	return ..()

/// The cheat panel's standby box halts the storyteller and holds scheduled events, and unticking it rearms them
/datum/unit_test/maverick_director_standby

/datum/unit_test/maverick_director_standby/Run()
	var/datum/maverick_cheats/cheats = GLOB.maverick_cheats
	var/was_halted = SSgamemode.storyteller_halted
	SSgamemode.storyteller_halted = FALSE
	cheats.enable("director")
	TEST_ASSERT(maverick_director_on_standby(), "Ticking storyteller standby did not put the director on standby.")
	TEST_ASSERT(SSgamemode.storyteller_halted, "Ticking storyteller standby did not halt the storyteller.")
	cheats.disable("director")
	TEST_ASSERT(!maverick_director_on_standby(), "Unticking storyteller standby left the director on standby.")
	TEST_ASSERT(!SSgamemode.storyteller_halted, "Unticking storyteller standby did not rearm the storyteller.")

	// An admin halted it first: unticking the cheat leaves their halt alone
	SSgamemode.storyteller_halted = TRUE
	cheats.enable("director")
	cheats.disable("director")
	TEST_ASSERT(SSgamemode.storyteller_halted, "Unticking storyteller standby undid an admin's own halt.")
	SSgamemode.storyteller_halted = was_halted
