/// A test human in a gas mask, wearing an ID card made out to someone else
/proc/amas_test_masked_with_id(turf/spot, real_name, card_name)
	var/mob/living/carbon/human/person = amas_test_person(spot, real_name)
	var/obj/item/clothing/under/color/grey/jumpsuit = new(person) // The ID slot needs a uniform
	person.equip_to_slot_or_del(jumpsuit, ITEM_SLOT_ICLOTHING)
	var/obj/item/clothing/mask/gas/mask = new(person)
	person.equip_to_slot_or_del(mask, ITEM_SLOT_MASK)
	var/obj/item/card/id/advanced/card = new(person)
	card.registered_name = card_name
	card.update_label()
	person.equip_to_slot_or_del(card, ITEM_SLOT_ID)
	return person

/// A killer wearing the warden's ID with their face hidden stays an unidentified suspect, and the warden's record stays clean
/datum/unit_test/amas_stolen_id

/datum/unit_test/amas_stolen_id/Run()
	amas_test_reset_wanted()
	var/datum/record/crew/warden_record = new(name = "Warden Identity Test", rank = JOB_WARDEN, trim = JOB_WARDEN)
	var/mob/living/carbon/human/killer = amas_test_masked_with_id(run_loc_floor_bottom_left, "Killer Identity Test", "Warden Identity Test")
	allocated += killer

	TEST_ASSERT_EQUAL(killer.get_id_name(""), "Warden Identity Test", "The test ID card is not made out to the warden.")
	TEST_ASSERT_EQUAL(amas_seen_name(killer), "Unknown", "AMAS took a masked killer for the name on their ID card.")
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(killer)
	TEST_ASSERT_EQUAL(entry.name, "Unknown", "The wanted entry went under the name on a stolen ID card.")
	TEST_ASSERT_EQUAL(entry.id_shown, "Warden Identity Test", "The wanted entry did not note the ID card the suspect showed.")

	entry.add_charge("Murder", 2, "a test", killer)
	TEST_ASSERT_EQUAL(length(warden_record.crimes), 0, "Charges against a masked killer landed on the warden's record.")
	TEST_ASSERT_NOTEQUAL(warden_record.wanted_status, WANTED_ARREST, "The warden was set to arrest for a crime done in their stolen ID.")
	TEST_ASSERT(!findtext(entry.spoken_name(), "Warden"), "Security radio would name the warden for a masked killer.")
	TEST_ASSERT_EQUAL(entry.announced_name(), "UNIDENTIFIED SUSPECT", "A lock-on banner would name someone for a masked killer.")
	var/mob/living/carbon/human/real_warden = amas_test_person(get_step(run_loc_floor_bottom_left, EAST), "Warden Identity Test")
	allocated += real_warden
	TEST_ASSERT_NULL(SSamas.find_wanted(real_warden), "The real warden's face matched the masked killer's charges.")

	// The mask comes off in front of a unit: the charges move to the killer's real name
	var/obj/item/mask = killer.wear_mask
	killer.dropItemToGround(mask)
	qdel(mask)
	TEST_ASSERT_EQUAL(amas_seen_name(killer), "Killer Identity Test", "Taking the mask off did not show the killer's face.")
	TEST_ASSERT_EQUAL(SSamas.find_wanted(killer), entry, "AMAS did not recognize the unmasked killer as the suspect it was tracking.")
	TEST_ASSERT_EQUAL(entry.name, "Killer Identity Test", "The charges did not move to the killer's real name.")
	TEST_ASSERT_EQUAL(length(warden_record.crimes), 0, "Identifying the killer put charges on the warden's record.")

	amas_test_reset_wanted()
	qdel(warden_record)

/// The AMAS core opens a record with a camera picture for a named suspect it can see on a station camera, and none without a camera
/datum/unit_test/amas_camera_record
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_camera_record/Run()
	amas_test_reset_wanted()
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)

	// No camera on them: no record, since the core has nothing to see them with
	var/mob/living/carbon/human/suspect = amas_test_person(run_loc_floor_bottom_left, "Stranger Identity Test")
	allocated += suspect
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(suspect)
	if(isnull(amas_camera_on(suspect)))
		entry.add_charge("Assault", 2, "a test", suspect)
		TEST_ASSERT_NULL(find_record("Stranger Identity Test"), "The core filed a record on someone no camera could see.")
	else
		TEST_NOTICE(src, "This map has a station camera over the test room, so the no-camera half was skipped.")

	// A camera on them: a record under their face's name, with the charges and a warrant
	var/obj/machinery/camera/camera = allocate(/obj/machinery/camera, get_step(run_loc_floor_bottom_left, NORTH))
	camera.c_tag = "Identity Test Camera"
	TEST_ASSERT_EQUAL(amas_camera_on(suspect), camera, "The test camera cannot see the suspect next to it.")
	entry.add_charge("Assault", 2, "a test", suspect)
	var/datum/record/crew/record = find_record("Stranger Identity Test")
	TEST_ASSERT_NOTNULL(record, "The core did not file a record on a suspect its camera could see.")
	TEST_ASSERT_NOTNULL(record.character_appearance, "The camera-filed record has no picture.")
	TEST_ASSERT_EQUAL(record.wanted_status, WANTED_ARREST, "The camera-filed record was not set to arrest at two stars.")
	TEST_ASSERT(length(record.crimes) >= 1, "The camera-filed record did not carry the charges.")
	TEST_ASSERT(findtext(record.security_note, "Identity Test Camera"), "The record does not say which camera filed it.")
	TEST_ASSERT_EQUAL(record.dna_string, "Unknown", "A camera read someone's DNA.")

	// A masked suspect under someone else's card gets no record at all, under either name
	var/mob/living/carbon/human/masked = amas_test_masked_with_id(get_step(run_loc_floor_bottom_left, EAST), "Masked Identity Test", "Card Identity Test")
	allocated += masked
	var/datum/amas_wanted/masked_entry = SSamas.get_or_make_wanted(masked)
	masked_entry.add_charge("Assault", 2, "a test", masked)
	TEST_ASSERT_NULL(find_record("Card Identity Test"), "The core filed a record under the name on a masked suspect's card.")
	TEST_ASSERT_NULL(find_record("Masked Identity Test"), "The core filed a record under a face it could not see.")
#ifdef WANTED_EXECUTE
	TEST_ASSERT_NOTNULL(masked.GetComponent(/datum/component/person_of_interest), "The core did not flag a masked suspect on camera as a person of interest.")
	qdel(masked.GetComponent(/datum/component/person_of_interest))
#endif

	amas_test_reset_wanted()
	qdel(record)

/datum/unit_test/amas_camera_record/Destroy()
	SSamas.ai_core = old_core
	old_core = null
	return ..()

#ifdef WANTED_EXECUTE
/// A locked-on suspect gets a death warrant on their record, but never under the name on a stolen card
/datum/unit_test/amas_death_warrant
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_death_warrant/Run()
	amas_test_reset_wanted()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	allocate(/obj/machinery/camera, get_step(run_loc_floor_bottom_left, NORTH))
	var/datum/record/crew/warden_record = new(name = "Warden Warrant Test", rank = JOB_WARDEN, trim = JOB_WARDEN)

	var/mob/living/carbon/human/killer = amas_test_masked_with_id(run_loc_floor_bottom_left, "Killer Warrant Test", "Warden Warrant Test")
	allocated += killer
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(killer)
	entry.add_charge("Murder", 2, "a test", killer)
	entry.locked_on = TRUE
	TEST_ASSERT(!SSamas.file_death_warrant(entry), "AMAS filed a death warrant on a suspect it could not name.")
	TEST_ASSERT_NOTEQUAL(warden_record.wanted_status, WANTED_EXECUTE, "The warden got a death warrant for a killer wearing their card.")

	// The face shows on camera: the warrant goes on the killer's own record
	var/obj/item/mask = killer.wear_mask
	killer.dropItemToGround(mask)
	qdel(mask)
	TEST_ASSERT_EQUAL(SSamas.find_wanted(killer), entry, "AMAS did not recognize the unmasked killer.")
	var/datum/record/crew/killer_record = find_record("Killer Warrant Test")
	TEST_ASSERT_NOTNULL(killer_record, "The core did not file a record on the unmasked killer.")
	TEST_ASSERT_NOTEQUAL(killer_record.wanted_status, WANTED_EXECUTE, "AMAS filed a death warrant at green alert.")

	// Amber alert: the next round of paperwork files the warrant
	SSsecurity_level.set_level(SEC_LEVEL_AMBER, FALSE)
	SSamas.core_paperwork(entry, force = TRUE)
	TEST_ASSERT_EQUAL(killer_record.wanted_status, WANTED_EXECUTE, "A locked-on suspect did not get a death warrant once identified at amber alert.")
	TEST_ASSERT_NOTNULL(killer_record.death_warrant_reason, "The death warrant has no reason on it.")
	TEST_ASSERT_NOTEQUAL(warden_record.wanted_status, WANTED_EXECUTE, "The warden got a death warrant for a killer wearing their card.")

	amas_test_reset_wanted()
	qdel(warden_record)
	// The wanted order took the record's photo, and a crew record's Destroy cannot delete its own photo list
	killer_record.delete_photos("photo_front")
	killer_record.delete_photos("photo_side")
	qdel(killer_record)

/datum/unit_test/amas_death_warrant/Destroy()
	SSsecurity_level.set_level(SEC_LEVEL_GREEN, FALSE)
	SSamas.manual_alert_at = null
	SSamas.ai_core = old_core
	old_core = null
	return ..()
#endif

/// A suspect the core is still looking for stays linked to their charges on camera through a change of clothes, but not off camera
/datum/unit_test/amas_camera_connects_dots
	var/obj/machinery/amas_ai_core/old_core

/datum/unit_test/amas_camera_connects_dots/Run()
	amas_test_reset_wanted()
	old_core = SSamas.ai_core
	SSamas.ai_core = allocate(/obj/machinery/amas_ai_core, run_loc_floor_top_right)
	var/mob/living/carbon/human/killer = amas_test_person(run_loc_floor_bottom_left, "Killer Dots Test")
	allocated += killer
	var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(killer)
	entry.add_charge("Murder", 4, "a test", killer)
	// Out of sight of every unit for a while, then a mask and a new outfit
	entry.last_seen_at = world.time - AMAS_PURSUIT_MEMORY - 1 SECONDS
	var/obj/item/clothing/mask/gas/mask = allocate(/obj/item/clothing/mask/gas)
	killer.equip_to_slot_or_del(mask, ITEM_SLOT_MASK)
	var/obj/item/clothing/suit/apron/apron = allocate(/obj/item/clothing/suit/apron)
	killer.equip_to_slot_or_del(apron, ITEM_SLOT_OCLOTHING)
	TEST_ASSERT(entry.active, "The search ended before the test could look.")
	if(isnull(amas_camera_on(killer)))
		TEST_ASSERT_NULL(SSamas.find_wanted(killer), "AMAS knew a disguised suspect with no camera or unit on them.")
	var/obj/machinery/camera/camera = allocate(/obj/machinery/camera, get_step(run_loc_floor_bottom_left, NORTH))
	camera.c_tag = "Dots Test Camera"
	TEST_ASSERT_EQUAL(SSamas.find_wanted(killer), entry, "The core lost a disguised suspect walking under its camera.")
	amas_test_reset_wanted()

/datum/unit_test/amas_camera_connects_dots/Destroy()
	SSamas.ai_core = old_core
	old_core = null
	return ..()
