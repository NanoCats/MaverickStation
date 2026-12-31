/// Obvious antagonist gear in plain sight puts someone straight onto the wanted list, with a callout, and costumes do not
/datum/unit_test/amas_threats

/datum/unit_test/amas_threats/Run()
	amas_test_reset_wanted()
	SSamas.threat_callouts.Cut()
	// The table is sorted most dangerous first
	var/datum/amas_threat/first = GLOB.amas.threats[1]
	var/datum/amas_threat/last = GLOB.amas.threats[length(GLOB.amas.threats)]
	TEST_ASSERT(first.stars >= last.stars, "Threats are not sorted most dangerous first.")

	var/mob/living/carbon/human/person = amas_test_person(locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z), "Threat Test")
	allocated += person
	TEST_ASSERT_NULL(amas_threat_on(person), "Someone in plain clothes counted as a threat.")

	// A costume is not a wizard, the real robe is
	var/obj/item/clothing/suit/wizrobe/fake/costume = allocate(/obj/item/clothing/suit/wizrobe/fake)
	person.equip_to_slot_if_possible(costume, ITEM_SLOT_OCLOTHING)
	TEST_ASSERT_NULL(amas_threat_on(person), "A wizard costume counted as a wizard.")
	qdel(costume)
	var/obj/item/clothing/suit/wizrobe/robe = allocate(/obj/item/clothing/suit/wizrobe)
	person.equip_to_slot_if_possible(robe, ITEM_SLOT_OCLOTHING)
	TEST_ASSERT(istype(amas_threat_on(person), /datum/amas_threat/wizard), "A real wizard robe did not count as a wizard.")
	qdel(robe)

	// A switched off energy sword in hand gives nothing away, a lit one does
	var/obj/item/melee/energy/sword/saber/sword = allocate(/obj/item/melee/energy/sword/saber)
	person.put_in_hands(sword)
	TEST_ASSERT_NULL(amas_threat_on(person), "A switched off energy sword counted as a threat.")
	sword.attack_self(person)
	TEST_ASSERT(istype(amas_threat_on(person), /datum/amas_threat/syndicate), "A lit energy sword did not count as a syndicate agent.")
	qdel(sword)

	// A nuclear operative MODsuit only counts once deployed
	var/obj/item/mod/control/pre_equipped/nuclear/modsuit = allocate(/obj/item/mod/control/pre_equipped/nuclear)
	person.equip_to_slot_if_possible(modsuit, ITEM_SLOT_BACK)
	TEST_ASSERT_NULL(amas_threat_on(person), "A folded up MODsuit on the back counted as a nuclear operative.")
	// Switched off, but with its chestplate out, it still shows. A protean wears theirs like this.
	var/obj/item/chestplate = modsuit.get_part_from_slot(ITEM_SLOT_OCLOTHING)
	TEST_ASSERT(modsuit.deploy(null, chestplate, instant = TRUE), "The test could not put the MODsuit's chestplate on.")
	TEST_ASSERT(istype(amas_threat_on(person), /datum/amas_threat/nuclear_operative), "A switched off syndicate MODsuit with its chestplate out did not count as a nuclear operative.")
	modsuit.retract(null, chestplate, instant = TRUE)
	TEST_ASSERT_NULL(amas_threat_on(person), "A folded up MODsuit counted as a nuclear operative after its chestplate went back.")
	modsuit.active = TRUE
	TEST_ASSERT(istype(amas_threat_on(person), /datum/amas_threat/nuclear_operative), "A deployed syndicate MODsuit did not count as a nuclear operative.")

	// A Security Officer on the crew manifest in the same suit is crew in odd gear, not a nukie (Aeri). An operative's own card is not.
	var/obj/item/card/id/advanced/badge = allocate(/obj/item/card/id/advanced)
	badge.registered_name = "Threat Test"
	SSid_access.apply_trim_to_card(badge, /datum/id_trim/job/security_officer)
	if(person.wear_id)
		qdel(person.wear_id)
	if(isnull(person.w_uniform))
		person.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING)
	person.equip_to_slot_if_possible(badge, ITEM_SLOT_ID)
	TEST_ASSERT_EQUAL(person.wear_id, badge, "The test could not put the ID card on.")
	TEST_ASSERT_EQUAL(badge.get_trim_assignment(), JOB_SECURITY_OFFICER, "The test ID card did not read as a Security Officer.")
	TEST_ASSERT(istype(amas_threat_on(person), /datum/amas_threat/nuclear_operative), "A station ID with no crew record behind it explained away a syndicate MODsuit.")
	var/datum/record/crew/record = new(name = "Threat Test", rank = "Security Officer")
	TEST_ASSERT_NULL(amas_threat_on(person), "A Security Officer on the crew manifest counted as a nuclear operative for wearing a syndicate MODsuit.")
	SSid_access.apply_trim_to_card(badge, /datum/id_trim/chameleon/operative)
	TEST_ASSERT(istype(amas_threat_on(person), /datum/amas_threat/nuclear_operative), "A Syndicate Operative card explained away a syndicate MODsuit.")
	qdel(record)
	qdel(badge)
	// An antagonist role backs the suit up, so this reads as the real thing and not looted gear (see amas_threat_backed_up)
	person.mind_initialize()
	person.mind.add_antag_datum(/datum/antagonist/custom)

	// Nobody around to see it: nothing happens
	var/datum/amas_threat/nukie = amas_threat_on(person)
	TEST_ASSERT(!SSamas.threat_seen(person, nukie), "A threat with nobody watching was called in.")
	TEST_ASSERT_NULL(SSamas.find_wanted(person), "A threat with nobody watching got stars.")

	// An officer sees it: five stars at once
	var/datum/job/job = SSjob.get_job_type(/datum/job/security_officer)
	var/mob/living/carbon/human/officer_body = create_amas_automaton(run_loc_floor_bottom_left, job)
	allocated += officer_body
	var/datum/amas_brain/security/officer = new(officer_body, run_loc_floor_bottom_left, null, job)
	STOP_PROCESSING(SSprocessing, officer)
	var/notice_key = "[REF(person)]|[nukie.name]"
	TEST_ASSERT(!SSamas.threat_seen(person, nukie), "An officer called in a nuclear operative the instant it came into view.")
	TEST_ASSERT(SSamas.threat_noticing[notice_key] > world.time, "An officer looking at a nuclear operative did not start taking it in.")
	SSamas.threat_noticing[notice_key] = world.time
	TEST_ASSERT(SSamas.threat_seen(person, nukie), "An officer looking right at a nuclear operative did not call it in.")
	var/datum/amas_wanted/entry = SSamas.find_wanted(person)
	TEST_ASSERT_NOTNULL(entry, "A sighted nuclear operative is not wanted.")
	TEST_ASSERT_EQUAL(entry.stars, nukie.stars, "A sighted nuclear operative got the wrong number of stars.")
	// The same sighting again does not stack or repeat
	TEST_ASSERT(!SSamas.threat_seen(person, nukie), "The same threat was called in twice in a row.")
	TEST_ASSERT_EQUAL(entry.stars, nukie.stars, "Seeing the same threat again added stars.")

	// Anyone else sees it: they shout the callout and radio it in
	amas_test_reset_wanted()
	SSamas.threat_callouts.Cut()
	qdel(officer) // The body stays, but nobody is behind its eyes
	var/datum/job/assistant = SSjob.get_job_type(/datum/job/assistant)
	var/mob/living/carbon/human/witness_body = create_amas_automaton(run_loc_floor_bottom_left, assistant)
	allocated += witness_body
	var/datum/amas_brain/generic/witness = new(witness_body, run_loc_floor_bottom_left, null, assistant)
	STOP_PROCESSING(SSprocessing, witness)
	TEST_ASSERT(!SSamas.threat_seen(person, nukie), "A crew automaton called in a nuclear operative the instant it came into view.")
	SSamas.threat_noticing[notice_key] = world.time
	TEST_ASSERT(SSamas.threat_seen(person, nukie), "A crew automaton looking at a nuclear operative did not call it in.")
	TEST_ASSERT_NOTNULL(witness.calling_in, "The witness did not start a call.")
	TEST_ASSERT_EQUAL(witness.calling_in.callout, "NUKIE", "The witness call has the wrong callout.")
	witness.calling_in.complete()
	entry = SSamas.find_wanted(person)
	TEST_ASSERT_NOTNULL(entry, "A radioed sighting did not make them wanted.")
	TEST_ASSERT_EQUAL(entry.stars, nukie.stars, "A radioed sighting gave the wrong number of stars.")
	amas_test_reset_wanted()
	SSamas.threat_callouts.Cut()
	SSamas.threat_noticing.Cut()
	SSamas.threat_noticing_checked.Cut()

/// A nukie callout makes the AMAS core call red alert, but only while AMAS runs the station
/datum/unit_test/amas_nukie_alert
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_nukie_alert/Run()
	old_core = SSamas.ai_core
	var/obj/machinery/amas_ai_core/core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	SSamas.ai_core = core
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	TEST_ASSERT(SSamas.runs_the_station(), "AMAS does not run the station with its core up and nobody in command.")
	TEST_ASSERT(!SSamas.threat_called_in("SYNDIE", run_loc_floor_bottom_left), "A syndie callout raised the alert.")
	TEST_ASSERT(SSamas.threat_called_in("NUKIE", run_loc_floor_bottom_left), "A nukie callout did not raise the alert.")
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_RED, "A nukie callout did not make it red alert.")

	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	core.dead = TRUE
	TEST_ASSERT(!SSamas.threat_called_in("NUKIE", run_loc_floor_bottom_left), "A dead core raised the alert.")
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_GREEN, "The alert went up with the core dead.")

/datum/unit_test/amas_nukie_alert/Destroy()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.ai_core = old_core
	old_core = null
	return ..()

/// The AMAS core answers explosions and alarms: a radio call, officers sent to look, and a higher alert for blasts
/datum/unit_test/amas_station_alarms
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_station_alarms/Run()
	amas_test_reset_wanted()
	old_core = SSamas.ai_core
	var/obj/machinery/amas_ai_core/core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	SSamas.ai_core = core
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.alarm_cooldowns = list()
	SSamas.last_station_explosion = 0
	TEST_ASSERT(SSamas.runs_the_station(), "AMAS does not run the station with its core up and nobody in command.")

	var/turf/start = run_loc_floor_bottom_left
	var/turf/blast = locate(start.x + 4, start.y + 2, start.z)
	var/datum/amas_brain/security/officer = amas_test_responder(start, /datum/job/security_officer, /datum/amas_brain/security)
	allocated += officer.body

	SSamas.answer_explosion(blast)
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_BLUE, "One explosion did not raise the alert to blue.")
	TEST_ASSERT(istype(officer.current_task, /datum/amas_task/respond), "No officer was sent to the explosion.")
	TEST_ASSERT_EQUAL(officer.current_task.target, blast, "The officer was sent somewhere other than the blast.")

	SSamas.answer_explosion(blast)
	TEST_ASSERT_EQUAL(SSsecurity_level.get_current_level_as_number(), SEC_LEVEL_AMBER, "A second explosion soon after did not raise the alert to amber.")

	// The same alarm in the same room is answered once per cooldown
	TEST_ASSERT(SSamas.alarm_off_cooldown(start, ALARM_MOTION), "A fresh motion alarm was on cooldown.")
	TEST_ASSERT(!SSamas.alarm_off_cooldown(start, ALARM_MOTION), "A repeat motion alarm was not on cooldown.")

	var/area/bridge = GLOB.areas_by_type[/area/station/command/bridge]
	if(bridge) // Small test maps have no bridge
		TEST_ASSERT(amas_is_secure_area(bridge), "The bridge does not count as a secure room.")

/datum/unit_test/amas_station_alarms/Destroy()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.alarm_cooldowns = list()
	SSamas.last_station_explosion = 0
	SSamas.ai_core = old_core
	old_core = null
	return ..()
