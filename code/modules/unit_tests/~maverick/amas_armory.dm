/// The warden sorts the armory: each shelf holds one kind of thing, strays go to the right shelf, shelves are laid out neatly
/datum/unit_test/amas_warden_armory
	var/list/old_areas = list()

/datum/unit_test/amas_warden_armory/Run()
	TEST_ASSERT_EQUAL(amas_armory_category(allocate(/obj/item/gun/energy/laser)), AMAS_ARMORY_WEAPONS, "A laser gun is not a weapon.")
	TEST_ASSERT_EQUAL(amas_armory_category(allocate(/obj/item/ammo_box/magazine/m9mm)), AMAS_ARMORY_AMMO, "A magazine is not ammo.")
	TEST_ASSERT_EQUAL(amas_armory_category(allocate(/obj/item/clothing/suit/armor/vest)), AMAS_ARMORY_ARMOR, "A vest is not armor.")
	TEST_ASSERT_EQUAL(amas_armory_category(allocate(/obj/item/shield/riot)), AMAS_ARMORY_TACTICAL, "A riot shield is not tactical gear.")
	TEST_ASSERT_NULL(amas_armory_category(allocate(/obj/item/toy/crayon/red)), "A crayon belongs in the armory.")

	var/turf/corner = run_loc_floor_bottom_left
	for(var/obj/item/thing in corner)
		qdel(thing)
	var/area/station/security/armory/armory = new
	var/list/turfs = list()
	for(var/dx in 0 to 3)
		for(var/dy in 0 to 1)
			turfs += locate(corner.x + dx, corner.y + dy, corner.z)
	for(var/turf/spot as anything in turfs)
		old_areas[spot] = spot.loc
	set_turfs_to_area(turfs, armory)

	var/turf/gun_shelf = locate(corner.x + 1, corner.y + 1, corner.z)
	var/turf/empty_shelf = locate(corner.x + 2, corner.y + 1, corner.z)
	var/turf/mixed_shelf = locate(corner.x + 3, corner.y + 1, corner.z)
	allocate(/obj/structure/rack, gun_shelf)
	allocate(/obj/structure/rack, empty_shelf)
	allocate(/obj/structure/table, mixed_shelf)
	var/obj/item/gun/energy/laser/gun_one = allocate(/obj/item/gun/energy/laser, gun_shelf)
	var/obj/item/gun/energy/laser/gun_two = allocate(/obj/item/gun/energy/laser, gun_shelf)
	allocate(/obj/item/clothing/suit/armor/vest, mixed_shelf)
	allocate(/obj/item/clothing/suit/armor/vest, mixed_shelf)
	var/obj/item/gun/energy/disabler/odd_one = allocate(/obj/item/gun/energy/disabler, mixed_shelf)
	var/obj/item/ammo_box/magazine/m9mm/magazine = allocate(/obj/item/ammo_box/magazine/m9mm, locate(corner.x + 1, corner.y, corner.z))

	var/datum/job/job = SSjob.get_job_type(/datum/job/warden)
	var/mob/living/carbon/human/warden_body = create_amas_automaton(corner, job)
	allocated += warden_body
	var/datum/amas_brain/security/warden/warden = new(warden_body, corner, null, job)
	STOP_PROCESSING(SSprocessing, warden)

	TEST_ASSERT_EQUAL(warden.read_shelf(gun_shelf), AMAS_ARMORY_WEAPONS, "A rack of guns is not the weapons shelf.")
	TEST_ASSERT_EQUAL(warden.read_shelf(mixed_shelf), AMAS_ARMORY_ARMOR, "A table of mostly vests is not the armor shelf.")
	TEST_ASSERT_NULL(warden.read_shelf(empty_shelf), "An empty rack already holds a kind of thing.")
	TEST_ASSERT(warden.out_of_place(magazine), "A magazine on the floor is not out of place.")
	TEST_ASSERT(warden.out_of_place(odd_one), "A gun on the armor shelf is not out of place.")
	TEST_ASSERT(!warden.out_of_place(gun_one), "A gun on the weapons shelf is out of place.")
	TEST_ASSERT_EQUAL(warden.shelf_for(AMAS_ARMORY_WEAPONS), gun_shelf, "A gun would not go on the weapons shelf.")
	TEST_ASSERT_EQUAL(warden.shelf_for(AMAS_ARMORY_AMMO), empty_shelf, "Ammo would not go on the empty shelf.")

	// Carry the magazine to the empty shelf
	var/datum/amas_task/put_away/task = new(warden)
	task.target = magazine
	task.do_job(warden_body)
	TEST_ASSERT_EQUAL(task.carried, magazine, "The warden did not pick up the magazine.")
	TEST_ASSERT_EQUAL(task.target, empty_shelf, "The warden is not taking the magazine to the empty shelf.")
	task.do_job(warden_body)
	TEST_ASSERT_EQUAL(magazine.loc, empty_shelf, "The magazine did not end up on the shelf.")
	TEST_ASSERT_EQUAL(warden.shelf_kinds[empty_shelf], AMAS_ARMORY_AMMO, "The empty shelf did not become the ammo shelf.")
	TEST_ASSERT(task.done, "Putting the magazine away did not finish the job.")
	qdel(task)

	// What the map put on a shelf stays put, even on a shelf of another kind
	GLOB.amas.armory_mapped_items[WEAKREF(odd_one)] = mixed_shelf
	TEST_ASSERT(!warden.out_of_place(odd_one), "The warden moved a gun the map put on the armor table.")
	GLOB.amas.armory_mapped_items -= WEAKREF(odd_one)

	// Copies of one gun on a rack stack on a diagonal, like a mapped rack
	amas_arrange_shelf(gun_shelf)
	var/list/laid_out = list("[gun_one.pixel_x],[gun_one.pixel_y]", "[gun_two.pixel_x],[gun_two.pixel_y]")
	TEST_ASSERT(("0,0" in laid_out) && ("4,4" in laid_out), "Two lasers on a rack were laid out at [laid_out.Join(" and ")].")

	// The stray gun goes to the gun rack, and the rack is laid out in a neat row
	task = new(warden)
	task.target = odd_one
	task.do_job(warden_body)
	task.do_job(warden_body)
	TEST_ASSERT_EQUAL(odd_one.loc, gun_shelf, "The stray gun did not go on the weapons shelf.")
	qdel(task)
	var/list/offsets = list()
	for(var/obj/item/gun/gun in gun_shelf)
		offsets |= "[gun.pixel_x],[gun.pixel_y]"
	TEST_ASSERT_EQUAL(length(offsets), 3, "The guns on the rack were not laid out each in its own spot.")
	TEST_ASSERT_NULL(warden.find_stray(), "Something was still out of place after sorting.")
	TEST_ASSERT(gun_two.loc == gun_shelf, "A gun left its shelf.")

	// Display maintenance checks are read-only and an emptied shelf can be reassigned.
	magazine.pixel_x = 23
	TEST_ASSERT(amas_arrange_shelf(empty_shelf, preview = TRUE), "A disturbed shelf looked tidy.")
	TEST_ASSERT_EQUAL(magazine.pixel_x, 23, "Checking a shelf moved an item remotely.")
	amas_arrange_shelf(empty_shelf)
	TEST_ASSERT(!amas_arrange_shelf(empty_shelf, preview = TRUE), "A tidy shelf created endless work.")
	magazine.forceMove(corner)
	TEST_ASSERT_NULL(warden.read_shelf(empty_shelf), "An empty shelf kept its old category.")
	magazine.forceMove(empty_shelf)

	// A moved crate must not take the rest of a delivery off the warden's list.
	var/turf/outside = locate(corner.x + 4, corner.y, corner.z)
	var/obj/structure/closet/crate/drop = allocate(/obj/structure/closet/crate, outside)
	var/obj/item/clothing/suit/armor/vest/first = new(drop)
	var/obj/item/clothing/suit/armor/vest/second = new(drop)
	allocated += list(first, second)
	var/datum/amas_task/unpack_crate/unpack = new(warden)
	unpack.target = drop
	unpack.do_job(warden_body)
	qdel(unpack)
	drop.forceMove(get_step(outside, NORTH))
	for(var/i in 1 to 2)
		var/obj/item/next = warden.find_stray()
		TEST_ASSERT(next == first || next == second, "Lost an unpacked item after the crate moved.")
		var/datum/amas_task/put_away/put = new(warden)
		put.target = next
		put.do_job(warden_body)
		put.do_job(warden_body)
		qdel(put)
	TEST_ASSERT_EQUAL(first.loc, mixed_shelf, "The first delivery item did not reach the matching shelf.")
	TEST_ASSERT_EQUAL(second.loc, mixed_shelf, "The second item was left behind.")
	TEST_ASSERT_NULL(warden.find_stray(), "The warden still has work after finishing the delivery.")

	// Crates of gear count as armory deliveries, a crate of junk does not
	var/obj/structure/closet/crate/crate = allocate(/obj/structure/closet/crate, corner)
	new /obj/item/gun/energy/laser(crate)
	new /obj/item/ammo_box/magazine/m9mm(crate)
	TEST_ASSERT(amas_is_armory_crate(crate), "A crate of guns and ammo is not an armory delivery.")
	var/obj/structure/closet/crate/junk = allocate(/obj/structure/closet/crate, corner)
	new /obj/item/toy/crayon/red(junk)
	TEST_ASSERT(!amas_is_armory_crate(junk), "A crate of crayons is an armory delivery.")

/datum/unit_test/amas_warden_armory/Destroy()
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	old_areas = null
	return ..()
