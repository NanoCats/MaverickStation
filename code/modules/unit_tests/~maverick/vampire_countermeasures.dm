// Vampire countermeasures: rack evidence -> destructive scan -> research -> UV lamp -> exposure.

/// Only a vampire's rack, smashed, leaves evidence, and only one sample.
/datum/unit_test/vampire_rack_evidence

/datum/unit_test/vampire_rack_evidence/Run()
	var/turf/floor = run_loc_floor_bottom_left
	var/obj/structure/bloodsucker/ghoulrack/real_rack = allocate(/obj/structure/bloodsucker/ghoulrack, floor)
	real_rack.vampire_lair = TRUE
	real_rack.deconstruct(FALSE)
	TEST_ASSERT_EQUAL(count_scrap(floor), 1, "A smashed vampire rack did not leave exactly one sample")
	TEST_ASSERT(locate(/obj/item/stack/sheet/iron) in floor, "A smashed vampire rack lost its ordinary salvage")
	clear_scrap(floor)

	var/obj/structure/bloodsucker/ghoulrack/tidy_rack = allocate(/obj/structure/bloodsucker/ghoulrack, floor)
	tidy_rack.vampire_lair = TRUE
	tidy_rack.deconstruct(TRUE)
	TEST_ASSERT_EQUAL(count_scrap(floor), 0, "Taking a vampire rack apart with tools left a sample")

	var/obj/structure/bloodsucker/ghoulrack/fake_rack = allocate(/obj/structure/bloodsucker/ghoulrack, floor)
	fake_rack.deconstruct(FALSE)
	TEST_ASSERT_EQUAL(count_scrap(floor), 0, "A rack no vampire made left a sample")

	var/obj/structure/bloodsucker/ghoulrack/deleted_rack = allocate(/obj/structure/bloodsucker/ghoulrack, floor)
	deleted_rack.vampire_lair = TRUE
	qdel(deleted_rack)
	TEST_ASSERT_EQUAL(count_scrap(floor), 0, "Deleting a vampire rack left a sample")

	// A lair with only a metal coffin still gives Security something to take to Science.
	var/mob/living/carbon/human/consistent/vampire = allocate(/mob/living/carbon/human/consistent, floor)
	vampire.mind_initialize()
	vampire.mind.add_antag_datum(/datum/antagonist/bloodsucker)
	var/obj/structure/closet/crate/coffin/metalcoffin/vampire_coffin = allocate(/obj/structure/closet/crate/coffin/metalcoffin, floor)
	vampire_coffin.on_craft_completion(list(), null, vampire)
	vampire_coffin.deconstruct(FALSE)
	TEST_ASSERT_EQUAL(count_scrap(floor), 1, "A smashed vampire coffin did not leave exactly one sample")
	TEST_ASSERT(locate(/obj/item/vampire_evidence/metal) in floor, "A metal coffin left a sample of the wrong material")
	TEST_ASSERT(locate(/obj/item/stack/sheet/iron) in floor, "A smashed vampire coffin lost its ordinary salvage")
	clear_scrap(floor)

	var/obj/structure/closet/crate/coffin/plain_coffin = allocate(/obj/structure/closet/crate/coffin, floor)
	plain_coffin.on_craft_completion(list(), null, null)
	plain_coffin.deconstruct(FALSE)
	TEST_ASSERT_EQUAL(count_scrap(floor), 0, "A coffin no vampire built or claimed left a sample")

	var/obj/structure/closet/crate/coffin/metalcoffin/tidy_coffin = allocate(/obj/structure/closet/crate/coffin/metalcoffin, floor)
	tidy_coffin.on_craft_completion(list(), null, vampire)
	tidy_coffin.deconstruct(TRUE)
	TEST_ASSERT_EQUAL(count_scrap(floor), 0, "Taking a vampire coffin apart with tools left a sample")

	var/obj/structure/bloodsucker/candelabrum/candle = allocate(/obj/structure/bloodsucker/candelabrum, floor)
	candle.bolt(vampire)
	TEST_ASSERT(candle.vampire_lair, "A candelabrum a vampire secured was not marked")
	vampire.mind.remove_antag_datum(/datum/antagonist/bloodsucker)

/datum/unit_test/vampire_rack_evidence/proc/count_scrap(turf/floor)
	. = 0
	for(var/obj/item/vampire_evidence/scrap in floor)
		.++

/datum/unit_test/vampire_rack_evidence/proc/clear_scrap(turf/floor)
	for(var/obj/item/vampire_evidence/scrap in floor)
		qdel(scrap)

/// The UV node stays locked until the sample goes through a destructive scan, then lathes can print the lamp.
/datum/unit_test/vampire_evidence_research

/datum/unit_test/vampire_evidence_research/Run()
	var/datum/techweb/web = new
	var/datum/techweb_node/node = SSresearch.techweb_nodes[/datum/techweb_node/uv_countermeasures]
	TEST_ASSERT_NOTNULL(node, "UV countermeasures node is missing")
	web.adjust_points(TECHWEB_POINT_TYPE_GENERIC, 100000)

	var/datum/experiment/scanning/vampire_evidence/experiment
	for(var/datum/experiment/available in web.available_experiments)
		if(istype(available, /datum/experiment/scanning/vampire_evidence))
			experiment = available
	TEST_ASSERT_NOTNULL(experiment, "The evidence scan is not offered at roundstart")
	TEST_ASSERT(!(/obj/item/experi_scanner in experiment.allowed_experimentors), "Handheld scanners can run the evidence scan")
	TEST_ASSERT(experiment.traits & EXPERIMENT_TRAIT_DESTRUCTIVE, "The evidence scan is not destructive")

	TEST_ASSERT(!web.research_node(node), "Points alone researched the UV node")

	var/obj/item/vampire_evidence/scrap = allocate(/obj/item/vampire_evidence/metal, run_loc_floor_bottom_left)
	TEST_ASSERT(experiment.perform_experiment_actions(null, scrap), "Scanning the sample did not count")
	TEST_ASSERT(QDELETED(scrap), "The destructive scan did not use up the sample")
	TEST_ASSERT(experiment.is_complete(), "One sample did not complete the scan")
	web.complete_experiment(experiment)

	TEST_ASSERT(web.research_node(node), "The UV node stayed locked after the scan")
	TEST_ASSERT(web.researched_designs[/datum/design/uv_lamp], "Researching the node did not add the UV lamp design")
	var/datum/design/uv_lamp/design = SSresearch.techweb_designs[/datum/design/uv_lamp]
	TEST_ASSERT(design.build_type & PROTOLATHE, "Protolathes cannot print the UV lamp")
	TEST_ASSERT(design.departmental_flags & DEPARTMENT_BITFLAG_SECURITY, "The security lathe cannot print the UV lamp")
	TEST_ASSERT(design.departmental_flags & DEPARTMENT_BITFLAG_ENGINEERING, "The engineering lathe cannot print the UV lamp")
	TEST_ASSERT(web.researched_designs[/datum/design/uv_lamp/bulb], "Researching the node did not add the UV bulb design")
	for(var/datum/material/material as anything in design.materials)
		var/material_type = ispath(material) ? material : material.type
		TEST_ASSERT(material_type == /datum/material/plastic, "The UV lamp needs [material_type], not just plastic")
	qdel(web)

/// Each socket takes its LED lamp, which keeps its identity through removal and breaking. An ordinary lamp clears it.
/datum/unit_test/uv_lamp_sockets

/datum/unit_test/uv_lamp_sockets/Run()
	var/mob/living/carbon/human/consistent/fitter = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	// Each fixture gets its own turf: with map test logging on, a second same-facing light on a tile deletes itself.
	var/list/fixture_spots = list(/obj/machinery/light/empty = run_loc_floor_bottom_left, /obj/machinery/light/small/empty = run_loc_floor_top_right)
	for(var/fixture_type in fixture_spots)
		var/turf/fixture_spot = fixture_spots[fixture_type]
		fitter.forceMove(fixture_spot)
		var/obj/machinery/light/fixture = allocate(fixture_type, fixture_spot)
		TEST_ASSERT(!QDELETED(fixture), "[fixture_type] was deleted as soon as it was placed")
		TEST_ASSERT_NOTNULL(fixture.loc, "[fixture_type] lost its location as soon as it was placed")
		var/socket_type = fixture.light_type
		var/led_type = fixture.led_lamp_type()
		TEST_ASSERT(led_type != socket_type, "[fixture_type] has no LED lamp")
		var/obj/item/light/lamp = allocate(led_type)
		fitter.put_in_hands(lamp)
		TEST_ASSERT_EQUAL(fixture.item_interaction(fitter, lamp), ITEM_INTERACT_SUCCESS, "[fixture_type] refused the UV lamp")
		TEST_ASSERT(fixture.uv_lamp, "[fixture_type] lost the UV lamp's identity on insertion")
		TEST_ASSERT_EQUAL(fixture.light_type, socket_type, "[fixture_type] changed its socket type")
		var/obj/item/light/normal_lamp_type = socket_type
		TEST_ASSERT_EQUAL(fixture.brightness, initial(normal_lamp_type.brightness), "[fixture_type] is not as bright with an LED lamp as with a normal one")

		fixture.on = TRUE
		fixture.update(trigger = FALSE, play_sound = FALSE)
		TEST_ASSERT(fixture in GLOB.uv_lit_lamps, "A lit UV [fixture_type] is not registered")
		fixture.on = FALSE
		fixture.update(trigger = FALSE, play_sound = FALSE)
		TEST_ASSERT(!(fixture in GLOB.uv_lit_lamps), "An unpowered UV [fixture_type] is still registered")

		TEST_ASSERT(!QDELETED(fixture) && fixture.loc, "[fixture_type] was deleted while lit")
		var/obj/item/light/removed = fixture.drop_light_tube()
		TEST_ASSERT(istype(removed, led_type), "Removing a UV lamp from [fixture_type] gave back [removed.type]")
		TEST_ASSERT(!fixture.uv_lamp, "An empty [fixture_type] still thinks it holds a UV lamp")

		fitter.put_in_hands(removed)
		fixture.item_interaction(fitter, removed)
		fixture.break_light_tube(skip_sound_and_sparks = TRUE)
		TEST_ASSERT(fixture.uv_lamp, "Breaking a UV lamp in [fixture_type] forgot it was UV")
		var/obj/item/light/normal = allocate(socket_type)
		fitter.put_in_hands(normal)
		TEST_ASSERT_EQUAL(fixture.item_interaction(fitter, normal), ITEM_INTERACT_SUCCESS, "[fixture_type] refused its own lamp type")
		TEST_ASSERT(!fixture.uv_lamp, "An ordinary lamp in [fixture_type] kept the UV identity")
		var/obj/item/light/broken_lamp = locate(led_type) in fitter.held_items
		broken_lamp ||= locate(led_type) in fixture_spot
		TEST_ASSERT_NOTNULL(broken_lamp, "Swapping out a broken UV lamp in [fixture_type] did not give it back")
		TEST_ASSERT_EQUAL(broken_lamp.status, LIGHT_BROKEN, "The swapped out UV lamp was not broken")
		qdel(broken_lamp)

		// A light replacer empties the socket without dropping the lamp.
		fixture.status = LIGHT_EMPTY
		fixture.uv_lamp = TRUE
		fixture.update(trigger = FALSE, play_sound = FALSE)
		TEST_ASSERT(!fixture.uv_lamp, "An emptied [fixture_type] kept the UV identity")

	var/obj/machinery/light/colour_fixture = allocate(/obj/machinery/light/small, locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	colour_fixture.status = LIGHT_OK // New bulb fixtures have a 5% chance to start broken.
	colour_fixture.bulb_colour = UV_LAMP_COLOUR
	colour_fixture.on = TRUE
	colour_fixture.update(trigger = FALSE, play_sound = FALSE)
	TEST_ASSERT(!(colour_fixture in GLOB.uv_lit_lamps), "A purple party light counts as a UV lamp")

/// LED lamps are plastic and pass as health lamps. Floodlights take the LED tube.
/datum/unit_test/led_lamp_plastic

/datum/unit_test/led_lamp_plastic/Run()
	var/turf/floor = run_loc_floor_bottom_left
	var/obj/item/light/tube/uv/tube = allocate(/obj/item/light/tube/uv, floor)
	TEST_ASSERT_NULL(tube.GetComponent(/datum/component/caltrop), "An LED tube hurts to step on")
	var/mob/living/carbon/human/consistent/walker = allocate(/mob/living/carbon/human/consistent, locate(floor.x + 1, floor.y, floor.z))
	walker.forceMove(floor)
	TEST_ASSERT_EQUAL(tube.status, LIGHT_OK, "Stepping on an LED tube broke it")
	var/list/examine_lines = tube.examine(walker)
	TEST_ASSERT(findtext(jointext(examine_lines, " "), "color:[UV_LAMP_COLOUR]'>mimic sunlight"), "The LED tube examine does not show mimic sunlight in purple")
	tube.shatter(walker)
	TEST_ASSERT_EQUAL(tube.status, LIGHT_BROKEN, "Breaking an LED tube on purpose did not break it")
	TEST_ASSERT(!tube.sharpness, "A broken LED tube is sharp")
	TEST_ASSERT(findtext(tube.desc, "Plastic scraps"), "A broken LED tube is not plastic scraps")

	var/obj/structure/floodlight_frame/frame = allocate(/obj/structure/floodlight_frame, floor)
	frame.state = FLOODLIGHT_NEEDS_LIGHTS
	var/obj/item/light/tube/uv/flood_tube = allocate(/obj/item/light/tube/uv)
	walker.put_in_hands(flood_tube)
	TEST_ASSERT_EQUAL(frame.item_interaction(walker, flood_tube), ITEM_INTERACT_SUCCESS, "A floodlight frame refused the LED tube")
	var/obj/machinery/power/floodlight/floodlight = locate() in floor
	TEST_ASSERT_NOTNULL(floodlight, "The LED tube did not finish the floodlight")
	TEST_ASSERT(floodlight.uv_lamp, "The floodlight forgot its LED tube")
	TEST_ASSERT(!floodlight.uv_active(), "An unlit LED floodlight counts as lit")
	floodlight.setting = length(floodlight.light_setting_list)
	TEST_ASSERT(floodlight.uv_active(), "A lit LED floodlight is not a UV source")
	TEST_ASSERT_EQUAL(floodlight.uv_reach(), round(floodlight.light_setting_list[floodlight.setting] * UV_LAMP_REACH_MULT), "The LED floodlight reach is off")
	var/obj/item/light/handed_back = floodlight.new_floodlight_tube(floor)
	TEST_ASSERT(istype(handed_back, /obj/item/light/tube/uv), "The floodlight gave back a plain tube")
	qdel(handed_back)
	qdel(floodlight)

/// The light hurts a vampire in its reach and line of sight, and stops when the lamp goes dark.
/datum/unit_test/vampire_uv_exposure
	var/turf/walled_turf
	var/walled_turf_type

/datum/unit_test/vampire_uv_exposure/Run()
	var/turf/lamp_turf = run_loc_floor_bottom_left
	var/turf/lit_turf = locate(lamp_turf.x + 1, lamp_turf.y, lamp_turf.z)
	var/obj/machinery/light/small/fixture = allocate(/obj/machinery/light/small, lamp_turf)
	fixture.status = LIGHT_OK // New bulb fixtures have a 5% chance to start broken.
	fixture.uv_lamp = TRUE
	fixture.on = TRUE
	fixture.update(trigger = FALSE, play_sound = FALSE)
	TEST_ASSERT(fixture.uv_active(), "The test lamp is not lit")

	var/mob/living/carbon/human/consistent/crew = allocate(/mob/living/carbon/human/consistent, lit_turf)
	TEST_ASSERT_NULL(crew.has_status_effect(/datum/status_effect/vampire_uv), "Ordinary crew got the UV status effect")

	var/mob/living/carbon/human/consistent/vampire = allocate(/mob/living/carbon/human/consistent, lit_turf)
	vampire.mind_initialize()
	var/datum/antagonist/bloodsucker/vampire_datum = vampire.mind.add_antag_datum(/datum/antagonist/bloodsucker)
	var/datum/status_effect/vampire_uv/uv = vampire.has_status_effect(/datum/status_effect/vampire_uv)
	TEST_ASSERT_NOTNULL(uv, "A new vampire has no UV status effect")

	var/datum/action/cooldown/bloodsucker/fortitude/fortitude = locate() in vampire_datum.powers
	fortitude ||= vampire_datum.BuyPower(/datum/action/cooldown/bloodsucker/fortitude)
	fortitude.Activate()
	var/brute_full = GET_PHYSIOLOGY(vampire, BRUTE)
	TEST_ASSERT(brute_full < 1, "Fortitude did not reduce brute damage")

	uv.update_exposure(1)
	TEST_ASSERT(uv.in_light, "A vampire next to a lit UV lamp is not in its light")
	TEST_ASSERT(!vampire_datum.HandleHealing(), "A vampire healed in the UV light")
	uv.update_exposure(2)
	TEST_ASSERT(uv.fortitude_weakened, "Fortitude did not weaken after three seconds")
	var/brute_weak = GET_PHYSIOLOGY(vampire, BRUTE)
	TEST_ASSERT(brute_weak > brute_full, "Weakened Fortitude still blocks as much brute")
	var/burn_before = vampire.get_fire_loss()
	uv.update_exposure(1)
	TEST_ASSERT_EQUAL(vampire.get_fire_loss(), burn_before, "The burn started before five seconds")
	uv.update_exposure(1)
	TEST_ASSERT(vampire.get_fire_loss() > burn_before, "No burn after five seconds in the light")

	fixture.on = FALSE
	fixture.update(trigger = FALSE, play_sound = FALSE)
	var/burn_dark = vampire.get_fire_loss()
	uv.update_exposure(1)
	TEST_ASSERT_EQUAL(vampire.get_fire_loss(), burn_dark, "The burn went on after the lamp went dark")
	TEST_ASSERT(!uv.in_light, "Still in the light of a dark lamp")
	uv.update_exposure(1)
	TEST_ASSERT(!uv.fortitude_weakened, "Fortitude stayed weak after leaving the light")
	TEST_ASSERT(abs(GET_PHYSIOLOGY(vampire, BRUTE) - brute_full) < 0.001, "Fortitude did not get its full strength back")

	fortitude.DeactivatePower()
	TEST_ASSERT(abs(GET_PHYSIOLOGY(vampire, BRUTE) - 1) < 0.001, "Fortitude left a lasting brute change after UV")

	// A wall between lamp and vampire blocks the light.
	fixture.on = TRUE
	fixture.update(trigger = FALSE, play_sound = FALSE)
	walled_turf = lit_turf
	walled_turf_type = lit_turf.type
	var/turf/behind = locate(lamp_turf.x + 2, lamp_turf.y, lamp_turf.z)
	vampire.forceMove(behind)
	TEST_ASSERT(uv_light_reaches(behind), "The test spot is out of the lamp's reach before the wall goes up")
	lit_turf.ChangeTurf(/turf/closed/wall)
	TEST_ASSERT(!uv_light_reaches(behind), "UV light went through a wall")

	vampire.mind.remove_antag_datum(/datum/antagonist/bloodsucker)
	TEST_ASSERT_NULL(vampire.has_status_effect(/datum/status_effect/vampire_uv), "A former vampire kept the UV status effect")

/datum/unit_test/vampire_uv_exposure/Destroy()
	if(walled_turf)
		walled_turf.ChangeTurf(walled_turf_type)
	return ..()

/// Mesmerize needs a clear line, and runs short on a mindshielded victim.
/datum/unit_test/mesmerize_countermeasures

/datum/unit_test/mesmerize_countermeasures/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent, start)
	var/datum/action/cooldown/bloodsucker/targeted/mesmerize/mesmerize = new
	var/normal_time = mesmerize.get_power_time()
	mesmerize.victim_time_mult = mesmerize.victim_mult(victim)
	TEST_ASSERT_EQUAL(mesmerize.get_power_time(), normal_time, "An unshielded victim got a shorter trance")
	ADD_TRAIT(victim, TRAIT_MINDSHIELD, "unit_test")
	mesmerize.victim_time_mult = mesmerize.victim_mult(victim)
	TEST_ASSERT(abs(mesmerize.get_power_time() - normal_time * MESMERIZE_MINDSHIELD_MULT) < 0.01, "A mindshield did not shorten the trance")
	qdel(mesmerize)

	var/turf/near = locate(start.x + 2, start.y, start.z)
	TEST_ASSERT(maverick_has_sightline(start, near), "Open floor blocked the sightline")
