/// Clears everything the wanted system learned during a test, so the next test starts clean
/proc/amas_test_reset_wanted()
	for(var/datum/amas_wanted/entry as anything in SSamas.wanted.Copy())
		entry.clear()
	SSamas.wanted.Cut()
	SSamas.hit_ledger.Cut()
	SSamas.weapons_used_on_people.Cut()

/// A test human with a name of its own, so wanted entries never mix people up
/proc/amas_test_person(turf/spot, new_name)
	var/mob/living/carbon/human/consistent/person = new(spot)
	person.fully_replace_character_name(person.real_name, new_name)
	return person

/// Stars climb to the crime's level, violence on top of violence adds a star, and clearing takes them all off
/datum/unit_test/amas_wanted_stars

/datum/unit_test/amas_wanted_stars/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/suspect = amas_test_person(run_loc_floor_bottom_left, "Wanted Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	TEST_ASSERT_EQUAL(entry.name, "Wanted Test", "The wanted entry did not go under the suspect's name.")
	TEST_ASSERT_EQUAL(entry.stars, 0, "A new wanted entry started with stars.")
	TEST_ASSERT_EQUAL(SSamas.get_or_make_wanted(suspect), entry, "The same person got a second wanted entry.")

	entry.add_charge("Assault", 2, "a test")
	TEST_ASSERT_EQUAL(entry.stars, 2, "Assault did not give two stars.")
	TEST_ASSERT(entry.active, "Units were not put on a fresh charge.")
	TEST_ASSERT_EQUAL(SSamas.stars_on(suspect), 2, "A unit looking at the suspect did not see their stars.")

	entry.add_charge("Carrying a weapon without a permit", 1, "a test")
	TEST_ASSERT_EQUAL(entry.stars, 2, "A lesser charge raised the stars.")

	entry.add_charge("Assault on an officer", 3, "a test")
	TEST_ASSERT_EQUAL(entry.stars, 3, "Assault on an officer did not bring the stars to three.")
	entry.add_charge("Assault", 2, "a test")
	TEST_ASSERT_EQUAL(entry.stars, 4, "More violence at three stars did not add a star.")
	TEST_ASSERT_EQUAL(length(entry.charges), 4, "Not every charge was kept.")

	// Losing the heat keeps the charges
	entry.last_seen_at = world.time - entry.search_time() - 1
	entry.process(1)
	TEST_ASSERT(!entry.active, "The search did not end after the search time.")
	TEST_ASSERT_EQUAL(entry.stars, 4, "The stars dropped when the search ended.")

	entry.set_stars(0, "a test")
	TEST_ASSERT(!(entry in SSamas.wanted), "Clearing the stars kept the wanted entry.")
	TEST_ASSERT_EQUAL(SSamas.stars_on(suspect), 0, "Stars were still on someone after they were cleared.")
	amas_test_reset_wanted()

/// One light hit is forgiven, a second within the window is assault, and hitting back is self-defense
/datum/unit_test/amas_crime_judgement

/datum/unit_test/amas_crime_judgement/Run()
	amas_test_reset_wanted()
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/witness_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += witness_body
	var/datum/amas_brain/generic/witness = new(witness_body, run_loc_floor_bottom_left, null, job)
	STOP_PROCESSING(SSprocessing, witness) // Driven by hand
	var/mob/living/carbon/human/victim = amas_test_person(locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Victim Test")
	var/mob/living/carbon/human/attacker = amas_test_person(locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Attacker Test")
	allocated += list(victim, attacker)
	TEST_ASSERT(witness in SSamas.witnesses_of(attacker), "An automaton standing right there was not a witness.")

	SSamas.judge_attack(victim, attacker, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT_NULL(witness.calling_in, "One light hit was reported as a crime.")
	// Hitting back is not a crime
	SSamas.judge_attack(attacker, victim, ATTACKER_DAMAGING_ATTACK)
	SSamas.judge_attack(attacker, victim, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT_NULL(witness.calling_in, "Hitting back at an attacker was reported as a crime.")
	// Shoves never are
	var/mob/living/carbon/human/bystander = amas_test_person(locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z), "Bystander Test")
	allocated += bystander
	SSamas.judge_attack(bystander, attacker, ATTACKER_SHOVING)
	SSamas.judge_attack(bystander, attacker, ATTACKER_SHOVING)
	TEST_ASSERT_NULL(witness.calling_in, "Shoving was reported as a crime.")
	// A second real hit on someone who did not start it is
	SSamas.judge_attack(bystander, attacker, ATTACKER_DAMAGING_ATTACK)
	SSamas.judge_attack(bystander, attacker, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT_NOTNULL(witness.calling_in, "Repeated hits on a bystander were not reported.")
	TEST_ASSERT_EQUAL(witness.calling_in.crime, "Assault", "The witness reported the wrong crime.")

	// Hurting the witness cuts the call off
	var/datum/amas_witness_call/witness_call = witness.calling_in
	witness.last_hit_at = world.time + 1
	TEST_ASSERT_NOTNULL(witness_call.interruption(), "Hurting the witness did not stop the call.")
	witness_call.cut_off("a test")
	TEST_ASSERT_NULL(witness.calling_in, "A cut off call stayed on the witness.")
	TEST_ASSERT_EQUAL(SSamas.stars_on(attacker), 0, "A cut off call still laid a charge.")

	// A call that goes through lays the charge
	witness.last_hit_at = 0
	witness.start_witness_call(attacker, "Assault", 2)
	TEST_ASSERT_NULL(witness.calling_in.interruption(), "A call was stopped with nothing stopping it.")
	witness.calling_in.complete()
	TEST_ASSERT_EQUAL(SSamas.stars_on(attacker), 2, "A call that went through laid no charge.")
	amas_test_reset_wanted()

/// Mining tools are fine for supply staff and anyone with a permit, and a weapon once they hurt someone with it
/datum/unit_test/amas_tool_weapons

/datum/unit_test/amas_tool_weapons/Run()
	amas_test_reset_wanted()
	var/mob/living/carbon/human/carrier = amas_test_person(run_loc_floor_bottom_left, "Carrier Test")
	allocated += carrier
	carrier.equip_to_slot_or_del(new /obj/item/clothing/under/color/grey(carrier), ITEM_SLOT_ICLOTHING)
	var/obj/item/gun/energy/plasmacutter/cutter = allocate(/obj/item/gun/energy/plasmacutter)
	carrier.put_in_hands(cutter)
	TEST_ASSERT_EQUAL(amas_illegal_weapon_on(carrier), cutter, "A plasma cutter carried by someone outside supply was not flagged.")

	var/obj/item/card/id/advanced/card = new(carrier)
	card.access = list(ACCESS_MINING)
	carrier.equip_to_slot_or_del(card, ITEM_SLOT_ID)
	TEST_ASSERT_EQUAL(carrier.wear_id, card, "The test ID did not go on.")
	TEST_ASSERT_NULL(amas_illegal_weapon_on(carrier), "A miner was flagged for carrying a plasma cutter.")

	SSamas.weapons_used_on_people |= WEAKREF(cutter)
	TEST_ASSERT_EQUAL(amas_illegal_weapon_on(carrier), cutter, "A plasma cutter used on a person was not treated as a weapon.")
	amas_test_reset_wanted()

/// Grudges: a hit gets a warning, a second a firmer one, a third turns the body hostile and it reports the assault
/datum/unit_test/amas_friendly_fire

/datum/unit_test/amas_friendly_fire/Run()
	amas_test_reset_wanted()
	var/datum/job/job = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/automaton = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += automaton
	var/datum/amas_brain/generic/brain = new(automaton, run_loc_floor_bottom_left, null, job)
	STOP_PROCESSING(SSprocessing, brain)
	var/mob/living/carbon/human/shooter = amas_test_person(locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Shooter Test")
	allocated += shooter

	brain.handle_attack(shooter, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT(!brain.is_hostile_to(shooter), "One stray shot turned the automaton hostile.")
	TEST_ASSERT_NULL(brain.calling_in, "One stray shot was reported.")
	brain.handle_attack(shooter, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT(!brain.is_hostile_to(shooter), "Two shots turned the automaton hostile.")
	brain.handle_attack(shooter, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT(brain.is_hostile_to(shooter), "Three shots in a row did not turn the automaton hostile.")
	TEST_ASSERT_NOTNULL(brain.calling_in, "With nobody else around, the automaton did not report the assault itself.")

	// Grudges fade
	brain.grievance_updated[WEAKREF(shooter)] = world.time - AMAS_GRIEVANCE_DECAY * 10
	TEST_ASSERT_EQUAL(brain.grievance_against(shooter), 0, "A grudge did not fade with time.")
	QDEL_NULL(brain.calling_in)
	amas_test_reset_wanted()

/// Officers: the right brain and kit, the right force for each star count, cuffs to hand, and a halt for a wanted face
/datum/unit_test/amas_security_officer

/datum/unit_test/amas_security_officer/Run()
	amas_test_reset_wanted()
	TEST_ASSERT_EQUAL(GLOB.amas_job_brains[/datum/job/security_officer], /datum/amas_brain/security, "Security officers do not get the security brain.")
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, run_loc_floor_bottom_left, null, job)
	STOP_PROCESSING(SSprocessing, officer)
	TEST_ASSERT_NOTNULL(locate(/obj/item/melee/baton/security) in officer_body.get_all_contents(), "The officer automaton has no baton.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/gun/energy) in officer_body.get_all_contents(), "The officer automaton has no gun.")

	var/obj/item/gun/energy/gun = officer.get_gun(lethal = TRUE)
	TEST_ASSERT_NOTNULL(gun, "The officer could not draw its gun.")
	var/obj/item/ammo_casing/energy/shot = gun.ammo_type[gun.select]
	TEST_ASSERT(shot.harmful, "Lethal mode did not pick a lethal shot.")
	gun = officer.get_gun(lethal = FALSE)
	shot = gun.ammo_type[gun.select]
	TEST_ASSERT(!shot.harmful, "Less-lethal mode picked a lethal shot.")
	TEST_ASSERT_NOTNULL(officer.get_baton(), "The officer could not ready its baton.")

	var/mob/living/carbon/human/suspect = amas_test_person(locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Suspect Test")
	allocated += suspect
	TEST_ASSERT_NULL(officer.find_suspect(), "The officer went after someone with no charges.")
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.stars = 1
	TEST_ASSERT_NULL(officer.find_suspect(), "The officer went to arrest someone on one star.")
	entry.stars = 2
	TEST_ASSERT_EQUAL(officer.find_suspect(), suspect, "The officer did not go after a two-star suspect in plain sight.")
	TEST_ASSERT(!officer.lethal_against(suspect), "The officer would use lethal force at two stars.")
	entry.stars = AMAS_STARS_LETHAL
	TEST_ASSERT(officer.lethal_against(suspect), "The officer would not use lethal force at four stars.")
	TEST_ASSERT(!officer.kill_on_sight(suspect), "Four stars counted as shoot on sight.")
	entry.stars = AMAS_STARS_LOCK_ON
	TEST_ASSERT(officer.kill_on_sight(suspect), "Six stars did not count as shoot on sight.")

	// Someone down on the floor can be cuffed
	TEST_ASSERT(!amas_is_subdued(suspect), "A suspect on their feet counted as subdued.")
	suspect.Paralyze(10 SECONDS)
	TEST_ASSERT(amas_is_subdued(suspect), "A paralyzed suspect did not count as subdued.")
	var/obj/item/restraints/handcuffs/cuffs = officer.get_restraints()
	TEST_ASSERT_NOTNULL(cuffs, "The officer had nothing to cuff with.")
	TEST_ASSERT(cuffs in officer_body.held_items, "The officer's cuffs were not in hand.")
	amas_test_reset_wanted()

/// An emagged unit serves whoever emagged it with its emag weapons, then crashes, loses them and goes back to work
/datum/unit_test/amas_emagged_unit

/datum/unit_test/amas_emagged_unit/Run()
	amas_test_reset_wanted()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/security/unit)
	allocated += unit
	unit.model.transform_to(/obj/item/robot_model/security, forced = TRUE, transform = FALSE)
	var/datum/amas_brain/security/unit/brain = SSamas.units[unit]
	TEST_ASSERT(istype(brain), "The security unit was not registered with its brain.")
	STOP_PROCESSING(SSprocessing, brain)
	var/mob/living/carbon/human/hacker = amas_test_person(locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Hacker Test")
	allocated += hacker

	unit.SetEmagged(TRUE)
	brain.serve_emagger(hacker)
	TEST_ASSERT_EQUAL(brain.emag_master_ref?.resolve(), hacker, "The emagged unit did not take the emagger as its master.")
	brain.check_emag()
	TEST_ASSERT(istype(brain.current_task, /datum/amas_task/serve_master), "The emagged unit did not start serving its master.")
	var/obj/item/weapon = brain.get_emag_weapon()
	TEST_ASSERT(istype(weapon, /obj/item/gun/energy/laser/cyborg), "The emagged unit did not reach for its emag laser, got [weapon || "nothing"].")

	brain.emag_until = world.time - 1
	brain.check_emag()
	TEST_ASSERT_NULL(brain.emag_master_ref, "The unit kept serving after its time ran out.")
	TEST_ASSERT(!unit.emagged, "The unit kept its hacked software after crashing.")
	TEST_ASSERT_NULL(locate(/obj/item/gun/energy/laser/cyborg) in unit.model.modules, "The unit kept its emag laser after crashing.")
	amas_test_reset_wanted()

/// Booking: contraband, even hidden in a bag, goes to evidence; everything else to a brig locker that unlocks on release
/datum/unit_test/amas_brig_booking

/datum/unit_test/amas_brig_booking/Run()
	amas_test_reset_wanted()
	var/turf/cell = run_loc_floor_bottom_left
	var/obj/structure/closet/secure_closet/evidence/evidence = allocate(/obj/structure/closet/secure_closet/evidence, locate(cell.x + 3, cell.y, cell.z))
	var/obj/structure/closet/secure_closet/brig/locker = allocate(/obj/structure/closet/secure_closet/brig, locate(cell.x + 2, cell.y, cell.z))
	QDEL_LIST(locker.contents) // Brig lockers come with a prisoner outfit
	var/mob/living/carbon/human/prisoner = amas_test_person(cell, "Prisoner Test")
	allocated += prisoner
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(prisoner)
	entry.stars = 2
	var/obj/item/clothing/under/color/grey/jumpsuit = new(prisoner)
	prisoner.equip_to_slot_or_del(jumpsuit, ITEM_SLOT_ICLOTHING)
	var/obj/item/storage/backpack/bag = new(prisoner)
	prisoner.equip_to_slot_or_del(bag, ITEM_SLOT_BACK)
	var/obj/item/knife/kitchen/knife = new(bag)
	var/obj/item/book/novel = new(bag)
	var/obj/item/gun/energy/disabler/gun = new(prisoner)
	prisoner.put_in_hands(gun)

	var/booked = amas_book_prisoner(prisoner, null, cell, entry)
	TEST_ASSERT_NOTNULL(booked, "Booking took nothing.")
	TEST_ASSERT_EQUAL(gun.loc, evidence, "The prisoner's gun did not go to evidence.")
	TEST_ASSERT_EQUAL(knife.loc, evidence, "A knife hidden in a bag did not go to evidence.")
	TEST_ASSERT_EQUAL(bag.loc, locker, "The prisoner's bag did not go to the brig locker.")
	TEST_ASSERT_EQUAL(novel.loc, bag, "Harmless things left the prisoner's bag.")
	TEST_ASSERT_EQUAL(prisoner.w_uniform, jumpsuit, "The prisoner lost their jumpsuit.")
	TEST_ASSERT(locker.locked, "The brig locker was left unlocked.")
	TEST_ASSERT_EQUAL(entry.belongings_locker_ref?.resolve(), locker, "The wanted entry does not know where the belongings went.")

	entry.release_belongings()
	TEST_ASSERT(!locker.locked, "The brig locker stayed locked after release.")
	amas_test_reset_wanted()

/// A security unit that gets shot at goes after the shooter, rather than taking the stars and standing there
/datum/unit_test/amas_secborg_shot_back

/datum/unit_test/amas_secborg_shot_back/Run()
	amas_test_reset_wanted()
	var/obj/machinery/cyborg_factory/factory = allocate(/obj/machinery/cyborg_factory, run_loc_floor_bottom_left)
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(/mob/living/silicon/robot, /datum/amas_brain/security/unit)
	allocated += unit
	unit.model.transform_to(/obj/item/robot_model/security, forced = TRUE, transform = FALSE)
	var/datum/amas_brain/security/unit/brain = SSamas.units[unit]
	STOP_PROCESSING(SSprocessing, brain)
	unit.forceMove(locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/mob/living/carbon/human/shooter = amas_test_person(locate(run_loc_floor_bottom_left.x + 4, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Shooter Test")
	allocated += shooter

	for(var/shot in 1 to 3)
		brain.handle_attack(shooter, ATTACKER_DAMAGING_ATTACK)
	TEST_ASSERT(brain.is_hostile_to(shooter), "Three shots did not turn the security unit hostile.")
	TEST_ASSERT(SSamas.stars_on(shooter) >= 3, "Shooting a security unit did not bring three stars.")
	brain.check_danger()
	var/datum/amas_task/arrest/arrest = brain.current_task
	TEST_ASSERT(istype(arrest), "The security unit did not go after the person who shot it, it was [brain.current_task ? brain.current_task.describe() : "idle"].")
	TEST_ASSERT_EQUAL(arrest.get_suspect(), shooter, "The security unit went after someone other than the shooter.")
	TEST_ASSERT(arrest.still_needed(), "The security unit dropped the arrest straight away.")
	amas_test_reset_wanted()

/// Security goes after wildlife that is attacking the crew, and leaves pets and idle creatures alone
/datum/unit_test/amas_security_wildlife

/datum/unit_test/amas_security_wildlife/Run()
	amas_test_reset_wanted()
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, run_loc_floor_bottom_left, null, job)
	STOP_PROCESSING(SSprocessing, officer)

	var/turf/near = locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent, get_step(near, NORTH))
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, near)
	carp.ai_controller?.clear_blackboard_key(BB_CURRENT_TARGET)
	TEST_ASSERT(!amas_is_dangerous_wildlife(carp), "A carp minding its own business counted as dangerous.")
	officer.check_wildlife()
	TEST_ASSERT(!istype(officer.current_task, /datum/amas_task/cull_wildlife), "The officer went after a harmless carp.")

	carp.ai_controller.set_blackboard_key(BB_CURRENT_TARGET, victim)
	TEST_ASSERT(amas_is_dangerous_wildlife(carp), "A carp going for a crewman did not count as dangerous.")
	officer.check_wildlife()
	TEST_ASSERT(istype(officer.current_task, /datum/amas_task/cull_wildlife), "The officer ignored a carp attacking the crew.")
	TEST_ASSERT_EQUAL(officer.current_task.target, carp, "The officer went after the wrong thing.")

	var/mob/living/basic/pet/dog/corgi/pet = allocate(/mob/living/basic/pet/dog/corgi, get_step(near, SOUTH))
	pet.ai_controller?.set_blackboard_key(BB_CURRENT_TARGET, victim)
	TEST_ASSERT(!amas_is_dangerous_wildlife(pet), "A pet counted as dangerous wildlife.")

	carp.death()
	TEST_ASSERT(!officer.current_task.still_needed(), "The officer kept after a dead carp.")

/// An officer the warden let into the armory is at work there, though officers carry no armory access (Aeri)
/datum/unit_test/amas_officer_in_armory

/datum/unit_test/amas_officer_in_armory/Run()
	var/area/armory = GLOB.areas_by_type[/area/station/security/armory]
	if(isnull(armory))
		return
	var/turf/open/inside
	for(var/turf/open/spot in armory.get_turfs_from_all_zlevels())
		if(amas_free_standing_spot(spot))
			inside = spot
			break
	if(isnull(inside))
		return
	var/list/old_public = SSamas.public_areas
	var/old_entries = SSamas.area_entry_cache[armory]
	SSamas.public_areas = list()
	var/obj/machinery/door/airlock/vault_door = allocate(/obj/machinery/door/airlock, run_loc_floor_bottom_left)
	vault_door.req_access = list(ACCESS_ARMORY)
	SSamas.area_entry_cache[armory] = list(WEAKREF(vault_door))

	var/mob/living/carbon/human/person = amas_test_person(inside, "Armory Test")
	allocated += person
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced, inside)
	SSid_access.apply_trim_to_card(card, /datum/id_trim/job/assistant)
	TEST_ASSERT(person.put_in_hands(card), "The test could not hand over an ID.")
	TEST_ASSERT(amas_is_trespassing(person), "An assistant in the armory was not trespassing.")
	SSid_access.apply_trim_to_card(card, /datum/id_trim/job/security_officer)
	TEST_ASSERT(!(ACCESS_ARMORY in card.GetAccess()), "The test officer's ID opens the armory, so it proves nothing.")
	TEST_ASSERT(!amas_is_trespassing(person), "A security officer in the armory counted as trespassing.")

	SSamas.public_areas = old_public
	SSamas.area_entry_cache[armory] = old_entries

/// Meteors and the engine blowing are accidents: no officers go to them, but a grenade still gets an answer (Aeri)
/datum/unit_test/amas_accidental_explosions

/datum/unit_test/amas_accidental_explosions/Run()
	var/turf/floor = run_loc_floor_bottom_left
	TEST_ASSERT(amas_explosion_is_accident(floor, /obj/effect/meteor/medium), "A meteor hit counted as a crime.")
	TEST_ASSERT(amas_explosion_is_accident(floor, /obj/effect/meteor/dust), "Space dust counted as a crime.")
	TEST_ASSERT(amas_explosion_is_accident(floor, /obj/machinery/power/supermatter_crystal), "The supermatter blowing counted as a crime.")
	var/obj/item/grenade/frag/grenade = allocate(/obj/item/grenade/frag, floor)
	TEST_ASSERT(!amas_explosion_is_accident(floor, grenade), "A grenade counted as an accident.")
	TEST_ASSERT(!amas_explosion_is_accident(floor, null), "An explosion with no known cause counted as an accident.")
