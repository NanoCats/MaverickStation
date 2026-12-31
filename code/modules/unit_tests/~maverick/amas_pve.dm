/// The PVE lone operative comes suited and armed, runs on a hostile brain, and stays off the AMAS rosters
/datum/unit_test/amas_pve_lone_operative_spawns

/datum/unit_test/amas_pve_lone_operative_spawns/Run()
	var/mob/living/carbon/human/pve_lone_operative/operative = allocate(/mob/living/carbon/human/pve_lone_operative, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/lone_operative/brain = GLOB.amas_pve_brains[operative]
	TEST_ASSERT(istype(brain), "The lone operative did not get its brain.")
	brain.paused = TRUE
	TEST_ASSERT_NULL(SSamas.brain_of(operative), "The lone operative is on the AMAS rosters, so AMAS would treat it as staff.")
	var/obj/item/mod/control/suit = operative.back
	TEST_ASSERT(istype(suit) && suit.active, "The lone operative's MODsuit is not on, so AMAS would not call it in.")
	TEST_ASSERT_NOTNULL(brain.ready_gun(), "The lone operative has no gun ready.")
	var/obj/item/card/id/card = operative.get_idcard(hand_first = FALSE)
	TEST_ASSERT(card && (ACCESS_VAULT in card.access), "The lone operative's card does not open the vault.")

	// Bystanders are left alone until they get in the way. Whoever carries the disk is a target.
	var/mob/living/carbon/human/consistent/bystander = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	TEST_ASSERT(!brain.is_foe(bystander), "The lone operative counts a bystander as a foe.")
	var/obj/item/disk/nuclear/fake/disk = allocate(/obj/item/disk/nuclear/fake)
	bystander.put_in_hands(disk)
	TEST_ASSERT(brain.is_foe(bystander), "The lone operative ignores whoever carries the disk.")
	bystander.dropItemToGround(disk)
	brain.mark_foe(bystander)
	TEST_ASSERT(brain.is_foe(bystander), "The lone operative forgets someone who attacked it.")

/// The terminal arms with the disk in it and counts down, and disarming it puts the safety back on and ejects the disk
/datum/unit_test/amas_pve_self_destruct_arm_disarm

/datum/unit_test/amas_pve_self_destruct_arm_disarm/Run()
	var/level_before = SSsecurity_level.get_current_level_as_number()
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = allocate(/obj/machinery/nuclearbomb/selfdestruct, run_loc_floor_top_right)
	var/mob/living/carbon/human/consistent/armer = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/obj/item/disk/nuclear/fake/disk = allocate(/obj/item/disk/nuclear/fake)
	armer.put_in_hands(disk)
	TEST_ASSERT(amas_pve_arm_self_destruct(terminal, disk, armer), "The terminal did not arm.")
	TEST_ASSERT(terminal.timing, "The armed terminal is not counting down.")
	TEST_ASSERT(!terminal.safety, "The armed terminal still has its safety on.")
	TEST_ASSERT_EQUAL(terminal.auth, disk, "The disk did not go into the terminal.")
	TEST_ASSERT(terminal.timer_set >= AMAS_PVE_NUKE_TIMER_MIN && terminal.timer_set <= AMAS_PVE_NUKE_TIMER_MAX, "The countdown is outside its range: [terminal.timer_set].")
	TEST_ASSERT_EQUAL(amas_armed_self_destruct(), terminal, "The armed terminal is not found as armed.")

	var/mob/living/carbon/human/consistent/officer = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	TEST_ASSERT(amas_disarm_self_destruct(terminal, officer), "The terminal did not disarm.")
	TEST_ASSERT(!terminal.timing, "The disarmed terminal is still counting down.")
	TEST_ASSERT(terminal.safety, "The disarmed terminal has its safety off.")
	TEST_ASSERT_NULL(terminal.auth, "The disk is still in the disarmed terminal.")
	TEST_ASSERT_EQUAL(get_turf(disk), get_turf(terminal), "The disk was not ejected next to the terminal.")
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), level_before, "The alert level did not go back after the disarm.")

/// An AMAS officer drops its work to disarm an armed terminal, and does it
/datum/unit_test/amas_security_disarms_terminal

/datum/unit_test/amas_security_disarms_terminal/Run()
	var/obj/machinery/nuclearbomb/selfdestruct/terminal = allocate(/obj/machinery/nuclearbomb/selfdestruct, run_loc_floor_top_right)
	var/mob/living/carbon/human/consistent/armer = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	var/obj/item/disk/nuclear/fake/disk = allocate(/obj/item/disk/nuclear/fake)
	armer.put_in_hands(disk)
	amas_pve_arm_self_destruct(terminal, disk, armer)

	var/datum/job/officer_job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer = SSamas.hire_automaton(officer_job, run_loc_floor_bottom_left)
	TEST_ASSERT_NOTNULL(officer, "No officer automaton was hired.")
	var/datum/amas_brain/security/brain = SSamas.brain_of(officer)
	TEST_ASSERT(istype(brain), "The officer did not get a security brain.")
	brain.paused = TRUE
	brain.end_task()
	brain.next_terminal_check = 0
	brain.check_urgent()
	TEST_ASSERT(istype(brain.current_task, /datum/amas_task/disarm_self_destruct), "The officer did not go to disarm the armed terminal (task: [brain.current_task?.type]).")
	TEST_ASSERT_EQUAL(brain.current_task.target, terminal, "The officer went for the wrong terminal.")
	brain.current_task.do_job(officer)
	TEST_ASSERT(!terminal.timing, "The officer did not disarm the terminal.")
	qdel(officer)

/// The PVE changeling comes with its powers and starts quiet, with its blade away once it has nothing to cut
/datum/unit_test/amas_pve_changeling_spawns

/datum/unit_test/amas_pve_changeling_spawns/Run()
	var/mob/living/carbon/human/pve_changeling/ling = allocate(/mob/living/carbon/human/pve_changeling, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/changeling/brain = GLOB.amas_pve_brains[ling]
	TEST_ASSERT(istype(brain), "The changeling did not get its brain.")
	brain.paused = TRUE
	TEST_ASSERT_NULL(SSamas.brain_of(ling), "The changeling is on the AMAS rosters, so AMAS would treat it as staff.")
	var/datum/antagonist/changeling/changeling = IS_CHANGELING(ling)
	TEST_ASSERT_NOTNULL(changeling, "The PVE changeling is not a changeling.")
	for(var/power_type in list(/datum/action/changeling/weapon/arm_blade, /datum/action/changeling/fleshmend, /datum/action/changeling/biodegrade, /datum/action/changeling/resonant_shriek))
		TEST_ASSERT_NOTNULL(brain.power(power_type), "The changeling lacks [power_type].")
	TEST_ASSERT(!brain.loud, "The changeling starts loud.")
	brain.check_urgent()
	TEST_ASSERT_NULL(locate(/obj/item/melee/arm_blade) in ling.held_items, "A quiet changeling kept its arm blade out.")
	TEST_ASSERT(istype(brain.melee_weapon(), /obj/item/melee/arm_blade), "The changeling could not draw its arm blade.")

/// The PVE changeling absorbs AMAS crew, takes their face and their ID, and goes loud when seen
/datum/unit_test/amas_pve_changeling_absorbs

/datum/unit_test/amas_pve_changeling_absorbs/Run()
	var/mob/living/carbon/human/pve_changeling/ling = allocate(/mob/living/carbon/human/pve_changeling, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/changeling/brain = GLOB.amas_pve_brains[ling]
	brain.paused = TRUE
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/victim = SSamas.hire_automaton(janitor_job, locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	TEST_ASSERT_NOTNULL(victim, "No AMAS janitor was hired.")
	var/datum/amas_brain/victim_brain = SSamas.brain_of(victim)
	victim_brain.paused = TRUE
	var/victim_name = victim.real_name
	var/obj/item/card/id/card = victim.get_idcard(hand_first = FALSE)
	TEST_ASSERT(amas_alone(victim, ling), "An AMAS janitor with only the changeling near did not count as alone.")
	TEST_ASSERT(brain.absorb(victim), "The changeling could not absorb an AMAS unit.")
	TEST_ASSERT(HAS_TRAIT(victim, TRAIT_HUSK), "The absorbed unit was not left a husk.")
	TEST_ASSERT_EQUAL(victim.stat, DEAD, "The absorbed unit is still alive.")
	TEST_ASSERT_EQUAL(ling.real_name, victim_name, "The changeling did not take its victim's face.")
	if(card)
		TEST_ASSERT_EQUAL(ling.wear_id, card, "The changeling did not take its victim's ID.")
	TEST_ASSERT(!brain.loud, "A kill with no witnesses gave the changeling away.")

	var/mob/living/carbon/human/consistent/onlooker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_top_right)
	var/mob/living/carbon/human/consistent/prey = allocate(/mob/living/carbon/human/consistent, locate(run_loc_floor_bottom_left.x, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z))
	TEST_ASSERT(!amas_alone(prey, ling), "Someone with an onlooker in sight counted as alone.")
	TEST_ASSERT(brain.witnessed(prey), "The changeling did not notice the onlooker.")
	brain.attack_foe(prey)
	TEST_ASSERT(brain.loud, "Attacking in front of an onlooker did not give the changeling away.")
	TEST_ASSERT(brain.is_foe(onlooker), "A loud changeling does not fight whoever it sees.")
	qdel(victim)

/// The PVE changeling stings someone for their DNA, then changes into them once nobody is watching (snapshot 145)
/datum/unit_test/amas_pve_changeling_disguise

/datum/unit_test/amas_pve_changeling_disguise/Run()
	var/mob/living/carbon/human/pve_changeling/ling = allocate(/mob/living/carbon/human/pve_changeling, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/changeling/brain = GLOB.amas_pve_brains[ling]
	brain.paused = TRUE
	var/own_name = ling.real_name
	// An AMAS android, as on a station run by AMAS. The test human's genes are too bare to change into.
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/mark = SSamas.hire_automaton(janitor_job, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	TEST_ASSERT_NOTNULL(mark, "No AMAS janitor was hired.")
	var/datum/amas_brain/mark_brain = SSamas.brain_of(mark)
	mark_brain.paused = TRUE
	var/mark_name = mark.real_name
	TEST_ASSERT(brain.sting_for_dna(mark), "The changeling could not sting someone two tiles away for their DNA.")
	TEST_ASSERT_NOTNULL(brain.borrowed_profile(), "The sting gave the changeling no face to wear.")
	TEST_ASSERT_EQUAL(mark.stat, STABLE, "The DNA sting hurt its mark.")

	// Still in sight of the mark: no change yet
	brain.check_disguise()
	TEST_ASSERT_EQUAL(ling.real_name, own_name, "The changeling changed faces in front of a witness.")
	qdel(mark)
	brain.check_disguise()
	TEST_ASSERT_EQUAL(ling.real_name, mark_name, "The changeling did not change faces once nobody could see it.")
	TEST_ASSERT(brain.disguised, "The changeling does not know it is in disguise.")

/// A loud PVE changeling stays loud, but out of sight between fights it changes into another face it has stored
/datum/unit_test/amas_pve_changeling_slip_away

/datum/unit_test/amas_pve_changeling_slip_away/Run()
	var/mob/living/carbon/human/pve_changeling/ling = allocate(/mob/living/carbon/human/pve_changeling, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/changeling/brain = GLOB.amas_pve_brains[ling]
	brain.paused = TRUE
	var/own_name = ling.real_name
	var/datum/job/janitor_job = SSjob.get_job_type(/datum/job/janitor)
	var/mob/living/carbon/human/mark = SSamas.hire_automaton(janitor_job, locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	var/datum/amas_brain/mark_brain = SSamas.brain_of(mark)
	mark_brain.paused = TRUE
	var/mark_name = mark.real_name
	TEST_ASSERT(brain.sting_for_dna(mark), "The changeling could not sting for a DNA sample.")

	var/datum/amas_task/changeling_slip_away/slip = new(brain)
	TEST_ASSERT(!slip.pick_target(), "A quiet changeling went looking for somewhere to change faces mid hunt.")
	brain.go_loud("unit test")
	brain.mark_foe(mark)
	TEST_ASSERT(!slip.pick_target(), "A loud changeling slipped away with a foe in sight.")

	qdel(mark)
	slip.target = run_loc_floor_top_right
	slip.do_job(ling)
	TEST_ASSERT_EQUAL(ling.real_name, mark_name, "A loud changeling out of sight did not change into a stored face.")
	TEST_ASSERT(brain.loud, "Changing faces made the changeling quiet again.")
	TEST_ASSERT(brain.next_slip_away > world.time, "The changeling can change faces again straight away.")
	var/datum/changeling_profile/next_face = brain.other_face()
	TEST_ASSERT_EQUAL(next_face?.name, own_name, "The changeling's own face is not left to change back into.")
	qdel(slip)

/// Knocked down for good, the PVE changeling falls into Reviving Stasis, and gets back up once the stasis is ready
/datum/unit_test/amas_pve_changeling_stasis

/datum/unit_test/amas_pve_changeling_stasis/Run()
	var/mob/living/carbon/human/pve_changeling/ling = allocate(/mob/living/carbon/human/pve_changeling, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/changeling/brain = GLOB.amas_pve_brains[ling]
	brain.paused = TRUE
	TEST_ASSERT_NOTNULL(brain.stasis_power(), "The changeling has no Reviving Stasis.")
	ling.death()
	TEST_ASSERT(brain.can_get_back_up(), "A dead changeling with chemicals to spare thinks it cannot get back up.")
	brain.check_stasis()
	TEST_ASSERT(brain.in_stasis(), "A dead changeling did not fall into Reviving Stasis.")

	var/datum/action/changeling/fakedeath/stasis = brain.stasis_power()
	stasis.enable_revive(ling)
	brain.next_stasis_check = 0
	brain.check_stasis()
	// Getting up runs async, as the power's own button does
	TEST_ASSERT(!brain.in_stasis(), "The changeling stayed in stasis once it was ready to revive.")
	TEST_ASSERT(ling.stat != DEAD, "The changeling did not come back to life from stasis.")

/// The PVE nightmare wakes with its light eater, puts out lights, and only ambushes people who come into its dark
/datum/unit_test/amas_pve_nightmare

/datum/unit_test/amas_pve_nightmare/Run()
	var/mob/living/carbon/human/pve_nightmare/nightmare = allocate(/mob/living/carbon/human/pve_nightmare, run_loc_floor_bottom_left)
	var/datum/amas_brain/pve/nightmare/brain = GLOB.amas_pve_brains[nightmare]
	TEST_ASSERT(istype(brain), "The nightmare did not get its brain.")
	brain.paused = TRUE
	TEST_ASSERT_NULL(SSamas.brain_of(nightmare), "The nightmare is on the AMAS rosters, so AMAS would treat it as staff.")
	TEST_ASSERT(istype(nightmare.dna.species, /datum/species/shadow/nightmare), "The nightmare is not a nightmare.")
	TEST_ASSERT(istype(brain.melee_weapon(), /obj/item/light_eater), "The nightmare has no light eater.")

	var/obj/machinery/light/fixture = allocate(/obj/machinery/light, locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	fixture.status = LIGHT_OK
	fixture.on = TRUE
	fixture.set_light(l_range = 4, l_power = 1, l_on = TRUE) // The test area has no power to light it
	var/datum/amas_task/nightmare_snuff_light/snuff = new(brain)
	TEST_ASSERT(snuff.needs_job(fixture), "The nightmare does not want to put out a lit fixture.")
	snuff.target = fixture
	snuff.do_job(nightmare)
	TEST_ASSERT(fixture.status != LIGHT_OK, "The nightmare's light eater did not put the light out.")
	qdel(snuff)

	// The AMAS threat table knows it on sight
	var/datum/amas_threat/nightmare/threat = new
	TEST_ASSERT_NOTNULL(threat.spot(nightmare), "AMAS does not recognise a nightmare by its light eater.")
	qdel(threat)
