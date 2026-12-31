/// A unit cut off from where it is going, with no tube to take, flies out through space if it can (Aeri, Dec 31: robots
/// left on the AI satellite after the transit tube was destroyed)
/datum/unit_test/amas_cut_off_flight

/datum/unit_test/amas_cut_off_flight/Run()
	var/turf/corner = run_loc_floor_bottom_left
	var/turf/far_corner = run_loc_floor_top_right
	var/split_x = corner.x + 2
	var/list/old_floors = list()
	for(var/y in corner.y to far_corner.y)
		var/turf/spot = locate(split_x, y, corner.z)
		old_floors[spot] = spot.type
		spot.ChangeTurf(/turf/open/space)
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/engineering, corner)
	var/datum/amas_brain/generic/brain = new(unit, corner, null)
	brain.paused = TRUE
	var/obj/item/wrench/target = allocate(/obj/item/wrench, locate(split_x + 2, corner.y, corner.z))
	unit.ionpulse = FALSE
	TEST_ASSERT(!brain.try_space_route(target), "A unit with no thrusters planned to fly across space.")
	TEST_ASSERT(!brain.route_through_space(target), "A unit with no thrusters counted on a route through space.")
	unit.ionpulse = TRUE
	TEST_ASSERT(brain.try_space_route(target), "A cut off unit with thrusters did not plan to fly across space.")
	TEST_ASSERT(brain.route_through_space(target), "The route to a cut off target did not go through space.")
	TEST_ASSERT(brain.may_cross_space(target), "A cyborg with thrusters could not cross space.")
	TEST_ASSERT(unit.ionpulse_on, "The cyborg's thrusters did not come on for the flight.")
	brain.stop_moving()
	unit.toggle_ionpulse()
	for(var/turf/spot as anything in old_floors)
		spot.ChangeTurf(old_floors[spot])

/// Factory cyborgs come with their ion thrusters built in, switched off
/datum/unit_test/amas_cut_off_thrusters

/datum/unit_test/amas_cut_off_thrusters/Run()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot/model/engineering, /datum/amas_brain/generic, null, run_loc_floor_bottom_left)
	allocated += unit
	var/datum/amas_brain/brain = SSamas.brain_of(unit)
	brain.paused = TRUE
	TEST_ASSERT(unit.ionpulse, "A factory cyborg came without ion thrusters.")
	TEST_ASSERT(!unit.ionpulse_on, "A factory cyborg's thrusters were already on.")
