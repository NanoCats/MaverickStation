/// Leadership's Dec 31 notes from a round played as an ERT roboticist
/datum/unit_test/amas_robo_round
	abstract_type = /datum/unit_test/amas_robo_round

/datum/unit_test/amas_robo_round/proc/tile(dx, dy)
	return locate(run_loc_floor_bottom_left.x + dx, run_loc_floor_bottom_left.y + dy, run_loc_floor_bottom_left.z)

/// A damaged unit holds still while someone beside it has a welder out, and a player at work keeps the patient
/datum/unit_test/amas_robo_round/hold_still

/datum/unit_test/amas_robo_round/hold_still/Run()
	var/datum/amas_brain/generic/unit = amas_test_responder(tile(0, 0), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += unit.body
	var/mob/living/carbon/human/consistent/fixer = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	var/obj/item/weldingtool/welder = allocate(/obj/item/weldingtool)
	fixer.put_in_active_hand(welder)
	TEST_ASSERT(!unit.hold_still_for_repairs(), "An undamaged unit held still for someone holding a welder.")
	unit.body.apply_damage(unit.body.maxHealth * 0.5, BRUTE, BODY_ZONE_CHEST)
	TEST_ASSERT(unit.hold_still_for_repairs(), "A damaged unit did not hold still beside someone with a welder out.")
	TEST_ASSERT(isnull(amas_player_tending(unit.body)), "A body with no client counted as a player at work.")

/// A shove from someone in charge counts for little and gets an apology
/datum/unit_test/amas_robo_round/authority_shove

/datum/unit_test/amas_robo_round/authority_shove/Run()
	var/datum/amas_brain/generic/unit = amas_test_responder(tile(0, 0), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += unit.body
	unit.paused = TRUE
	var/mob/living/carbon/human/consistent/commander = allocate(/mob/living/carbon/human/consistent, tile(1, 0))
	var/mob/living/carbon/human/consistent/assistant = allocate(/mob/living/carbon/human/consistent, tile(2, 0))
	var/obj/item/card/id/advanced/centcom/ert/card = allocate(/obj/item/card/id/advanced/centcom/ert)
	if(commander.wear_id)
		qdel(commander.wear_id)
	if(isnull(commander.w_uniform))
		commander.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING)
	commander.equip_to_slot_if_possible(card, ITEM_SLOT_ID)
	TEST_ASSERT_EQUAL(commander.wear_id, card, "The test could not put the ERT card on.")
	TEST_ASSERT(amas_has_authority(commander), "Someone with an ERT card did not count as in charge.")
	TEST_ASSERT(!amas_has_authority(assistant), "A plain crewmember counted as in charge.")
	unit.add_grievance(commander, ATTACKER_SHOVING)
	unit.add_grievance(assistant, ATTACKER_SHOVING)
	TEST_ASSERT(unit.grievance_against(commander) < unit.grievance_against(assistant), "A shove from an ERT counted as much as one from a crewmember.")
	TEST_ASSERT(unit.shove_line(commander, FALSE) in GLOB.amas.lines["shove_authority"], "A unit shoved by an ERT did not apologise.")

/// A body with a leg out of action goes in for repairs, however healthy the rest of it is
/datum/unit_test/amas_robo_round/legs_out

/datum/unit_test/amas_robo_round/legs_out/Run()
	var/mob/living/carbon/human/consistent/walker = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	TEST_ASSERT(!amas_legs_out(walker), "A body with both legs counted as crawling.")
	var/obj/item/bodypart/leg/left/leg = walker.get_bodypart(BODY_ZONE_L_LEG)
	leg.drop_limb()
	TEST_ASSERT(amas_legs_out(walker), "A body with a leg missing did not count as crawling.")

/// Crew antagonist events leave out anyone on an outside team, and AMAS units cannot be husked
/datum/unit_test/amas_robo_round/no_ert_spies

/datum/unit_test/amas_robo_round/no_ert_spies/Run()
	var/mob/living/carbon/human/consistent/officer = allocate(/mob/living/carbon/human/consistent, tile(0, 0))
	officer.mind_initialize()
	officer.mind.set_assigned_role(SSjob.get_job_type(/datum/job/ert))
	TEST_ASSERT(amas_outside_team_member(officer), "An ERT counted as station crew for antagonist rolls.")
	officer.mind.set_assigned_role(SSjob.get_job_type(/datum/job/assistant))
	TEST_ASSERT(!amas_outside_team_member(officer), "A station assistant counted as an outside team member.")
	var/datum/amas_brain/generic/unit = amas_test_responder(tile(2, 0), /datum/job/assistant, /datum/amas_brain/generic)
	allocated += unit.body
	unit.paused = TRUE
	unit.body.become_husk(BURN)
	TEST_ASSERT(!HAS_TRAIT(unit.body, TRAIT_HUSK), "An AMAS unit was husked by burns.")
	var/datum/techweb_node/cybernetics = SSresearch.techweb_nodes[/datum/techweb_node/cybernetics]
	TEST_ASSERT(cybernetics && (/datum/design/advanced_head in cybernetics.unlocked_designs), "The advanced cyborg head cannot be printed.")
	TEST_ASSERT(/datum/design/advanced_chest in cybernetics.unlocked_designs, "The advanced cyborg torso cannot be printed.")

/// A miner shoots a tendril from three tiles out and off the lines its tentacle lash sweeps (Aeri, Dec 31)
/datum/unit_test/amas_robo_round/tendril_angles

/datum/unit_test/amas_robo_round/tendril_angles/Run()
	var/mob/living/silicon/robot/unit = allocate(/mob/living/silicon/robot/model/miner, tile(1, 1))
	var/datum/amas_brain/mining/miner = new(unit, tile(1, 1), null)
	miner.paused = TRUE
	var/turf/middle = tile(0, 0)
	TEST_ASSERT(amas_tendril_spot_ok(tile(3, 1), middle, miner), "Three tiles out and off the lash lines was not a safe spot.")
	TEST_ASSERT(!amas_tendril_spot_ok(tile(3, 0), middle, miner), "A spot in line with the tendril counted as safe.")
	TEST_ASSERT(!amas_tendril_spot_ok(tile(3, 3), middle, miner), "A spot on the tendril's diagonal counted as safe.")
	TEST_ASSERT(!amas_tendril_spot_ok(tile(2, 1), middle, miner), "A spot inside the tendril's reach counted as safe.")

/// A pair of miners sizes a tendril up before going in: a full one is a fair fight for two, not for one shooting slowly
/datum/unit_test/amas_robo_round/tendril_sizing

/datum/unit_test/amas_robo_round/tendril_sizing/Run()
	var/mob/living/basic/mining/tendril/tendril = allocate(/mob/living/basic/mining/tendril, tile(0, 0))
	tendril.ai_controller?.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(amas_tendril_winnable(tendril, 2), "Two miners called a full tendril too tough.")
	tendril.maxHealth = 5000
	tendril.health = 5000
	TEST_ASSERT(!amas_tendril_winnable(tendril, 2), "Two miners would take on a tendril with 5000 health.")

/// A department that keeps losing steps up: squad mode and one more standing unit, up to its cap (Aeri, Dec 31)
/datum/unit_test/amas_robo_round/setbacks_step_up

/datum/unit_test/amas_robo_round/setbacks_step_up/Run()
	SSamas.dept_setbacks -= "mining"
	for(var/i in 1 to AMAS_SETBACK_THRESHOLD - 1)
		TEST_ASSERT(!SSamas.note_setback("mining", "test"), "Mining stepped up before enough setbacks.")
	TEST_ASSERT(SSamas.note_setback("mining", "test"), "Mining did not step up after [AMAS_SETBACK_THRESHOLD] setbacks.")
	TEST_ASSERT(SSamas.squad_mode("mining"), "Mining did not go into squad mode.")
	TEST_ASSERT_EQUAL(SSamas.standing_boost("mining"), 1, "Mining did not call for one more standing unit.")
	for(var/i in 1 to AMAS_SETBACK_THRESHOLD * 5)
		SSamas.note_setback("mining", "test")
	TEST_ASSERT_EQUAL(SSamas.standing_boost("mining"), 3, "Mining went past its cap of extra units.")
	SSamas.dept_setbacks -= "mining"
