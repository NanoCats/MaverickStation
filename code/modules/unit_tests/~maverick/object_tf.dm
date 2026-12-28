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
	TEST_ASSERT(findtext(unit.laws.zeroth, "Cube Operator owns you") && length(unit.laws.inherent) == 3, "Expected owner and three laws.")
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
	TEST_ASSERT_EQUAL(length(unit.laws.inherent), 3, "Expected the three laws.")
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
