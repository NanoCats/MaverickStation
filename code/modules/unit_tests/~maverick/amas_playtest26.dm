/// Only a security ID arms the S-4, an automaton's included
/datum/unit_test/amas_s4_access

/datum/unit_test/amas_s4_access/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/obj/item/breaching_charge/charge = allocate(/obj/item/breaching_charge, start)
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/datum/amas_brain/generic/assistant = amas_test_responder(locate(start.x + 1, start.y, start.z), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += assistant.body
	assistant.paused = TRUE
	var/mob/living/carbon/human/stranger = amas_test_person(locate(start.x + 2, start.y, start.z), "Charge Stranger")
	allocated += stranger
	TEST_ASSERT(charge.allowed(officer.body), "An officer's ID does not arm the S-4.")
	TEST_ASSERT(!charge.allowed(assistant.body), "An assistant's ID arms the S-4.")
	TEST_ASSERT(!charge.allowed(stranger), "Someone with no ID arms the S-4.")

/// Officers wear a stocked security belt, and the PDA that sat in the belt slot goes in the bag
/datum/unit_test/amas_officer_belt

/datum/unit_test/amas_officer_belt/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/carbon/human/person = officer.body
	TEST_ASSERT(istype(person.belt, /obj/item/storage/belt/security), "The officer wears no security belt.")
	TEST_ASSERT(locate(/obj/item/melee/baton/security) in person.belt, "The security belt holds no baton.")
	TEST_ASSERT(locate(/obj/item/restraints/handcuffs) in person.belt, "The security belt holds no cuffs.")
	var/batons = 0
	for(var/obj/item/melee/baton/security/baton in person.get_all_contents())
		batons++
	TEST_ASSERT_EQUAL(batons, 1, "The officer carries a spare baton on top of the belt's.")
	TEST_ASSERT(officer.get_baton(), "The officer cannot draw the baton from its belt.")
	officer.holster_weapons()
	TEST_ASSERT(locate(/obj/item/melee/baton/security) in person.belt, "The baton did not go back on the belt.")

/// An officer who takes a gun from the armory leaves its own lethal gun on the rack, and takes it back when it returns
/datum/unit_test/amas_armory_swap
	var/list/old_areas = list()

/datum/unit_test/amas_armory_swap/Run()
	amas_test_reset_wanted()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/rack = locate(start.x + 1, start.y, start.z)
	var/area/station/security/armory/armory = new
	old_areas[rack] = rack.loc
	set_turfs_to_area(list(rack), armory)

	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/obj/item/gun/own = officer.own_sidearm()
	TEST_ASSERT(own, "The officer has no service pistol of its own.")
	var/obj/item/gun/ballistic/automatic/wt550/rifle = allocate(/obj/item/gun/ballistic/automatic/wt550, rack)
	var/datum/amas_task/draw_armory_gun/draw = new(officer)
	var/obj/item/gun/ballistic/automatic/wt550/spare = allocate(/obj/item/gun/ballistic/automatic/wt550, rack)
	officer.skip_until[REF(spare)] = world.time + 30 SECONDS
	TEST_ASSERT(draw.needs_job(rifle), "An officer ignored a rifle now in reach.")
	officer.body.forceMove(get_step(start, NORTH))
	officer.body.forceMove(get_step(officer.body, NORTH))
	TEST_ASSERT(!draw.needs_job(rifle), "An officer retried another rifle at the same unreachable spot.")
	officer.body.forceMove(start)
	qdel(draw)
	qdel(spare)
	officer.body.drop_all_held_items()
	TEST_ASSERT(officer.body.put_in_hands(rifle), "The officer could not take the rifle.")
	officer.armory_gun_ref = WEAKREF(rifle)
	TEST_ASSERT_EQUAL(officer.deposit_own_gun(rack), own, "The officer did not leave its service pistol on the rack.")
	TEST_ASSERT_EQUAL(own.loc, rack, "The service pistol is not on the rack.")
	TEST_ASSERT(rifle in officer.body.get_all_contents(), "The officer left the armory gun behind instead.")

	var/mob/living/carbon/human/warden = amas_test_person(locate(start.x + 2, start.y, start.z), "Rack Warden")
	allocated += warden
	own.pickup(warden)
	TEST_ASSERT_EQUAL(SSamas.stars_on(warden), 0, "Picking up a gun left on the rack was charged as theft.")

	own.forceMove(rack)
	TEST_ASSERT_EQUAL(officer.take_back_own_gun(), own, "The officer did not take its service pistol back.")
	TEST_ASSERT(own in officer.body.get_all_contents(), "The service pistol is not on the officer.")
	amas_test_reset_wanted()

/datum/unit_test/amas_armory_swap/Destroy()
	for(var/turf/spot as anything in old_areas)
		set_turf_to_area(spot, old_areas[spot])
	old_areas = null
	return ..()

/datum/unit_test/amas_commander_ammo

/datum/unit_test/amas_commander_ammo/Run()
	var/datum/outfit/centcom/ert/commander/alert/kit = new
	var/old_ammo = kit.backpack_contents[/obj/item/ammo_box/magazine/m38]
	qdel(kit)
	TEST_ASSERT(!old_ammo, "The laser-equipped ERT commander still carries battle rifle magazines.")
