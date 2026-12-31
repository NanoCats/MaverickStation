/// Someone turned into an object comes back out when the object is destroyed, with stasis gone.
/datum/unit_test/object_tf_release

/datum/unit_test/object_tf_release/Run()
	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/pen/shape = allocate(/obj/item/pen)
	var/turf/start = get_turf(victim)

	victim.AddComponent(/datum/component/object_tf, shape)
	TEST_ASSERT_EQUAL(victim.loc, shape, "Victim was not moved into the object")
	TEST_ASSERT(HAS_TRAIT(victim, TRAIT_STASIS), "Victim was not put in stasis")

	qdel(shape)
	TEST_ASSERT_EQUAL(victim.loc, start, "Victim was not released onto the floor when the object was destroyed")
	TEST_ASSERT_NULL(victim.GetComponent(/datum/component/object_tf), "Component stayed after release")
	TEST_ASSERT(!HAS_TRAIT(victim, TRAIT_STASIS), "Victim stayed in stasis after release")

/// The OOC Safe Word gets someone out of an object.
/datum/unit_test/object_tf_safeword

/datum/unit_test/object_tf_safeword/Run()
	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/pen/shape = allocate(/obj/item/pen)
	var/turf/start = get_turf(victim)

	victim.AddComponent(/datum/component/object_tf, shape)
	TEST_ASSERT_EQUAL(victim.loc, shape, "Victim was not moved into the object")
	victim.__gvb_safeword(list()) // The verb body; the verb itself queues through SSverbs and needs a player
	TEST_ASSERT_EQUAL(victim.loc, start, "Safe word did not release the victim")
	TEST_ASSERT_NULL(victim.GetComponent(/datum/component/object_tf), "Component stayed after the safe word")

/// Examining the object must not give away who is inside.
/datum/unit_test/object_tf_anonymous

/datum/unit_test/object_tf_anonymous/Run()
	var/mob/living/carbon/human/consistent/victim = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/consistent/onlooker = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/pen/shape = allocate(/obj/item/pen)
	victim.real_name = "Unit Test Secret Name"
	victim.name = victim.real_name
	victim.AddComponent(/datum/component/object_tf, shape)
	var/examined = jointext(shape.examine(onlooker), "\n")
	TEST_ASSERT(!findtext(examined, "Unit Test Secret Name"), "Examining the object named the person inside")

/// A normal station chassis must not give the Dorms unit AI access or binary chat.
/datum/unit_test/borg_cube_access

/datum/unit_test/borg_cube_access/Run()
	var/obj/item/borg_cube/cube = allocate(/obj/item/borg_cube)
	var/mob/living/carbon/human/consistent/operator_mob = allocate(/mob/living/carbon/human/consistent)
	operator_mob.real_name = "Cube Operator"
	var/datum/ai_laws/directives = cube.operator_laws(operator_mob)
	var/mob/living/silicon/robot/dorms/unit = allocate(/mob/living/silicon/robot/dorms, run_loc_floor_bottom_left, directives)
	qdel(directives)
	TEST_ASSERT(unit.laws.protected_zeroth && findtext(unit.laws.zeroth, operator_mob.real_name), "Missing protected operator law.")
	TEST_ASSERT(findtext(unit.laws.zeroth, "Cube Operator owns you") && !length(unit.laws.inherent), "Expected only the owner directive.")
	TEST_ASSERT(!unit.connected_ai && !unit.lawupdate && !unit.try_connect_to_ai(null), "Unexpected AI link.")
	TEST_ASSERT(!unit.binarycheck(), "Dorms cyborg has binary chat.")
	TEST_ASSERT(!HAS_SILICON_ACCESS(unit), "Dorms cyborg has the silicon access override.")
	TEST_ASSERT(!length(unit.get_access()), "Unconfigured chassis has access.")
	var/list/choices = borg_cube_models()
	TEST_ASSERT_EQUAL(choices["Engineering"], /obj/item/robot_model/engineering, "Missing engineering option.")
	for(var/choice in choices)
		TEST_ASSERT(!(choices[choice] in list(/obj/item/robot_model/syndicate, /obj/item/robot_model/ninja, /obj/item/robot_model/centcom)), "Special chassis offered.")
	for(var/model_path in list(/obj/item/robot_model/engineering, /obj/item/robot_model/medical))
		var/obj/item/robot_model/installed = unit.model.transform_to(model_path, forced = TRUE, transform = FALSE)
		TEST_ASSERT_NOTNULL(installed, "Unable to install [model_path].")
		var/trim_path = model_path == /obj/item/robot_model/engineering ? /datum/id_trim/job/station_engineer : /datum/id_trim/job/medical_doctor
		var/datum/id_trim/job/job_trim = SSid_access.trim_singletons_by_path[trim_path]
		var/list/expected = job_trim.access | job_trim.wildcard_access
		var/list/actual = unit.get_access()
		TEST_ASSERT(length(expected) && !length(actual ^ expected), "Access does not match [trim_path].")
		actual.Cut()
		TEST_ASSERT(length(unit.get_access()), "Access list was shared by reference.")
		TEST_ASSERT(!HAS_SILICON_ACCESS(unit) && !unit.binarycheck(), "A chassis change granted privileges.")

/datum/unit_test/borg_cube_interruption

/datum/unit_test/borg_cube_interruption/Run()
	var/obj/item/borg_cube/cube = allocate(/obj/item/borg_cube)
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	user.put_in_hands(cube)
	TEST_ASSERT(!cube.can_channel(user, target, null, null), "A clientless player cannot opt in without debug consent.")
	var/datum/status_effect/incapacitating/stun/borg_cube/hold = target.apply_status_effect(/datum/status_effect/incapacitating/stun/borg_cube)
	TEST_ASSERT_NOTNULL(hold, "Beam stun failed.")
	TEST_ASSERT(HAS_TRAIT(target, TRAIT_IMMOBILIZED) && target.get_filter(hold.id), "Missing stun or glow.")
	cube.selected_skin = "Haydee"
	var/image/preview = cube.conversion_preview(/obj/item/robot_model/cargo)
	hold.project(preview)
	hold.pulse()
	var/obj/effect/temp_visual/cube_grid/grid = hold.grid
	var/obj/effect/temp_visual/cube_projection/projection = hold.projection
	var/obj/effect/temp_visual/electricity/arc = hold.arc
	TEST_ASSERT_EQUAL(projection.icon_state, "HaydeeSecClassic", "Projection ignored selected skin.")
	TEST_ASSERT(grid && arc, "Missing grid or electrical arc.")
	var/filter_name = hold.id
	qdel(hold)
	TEST_ASSERT(QDELETED(grid) && QDELETED(projection) && QDELETED(arc), "Effects survived interruption.")
	TEST_ASSERT(!(locate(/obj/effect/temp_visual/cube_heart) in run_loc_floor_bottom_left), "Interrupted beam showed a heart.")
	TEST_ASSERT(!HAS_TRAIT(target, TRAIT_IMMOBILIZED) && !target.get_filter(filter_name), "Stun or glow remained after interruption.")

/datum/unit_test/borg_cube_conversion

/datum/unit_test/borg_cube_conversion/Run()
	var/obj/item/borg_cube/cube = allocate(/obj/item/borg_cube)
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	user.put_in_hands(cube)
	cube.selection = "Medical"
	cube.unit_name = "Helper 42"
	var/was_debugging = GLOB.debugging_enabled
	var/was_consent = GLOB.maverick_debug_consent
	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	cube.channel(user, target)
	GLOB.maverick_debug_consent = was_consent
	GLOB.debugging_enabled = was_debugging
	var/mob/living/silicon/robot/dorms/unit = locate() in run_loc_floor_bottom_left
	TEST_ASSERT_NOTNULL(unit, "No cyborg after conversion.")
	TEST_ASSERT(QDELETED(cube) && QDELETED(target), "Successful conversion must consume the cube and replace the target.")
	TEST_ASSERT(locate(/obj/effect/temp_visual/cube_heart) in run_loc_floor_bottom_left, "Missing success heart.")
	TEST_ASSERT_EQUAL(unit.real_name, "Helper 42", "Custom cyborg name lost.")
	TEST_ASSERT_EQUAL(unit.model.type, /obj/item/robot_model/medical, "Wrong chassis.")
	qdel(unit)

/// Self-use must survive the stun, preserve inventory and consume the integrated suit.
/datum/unit_test/borg_cube_self_protean/Run()
	var/obj/item/borg_cube/cube = allocate(/obj/item/borg_cube)
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	user.set_species(/datum/species/protean)
	var/datum/species/protean/species = user.dna.species
	var/obj/item/suit = species.species_modsuit
	var/obj/item/pen/pen = allocate(/obj/item/pen)
	user.equip_to_storage(pen, ITEM_SLOT_BACK)
	TEST_ASSERT(!isturf(pen.loc), "Pen did not enter suit storage.")
	user.put_in_hands(cube)
	cube.selection = "Cargo"
	cube.selected_skin = "Haydee"
	var/list/previews = cube.skin_previews(/obj/item/robot_model/cargo)
	TEST_ASSERT(previews[cube.selected_skin], "Missing Cargo Haydee preview.")
	var/was_debugging = GLOB.debugging_enabled
	var/was_consent = GLOB.maverick_debug_consent
	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	cube.channel(user, user)
	GLOB.maverick_debug_consent = was_debugging
	GLOB.maverick_debug_consent = was_consent
	var/mob/living/silicon/robot/dorms/unit = locate() in run_loc_floor_bottom_left
	TEST_ASSERT_NOTNULL(unit, "Self-conversion failed.")
	TEST_ASSERT(QDELETED(user) && QDELETED(cube) && QDELETED(suit), "Conversion left a body, cube or integrated suit.")
	TEST_ASSERT(isturf(pen.loc), "Stored item lost on conversion.")
	TEST_ASSERT_EQUAL(unit.model.cyborg_base_icon, "HaydeeSecClassic", "Chose the default skin.")
	TEST_ASSERT(unit.laws.protected_zeroth && findtext(unit.laws.zeroth, "own yourself"), "Self-ownership missing.")
	TEST_ASSERT_EQUAL(length(unit.laws.inherent), 0, "Self-use added extra laws.")
	qdel(unit)

/// A non-admin holder can use an admin-spawned cube, subject to normal consent.
/datum/unit_test/borg_cube_admin/Run()
	var/obj/item/borg_cube/admin/cube = allocate(/obj/item/borg_cube/admin)
	var/obj/item/borg_cube/regular = allocate(/obj/item/borg_cube)
	var/list/choices = cube.available_models()
	var/list/remaining = subtypesof(/obj/item/robot_model)
	for(var/label in choices)
		var/model_path = choices[label]
		TEST_ASSERT(model_path in remaining, "Duplicate or invalid admin model [label].")
		remaining -= model_path
		var/image/preview = cube.chassis_preview(model_path)
		TEST_ASSERT(preview.icon_state in icon_states(preview.icon), "Missing [label] radial icon.")
		var/list/skins = cube.skin_previews(model_path)
		TEST_ASSERT(islist(skins), "Could not prepare [label] skins.")
	TEST_ASSERT(!length(remaining), "Missing models: [english_list(remaining)]")
	TEST_ASSERT(cube.icon != regular.icon && (cube.icon_state in icon_states(cube.icon)), "Missing admin cube sprite.")
	var/list/station = regular.available_models()
	TEST_ASSERT(length(station) == length(borg_cube_models()), "Dorms roster changed.")
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	user.put_in_hands(cube)
	cube.selection = "Syndicate Assault"
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	user.real_name = "Cube Finder"
	TEST_ASSERT(!cube.can_channel(user, target, null, null), "An admin-spawned cube bypassed consent.")
	var/was_debugging = GLOB.debugging_enabled
	var/was_consent = GLOB.maverick_debug_consent
	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	cube.channel(user, target)
	GLOB.maverick_debug_consent = was_consent
	GLOB.debugging_enabled = was_debugging
	var/mob/living/silicon/robot/dorms/unit = locate() in run_loc_floor_bottom_left
	TEST_ASSERT_NOTNULL(unit, "A non-admin holder could not use the spawned cube.")
	TEST_ASSERT_EQUAL(unit.model.type, /obj/item/robot_model/syndicate, "Restricted chassis unavailable.")
	TEST_ASSERT(findtext(unit.laws.zeroth, "Cube Finder owns you"), "The holder must own the resulting borg.")
	TEST_ASSERT(QDELETED(cube), "The admin cube must remain single use.")
	qdel(unit)

/// The projection and heart adapt to wide and tall chassis without changing the picker image.
/datum/unit_test/borg_cube_effect_sizes/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/status_effect/incapacitating/stun/borg_cube/hold = target.apply_status_effect(/datum/status_effect/incapacitating/stun/borg_cube)
	var/image/wide = image(icon = CYBORG_ICON_TARKON_WIDE_BUBBER, icon_state = "draketarkon")
	hold.project(wide)
	TEST_ASSERT(hold.projection.pixel_x < 0 && wide.pixel_x == 0, "Wide projection was not centered independently.")
	qdel(hold)
	var/obj/effect/temp_visual/cube_heart/heart = allocate(/obj/effect/temp_visual/cube_heart)
	var/list/tall = get_icon_dimensions_pure(CYBORG_ICON_MED_TALL_BUBBER)
	heart.rise(tall["height"])
	TEST_ASSERT(heart.pixel_y > ICON_SIZE_Y - 14, "Tall chassis obscured the heart.")

/// Exercise the message replacement hook without sending player speech.
/datum/unit_test/proc/latex_test_speech(mob/living/speaker)
	var/list/speech = list("test phrase", null, list(), TRUE, null, FALSE, null, FALSE, 7, null, list())
	SEND_SIGNAL(speaker, COMSIG_MOB_SAY, speech)
	return speech[SPEECH_MESSAGE]

/datum/unit_test/liquid_latex/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/reagent_containers/cup/beaker/liquid_latex/beaker = allocate(/obj/item/reagent_containers/cup/beaker/liquid_latex)
	var/obj/item/clothing/head/beret/hat = allocate(/obj/item/clothing/head/beret)
	target.equip_to_slot_if_possible(hat, ITEM_SLOT_HEAD)
	TEST_ASSERT_EQUAL(beaker.reagents.total_volume, 50, "Incorrect vendor dose")
	var/was_debugging = GLOB.debugging_enabled
	var/was_consent = GLOB.maverick_debug_consent
	GLOB.maverick_debug_consent = FALSE
	beaker.reagents.expose(target, TOUCH)
	GLOB.maverick_debug_consent = was_consent
	TEST_ASSERT_NULL(target.GetComponent(/datum/component/rubberization), "Coated without consent")

	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	beaker.reagents.trans_to(target, 5, methods = INGEST)
	GLOB.maverick_debug_consent = was_consent
	GLOB.debugging_enabled = was_debugging
	var/datum/component/rubberization/coating = target.GetComponent(/datum/component/rubberization)
	TEST_ASSERT(coating && latex_test_speech(target) == "test phrase", "Drinking should start spreading without immediately muting")
	TEST_ASSERT(length(coating.coated[BODYPARTS_LAYER]), "No body coating")
	TEST_ASSERT(length(coating.coated[HEAD_LAYER]), "Drinking missed worn gear")

	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	beaker.reagents.expose(target, VAPOR)
	GLOB.maverick_debug_consent = was_consent
	GLOB.debugging_enabled = was_debugging
	TEST_ASSERT(length(coating.coated[HEAD_LAYER]), "Spray did not extend coating to gear")
	coating.process(9.5)
	TEST_ASSERT(latex_test_speech(target) != "test phrase" && !target.is_blind(), "Mouth should be sealed before the eyes")
	TEST_ASSERT(target.get_stamina_loss() > 0, "No stamina drain during spread")
	coating.process(1.5)
	TEST_ASSERT(target.is_blind(), "No blackout at the eye stage")
	if(target.mob_mood)
		TEST_ASSERT(istype(target.mob_mood.mood_events["liquid_latex"], /datum/mood_event/latex_tightening), "Missing negative mood")
	coating.process(1)
	TEST_ASSERT(target.is_blind(), "Vision returned before completion")
	coating.process(1)
	TEST_ASSERT(!target.is_blind(), "Coating did not restore vision")
	if(target.mob_mood)
		TEST_ASSERT(istype(target.mob_mood.mood_events["liquid_latex"], /datum/mood_event/latex_set), "Missing positive mood")
	TEST_ASSERT(coating.coverage == 8, "Adding the spray dose failed to speed up spread")
	TEST_ASSERT(HAS_TRAIT(target, TRAIT_SILENT_FOOTSTEPS), "Normal steps were not replaced")
	TEST_ASSERT(latex_test_speech(target) in list("Mmmph...", "Hmmphh", "Mmmfhg", "Gmmmh...", "Mhgm...", "Hmmmp!...", "GMmmhp!"), "Gag failed to replace speech")
	target.dropItemToGround(hat, TRUE)
	TEST_ASSERT_NULL(coating.coated[HEAD_LAYER], "Hat stayed on after being dropped")
	var/obj/item/clothing/head/beret/replacement = allocate(/obj/item/clothing/head/beret)
	target.equip_to_slot_if_possible(replacement, ITEM_SLOT_HEAD)
	TEST_ASSERT_EQUAL(target.head, replacement, "Failed to equip replacement")
	TEST_ASSERT_NULL(coating.coated[HEAD_LAYER], "Coating transferred to a clean hat")
	target.dropItemToGround(replacement, TRUE)
	target.equip_to_slot_if_possible(hat, ITEM_SLOT_HEAD)
	TEST_ASSERT(length(coating.coated[HEAD_LAYER]), "Exposed hat lost its coating")
	var/original_hat = target.overlays_standing[HEAD_LAYER]
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)
	TEST_ASSERT_NULL(target.GetComponent(/datum/component/rubberization), "Safe Word left the coating")
	TEST_ASSERT(!HAS_TRAIT(target, TRAIT_SILENT_FOOTSTEPS), "Normal footsteps not restored")
	TEST_ASSERT_EQUAL(latex_test_speech(target), "test phrase", "Safe Word left the gag")
	if(target.mob_mood)
		TEST_ASSERT_NULL(target.mob_mood.mood_events["liquid_latex"], "Safe Word left a mood effect")
	TEST_ASSERT_EQUAL(target.overlays_standing[HEAD_LAYER], original_hat, "Gear cache changed")

/datum/unit_test/liquid_latex_equipment/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.socks = "Stockings - Cow"
	target.update_body()
	var/obj/item/mod/control/pre_equipped/standard/control = allocate(/obj/item/mod/control/pre_equipped/standard)
	target.equip_to_slot_if_possible(control, ITEM_SLOT_BACK)
	var/obj/item/gun/energy/laser/gun = allocate(/obj/item/gun/energy/laser)
	target.put_in_hand(gun, 1)
	target.update_held_items()
	var/datum/component/rubberization/coating = target.AddComponent(/datum/component/rubberization)
	coating.expose(5)
	TEST_ASSERT(length(coating.coated[BACK_LAYER]), "MOD control was missed")
	TEST_ASSERT(length(coating.coated[BODY_LAYER]), "Underclothing was missed")
	var/obj/item/gun/energy/laser/clean = allocate(/obj/item/gun/energy/laser)
	target.put_in_hand(clean, 2)
	target.update_held_items()
	coating.process(2)
	var/list/hands = coating.coated[HANDS_LAYER]
	TEST_ASSERT_EQUAL(length(hands), 2, "Missing a held gun")
	var/mutable_appearance/first = hands[1]
	var/mutable_appearance/second = hands[2]
	var/mutable_appearance/clean_source = target.overlays_standing[HANDS_LAYER][2]
	TEST_ASSERT_EQUAL(first.icon_state, "spread[coating.spread_frame]", "First gun missed spread")
	TEST_ASSERT_EQUAL(second.icon, clean_source.icon, "Coated a gun picked up later")
	TEST_ASSERT_EQUAL(second.icon_state, clean_source.icon_state, "Changed clean gun state")
	TEST_ASSERT(gun.get_filter("liquid_latex"), "The held gun's own sprite was not coated")
	TEST_ASSERT(control.get_filter("liquid_latex"), "The worn MOD control's own sprite was not coated")
	TEST_ASSERT_NULL(clean.get_filter("liquid_latex"), "Coated the sprite of a gun picked up later")
	target.dropItemToGround(gun, TRUE)
	TEST_ASSERT_NULL(gun.get_filter("liquid_latex"), "A dropped gun kept the coating")
	target.put_in_hand(gun, 1)
	TEST_ASSERT(gun.get_filter("liquid_latex"), "The exposed gun lost its coating when picked back up")
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)
	TEST_ASSERT_NULL(gun.get_filter("liquid_latex"), "Safe Word left the gun coated")

/datum/unit_test/liquid_latex_sprites/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	ADD_TRAIT(target, TRAIT_MUTE, REF(src))
	var/datum/component/rubberization/coating = target.AddComponent(/datum/component/rubberization)
	coating.update_coverage(8)
	var/image/tail = image('modular_zubbers/icons/customization/tails64x32.dmi', icon_state = "m_tail_bigandfluffy_BEHIND_primary")
	var/image/chest = image('modular_skyrat/master_files/icons/mob/sprite_accessory/genitals/breasts_onmob.dmi', icon_state = "m_breasts_pair_3_FRONT")
	chest.color = "#ff0000"
	var/list/copies = coating.coat_layers(list(tail, chest))
	var/mutable_appearance/coated_tail = copies[1]
	var/mutable_appearance/coated_chest = copies[2]
	TEST_ASSERT(chest.color && !coated_chest.color, "Separate organ tint was retained or the source was modified")
	var/icon/chest_source = icon(chest.icon, chest.icon_state, SOUTH)
	var/icon/chest_result = icon(coated_chest.icon, "", SOUTH)
	for(var/x in 1 to chest_source.Width())
		for(var/y in 1 to chest_source.Height())
			var/source_pixel = chest_source.GetPixel(x, y)
			var/result_pixel = chest_result.GetPixel(x, y)
			TEST_ASSERT_EQUAL(!!source_pixel, !!result_pixel, "Chest silhouette changed at [x],[y]")
			if(source_pixel)
				TEST_ASSERT_EQUAL(copytext(source_pixel, 8), copytext(result_pixel, 8), "Translucency changed at [x],[y]")
	var/icon/rendered = icon(coated_tail.icon, "", SOUTH)
	var/icon/original = icon(tail.icon, tail.icon_state, SOUTH)
	TEST_ASSERT_EQUAL(rendered.Width(), 64, "Tail was cropped")
	var/highlights = 0
	for(var/x in 1 to original.Width())
		for(var/y in 1 to original.Height())
			var/pixel = rendered.GetPixel(x, y)
			TEST_ASSERT_EQUAL(!!pixel, !!original.GetPixel(x, y), "Tail silhouette changed at [x],[y]")
			if(pixel && rgb2num(pixel)[1] > 42)
				highlights++
	TEST_ASSERT(highlights > 5, "Tail has too few highlights")
	var/icon/leg = coating.latex_icon('icons/mob/human/bodyparts_greyscale.dmi', "human_r_leg")
	var/has_gloss = FALSE
	for(var/x in 1 to leg.Width())
		for(var/y in 1 to leg.Height())
			if(LOWER_TEXT(leg.GetPixel(x, y) || "") == "#39333e")
				has_gloss = TRUE
	TEST_ASSERT(has_gloss, "Body Gloss color missing from leg")
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)
	TEST_ASSERT(HAS_TRAIT(target, TRAIT_MUTE), "Safe Word removed a separate mute")
	REMOVE_TRAIT(target, TRAIT_MUTE, REF(src))

/datum/unit_test/liquid_latex_borg/Run()
	var/mob/living/silicon/robot/borg = allocate(/mob/living/silicon/robot, run_loc_floor_bottom_left)
	var/obj/item/reagent_containers/cup/beaker/liquid_latex/beaker = allocate(/obj/item/reagent_containers/cup/beaker/liquid_latex)
	TEST_ASSERT(!(/mob/living/proc/remove_liquid_latex in borg.verbs), "Uncoated borg has the Liquid Latex Safe Word")
	var/was_debugging = GLOB.debugging_enabled
	var/was_consent = GLOB.maverick_debug_consent
	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	beaker.reagents.expose(borg, TOUCH, 0.02)
	GLOB.maverick_debug_consent = was_consent
	GLOB.debugging_enabled = was_debugging
	var/datum/component/rubberization/coating = borg.GetComponent(/datum/component/rubberization)
	TEST_ASSERT(coating && borg.get_filter("liquid_latex"), "One unit failed to coat the borg")
	TEST_ASSERT(/mob/living/proc/remove_liquid_latex in borg.verbs, "Coated borg has no Liquid Latex Safe Word")
	coating.process(30)
	TEST_ASSERT(latex_test_speech(borg) == "test phrase", "One unit finished too early")
	coating.process(50)
	TEST_ASSERT(borg.is_blind() && latex_test_speech(borg) != "test phrase", "Expected blackout before the one-unit dose finishes")
	coating.process(10)
	TEST_ASSERT(latex_test_speech(borg) != "test phrase", "One unit never finished")
	borg.__gvb_remove_liquid_latex(list())
	TEST_ASSERT(!borg.get_filter("liquid_latex") && latex_test_speech(borg) == "test phrase", "Borg Safe Word failed")
	TEST_ASSERT(!(/mob/living/proc/remove_liquid_latex in borg.verbs), "Safe Word verb stayed after release")
	coating = borg.AddComponent(/datum/component/rubberization)
	coating.expose(1)
	borg.__gvb_remove_liquid_latex(list())
	TEST_ASSERT_NULL(borg.GetComponent(/datum/component/rubberization), "Early escape failed")

/// Two simultaneous coatings, with more than half the overlay budget in body layers alone.
/datum/unit_test/liquid_latex_layers/Run()
	var/mob/living/carbon/human/consistent/other = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/reagent_containers/cup/beaker/liquid_latex/beaker = allocate(/obj/item/reagent_containers/cup/beaker/liquid_latex)
	target.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING)
	var/original_name = target.get_visible_name()
	var/list/parts = target.overlays_standing[BODYPARTS_LAYER].Copy()
	target.remove_overlay(BODYPARTS_LAYER)
	for(var/i in 1 to 80)
		var/mutable_appearance/mark = mutable_appearance('modular_zubbers/icons/customization/body_markings/glossy.dmi', "gloss_chest_f", -BODYPARTS_LAYER)
		mark.alpha = i
		parts += mark
	target.overlays_standing[BODYPARTS_LAYER] = parts
	target.apply_overlay(BODYPARTS_LAYER)
	var/baseline = length(target.overlays)
	var/was_debugging = GLOB.debugging_enabled
	var/was_consent = GLOB.maverick_debug_consent
	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	beaker.reagents.expose(other, TOUCH)
	beaker.reagents.trans_to(target, 5, methods = INGEST)
	GLOB.maverick_debug_consent = was_consent
	GLOB.debugging_enabled = was_debugging
	var/datum/component/rubberization/coating = target.GetComponent(/datum/component/rubberization)
	var/obj/item/organ/eyes/eyes = target.get_organ_slot(ORGAN_SLOT_EYES)
	var/mutable_appearance/first_mark = coating.coated[BODYPARTS_LAYER][length(parts)]
	var/list/states = icon_states(first_mark.icon)
	TEST_ASSERT("" in states, "Missing finished coating state")
	for(var/frame in 1 to 33)
		var/stage = frame == 33 ? 8 : 1 + round((frame - 1) * 7 / 32)
		coating.spread_frame = min(frame, 32)
		coating.update_coverage(stage)
		var/mutable_appearance/mark = coating.coated[BODYPARTS_LAYER][length(parts)]
		TEST_ASSERT_EQUAL(mark.icon, first_mark.icon, "Replaced the body resource on frame [frame]")
		TEST_ASSERT_EQUAL(mark.icon_state, frame == 33 ? "" : "spread[frame]", "Wrong coating frame")
		TEST_ASSERT(mark.icon_state in states, "Missing frame [frame]")
		eyes.blink(restart_animation = FALSE)
		target.update_eyes()
		TEST_ASSERT(length(target.overlays) <= baseline && length(target.overlays) >= length(parts), "Stage [stage] duplicated or lost body layers")
		if(stage >= 7)
			TEST_ASSERT(!length(coating.coated[EYES_LAYER]), "Eyelids visible over sealed face")
	TEST_ASSERT_EQUAL(target.get_visible_name(), "Unknown", "Covered face revealed identity")
	var/list/lines = list()
	coating.on_examine(target, other, lines)
	TEST_ASSERT(findtext(lines.Join(), "thick layer of glossy black latex"), "Missing examine text")
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced)
	card.registered_name = "Test Badge"
	target.equip_to_slot_if_possible(card, ITEM_SLOT_ID)
	TEST_ASSERT_EQUAL(target.get_visible_name(), "Unknown (as Test Badge)", "A worn badge should read as Unknown (as the badge's name)")
	target.dropItemToGround(card, TRUE)
	TEST_ASSERT_EQUAL(target.get_visible_name(), "Unknown", "Removing the badge revealed identity")
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)
	TEST_ASSERT_EQUAL(target.get_visible_name(), original_name, "Safe Word did not restore identity")
	TEST_ASSERT_EQUAL(length(target.overlays), baseline, "Safe Word did not restore the original layers")
	TEST_ASSERT(other.GetComponent(/datum/component/rubberization), "Safe Word affected the other wearer")
	SEND_SIGNAL(other, COMSIG_OOC_ESCAPE)

/datum/unit_test/liquid_latex_growth/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/genital/breasts/chest = new
	chest.Insert(target, FALSE, FALSE)
	chest.set_size(LIQUID_LATEX_BREAST_MAX - 1)
	var/obj/item/organ/genital/penis/existing = new
	existing.Insert(target, FALSE, FALSE)
	existing.set_size(11)
	var/datum/component/rubberization/coating = target.AddComponent(/datum/component/rubberization)
	var/was_debugging = GLOB.debugging_enabled
	var/was_consent = GLOB.maverick_debug_consent
	GLOB.maverick_debug_consent = FALSE
	coating.update_coverage(5)
	GLOB.maverick_debug_consent = was_consent
	TEST_ASSERT_EQUAL(existing.genital_size, 11, "Growth bypassed enlargement consent")
	TEST_ASSERT_EQUAL(chest.genital_size, LIQUID_LATEX_BREAST_MAX - 1, "Growth bypassed chest consent")
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)
	coating = target.AddComponent(/datum/component/rubberization)
	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	coating.update_coverage(5)
	GLOB.maverick_debug_consent = was_consent
	GLOB.debugging_enabled = was_debugging
	TEST_ASSERT_EQUAL(existing.genital_size, LIQUID_LATEX_PENIS_MAX, "Penis did not grow to its latex size")
	TEST_ASSERT_EQUAL(chest.genital_size, LIQUID_LATEX_BREAST_MAX, "Chest cap not respected")
	TEST_ASSERT_NULL(target.get_organ_slot(ORGAN_SLOT_TESTICLES), "Created a missing organ")
	coating.update_coverage(7)
	existing.set_size(14)
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)
	TEST_ASSERT(!target.is_blind(), "Safe Word failed during blackout")
	TEST_ASSERT_EQUAL(chest.genital_size, LIQUID_LATEX_BREAST_MAX - 1, "Original size not restored")
	TEST_ASSERT_EQUAL(existing.genital_size, 14, "Overwrote an independent change")

/datum/unit_test/latex_and_cube_smites/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/smite/latexify/latex = new
	var/datum/smite/borgify/borg = new
	latex.should_log = FALSE
	borg.should_log = FALSE
	borg.selection = "Medical"
	var/was_debugging = GLOB.debugging_enabled
	var/was_consent = GLOB.maverick_debug_consent
	GLOB.debugging_enabled = TRUE
	GLOB.maverick_debug_consent = TRUE
	latex.effect(null, target)
	var/coated = !!target.GetComponent(/datum/component/rubberization)
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)
	borg.effect(null, target)
	GLOB.maverick_debug_consent = was_consent
	GLOB.debugging_enabled = was_debugging
	qdel(latex)
	qdel(borg)
	TEST_ASSERT(coated, "Latexify did not start the coating")
	var/mob/living/silicon/robot/dorms/unit = locate() in run_loc_floor_bottom_left
	TEST_ASSERT_NOTNULL(unit, "Borgify failed")
	TEST_ASSERT(unit.laws.protected_zeroth && findtext(unit.laws.zeroth, "no one") && !length(unit.laws.inherent), "Borgify assigned an owner or extra laws")
	qdel(unit)

/datum/unit_test/latex_clothing_visibility/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/organ/genital/penis/lower = new
	lower.Insert(target, FALSE, FALSE)
	var/obj/item/organ/genital/breasts/upper = new
	upper.Insert(target, FALSE, FALSE)
	target.underwear_visibility = NONE
	target.bra = "Nude"
	target.undershirt = "missing undershirt"
	target.underwear = "Nude"
	var/datum/sprite_accessory/genital/penis/lower_sprite = new
	TEST_ASSERT(!lower_sprite.is_hidden(target), "Missing undershirt should not cover the groin")
	target.undershirt = "Nude"
	target.underwear = "missing underwear"
	var/datum/sprite_accessory/genital/breasts/upper_sprite = new
	TEST_ASSERT(!upper_sprite.is_hidden(target), "Missing underwear should not cover the chest")
	qdel(lower_sprite)
	qdel(upper_sprite)

/// Skyrat's sleeping bag hides worn layers directly. The coated copies must hide with them.
/datum/unit_test/liquid_latex_sleepbag/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.equip_to_slot_if_possible(allocate(/obj/item/clothing/shoes/sneakers/black), ITEM_SLOT_FEET)
	var/datum/component/rubberization/coating = target.AddComponent(/datum/component/rubberization)
	coating.expose(5)
	TEST_ASSERT(length(coating.coated[SHOES_LAYER]), "Shoes were not coated")
	var/obj/item/clothing/suit/straight_jacket/kinky_sleepbag/bag = allocate(/obj/item/clothing/suit/straight_jacket/kinky_sleepbag)
	bag.fold(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(bag, ITEM_SLOT_OCLOTHING, bypass_equip_delay_self = TRUE), "Could not put on the sleeping bag")
	TEST_ASSERT_NULL(coating.coated[SHOES_LAYER], "Coated shoes showed through the sleeping bag")
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)

/// An accent that hooks treat_message after the gag set in must not add to the gagged line.
/datum/unit_test/liquid_latex_accent/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/rubberization/coating = target.AddComponent(/datum/component/rubberization)
	coating.update_coverage(6)
	RegisterSignal(target, COMSIG_LIVING_TREAT_MESSAGE, PROC_REF(add_accent))
	var/list/speech = list("test phrase", null, list(), TRUE, null, FALSE, null, FALSE, 7, null, list())
	SEND_SIGNAL(target, COMSIG_MOB_SAY, speech)
	var/list/treated = target.treat_message(speech[SPEECH_MESSAGE])
	TEST_ASSERT_EQUAL(treated["message"], speech[SPEECH_MESSAGE], "An accent added to the gagged line")
	treated = target.treat_message("typed announcement")
	TEST_ASSERT_EQUAL(treated["message"], "Sooo, typed announcement", "Text that was not spoken got gagged")
	UnregisterSignal(target, COMSIG_LIVING_TREAT_MESSAGE)
	SEND_SIGNAL(target, COMSIG_OOC_ESCAPE)

/datum/unit_test/liquid_latex_accent/proc/add_accent(mob/living/speaker, list/message_data)
	SIGNAL_HANDLER
	message_data[TREAT_MESSAGE_ARG] = "Sooo, [message_data[TREAT_MESSAGE_ARG]]"

/// The Latexified quirk starts the round sealed, gear included, with no spread and no need to breathe.
/datum/unit_test/latexified_quirk/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/head/beret/hat = allocate(/obj/item/clothing/head/beret)
	target.equip_to_slot_if_possible(hat, ITEM_SLOT_HEAD)
	target.add_quirk(/datum/quirk/latexified)
	var/datum/component/rubberization/coating = target.GetComponent(/datum/component/rubberization)
	TEST_ASSERT(coating, "The quirk did not coat its holder")
	TEST_ASSERT_EQUAL(coating.coverage, 8, "The quirk did not start sealed")
	TEST_ASSERT(length(coating.coated[HEAD_LAYER]), "The quirk missed worn gear")
	TEST_ASSERT(HAS_TRAIT(target, TRAIT_NOBREATH), "A sealed body still needs to breathe")
	TEST_ASSERT(!target.is_blind(), "The quirk left its holder blind")
	TEST_ASSERT_EQUAL(target.get_visible_name(), "Unknown", "A sealed face was recognized")
	target.remove_quirk(/datum/quirk/latexified)
	TEST_ASSERT_NULL(target.GetComponent(/datum/component/rubberization), "Removing the quirk left the coating")
	TEST_ASSERT(!HAS_TRAIT(target, TRAIT_NOBREATH), "Breathing did not come back")
