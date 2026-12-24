/// Laser sights: attaching one gives the item the component and the gun its fire delay rebate, an NPC aim draws a beam,
/// and taking the component off gives the fire delay back.
/datum/unit_test/laser_sight

/datum/unit_test/laser_sight/Run()
	var/mob/living/carbon/human/consistent/shooter = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent, locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/obj/item/gun/ballistic/automatic/pistol/gun = allocate(/obj/item/gun/ballistic/automatic/pistol)
	var/obj/item/laser_sight/sight = allocate(/obj/item/laser_sight)
	var/base_delay = gun.fire_delay

	shooter.put_in_active_hand(sight)
	sight.interact_with_atom(gun, shooter)
	TEST_ASSERT(QDELETED(sight), "The loose laser sight was not used up when attached.")
	var/datum/component/laser_sight/component = gun.GetComponent(/datum/component/laser_sight)
	TEST_ASSERT_NOTNULL(component, "Attaching a laser sight did not give the gun the component.")
	TEST_ASSERT_EQUAL(gun.fire_delay, max(0, base_delay - LASER_SIGHT_FIRE_DELAY_OFFSET), "The laser sight did not apply its fire delay rebate.")

	shooter.put_in_active_hand(gun)
	TEST_ASSERT(component.point_at(target), "point_at refused a target three tiles away.")
	component.process(0.2)
	TEST_ASSERT_EQUAL(length(component.live_tracers), 1, "An NPC aim did not draw a beam.")
	var/obj/effect/laser_sight_beam/beam = component.live_tracers[1]
	TEST_ASSERT_EQUAL(LOWER_TEXT(beam.color), LOWER_TEXT(LASER_SIGHT_DEFAULT_COLOR), "The beam was not drawn in the sight's colour.")

	component.laser_active = FALSE
	component.process(0.2)
	TEST_ASSERT_EQUAL(length(component.live_tracers), 0, "A switched off laser sight still drew a beam.")

	qdel(component)
	TEST_ASSERT_EQUAL(gun.fire_delay, base_delay, "Removing the laser sight did not restore the gun's fire delay.")
