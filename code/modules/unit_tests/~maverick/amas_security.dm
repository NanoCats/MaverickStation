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
	TEST_ASSERT_EQUAL(GLOB.amas.job_brains[/datum/job/security_officer], /datum/amas_brain/security, "Security officers do not get the security brain.")
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, run_loc_floor_bottom_left, null, job)
	STOP_PROCESSING(SSprocessing, officer)
	TEST_ASSERT_NOTNULL(locate(/obj/item/melee/baton/security) in officer_body.get_all_contents(), "The officer automaton has no baton.")
	TEST_ASSERT_NOTNULL(locate(/obj/item/gun/energy/e_gun/advtaser) in officer_body.get_all_contents(), "The officer automaton has no taser.")
	TEST_ASSERT_NULL(locate(/obj/item/security_voucher) in officer_body.get_all_contents(), "The officer automaton never spent its vouchers.")
	TEST_ASSERT(istype(officer_body.belt, /obj/item/storage/belt/security), "The officer automaton wears no security belt.")
	var/obj/item/modular_computer/pda/pda = officer_body.wear_id
	TEST_ASSERT(istype(pda) && pda.stored_id, "The officer automaton's ID is not in a PDA in its ID slot.")
	var/obj/item/gun/ballistic/pistol = officer.own_sidearm()
	TEST_ASSERT(istype(pistol, AMAS_OFFICER_SIDEARM), "The officer automaton has no service pistol.")
	var/spare_mags = 0
	for(var/obj/item/ammo_box/magazine/mag in officer_body.get_all_contents())
		if(mag.loc != pistol && istype(mag, AMAS_OFFICER_SIDEARM_MAGAZINE))
			spare_mags++
	TEST_ASSERT_EQUAL(spare_mags, AMAS_OFFICER_SPARE_MAGAZINES, "The officer automaton has the wrong number of spare magazines.")
	TEST_ASSERT_NOTNULL(locate(AMAS_OFFICER_AMMO_BOX) in officer_body.get_all_contents(), "The officer automaton has no box of rounds.")

	TEST_ASSERT_EQUAL(officer.get_gun(lethal = TRUE), pistol, "Lethal force did not draw the service pistol.")
	var/obj/item/gun/energy/gun = officer.get_gun(lethal = FALSE)
	TEST_ASSERT(istype(gun), "Less-lethal force did not draw the taser.")
	var/obj/item/ammo_casing/energy/shot = gun.ammo_type[gun.select]
	TEST_ASSERT(!shot.harmful, "Less-lethal mode picked a lethal shot.")
	TEST_ASSERT(!(pistol in officer_body.held_items), "The pistol stayed in hand for less-lethal force.")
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

/// Security goes after wildlife that is attacking the crew, and leaves pets and harmless critters alone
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
	// Snapshot 74: a carp loose aboard is a danger even between bites (Aeri). A harmless critter still is not.
	var/mob/living/basic/butterfly/butterfly = allocate(/mob/living/basic/butterfly, get_step(near, EAST))
	TEST_ASSERT(!amas_is_dangerous_wildlife(butterfly, loose_counts = TRUE), "A butterfly counted as dangerous.")
	qdel(carp)
	officer.check_wildlife()
	TEST_ASSERT(!istype(officer.current_task, /datum/amas_task/cull_wildlife), "The officer went after a harmless butterfly.")
	carp = allocate(/mob/living/basic/carp, near)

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
	TEST_ASSERT(!amas_security_blast(grenade, 0, 1), "The small secondary fuel tank blast called Security.")
	TEST_ASSERT(!amas_security_blast(grenade, 0, 0), "The air tank burst called Security.")
	TEST_ASSERT(amas_security_blast(grenade, 1, 2), "A destructive grenade blast was ignored.")
	TEST_ASSERT(!amas_explosion_is_accident(floor, grenade), "A grenade counted as an accident.")
	TEST_ASSERT(!amas_explosion_is_accident(floor, null), "An explosion with no known cause counted as an accident.")

/**
 * Processing a prisoner the way a player does it. The first officer to reach a downed suspect pins them and cuffs them,
 * and the rest leave the prisoner to that officer. A prisoner is walked into the cell, never teleported. The permanent
 * brig means prison orange. A timed cell gets its timer once the officer has walked back out, so the door shuts behind them.
 */
/datum/unit_test/amas_arrest_processing
	/// Turfs the test changed, with what they were, to put back
	var/list/changed = list()

/datum/unit_test/amas_arrest_processing/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/datum/unit_test/amas_arrest_processing/proc/wall(dx, dy)
	var/turf/spot = tile(dx, dy)
	if(isnull(changed[spot]))
		changed[spot] = spot.type
	spot.ChangeTurf(/turf/closed/wall)

/datum/unit_test/amas_arrest_processing/Destroy()
	for(var/turf/spot as anything in changed)
		spot.ChangeTurf(changed[spot])
	changed = null
	return ..()

/// Runs an arrest's escort and leaving the way the brain does: walk while out of reach, work once next to the target
/datum/unit_test/amas_arrest_processing/proc/drive(datum/amas_brain/security/officer, datum/amas_task/arrest/arrest)
	var/most_tries = 0
	for(var/i in 1 to 60)
		if(officer.current_task != arrest)
			break
		most_tries = max(most_tries, arrest.cell_tries)
		if(officer.body.Adjacent(arrest.target))
			arrest.do_job(officer.body)
		else
			officer.body.Move(get_step_towards(officer.body, arrest.target), get_dir(officer.body, arrest.target))
		sleep(2) // Doors take a moment to open
	return max(most_tries, arrest.cell_tries)

/datum/unit_test/amas_arrest_processing/Run()
	amas_test_reset_wanted()
	var/datum/amas_brain/security/first = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += first.body
	var/datum/amas_brain/security/second = amas_test_responder(tile(0, 2), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += second.body
	var/mob/living/carbon/human/suspect = amas_test_person(tile(1, 0), "Processing Suspect")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	entry.add_charge("Processing test", 2, "test", suspect)

	// The first officer holds the downed suspect to cuff them, without pinning (Aeri, round 70), and the second leaves them to it
	suspect.Knockdown(30 SECONDS)
	var/datum/amas_task/arrest/arrest = new(first)
	arrest.set_suspect(suspect)
	first.give_task(arrest)
	arrest.stage = ARREST_CUFF
	TEST_ASSERT(arrest.hold_for_cuffs(first.body, suspect), "The officer could not take hold of the suspect.")
	TEST_ASSERT_EQUAL(first.body.pulling, suspect, "The officer is not holding the suspect.")
	TEST_ASSERT(first.body.grab_state < GRAB_AGGRESSIVE, "The officer pinned the suspect down instead of just holding them.")
	TEST_ASSERT_EQUAL(amas_custodian(suspect), first.body, "The held suspect does not count as the first officer's.")
	TEST_ASSERT(first.priority_of(suspect) > 0, "The officer holding the suspect lost interest in them.")
	TEST_ASSERT_EQUAL(second.priority_of(suspect), 0, "A second officer still went after a suspect a partner holds.")
	var/datum/amas_task/arrest/second_arrest = new(second)
	second_arrest.set_suspect(suspect)
	second.give_task(second_arrest)
	TEST_ASSERT(!second_arrest.still_needed(), "A second officer kept on an arrest a partner already has in hand.")
	second.finish_task()

	// The permanent brig: walked in, prison orange, held down while the cuffs come off
	var/obj/item/clothing/under/color/grey/jumpsuit = new(suspect)
	suspect.equip_to_slot_or_del(jumpsuit, ITEM_SLOT_ICLOTHING)
	var/obj/item/clothing/shoes/sneakers/black/shoes = new(suspect)
	suspect.equip_to_slot_or_del(shoes, ITEM_SLOT_FEET)
	suspect.set_handcuffed(new /obj/item/restraints/handcuffs(suspect))
	arrest.stage = ARREST_ESCORT
	arrest.cell_turf = tile(3, 4)
	arrest.cell_timer_ref = null
	arrest.target = arrest.cell_turf
	drive(first, arrest)
	TEST_ASSERT_EQUAL(get_turf(suspect), tile(3, 4), "The prisoner never got to the permanent brig spot.")
	TEST_ASSERT(arrest.cell_tries < AMAS_CELL_PLACE_TRIES, "The prisoner had to be moved into the permanent brig instead of walked in.")
	TEST_ASSERT(istype(suspect.w_uniform, /obj/item/clothing/under/rank/prisoner), "The permanent brig prisoner is not in a prison jumpsuit.")
	TEST_ASSERT(istype(suspect.shoes, /obj/item/clothing/shoes/sneakers/orange), "The permanent brig prisoner is not in prison shoes.")
	TEST_ASSERT_NOTEQUAL(jumpsuit.loc, suspect, "The prisoner kept their own jumpsuit in the permanent brig.")
	TEST_ASSERT(!suspect.handcuffed, "The prisoner was left cuffed in the brig.")
	TEST_ASSERT(suspect.IsParalyzed(), "The prisoner was not held down while the cuffs came off.")
	TEST_ASSERT(entry.jailed, "The prisoner's charges were not marked as jailed.")
	TEST_ASSERT_NULL(first.body.pulling, "The officer is still holding the prisoner after locking them up.")
	suspect.SetParalyzed(0)
	suspect.forceMove(tile(0, 4))
	amas_test_reset_wanted()

	// A timed cell: a windoor in a wall, the timer outside it
	for(var/dy in 1 to 4)
		wall(1, dy)
	wall(2, 1)
	wall(4, 1)
	var/obj/machinery/door/window/brigdoor/door = allocate(/obj/machinery/door/window/brigdoor, tile(3, 1))
	door.setDir(NORTH)
	var/obj/machinery/status_display/door_timer/timer = allocate(/obj/machinery/status_display/door_timer, tile(4, 0))
	timer.doors = list(WEAKREF(door))
	var/turf/inside = amas_cell_inside(timer)
	TEST_ASSERT_EQUAL(inside, tile(3, 2), "The cell's inside is on the wrong side of its door.")
	TEST_ASSERT_EQUAL(amas_cell_outside(timer, inside), tile(3, 1), "The cell's outside is on the wrong side of its door.")

	var/mob/living/carbon/human/convict = amas_test_person(tile(1, 0), "Processing Convict")
	allocated += convict
	var/datum/amas_wanted/convict_entry = SSamas.get_or_make_wanted(convict)
	convict_entry.add_charge("Processing test", 2, "test", convict)
	convict.set_handcuffed(new /obj/item/restraints/handcuffs(convict))
	first.body.forceMove(tile(2, 0))
	var/datum/amas_task/arrest/cell_arrest = new(first)
	cell_arrest.set_suspect(convict)
	first.give_task(cell_arrest)
	first.body.start_pulling(convict)
	cell_arrest.stage = ARREST_ESCORT
	cell_arrest.cell_turf = inside
	cell_arrest.cell_timer_ref = WEAKREF(timer)
	cell_arrest.target = inside
	var/tries = drive(first, cell_arrest)
	TEST_ASSERT_EQUAL(get_turf(convict), inside, "The prisoner never got into the cell.")
	TEST_ASSERT(tries < AMAS_CELL_PLACE_TRIES, "The prisoner or the officer had to be moved instead of walking.")
	TEST_ASSERT_NOTEQUAL(first.current_task, cell_arrest, "The officer never finished locking up the cell.")
	TEST_ASSERT_EQUAL(get_turf(first.body), tile(3, 1), "The officer did not walk back out of the cell.")
	TEST_ASSERT(!istype(convict.w_uniform, /obj/item/clothing/under/rank/prisoner), "A timed cell prisoner was put in prison orange.")
	if(!(timer.machine_stat & (NOPOWER|BROKEN)))
		TEST_ASSERT(timer.timing, "The cell timer never started.")
	convict.SetParalyzed(0)
	timer.timer_end(forced = TRUE)
	amas_test_reset_wanted()
	// A bumped windoor sleeps a few seconds before it shuts itself. Stop that, or it shuts after the door is deleted, in a later test.
	for(var/i in 1 to 30)
		if(!door.operating)
			break
		sleep(1)
	door.autoclose = FALSE

/// Local confirmation, interruption and the actual event device's defuse callback.
/datum/unit_test/amas_bomb_squad_response

/datum/unit_test/amas_bomb_squad_response/Run()
	var/turf/spot = run_loc_floor_bottom_left
	var/turf/near = get_step(spot, EAST)
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/engineering, spot)
	sleep(1)
	var/datum/amas_brain/engineering/engineer = new(unit, spot, null)
	engineer.paused = TRUE
	var/datum/amas_task/bomb_squad_response/task = new(engineer)
	var/area/old_room = SSamas.bomb_room
	var/old_until = SSamas.bomb_warning_until
	SSamas.bomb_room = get_area(spot)
	SSamas.bomb_warning_until = world.time + 1 MINUTES
	task.room = SSamas.bomb_room
	task.staging = spot
	task.target = spot
	var/obj/machinery/syndicatebomb/ezbomb/device = allocate(/obj/machinery/syndicatebomb/ezbomb, near)
	var/inactive = task.still_needed() && !task.device
	device.activate()
	var/confirmed = task.still_needed() && task.target == device
	task.do_job(unit)
	var/inspected = device.active && device.open_panel
	var/mob/living/basic/trooper/syndicate/melee/guard = allocate(/mob/living/basic/trooper/syndicate/melee, get_step(spot, NORTH))
	task.do_job(unit)
	var/paused = device.active
	qdel(guard)
	task.do_job(unit)
	var/finished = !device.active && device.wires.is_cut(WIRE_ACTIVATE) && !SSamas.bomb_room
	// The shell retains its payload reference even after successful defusal.
	QDEL_NULL(device.payload)
	SSamas.bomb_room = old_room
	SSamas.bomb_warning_until = old_until
	qdel(task)
	qdel(engineer)
	TEST_ASSERT(inactive && confirmed, "Engineering failed to distinguish an active EZ-Bomb from an idle device.")
	TEST_ASSERT(inspected && paused, "The engineer skipped inspection or kept working beside a hostile guard.")
	TEST_ASSERT(finished, "The engineering borg did not complete the event device's normal defusal.")
