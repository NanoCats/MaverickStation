/// Leadership's Boss Rush 145 notes on how security and medical treat someone who is already out of the fight
/datum/unit_test/amas_br145
	abstract_type = /datum/unit_test/amas_br145

/datum/unit_test/amas_br145/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// A medic leaves a dead attacker who is still loose, and revives them once they are cuffed
/datum/unit_test/amas_br145/no_revive_loose_attacker

/datum/unit_test/amas_br145/no_revive_loose_attacker/Run()
	var/datum/amas_brain/paramedic/medic = amas_test_responder(tile(0, 0), /datum/job/paramedic, /datum/amas_brain/paramedic)
	allocated += medic.body
	medic.paused = TRUE
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent, tile(2, 0))
	medic.hostile_until[WEAKREF(attacker)] = world.time + 5 MINUTES
	attacker.death()
	TEST_ASSERT(!(attacker in medic.medical_candidates(list(attacker), TRUE)), "A medic would revive a dead attacker who is still loose.")
	attacker.set_handcuffed(new /obj/item/restraints/handcuffs(attacker))
	TEST_ASSERT(attacker in medic.medical_candidates(list(attacker), TRUE), "A medic would not revive a dead attacker security has cuffed.")

/// An officer cleared to kill stops shooting someone who is down hard, in stasis or cuffed
/datum/unit_test/amas_br145/no_shooting_the_downed

/datum/unit_test/amas_br145/no_shooting_the_downed/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	officer.lethal_force = TRUE
	var/mob/living/carbon/human/wizard = allocate(/mob/living/carbon/human/consistent, tile(3, 0))
	TEST_ASSERT(officer.kill_on_sight(wizard), "An officer cleared to kill would not shoot a target on its feet.")
	ADD_TRAIT(wizard, TRAIT_STASIS, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!officer.kill_on_sight(wizard), "An officer would shoot a target held in stasis.")
	REMOVE_TRAIT(wizard, TRAIT_STASIS, TRAIT_SOURCE_UNIT_TESTS)
	wizard.death()
	TEST_ASSERT(!officer.kill_on_sight(wizard), "An officer would keep shooting a dead target.")

/// A cuffed prisoner on a bed is left to be treated while hurt, and taken off it once fit to move
/datum/unit_test/amas_br145/prisoner_off_the_bed

/datum/unit_test/amas_br145/prisoner_off_the_bed/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/obj/structure/bed/bed = allocate(/obj/structure/bed, tile(1, 0))
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	prisoner.set_handcuffed(new /obj/item/restraints/handcuffs(prisoner))
	bed.buckle_mob(prisoner, force = TRUE)
	TEST_ASSERT_EQUAL(prisoner.buckled, bed, "The test could not strap the prisoner to the bed.")
	var/datum/amas_task/arrest/arrest = new(officer)
	arrest.set_suspect(prisoner)
	officer.give_task(arrest)
	prisoner.set_stat(SOFT_CRIT)
	TEST_ASSERT(!arrest.free_from_bed(officer.body, prisoner), "An officer moved a prisoner off a bed while they were in crit.")
	TEST_ASSERT_EQUAL(prisoner.buckled, bed, "An officer took a prisoner in crit off their bed.")
	TEST_ASSERT(officer.skip_until[REF(prisoner)] > world.time, "An officer did not leave a prisoner in crit alone for a while.")
	prisoner.set_stat(STABLE)
	var/datum/amas_task/arrest/again = new(officer)
	again.set_suspect(prisoner)
	officer.give_task(again)
	TEST_ASSERT(again.free_from_bed(officer.body, prisoner), "An officer did not take a fit prisoner off the bed.")
	TEST_ASSERT_NULL(prisoner.buckled, "A fit prisoner was left strapped to the bed.")
	officer.end_task()

/// A squad whose target is done moves on to another locked-on target, and the station hears ALL CLEAR only once nothing is left
/datum/unit_test/amas_br145/no_early_all_clear

/datum/unit_test/amas_br145/no_early_all_clear/Run()
	var/mob/living/carbon/human/consistent/first = allocate(/mob/living/carbon/human/consistent, tile(2, 2))
	var/mob/living/carbon/human/consistent/second = allocate(/mob/living/carbon/human/consistent, tile(3, 2))
	first.fully_replace_character_name(first.real_name, "Mechiver One")
	second.fully_replace_character_name(second.real_name, "Mechiver Two")
	var/datum/amas_wanted/first_entry = SSamas.get_or_make_wanted(first)
	var/datum/amas_wanted/second_entry = SSamas.get_or_make_wanted(second)
	TEST_ASSERT(first_entry != second_entry, "The test's two targets shared one wanted entry.")
	first_entry.locked_on = TRUE
	second_entry.locked_on = TRUE
	var/mob/living/carbon/human/member = SSamas.make_team_member(tile(0, 0), first_entry, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_ASSAULT)
	allocated += member
	var/datum/amas_brain/security/enforcer/squad = SSamas.brain_of(member)
	squad.paused = TRUE
	SSamas.all_clear_until = 0
	first.death()
	first_entry.clear("[first_entry.name] is dead")
	TEST_ASSERT(!squad.leaving, "The squad went home with another target still locked on.")
	TEST_ASSERT_EQUAL(squad.get_target_entry(), second_entry, "The squad did not move on to the other target.")
	TEST_ASSERT(SSamas.all_clear_until <= world.time, "The station heard ALL CLEAR with another target still loose.")
	second.death()
	second_entry.clear("[second_entry.name] is dead")
	TEST_ASSERT(squad.leaving, "The squad stayed after every target was done.")
	TEST_ASSERT(SSamas.all_clear_until > world.time, "The station did not hear ALL CLEAR once every target was done.")
	SSamas.all_clear_until = 0
	SSamas.update_banner()

/// A squad stays on while the Fleshmind is still on the station, and goes once it is gone
/datum/unit_test/amas_br145/stays_for_fleshmind

/datum/unit_test/amas_br145/stays_for_fleshmind/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent, tile(2, 2))
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(target)
	entry.locked_on = TRUE
	var/mob/living/carbon/human/member = SSamas.make_team_member(tile(0, 0), entry, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_ASSAULT)
	allocated += member
	var/datum/amas_brain/security/enforcer/squad = SSamas.brain_of(member)
	squad.paused = TRUE
	SSamas.all_clear_until = 0
	var/weeds_before = SSamas.active_wireweed
	SSamas.active_wireweed = weeds_before + 1
	target.death()
	entry.clear("[entry.name] is dead")
	squad.process(1)
	TEST_ASSERT(!squad.leaving, "The squad went home with the Fleshmind still on the station.")
	TEST_ASSERT(SSamas.all_clear_until <= world.time, "The station heard ALL CLEAR with the Fleshmind still on the station.")
	SSamas.active_wireweed = weeds_before
	squad.process(1)
	TEST_ASSERT(squad.leaving, "The squad stayed after the Fleshmind was gone.")

/// Shut in behind an airlock with no power, an officer with a crowbar pries it open
/datum/unit_test/amas_br145/pries_unpowered_door

/datum/unit_test/amas_br145/pries_unpowered_door/Run()
	var/mob/living/carbon/human/member = SSamas.make_team_member(tile(0, 0), null, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_ASSAULT)
	allocated += member
	var/datum/amas_brain/security/enforcer/squad = SSamas.brain_of(member)
	squad.paused = TRUE
	amas_give_breach_kit(member, 0)
	TEST_ASSERT_NOTNULL(amas_crowbar(member), "The team member got no crowbar.")
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(1, 0))
	door.set_machine_stat(door.machine_stat | NOPOWER)
	TEST_ASSERT(!door.hasPower(), "The test could not cut the airlock's power.")
	TEST_ASSERT(squad.get_out_own_way(list(door)), "The officer did nothing about a door with no power.")
	sleep(2 SECONDS)
	TEST_ASSERT(!door.density, "The officer did not pry open a door with no power.")

/// A tactical team member shut in behind a bolted door blows it with a breaching charge; a station officer has none to use
/datum/unit_test/amas_br145/breaches_bolted_door

/datum/unit_test/amas_br145/breaches_bolted_door/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 2), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/obj/machinery/door/airlock/station_door = allocate(/obj/machinery/door/airlock, tile(1, 2))
	station_door.bolt()
	TEST_ASSERT(!officer.get_out_own_way(list(station_door)), "A station officer tried to breach a bolted door with no charge.")

	var/mob/living/carbon/human/member = SSamas.make_team_member(tile(0, 0), null, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_ASSAULT)
	allocated += member
	var/datum/amas_brain/security/enforcer/squad = SSamas.brain_of(member)
	squad.paused = TRUE
	amas_give_breach_kit(member, 1)
	var/obj/item/grenade/c4/amas_breach/charge = locate() in member.get_all_contents()
	TEST_ASSERT_NOTNULL(charge, "The team member got no breaching charge.")
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, tile(1, 0))
	door.bolt()
	TEST_ASSERT(squad.get_out_own_way(list(door)), "The team member did nothing about a bolted door.")
	sleep(4 SECONDS)
	TEST_ASSERT(QDELETED(charge) || charge.target == door, "The team member did not set the charge on the door.")
	sleep(6 SECONDS)
	TEST_ASSERT(QDELETED(door) || !door.density, "The breaching charge did not open the door.")

/// Someone walking about peacefully in a looted syndicate suit is booked for carrying it, not called in as a NUKIE
/datum/unit_test/amas_br145/looted_syndicate_suit

/datum/unit_test/amas_br145/looted_syndicate_suit/Run()
	var/mob/living/carbon/human/consistent/looter = allocate(/mob/living/carbon/human/consistent, tile(3, 0))
	var/obj/item/mod/control/pre_equipped/nuclear/modsuit = allocate(/obj/item/mod/control/pre_equipped/nuclear)
	looter.equip_to_slot_if_possible(modsuit, ITEM_SLOT_BACK)
	var/obj/item/chestplate = modsuit.get_part_from_slot(ITEM_SLOT_OCLOTHING)
	TEST_ASSERT(modsuit.deploy(null, chestplate, instant = TRUE), "The test could not put the MODsuit's chestplate on.")
	var/datum/amas_threat/nukie = amas_threat_on(looter)
	TEST_ASSERT(istype(nukie, /datum/amas_threat/nuclear_operative), "The looted suit did not show.")
	TEST_ASSERT(!amas_threat_backed_up(looter, null), "Nothing but the suit backed up a nukie sighting.")

	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	STOP_PROCESSING(SSprocessing, officer)
	SSamas.threat_noticing["[REF(looter)]|[nukie.name]"] = world.time
	TEST_ASSERT(SSamas.threat_seen(looter, nukie), "An officer ignored someone in a syndicate suit.")
	var/datum/amas_wanted/entry = SSamas.find_wanted(looter)
	TEST_ASSERT_NOTNULL(entry, "Someone in looted syndicate gear was not booked at all.")
	TEST_ASSERT_EQUAL(entry.stars, AMAS_THREAT_GEAR_ONLY_STARS, "Looted gear alone got [entry.stars] stars.")
	looter.put_in_hands(allocate(/obj/item/gun/ballistic/automatic/pistol))
	TEST_ASSERT(!amas_threat_backed_up(looter, null), "A gun alone made a looter with no antagonist role read as a real operative.")
	looter.mind_initialize()
	looter.mind.add_antag_datum(/datum/antagonist/custom)
	TEST_ASSERT(amas_threat_backed_up(looter, null), "An antagonist in a syndicate suit read as a looter.")
	amas_test_reset_wanted()
	SSamas.threat_callouts.Cut()
	SSamas.threat_noticing.Cut()
	SSamas.threat_noticing_checked.Cut()

/// A death warrant cites what the suspect did, worst charge first
/datum/unit_test/amas_br145/warrant_grounds

/datum/unit_test/amas_br145/warrant_grounds/Run()
	var/datum/amas_wanted/entry = new("Warrant Test", null)
	TEST_ASSERT_EQUAL(amas_charge_crime("00:41:02 Destroying a security unit (Hartley Joghs)"), "Destroying a security unit", "The charge sheet line was not read right.")
	entry.charges = list(
		"00:40:01 Assault on an officer (Zane Batten)",
		"00:41:02 Destroying a security unit (Hartley Joghs)",
		"00:41:03 Destroying a security unit (Zane Batten)",
	)
	TEST_ASSERT_EQUAL(amas_warrant_grounds(entry), "Repeated destruction of security units, plus 1 other charge", "The warrant cited the wrong grounds.")
	entry.charges = list("00:40:01 Assault (AMAS ENG-289)")
	TEST_ASSERT_EQUAL(amas_warrant_grounds(entry), "Assault", "A single charge was not cited as it is.")
	qdel(entry)

/// A medic's beam stays off when it would cross another medbeam, since crossing beams blow up
/datum/unit_test/amas_br145/medbeam_crossing

/datum/unit_test/amas_br145/medbeam_crossing/Run()
	var/mob/living/carbon/human/consistent/healer = allocate(/mob/living/carbon/human/consistent, tile(0, 1))
	var/mob/living/carbon/human/consistent/patient = allocate(/mob/living/carbon/human/consistent, tile(4, 1))
	var/obj/item/gun/medbeam/beam = allocate(/obj/item/gun/medbeam)
	healer.put_in_hands(beam)
	beam.process_fire(patient, healer)
	TEST_ASSERT_NOTNULL(beam.current_beam, "The test could not put a medbeam up.")
	TEST_ASSERT(amas_medbeam_would_cross(tile(2, 0), tile(2, 2), null), "A beam across another medbeam was not seen as a crossing.")
	TEST_ASSERT(!amas_medbeam_would_cross(tile(0, 3), tile(4, 3), null), "A beam clear of the other medbeam was seen as a crossing.")
	TEST_ASSERT(!amas_medbeam_would_cross(healer, patient, beam), "A medbeam counted as crossing itself.")
	beam.LoseTarget()

/// The ERT commander leads with a Desert Eagle and a telescopic riot shield, and reloads from its own magazines
/datum/unit_test/amas_br145/ert_commander_loadout

/datum/unit_test/amas_br145/ert_commander_loadout/Run()
	var/mob/living/carbon/human/member = SSamas.make_team_member(tile(0, 0), null, /datum/amas_brain/security/enforcer, AMAS_WAVE_ERT_LEAD)
	allocated += member
	var/datum/amas_brain/security/enforcer/commander = SSamas.brain_of(member)
	commander.paused = TRUE
	var/obj/item/gun/ballistic/automatic/pistol/deagle/deagle = commander.get_gun(TRUE)
	TEST_ASSERT(istype(deagle), "The ERT commander drew [deagle || "nothing"] instead of the Desert Eagle.")
	TEST_ASSERT_EQUAL(member.get_active_held_item(), deagle, "The Desert Eagle was not in the active hand.")
	var/obj/item/shield/riot/tele/shield = member.get_inactive_held_item()
	TEST_ASSERT(istype(shield), "The ERT commander did not raise the riot shield beside the pistol.")
	TEST_ASSERT(HAS_TRAIT(shield, TRAIT_TRANSFORM_ACTIVE), "The riot shield was not opened out.")
	deagle.magazine.stored_ammo.Cut()
	QDEL_NULL(deagle.chambered)
	TEST_ASSERT(commander.reload(deagle), "The ERT commander did not reload the Desert Eagle from its kit.")
	TEST_ASSERT(deagle.can_shoot(), "The reloaded Desert Eagle could not fire.")

/// MaxTac guns carry mindshield firing pins and their carrier has a mindshield, so a thief cannot fire them
/datum/unit_test/amas_br145/advanced_tier_pins

/datum/unit_test/amas_br145/advanced_tier_pins/Run()
	var/mob/living/carbon/human/enforcer = SSamas.make_team_member(tile(0, 0), null, /datum/amas_brain/security/enforcer, AMAS_MAXTAC_ASSAULT)
	allocated += enforcer
	var/datum/amas_brain/security/enforcer/brain = SSamas.brain_of(enforcer)
	brain.paused = TRUE
	TEST_ASSERT(HAS_TRAIT(enforcer, TRAIT_MINDSHIELD), "A MaxTac enforcer came without a mindshield.")
	var/obj/item/gun/stolen
	for(var/obj/item/gun/gun in enforcer.get_all_contents())
		if(gun.pinless || isnull(gun.pin))
			continue
		stolen = gun
		TEST_ASSERT(istype(gun.pin, /obj/item/firing_pin/implant/mindshield), "MaxTac's [gun] has [gun.pin] rather than a mindshield pin.")
	TEST_ASSERT(stolen, "The MaxTac enforcer had no guns to check.")
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent, tile(2, 0))
	TEST_ASSERT(!stolen.pin.pin_auth(thief), "A MaxTac gun let someone without a mindshield fire it.")

/// An officer with a gun that can fire uses it on someone up close, not a flashlight; one without says why it swings
/datum/unit_test/amas_br145/gun_over_flashlight

/datum/unit_test/amas_br145/gun_over_flashlight/Run()
	var/datum/amas_brain/security/officer = amas_test_responder(tile(0, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/carbon/human/consistent/attacker = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	var/obj/item/flashlight/seclite/light = allocate(/obj/item/flashlight/seclite)
	officer.body.put_in_hands(light)
	for(var/obj/item/gun/carried in officer.body.get_all_contents())
		qdel(carried)
	officer.fight_back_at(attacker)
	TEST_ASSERT_EQUAL(officer.last_melee_reason, "no gun to hand", "An officer with no gun did not say why it fought up close.")
	var/obj/item/gun/energy/disabler/disabler = allocate(/obj/item/gun/energy/disabler)
	officer.body.equip_to_appropriate_slot(disabler)
	officer.fight_back_at(attacker)
	TEST_ASSERT(isgun(officer.body.get_active_held_item()), "An officer with a loaded gun fought up close with [officer.body.get_active_held_item() || "nothing"].")
	TEST_ASSERT_NULL(officer.last_melee_reason, "An officer with a loaded gun still noted a reason to swing.")

/// A janitor drags a dead spider to the disposal bin and puts it in (Aeri, Dec 31)
/datum/unit_test/amas_br145/janitor_bins_dead_spider

/datum/unit_test/amas_br145/janitor_bins_dead_spider/Run()
	var/datum/amas_brain/janitor/janitor = amas_test_responder(tile(0, 0), /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	var/mob/living/basic/spider/giant/spider = allocate(/mob/living/basic/spider/giant, tile(1, 0))
	spider.death()
	TEST_ASSERT(amas_is_binnable_carcass(spider), "A dead giant spider was not counted as a carcass to bin.")
	var/obj/machinery/disposal/bin/bin = allocate(/obj/machinery/disposal/bin, tile(4, 0))
	bin.set_machine_stat(NONE)
	var/datum/amas_task/bin_carcass/task = new(janitor)
	task.target = spider
	janitor.give_task(task)
	task.do_job(janitor.body)
	TEST_ASSERT_EQUAL(janitor.body.pulling, spider, "The janitor did not take hold of the dead spider.")
	TEST_ASSERT_EQUAL(task.target, bin, "The janitor did not set off for the disposal bin.")
	janitor.body.forceMove(tile(3, 0))
	spider.forceMove(tile(2, 0))
	janitor.body.start_pulling(spider)
	task.do_job(janitor.body)
	sleep(3 SECONDS)
	TEST_ASSERT_EQUAL(spider.loc, bin, "The janitor did not put the dead spider in the disposal bin.")
	janitor.end_task()

/// A rat nest goes to the janitors, who break it up (Aeri, Dec 31)
/datum/unit_test/amas_br145/janitor_breaks_rat_nest

/datum/unit_test/amas_br145/janitor_breaks_rat_nest/Run()
	var/obj/structure/mob_spawner/rats/nest = allocate(/obj/structure/mob_spawner/rats, tile(1, 0))
	nest.spawned_mobs = nest.max_mobs // Nothing comes out during the test
	var/datum/amas_brain/janitor/janitor = amas_test_responder(tile(0, 0), /datum/job/janitor, /datum/amas_brain/janitor)
	allocated += janitor.body
	janitor.paused = TRUE
	TEST_ASSERT(SSamas.report_nest(janitor, nest), "A rat nest was not reported.")
	var/datum/amas_task/clear_rat_nest/task = new(janitor)
	TEST_ASSERT(nest in task.get_candidates(), "A janitor did not know of the reported rat nest.")
	task.target = nest
	janitor.give_task(task)
	for(var/i in 1 to 6)
		janitor.body.next_move = 0
		task.do_job(janitor.body)
		if(QDELETED(nest))
			break
	TEST_ASSERT(QDELETED(nest), "The janitor did not break up the rat nest.")
	janitor.end_task()
	SSamas.reported_nests.Cut()

/// A stolen ID with weapons access passes a glance, but not a while in front of an officer (Aeri, Dec 31)
/datum/unit_test/amas_br145/stolen_id_permit

/datum/unit_test/amas_br145/stolen_id_permit/Run()
	var/mob/living/carbon/human/consistent/thief = allocate(/mob/living/carbon/human/consistent, tile(2, 0))
	thief.fully_replace_character_name(thief.real_name, "Permit Thief")
	if(thief.wear_id)
		qdel(thief.wear_id)
	if(isnull(thief.w_uniform))
		thief.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING)
	var/obj/item/card/id/advanced/card = allocate(/obj/item/card/id/advanced)
	card.registered_name = "Real Owner"
	card.access = list(ACCESS_WEAPONS)
	thief.equip_to_slot_if_possible(card, ITEM_SLOT_ID)
	TEST_ASSERT_EQUAL(thief.wear_id, card, "The test could not put the card on.")
	TEST_ASSERT(amas_has_weapons_permit(thief), "A stolen card did not pass a first glance.")
	SSamas.note_id_doubt(thief)
	SSamas.id_doubts[REF(thief)] = world.time - AMAS_STOLEN_ID_NOTICE_TIME
	TEST_ASSERT(!amas_has_weapons_permit(thief), "A stolen card still passed after a while in front of an officer.")
	card.registered_name = "Permit Thief"
	TEST_ASSERT(amas_has_weapons_permit(thief), "A card with the wearer's own name stopped counting as a permit.")
	SSamas.id_doubts.Cut()
