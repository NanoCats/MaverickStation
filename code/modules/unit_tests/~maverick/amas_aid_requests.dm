/**
 * Bridge requests for help, answered by AMAS (aid_requests.dm).
 */
/datum/unit_test/amas_aid
	abstract_type = /datum/unit_test/amas_aid

/// A wanted entry that is not on the AMAS list, for judging requests against
/datum/unit_test/amas_aid/proc/suspect(stars, wave = AMAS_WAVE_NONE)
	var/datum/amas_wanted/entry = new("Test Suspect", null)
	entry.stars = stars
	entry.active = TRUE
	entry.wave = wave
	return entry

/// CentCom sends a team the record backs up, a smaller one for a smaller threat, and nothing without a record
/datum/unit_test/amas_aid/security_verdicts

/datum/unit_test/amas_aid/security_verdicts/Run()
	var/list/verdict = amas_aid_security_verdict(AMAS_AID_TEAM_ERT, null, FALSE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_DENY, "CentCom sent an ERT with no hostile on record.")

	var/datum/amas_wanted/killer = suspect(4)
	verdict = amas_aid_security_verdict(AMAS_AID_TEAM_ERT, killer, FALSE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_SEND, "CentCom refused an ERT for a four star suspect.")
	TEST_ASSERT_EQUAL(verdict[2], AMAS_AID_TEAM_ERT, "CentCom sent the wrong team for a four star suspect.")

	var/datum/amas_wanted/brawler = suspect(3)
	verdict = amas_aid_security_verdict(AMAS_AID_TEAM_ERT, brawler, FALSE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_DOWNGRADE, "An ERT for a three star suspect was not cut down to a SWAT team.")
	TEST_ASSERT_EQUAL(verdict[2], AMAS_AID_TEAM_SWAT, "The cut down team was not a SWAT team.")

	var/datum/amas_wanted/thief = suspect(2)
	verdict = amas_aid_security_verdict(AMAS_AID_TEAM_SWAT, thief, FALSE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_DENY, "CentCom sent SWAT for a two star suspect security is handling.")
	verdict = amas_aid_security_verdict(AMAS_AID_TEAM_SWAT, thief, TRUE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_SEND, "CentCom refused SWAT while security lets trouble go unanswered.")

	var/datum/amas_wanted/hunted = suspect(5, AMAS_WAVE_RESPONSE)
	verdict = amas_aid_security_verdict(AMAS_AID_TEAM_ERT, hunted, FALSE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_DENY, "CentCom sent a second ERT while one is already on the suspect.")
	verdict = amas_aid_security_verdict(AMAS_AID_TEAM_MARSHALS, hunted, FALSE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_SEND, "The Terran Government refused Marshals with an ERT already in the fight.")

	verdict = amas_aid_security_verdict(AMAS_AID_TEAM_MARSHALS, null, FALSE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_FALSE_CALL, "A 911 call with nothing on record was not a false call.")
	verdict = amas_aid_security_verdict(AMAS_AID_TEAM_MARSHALS, thief, FALSE)
	TEST_ASSERT_EQUAL(verdict[1], AMAS_AID_DENY, "A 911 call about a minor suspect was not a plain refusal.")

	for(var/datum/amas_wanted/entry as anything in list(killer, brawler, thief, hunted))
		qdel(entry)

/// Medics come for casualties or a blob, never into a manhunt. Engineers come for real damage.
/datum/unit_test/amas_aid/relief_verdicts

/datum/unit_test/amas_aid/relief_verdicts/Run()
	TEST_ASSERT_EQUAL(amas_aid_medical_verdict(AMAS_AID_TEAM_PARAMEDICS, 3, 0, FALSE, FALSE)[1], AMAS_AID_SEND, "No medics for three casualties.")
	TEST_ASSERT_EQUAL(amas_aid_medical_verdict(AMAS_AID_TEAM_PARAMEDICS, 0, 1, FALSE, FALSE)[1], AMAS_AID_SEND, "No medics for a blob.")
	TEST_ASSERT_EQUAL(amas_aid_medical_verdict(AMAS_AID_TEAM_PARAMEDICS, 1, 0, FALSE, FALSE)[1], AMAS_AID_DENY, "Medics came for one casualty.")
	TEST_ASSERT_EQUAL(amas_aid_medical_verdict(AMAS_AID_TEAM_PARAMEDICS, 4, 0, TRUE, FALSE)[1], AMAS_AID_DENY, "Medics were sent into a manhunt.")
	TEST_ASSERT_EQUAL(amas_aid_medical_verdict(AMAS_AID_TEAM_PARAMEDICS, 4, 0, FALSE, TRUE)[1], AMAS_AID_DENY, "Medics came with a team already aboard.")
	TEST_ASSERT_EQUAL(amas_aid_medical_verdict(AMAS_AID_TEAM_EMTS, 0, 0, FALSE, FALSE)[1], AMAS_AID_FALSE_CALL, "A 911 medical call with no casualties was not a false call.")

	TEST_ASSERT_EQUAL(amas_aid_engineering_verdict(AMAS_AID_TEAM_ENGINEERS, 2, 0)[1], AMAS_AID_SEND, "No engineers for two damaged rooms.")
	TEST_ASSERT_EQUAL(amas_aid_engineering_verdict(AMAS_AID_TEAM_ENGINEERS, 0, AMAS_AID_HULL_FAULTS)[1], AMAS_AID_SEND, "No engineers for a breached hull.")
	TEST_ASSERT_EQUAL(amas_aid_engineering_verdict(AMAS_AID_TEAM_ENGINEERS, 1, 0)[1], AMAS_AID_DENY, "Engineers came for one damaged room.")
	TEST_ASSERT_EQUAL(amas_aid_engineering_verdict(AMAS_AID_TEAM_ATMOS, 0, 0)[1], AMAS_AID_FALSE_CALL, "An 811 call with no damage was not a false call.")

/// The Maverick copies of the 911 call names still match Skyrat's
/datum/unit_test/amas_aid/call_names

/datum/unit_test/amas_aid/call_names/Run()
	for(var/call_name in list(AMAS_AID_911_POLICE, AMAS_AID_911_ATMOS, AMAS_AID_911_EMT))
		TEST_ASSERT(call_name in GLOB.call911_do_and_do_not, "The 911 call \"[call_name]\" no longer matches Skyrat's call names, so AMAS would not answer it.")

/// A refusal holds the department off for a while, and a false 911 call costs the station
/datum/unit_test/amas_aid/refusals

/datum/unit_test/amas_aid/refusals/Run()
	var/list/old_wanted = SSamas.wanted
	var/list/old_cooldowns = SSamas.aid_cooldowns
	SSamas.wanted = list()
	SSamas.aid_cooldowns = list()
	var/datum/bank_account/cargo = SSeconomy.get_dep_account(ACCOUNT_CAR)
	var/old_balance = cargo.account_balance

	TEST_ASSERT_EQUAL(SSamas.request_aid(AMAS_AID_TEAM_SWAT, null, "test"), AMAS_AID_DENY, "CentCom sent SWAT with nothing on record.")
	TEST_ASSERT(SSamas.aid_wait(AMAS_AID_SECURITY) > 0, "A refused request did not hold security off.")
	TEST_ASSERT_EQUAL(SSamas.request_aid(AMAS_AID_TEAM_ERT, null, "test"), AMAS_AID_DENY, "A request during the wait was not refused.")

	cargo.account_balance = AMAS_AID_FALSE_CALL_FINE + 5000
	TEST_ASSERT_EQUAL(SSamas.request_aid(AMAS_AID_TEAM_EMTS, null, "test"), AMAS_AID_FALSE_CALL, "A 911 call with no casualties was not a false call.")
	TEST_ASSERT_EQUAL(cargo.account_balance, 5000, "The false call fine did not come out of the cargo budget.")

	TEST_ASSERT_EQUAL(length(SSamas.aid_requests), 0, "A refused request was kept open.")
	cargo.account_balance = old_balance
	SSamas.wanted = old_wanted
	SSamas.aid_cooldowns = old_cooldowns

/// Every medical and engineering role builds an automaton with the right brain, and it goes home with its own line
/datum/unit_test/amas_aid/relief_members

/datum/unit_test/amas_aid/relief_members/Run()
	for(var/role in GLOB.amas.aid_kits)
		var/list/kit = GLOB.amas.aid_kits[role]
		var/mob/living/carbon/human/member = SSamas.make_aid_member(run_loc_floor_bottom_left, role)
		TEST_ASSERT_NOTNULL(member, "No automaton was made for [role].")
		allocated += member
		var/datum/amas_brain/brain = SSamas.brain_of(member)
		STOP_PROCESSING(SSprocessing, brain)
		TEST_ASSERT(istype(brain, kit[2]), "[role] got the wrong brain: [brain?.type].")
		TEST_ASSERT_EQUAL(brain.relief_role, role, "[role] does not know what it came to do.")
		TEST_ASSERT(findtext(member.real_name, kit[4]) == 1, "[role] is not named for the role: [member.real_name].")
		amas_aid_pull_out(member, "Test line.", "the test")
		TEST_ASSERT(brain.leaving, "[role] did not head home when its team pulled out.")
