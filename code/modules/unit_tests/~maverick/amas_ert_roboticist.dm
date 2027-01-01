/**
 * The Emergency Response Roboticist: its kit, who sends it, its field repairs and what they use up, the controller
 * check, and the field repair bench.
 */
/datum/unit_test/amas_ert_robo
	abstract_type = /datum/unit_test/amas_ert_robo

/datum/unit_test/amas_ert_robo/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// A relief roboticist, paused so the test drives it by hand
/datum/unit_test/amas_ert_robo/proc/make_roboticist(turf/spot)
	var/mob/living/carbon/human/member = SSamas.make_relief_member(spot, AMAS_RELIEF_ROBOTICIST)
	allocated += member
	var/datum/amas_brain/robotics/ert/brain = SSamas.brain_of(member)
	STOP_PROCESSING(SSprocessing, brain)
	brain.paused = TRUE
	return brain

/// Knocks a machine down without wrecking it: a little damage at a time until it drops into critical
/datum/unit_test/amas_ert_robo/proc/knock_down(mob/living/carbon/human/machine, burn_only = FALSE, brute_only = FALSE)
	for(var/i in 1 to 80)
		if(machine.stat >= SOFT_CRIT)
			return
		machine.take_overall_damage(brute = burn_only ? 0 : 5, burn = brute_only ? 0 : 5)
		machine.updatehealth()

/// Runs a task's jobs by hand until it is done or a limit is hit
/datum/unit_test/amas_ert_robo/proc/work(datum/amas_task/task, mob/living/worker, limit = 40)
	for(var/i in 1 to limit)
		if(!task.still_needed())
			return
		task.do_job(worker)

/// The kit Aeri listed, in the purple-striped responsory suit, with a Robotics Response Officer ID
/datum/unit_test/amas_ert_robo/kit

/datum/unit_test/amas_ert_robo/kit/Run()
	var/mob/living/carbon/human/consistent/wearer = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	wearer.equipOutfit(/datum/outfit/centcom/ert/roboticist)
	var/obj/item/mod/control/pre_equipped/responsory/roboticist/suit = wearer.back
	TEST_ASSERT(istype(suit), "The ERT roboticist does not wear the roboticist responsory MODsuit.")
	var/obj/item/mod/module/insignia/roboticist/stripe = locate() in suit.modules
	TEST_ASSERT_NOTNULL(stripe, "The roboticist's MODsuit has no Robotics purple insignia.")
	TEST_ASSERT_EQUAL(stripe.color, MAVERICK_COLOR_ROBOTICS_PURPLE, "The roboticist's insignia is not Robotics purple.")
	var/obj/item/card/id/card = wearer.get_idcard(hand_first = FALSE)
	TEST_ASSERT(istype(card?.trim, /datum/id_trim/centcom/ert/roboticist), "The ERT roboticist's ID has no roboticist trim.")
	var/list/contents = wearer.get_all_contents()
	for(var/kit_type in list(/obj/item/storage/part_replacer/bluespace, /obj/item/weldingtool/electric, /obj/item/construction/rcd, /obj/item/multitool/colony, /obj/item/sensor_device, /obj/item/extinguisher/mini, /obj/item/storage/medkit/robotic_repair, /obj/item/borg_restart_board, /obj/item/borg/upgrade/selfrepair, /obj/item/gun/ballistic/automatic/pistol/sol, /obj/item/flatpacked_machine/field_repair_bench, /obj/item/stack/cable_coil, /obj/item/stack/sheet/glass, /obj/item/holosign_creator/atmos, /obj/item/modular_computer/pda))
		TEST_ASSERT_NOTNULL(locate(kit_type) in contents, "The ERT roboticist's kit has no [kit_type]. A backpack item may not have fit.")
	var/spare_cells = 0
	for(var/obj/item/stock_parts/power_store/cell/hyper/cell in contents)
		spare_cells++
	TEST_ASSERT(spare_cells >= 2, "The ERT roboticist carries [spare_cells] replacement cells, not two.")
	TEST_ASSERT_NULL(locate(/obj/item/weldingtool/electric/arc_welder) in contents, "The ERT roboticist still carries the colony arc welder on top of its toolbelt's welder.")
	var/spare_mags = 0
	for(var/obj/item/ammo_box/magazine/c35sol_pistol/mag in contents)
		if(!istype(mag.loc, /obj/item/gun))
			spare_mags++
	TEST_ASSERT(spare_mags >= 3, "The ERT roboticist carries [spare_mags] spare magazines, not three.")
	for(var/module_type in list(/obj/item/mod/module/health_analyzer, /obj/item/mod/module/surgical_processor, /obj/item/mod/module/quick_carry))
		TEST_ASSERT_NOTNULL(locate(module_type) in suit.modules, "The roboticist's MODsuit has no [module_type]. It may be over its complexity limit.")
	var/obj/item/construction/rcd/rcd = locate() in contents
	TEST_ASSERT_EQUAL(rcd.construction_upgrades, RCD_ALL_UPGRADES, "The ERT roboticist's RCD is missing upgrades.")

	var/datum/ert/blue/blue = new
	TEST_ASSERT(/datum/antagonist/ert/roboticist in blue.roles, "The Code Blue ERT template cannot send a roboticist.")
	var/datum/ert/red/red = new
	TEST_ASSERT(/datum/antagonist/ert/roboticist/red in red.roles, "The Code Red ERT template cannot send a roboticist.")
	var/datum/ert/maxtac/maxtac = new
	for(var/role in maxtac.roles)
		TEST_ASSERT(!ispath(role, /datum/antagonist/ert/roboticist), "MaxTac can send a roboticist. It never should.")

/// Who comes with a relief team, by who is down (Aeri's table)
/datum/unit_test/amas_ert_robo/relief_roles

/datum/unit_test/amas_ert_robo/relief_roles/Run()
	var/list/organic = amas_relief_roles(list(6, 0, 0))
	TEST_ASSERT(!(AMAS_RELIEF_ROBOTICIST in organic) && (AMAS_RELIEF_MEDIC in organic), "Mostly organic casualties did not get conventional medics.")
	var/list/synthetic = amas_relief_roles(list(1, 5, 0))
	TEST_ASSERT((AMAS_RELIEF_ROBOTICIST in synthetic) && !(AMAS_RELIEF_MEDIC in synthetic), "Mostly synthetic casualties did not get roboticists.")
	var/list/mixed = amas_relief_roles(list(3, 3, 0))
	TEST_ASSERT((AMAS_RELIEF_ROBOTICIST in mixed) && (AMAS_RELIEF_MEDIC in mixed), "Mixed casualties did not get both.")
	var/list/mass = amas_relief_roles(list(6, 6, 0))
	var/medics = 0
	var/roboticists = 0
	for(var/role in mass)
		if(role == AMAS_RELIEF_MEDIC)
			medics++
		if(role == AMAS_RELIEF_ROBOTICIST)
			roboticists++
	TEST_ASSERT(medics >= 2 && roboticists >= 2, "Mixed mass casualties did not get medics and roboticists at full strength.")
	var/list/units_lost = amas_relief_roles(list(0, 0, AMAS_RELIEF_LOST_UNITS))
	TEST_ASSERT((AMAS_RELIEF_ROBOTICIST in units_lost) && !(AMAS_RELIEF_MEDIC in units_lost), "Destroyed AMAS units did not get a dedicated Robotics response.")
	TEST_ASSERT(findtext(amas_relief_team_words(synthetic), "roboticists"), "The relief announcement does not name the roboticists.")

	var/mob/living/carbon/human/member = SSamas.make_relief_member(tile(0, 0), AMAS_RELIEF_ROBOTICIST)
	allocated += member
	TEST_ASSERT(istype(SSamas.brain_of(member), /datum/amas_brain/robotics/ert), "The relief team's roboticist does not run the ERT roboticist brain.")
	TEST_ASSERT(findtext(member.real_name, "Roboticist ") == 1, "The relief team's roboticist is not named as one.")

/// A downed AMAS officer is fixed where it lies, and the repair uses up welder charge for dents and cable for wiring
/datum/unit_test/amas_ert_robo/field_repair

/datum/unit_test/amas_ert_robo/field_repair/Run()
	var/datum/amas_brain/robotics/ert/roboticist = make_roboticist(tile(0, 0))
	var/mob/living/worker = roboticist.body
	var/obj/item/weldingtool/welder = locate() in worker.get_all_contents()
	var/datum/component/cell/power = welder.GetComponent(/datum/component/cell)

	// Dents: the arc welder's charge goes down
	var/datum/amas_brain/security/officer = amas_test_responder(tile(1, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body
	officer.paused = TRUE
	var/mob/living/carbon/human/dented = officer.body
	knock_down(dented, brute_only = TRUE)
	TEST_ASSERT(dented.stat >= SOFT_CRIT, "The test officer was not knocked down (stat [dented.stat], health [dented.health]).")
	TEST_ASSERT(amas_ert_field_repairable(dented), "A downed AMAS officer did not count as fixable in the field (stat [dented.stat], health [dented.health], limbs [length(dented.bodyparts)]).")
	var/charge_before = power.inserted_cell.charge
	var/datum/amas_task/field_repair/amas_unit/task = new(roboticist)
	task.target = dented
	task.machine = dented
	task.plan_step()
	work(task, worker)
	TEST_ASSERT(dented.stat < SOFT_CRIT, "The dented officer is still down after field repairs (health [dented.health]).")
	TEST_ASSERT(power.inserted_cell.charge < charge_before, "Welding in the field used no welder charge.")
	qdel(task)

	// Scorched wiring: cable goes down
	var/datum/amas_brain/security/second = amas_test_responder(tile(2, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += second.body
	second.paused = TRUE
	var/mob/living/carbon/human/scorched = second.body
	knock_down(scorched, burn_only = TRUE)
	var/cable_before = 0
	for(var/obj/item/stack/cable_coil/cable in worker.get_all_contents())
		cable_before += cable.amount
	task = new(roboticist)
	task.target = scorched
	task.machine = scorched
	task.plan_step()
	work(task, worker)
	TEST_ASSERT(scorched.stat < SOFT_CRIT, "The scorched officer is still down after field repairs (health [scorched.health]).")
	var/cable_after = 0
	for(var/obj/item/stack/cable_coil/cable in worker.get_all_contents())
		cable_after += cable.amount
	TEST_ASSERT(cable_after < cable_before, "Field repairs on scorched wiring used no cable.")
	TEST_ASSERT_EQUAL(task.wasted, 0, "Cable passes that mended wiring were counted as wasted.")
	qdel(task)

	// Burns on a part that isn't robotic take no cable, even on a machine that is down (Aeri, Jan 1: endless cable)
	var/datum/amas_brain/security/third = amas_test_responder(tile(3, 0), /datum/job/security_officer, /datum/amas_brain/security)
	allocated += third.body
	third.paused = TRUE
	var/mob/living/carbon/human/mixed = third.body
	mixed.del_and_replace_bodypart(new /obj/item/bodypart/arm/left(), special = TRUE)
	var/obj/item/bodypart/flesh = mixed.get_bodypart(BODY_ZONE_L_ARM)
	flesh.receive_damage(burn = 20, forced = TRUE)
	mixed.set_stat(SOFT_CRIT)
	task = new(roboticist)
	task.target = mixed
	task.machine = mixed
	task.diagnosed = TRUE
	task.plan_step()
	TEST_ASSERT(task.step != "wire", "The roboticist planned to splice cable into a flesh arm.")
	qdel(task)

/// Out of cable, the roboticist says so and leaves the machine to be carried in
/datum/unit_test/amas_ert_robo/out_of_supplies

/datum/unit_test/amas_ert_robo/out_of_supplies/Run()
	var/datum/amas_brain/robotics/ert/roboticist = make_roboticist(tile(0, 0))
	var/mob/living/worker = roboticist.body
	for(var/obj/item/stack/cable_coil/cable in worker.get_all_contents())
		qdel(cable)
	var/datum/amas_brain/engineering/automaton/engineer = amas_test_responder(tile(1, 0), /datum/job/station_engineer, /datum/amas_brain/engineering/automaton)
	allocated += engineer.body
	engineer.paused = TRUE
	var/mob/living/carbon/human/patient = engineer.body
	knock_down(patient, burn_only = TRUE)
	var/datum/amas_task/field_repair/amas_unit/task = new(roboticist)
	task.target = patient
	task.machine = patient
	task.diagnosed = TRUE
	task.plan_step()
	work(task, worker)
	TEST_ASSERT(roboticist.carry_in[REF(patient)], "Out of cable, the roboticist did not leave the machine to be carried in.")
	TEST_ASSERT(!task.needs_job(patient), "Out of cable, the roboticist kept trying to field repair the machine.")
	var/datum/amas_task/recover_body/machine/ert/carry = new(roboticist)
	TEST_ASSERT(carry.needs_job(patient), "A machine the roboticist could not fix where it lies was not taken in for repair.")
	qdel(carry)
	qdel(task)

/// A flat cyborg gets a spare cell, and a dead one is rebooted with the board once its frame is fixed
/datum/unit_test/amas_ert_robo/cyborg

/datum/unit_test/amas_ert_robo/cyborg/Run()
	var/datum/amas_brain/robotics/ert/roboticist = make_roboticist(tile(0, 0))
	var/mob/living/worker = roboticist.body
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot, tile(1, 0))
	unit.cell.charge = 0
	TEST_ASSERT(amas_ert_field_repairable(unit), "A cyborg with a flat cell did not count as fixable in the field.")
	var/cells_before = 0
	for(var/obj/item/stock_parts/power_store/cell/hyper/cell in worker.get_all_contents())
		cells_before++
	var/datum/amas_task/field_repair/synthetic/task = new(roboticist)
	task.target = unit
	task.machine = unit
	task.diagnosed = TRUE
	task.plan_step()
	work(task, worker)
	TEST_ASSERT(unit.cell?.charge > 0, "The flat cyborg did not get a charged cell.")
	var/cells_after = 0
	for(var/obj/item/stock_parts/power_store/cell/hyper/cell in worker.get_all_contents())
		cells_after++
	TEST_ASSERT(cells_after < cells_before, "Swapping a cyborg's cell used up no spare cell.")
	qdel(task)

/// Fixing the frame is not restoring the controller. It comes back only on a clean frame, and exactly once.
/datum/unit_test/amas_ert_robo/controller

/datum/unit_test/amas_ert_robo/controller/Run()
	var/datum/amas_brain/robotics/ert/roboticist = make_roboticist(tile(0, 0))
	var/datum/amas_brain/security/officer = amas_test_responder(tile(1, 0), /datum/job/security_officer, /datum/amas_brain/security)
	var/mob/living/carbon/human/unit = officer.body
	allocated += unit
	qdel(officer)
	TEST_ASSERT(amas_controller_lost(unit), "A unit whose brain was deleted did not read as having lost its controller.")
	unit.add_faction("fleshmind") // FACTION_FLESHMIND, defined later in the Bubber fleshmind module
	TEST_ASSERT_NOTNULL(amas_controller_problem(unit), "A unit still sided with the Fleshmind could have its controller restored.")
	TEST_ASSERT(!amas_restore_controller(unit, roboticist), "A controller was restored on a frame the Fleshmind still holds.")
	unit.remove_faction("fleshmind")
	TEST_ASSERT_NULL(amas_controller_problem(unit), "A clean, working frame still could not have its controller restored.")
	TEST_ASSERT(amas_restore_controller(unit, roboticist), "The controller was not restored on a clean frame.")
	var/datum/amas_brain/restored = SSamas.brain_of(unit)
	TEST_ASSERT_NOTNULL(restored, "The restored unit has no brain.")
	STOP_PROCESSING(SSprocessing, restored)
	restored.paused = TRUE
	TEST_ASSERT(!amas_restore_controller(unit, roboticist), "A second restore gave one unit two controllers.")
	TEST_ASSERT(!amas_controller_lost(unit), "The restored unit still reads as having lost its controller.")

/// The field bench counts as Robotics, and folding it up leaves no scrap to farm
/datum/unit_test/amas_ert_robo/field_bench

/datum/unit_test/amas_ert_robo/field_bench/Run()
	var/obj/structure/table/optable/field_repair/bench = allocate(/obj/structure/table/optable/field_repair, tile(2, 2))
	var/mob/living/carbon/human/consistent/patient = allocate(/mob/living/carbon/human/consistent, tile(2, 2))
	TEST_ASSERT(amas_in_robotics(patient), "A machine on a field repair bench did not count as being in Robotics.")
	TEST_ASSERT(bench in GLOB.amas_field_repair_benches, "The field repair bench was not tracked.")
	bench.repacked = TRUE
	bench.deconstruct(TRUE)
	TEST_ASSERT_NULL(locate(/obj/item/stack/sheet/iron) in tile(2, 2), "Folding up the field repair bench left iron behind.")
	TEST_ASSERT_NULL(locate(/obj/item/stack/rods) in tile(2, 2), "Folding up the field repair bench left rods behind.")

/**
 * Snapshot 177: a roboticist hurt by a firelock walked back and forth between its job and Robotics. A damaged roboticist
 * with its kit fixes itself where it stands, and only goes in to Robotics with the kit spent.
 */
/datum/unit_test/amas_ert_robo/self_repair

/datum/unit_test/amas_ert_robo/self_repair/Run()
	var/datum/amas_brain/robotics/ert/roboticist = make_roboticist(tile(0, 0))
	var/mob/living/carbon/human/worker = roboticist.body
	var/obj/item/bodypart/chest = worker.get_bodypart(BODY_ZONE_CHEST)
	chest.receive_damage(brute = 30)
	worker.updatehealth()
	TEST_ASSERT(amas_frame_damage(worker) >= AMAS_REPAIR_DAMAGE, "The test roboticist took no frame damage.")
	roboticist.next_repair_check = 0
	roboticist.check_repairs()
	TEST_ASSERT(istype(roboticist.current_task, /datum/amas_task/field_repair/self), "A damaged roboticist with a full kit did [roboticist.current_task || "nothing"] instead of fixing itself.")
	var/datum/amas_task/field_repair/self/fix = roboticist.current_task
	work(fix, worker)
	TEST_ASSERT(amas_frame_damage(worker) < AMAS_REPAIR_DAMAGE, "The roboticist's own repairs left [amas_frame_damage(worker)] frame damage.")
	roboticist.next_repair_check = 0
	roboticist.check_repairs()
	TEST_ASSERT(!istype(roboticist.current_task, /datum/amas_task/seek_repair), "A roboticist that fixed itself still walked to Robotics.")

	// Kit spent: now it goes in
	chest.receive_damage(brute = 30)
	worker.updatehealth()
	roboticist.self_supplies_out_until = world.time + 1 MINUTES
	var/datum/amas_task/field_repair/self/spent = new(roboticist)
	TEST_ASSERT(!spent.pick_target(), "A roboticist with its kit spent still tried to fix itself in the field.")
	qdel(spent)

/// Snapshot 177: roboticists ran from trouble, gun and all. In fighting shape they draw on a dangerous creature.
/datum/unit_test/amas_ert_robo/sidearm

/datum/unit_test/amas_ert_robo/sidearm/Run()
	var/datum/amas_brain/robotics/ert/roboticist = make_roboticist(tile(0, 0))
	var/mob/living/basic/carp/carp = allocate(/mob/living/basic/carp, tile(3, 0))
	TEST_ASSERT(amas_is_dangerous_wildlife(carp, loose_counts = TRUE), "A loose space carp does not count as dangerous wildlife.")
	roboticist.check_danger()
	TEST_ASSERT(istype(roboticist.current_task, /datum/amas_task/sidearm_defense), "A roboticist in fighting shape did [roboticist.current_task || "nothing"] about a space carp instead of drawing its sidearm.")
	roboticist.end_task()
	// Nearly broken, it gets out of the way like crew
	var/mob/living/carbon/human/worker = roboticist.body
	var/obj/item/bodypart/chest = worker.get_bodypart(BODY_ZONE_CHEST)
	while(worker.health >= worker.maxHealth * AMAS_RETREAT_HEALTH && worker.stat < SOFT_CRIT)
		chest.receive_damage(brute = 5)
		worker.updatehealth()
	roboticist.check_danger()
	TEST_ASSERT(!istype(roboticist.current_task, /datum/amas_task/sidearm_defense), "A nearly broken roboticist still drew its sidearm.")

/// Snapshot 177: a dead relief team kept the next one away. A dead member no longer counts, and a lost team is followed up.
/datum/unit_test/amas_ert_robo/relief_followup

/datum/unit_test/amas_ert_robo/relief_followup/Run()
	var/datum/amas_brain/robotics/ert/roboticist = make_roboticist(tile(0, 0))
	var/list/old_team = SSamas.relief_team.Copy()
	SSamas.relief_team = list(WEAKREF(roboticist.body))
	TEST_ASSERT(SSamas.relief_team_on_station(), "A living relief team member did not count as on station.")
	roboticist.body.death()
	TEST_ASSERT(!SSamas.relief_team_on_station(), "A dead relief team member still counted as on station.")
	SSamas.relief_team_out = TRUE
	// Snapshot 189: a team still on its way down is not lost
	SSamas.relief_team_landed = FALSE
	SSamas.relief_lost_at = 0
	SSamas.relief_team_lost("a test")
	TEST_ASSERT(SSamas.relief_team_out && !SSamas.relief_lost_at, "A relief team that had not landed was noted as lost.")
	SSamas.relief_team_landed = TRUE
	SSamas.relief_team_lost("a test")
	TEST_ASSERT(!SSamas.relief_team_out && SSamas.relief_lost_at == world.time, "A lost relief team was not noted.")
	// Fewer down since: the wait starts over from the new number
	SSamas.relief_lost_down = 1000
	SSamas.relief_lost_at = world.time - AMAS_RELIEF_FOLLOWUP - 1
	var/followups = SSamas.relief_followups
	SSamas.check_relief_followup("a test")
	TEST_ASSERT_EQUAL(SSamas.relief_lost_at, world.time, "Fewer crew down did not restart the wait for a follow-up team.")
	TEST_ASSERT_EQUAL(SSamas.relief_followups, followups, "A follow-up team was sent though things got better.")
	SSamas.relief_team = old_team
	SSamas.relief_lost_at = 0
	SSamas.relief_team_landed = FALSE

/// A responsory ERT ID opens a crate a department paid for, as no department pays an ERT
/datum/unit_test/amas_ert_robo/department_crate

/datum/unit_test/amas_ert_robo/department_crate/Run()
	var/mob/living/carbon/human/consistent/wearer = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	wearer.equipOutfit(/datum/outfit/centcom/ert/roboticist)
	var/obj/structure/closet/crate/secure/engineering/crate = allocate(/obj/structure/closet/crate/secure/engineering, tile(1, 0))
	crate.AddComponent(/datum/component/locked_to_account, SSeconomy.get_dep_account(ACCOUNT_ENG))
	TEST_ASSERT(crate.can_unlock(wearer, wearer.get_idcard()), "An ERT roboticist cannot open a crate Engineering paid for.")
	var/mob/living/carbon/human/consistent/nobody = allocate(/mob/living/carbon/human/consistent, tile(2, 0))
	TEST_ASSERT(!crate.can_unlock(nobody, nobody.get_idcard()), "Someone with no ID can open a crate Engineering paid for.")

/// MaxTac and the ERT roboticist bring their guns in their own colours
/datum/unit_test/amas_ert_robo/faction_paint

/datum/unit_test/amas_ert_robo/faction_paint/Run()
	var/obj/item/gun/ballistic/automatic/sol_rifle/rifle = allocate(/obj/item/gun/ballistic/automatic/sol_rifle, tile(0, 0))
	var/mob/living/carbon/human/consistent/holder = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	holder.put_in_hands(rifle)
	amas_paint_faction_guns(holder, AMAS_PAINT_MAXTAC)
	TEST_ASSERT_EQUAL(rifle.greyscale_colors, GLOB.amas_faction_gun_paint[AMAS_PAINT_MAXTAC][/datum/greyscale_config/carwo_defense_systems_48], "MaxTac's Carwo rifle was not painted in MaxTac colours.")
	var/obj/item/gun/ballistic/automatic/pistol/sol/nanotrasen_ert/wespe = allocate(/obj/item/gun/ballistic/automatic/pistol/sol/nanotrasen_ert, tile(2, 0))
	TEST_ASSERT(wespe.greyscale_colors != /obj/item/gun/ballistic/automatic/pistol/sol::greyscale_colors, "The ERT roboticist's Wespe is in the default colours.")

/// Toolbelts come in black, white or leather. The chief engineer's keeps its own look, and the ERT's starts black.
/datum/unit_test/amas_ert_robo/toolbelt_colours

/datum/unit_test/amas_ert_robo/toolbelt_colours/Run()
	var/obj/item/storage/belt/utility/belt = allocate(/obj/item/storage/belt/utility, tile(0, 0))
	var/datum/component/reskinable_item/skins = belt.colour_menu
	TEST_ASSERT_NOTNULL(skins, "A toolbelt cannot be recoloured.")
	TEST_ASSERT(!belt.atom_storage.click_alt_open || isnull(skins), "A recolourable toolbelt's storage still takes alt-clicks, so the colour menu and the storage would both open.")
	skins.set_skin_by_name("White")
	TEST_ASSERT_EQUAL(belt.icon_state, "utility_white", "A toolbelt set to white is not white.")
	skins.set_skin_by_name("Leather")
	TEST_ASSERT_EQUAL(belt.icon_state, "utility", "A toolbelt set back to leather is not leather.")
	var/obj/item/storage/belt/utility/chief/chief = allocate(/obj/item/storage/belt/utility/chief, tile(1, 0))
	TEST_ASSERT_NULL(chief.colour_menu, "The chief engineer's toolbelt lost its own look to the colour menu.")
	var/obj/item/storage/belt/utility/ert_roboticist/ert = allocate(/obj/item/storage/belt/utility/ert_roboticist, tile(2, 0))
	TEST_ASSERT_EQUAL(ert.icon_state, "utility_black", "The ERT toolbelt does not start black.")

/// The RCD recolours from the industrial RCD's art, the industrial RCD keeps its own colours and charge bar, and the
/// professional RCD keeps its own sprite
/datum/unit_test/amas_ert_robo/rcd_colours

/datum/unit_test/amas_ert_robo/rcd_colours/Run()
	var/obj/item/construction/rcd/combat/industrial = allocate(/obj/item/construction/rcd/combat, tile(0, 0))
	TEST_ASSERT_EQUAL(industrial.greyscale_colors, "#7B7B7B#E71A1C#BBC5C7#11CBFF", "The industrial RCD is not in its own colours.")
	TEST_ASSERT(("rcd_charge10" in icon_states(industrial.icon)), "The industrial RCD's recoloured icon has no charge bar.")
	var/obj/item/construction/rcd/standard = allocate(/obj/item/construction/rcd, tile(1, 0))
	TEST_ASSERT_EQUAL(length(splittext(standard.greyscale_colors, "#")) - 1, 4, "The RCD does not take four colours.")
	var/obj/item/construction/rcd/ce/pro = allocate(/obj/item/construction/rcd/ce, tile(2, 0))
	TEST_ASSERT_NULL(pro.greyscale_config, "The professional RCD lost its own sprite to the recolour.")
