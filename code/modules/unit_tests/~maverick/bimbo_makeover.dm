/// The Bimbonium overdose reality overwrite swaps the outfit, retrims the ID, and leaves pockets and access alone.
/datum/unit_test/bimbo_reality_overwrite

/datum/unit_test/bimbo_reality_overwrite/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.equipOutfit(/datum/outfit/job/assistant/consistent)
	qdel(target.wear_id)
	var/obj/item/card/id/advanced/card = new(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(card, ITEM_SLOT_ID, disable_warning = TRUE), "Could not equip the test ID")
	var/list/old_access = card.access.Copy()
	var/obj/item/pen/pocketed = new(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(pocketed, ITEM_SLOT_LPOCKET, disable_warning = TRUE), "Could not pocket the pen")
	var/obj/item/clothing/head/soft/cap = new(target)
	target.equip_to_slot_if_possible(cap, ITEM_SLOT_HEAD, disable_warning = TRUE)

	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.reality_overwrite()

	TEST_ASSERT(istype(target.w_uniform, /obj/item/clothing/under/stripper_outfit/bimbo), "Jumpsuit was not turned into the stripper outfit")
	TEST_ASSERT(istype(target.shoes, /obj/item/clothing/shoes/high_heels/bimbo), "Shoes were not turned into heels")
	TEST_ASSERT(istype(target.head, /obj/item/clothing/ears/kinky_headphones), "Hat was not turned into headphones")
	TEST_ASSERT(istype(target.wear_neck, /obj/item/clothing/neck/human_petcollar/bimbo), "No slut collar")
	TEST_ASSERT_EQUAL(card.assignment, BIMBO_ID_ASSIGNMENT, "The ID label still shows the old job")
	TEST_ASSERT_EQUAL(target.wear_id, card, "The ID card left its slot")
	TEST_ASSERT_EQUAL(card.trim_assignment_override, BIMBO_ID_ASSIGNMENT, "The ID was not retrimmed")
	TEST_ASSERT(card.access ~= old_access, "The overwrite changed ID access")
	TEST_ASSERT_EQUAL(target.l_store, pocketed, "The pocketed pen fell out")
	TEST_ASSERT_EQUAL(card.icon_state, "card_black", "A plain ID did not turn LustWish black")
	TEST_ASSERT_EQUAL(card.desc, BIMBO_ID_DESC, "The ID kept its old description")

/// With no ID on you at all, the overwrite makes one.
/datum/unit_test/bimbo_reality_overwrite_new_id

/datum/unit_test/bimbo_reality_overwrite_new_id/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.reality_overwrite()
	var/obj/item/card/id/advanced/card = target.get_idcard(hand_first = FALSE)
	TEST_ASSERT(istype(card), "No ID was made")
	TEST_ASSERT_EQUAL(card.registered_name, target.real_name, "The new ID is not registered to the target")
	TEST_ASSERT_EQUAL(card.assignment, BIMBO_ID_ASSIGNMENT, "The new ID does not read Slut")

/// The third reality overwrite is permanent: absolute trauma, intensity pinned at max.
/datum/unit_test/bimbo_hardcore_point_of_no_return

/datum/unit_test/bimbo_hardcore_point_of_no_return/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 30)
	bimbo.count_overwrite()
	bimbo.count_overwrite()
	TEST_ASSERT(!bimbo.hardcore, "Hardcore after only two overwrites")
	bimbo.count_overwrite()
	TEST_ASSERT(bimbo.hardcore, "The third overwrite did not make it permanent")
	TEST_ASSERT(target.has_trauma_type(/datum/brain_trauma/very_special/bimbo_hardcore), "No hardcore trauma")
	TEST_ASSERT_EQUAL(bimbo.get_intensity(), BIMBO_MAX_INTENSITY, "Hardcore did not pin intensity at max")

/// Three quick pulses melt your brain.
/datum/unit_test/bimbo_brainmelt

/datum/unit_test/bimbo_brainmelt/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 30)
	bimbo.register_pulse_hit()
	bimbo.register_pulse_hit()
	TEST_ASSERT(!bimbo.is_brainmelted(), "Brainmelted after two hits")
	bimbo.register_pulse_hit()
	TEST_ASSERT(bimbo.is_brainmelted(), "Three quick hits did not brainmelt")

/// The hardcore onset runs its stages and ends in the reality overwrite.
/datum/unit_test/bimbo_hardcore_onset

/datum/unit_test/bimbo_hardcore_onset/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.equipOutfit(/datum/outfit/job/assistant/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.onset_step = 1
	target.gain_trauma(/datum/brain_trauma/very_special/bimbo_hardcore, TRAUMA_RESILIENCE_ABSOLUTE)
	TEST_ASSERT(bimbo.transforming, "The onset did not start")
	TEST_ASSERT_EQUAL(bimbo.get_intensity(), 0, "The first shiver already had full cognitive effects")
	TEST_ASSERT_EQUAL(bimbo.get_reading_limit(), 0, "Reading was impaired before the mental change")
	sleep(3 SECONDS)
	TEST_ASSERT(!bimbo.transforming, "The onset never finished")
	TEST_ASSERT_EQUAL(bimbo.get_intensity(), BIMBO_MAX_INTENSITY, "The onset never reached full intensity")
	TEST_ASSERT_EQUAL(bimbo.bliss_fraction(), BIMBO_BLISS_PERMANENT, "Permanent bliss missing after onset")
	var/obj/item/card/id/card = target.get_idcard(hand_first = FALSE)
	TEST_ASSERT_EQUAL(card?.assignment, BIMBO_ID_ASSIGNMENT, "The onset did not end in a reality overwrite")

/// Gold cards stay gold, with their own description. Worn pieces that already fit the look stay on.
/datum/unit_test/bimbo_overwrite_keeps

/datum/unit_test/bimbo_overwrite_keeps/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/under/costume/maid/maid = new(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(maid, ITEM_SLOT_ICLOTHING, disable_warning = TRUE), "Could not put on the maid outfit")
	var/obj/item/card/id/advanced/gold/card = new(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(card, ITEM_SLOT_ID, disable_warning = TRUE), "Could not equip the gold ID")
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.reality_overwrite()
	TEST_ASSERT_EQUAL(target.w_uniform, maid, "The maid outfit was replaced")
	TEST_ASSERT_EQUAL(card.icon_state, "card_gold", "The gold ID lost its gold")
	TEST_ASSERT_EQUAL(card.desc, BIMBO_ID_GOLD_DESC, "The gold ID did not get the gold description")
	TEST_ASSERT_EQUAL(card.assignment, BIMBO_ID_ASSIGNMENT, "The gold ID does not read Slut")

/// Hardcore turns a fresh ID back, and the third overwrite path does not run the onset a second time.
/datum/unit_test/bimbo_hardcore_new_id

/datum/unit_test/bimbo_hardcore_new_id/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, 30)
	bimbo.reality_overwrite()
	bimbo.reality_overwrite()
	bimbo.reality_overwrite()
	TEST_ASSERT(bimbo.hardcore, "Three overwrites did not make it permanent")
	TEST_ASSERT(!bimbo.transforming, "The onset ran again after the third overwrite")
	var/obj/item/card/id/advanced/old_card = target.get_idcard(hand_first = FALSE)
	qdel(old_card)
	var/obj/item/card/id/advanced/new_card = new(target)
	new_card.assignment = "Assistant"
	TEST_ASSERT(target.equip_to_slot_if_possible(new_card, ITEM_SLOT_ID, disable_warning = TRUE), "Could not equip the new ID")
	bimbo.reslut_new_id()
	TEST_ASSERT_EQUAL(new_card.assignment, BIMBO_ID_ASSIGNMENT, "Hardcore let a new ID keep its job")

/// The overwrite only touches the ID you use. Spare cards in your bag and other people's cards stay as they were.
/datum/unit_test/bimbo_overwrite_own_id_only

/datum/unit_test/bimbo_overwrite_own_id_only/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.equipOutfit(/datum/outfit/job/assistant/consistent)
	qdel(target.wear_id)
	var/obj/item/card/id/advanced/worn = new(target)
	worn.registered_name = target.real_name
	TEST_ASSERT(target.equip_to_slot_if_possible(worn, ITEM_SLOT_ID, disable_warning = TRUE), "Could not equip the worn ID")
	var/obj/item/card/id/advanced/spare = new(target)
	spare.registered_name = target.real_name
	spare.assignment = "Assistant"
	var/obj/item/card/id/advanced/crew_card = new(target)
	crew_card.registered_name = "Someone Else"
	crew_card.assignment = "Cargo Technician"
	TEST_ASSERT(target.put_in_hands(crew_card), "Could not hold the crew card")

	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.reality_overwrite()
	TEST_ASSERT_EQUAL(worn.assignment, BIMBO_ID_ASSIGNMENT, "The worn ID did not turn")
	TEST_ASSERT_EQUAL(spare.assignment, "Assistant", "A spare ID in the bag turned")
	TEST_ASSERT_EQUAL(crew_card.assignment, "Cargo Technician", "Someone else's card turned")
	TEST_ASSERT_EQUAL(target.wear_neck.name, "collar - [BIMBO_ID_ASSIGNMENT]", "The collar name is redundant or wrong")

/// Bimbo-coded outfits fit the look, so the reality overwrite leaves them on. Ordinary job gear and mascot suits do not.
/datum/unit_test/bimbo_keeps_coded_outfits

/datum/unit_test/bimbo_keeps_coded_outfits/Run()
	var/list/kept = list(
		/obj/item/clothing/under/costume/ba_cheerleader,
		/obj/item/clothing/under/syndicate/ba_cheerleader,
		/obj/item/clothing/gloves/ba_cheerleader/command,
		/obj/item/clothing/shoes/sneakers/ba_cheerleader,
		/obj/item/clothing/under/costume/seifuku/red,
		/obj/item/clothing/under/rank/security/security_bunnysuit,
		/obj/item/clothing/head/playbunnyears/security,
		/obj/item/clothing/gloves/cat,
		/obj/item/clothing/gloves/ring/diamond,
	)
	for(var/path in kept)
		var/obj/item/piece = allocate(path)
		TEST_ASSERT(is_thematic_piece(piece), "[path] is not kept by the Bimbo overwrite")
	for(var/path in list(/obj/item/clothing/under/rank/security/officer, /obj/item/clothing/suit/costume/bunnysuit, /obj/item/clothing/shoes/jackboots))
		var/obj/item/piece = allocate(path)
		TEST_ASSERT(!is_thematic_piece(piece), "[path] is kept by the Bimbo overwrite but should not be")

/// A collar the overwrite leaves on gets locked on, like the slut collar. Other neck pieces still get swapped.
/datum/unit_test/bimbo_overwrite_locks_kept_collar

/datum/unit_test/bimbo_overwrite_locks_kept_collar/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/neck/kink_collar/collar = new(target)
	TEST_ASSERT(target.equip_to_slot_if_possible(collar, ITEM_SLOT_NECK, disable_warning = TRUE), "Could not put on the kink collar")
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.reality_overwrite()
	TEST_ASSERT_EQUAL(target.wear_neck, collar, "The kink collar was replaced")
	TEST_ASSERT(HAS_TRAIT(collar, TRAIT_NODROP), "The kept collar can still be taken off")
	TEST_ASSERT(collar.resistance_flags & INDESTRUCTIBLE, "The kept collar can still be destroyed")

	var/mob/living/carbon/human/consistent/scarfed = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/neck/scarf/scarf = new(scarfed)
	TEST_ASSERT(scarfed.equip_to_slot_if_possible(scarf, ITEM_SLOT_NECK, disable_warning = TRUE), "Could not put on the scarf")
	var/datum/component/bimbo/scarf_bimbo = scarfed.AddComponent(/datum/component/bimbo)
	scarf_bimbo.reality_overwrite()
	TEST_ASSERT(istype(scarfed.wear_neck, /obj/item/clothing/neck/human_petcollar/bimbo), "The scarf did not become the slut collar")
	TEST_ASSERT(!is_bimbo_lockable_collar(scarf), "A scarf counts as a collar")

/// A chemical-only holder has no quirk baseline to keep the component alive.
/datum/unit_test/bimbo_permanent_recovery

/datum/unit_test/bimbo_permanent_recovery/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo)
	bimbo.adjust_bonus(1)
	target.reagents.add_reagent(/datum/reagent/drug/aphrodisiac/camphor/pentacamphor, 2)
	for(var/index in 1 to BIMBO_HARDCORE_OVERWRITES)
		bimbo.count_overwrite()
	TEST_ASSERT(bimbo.hardcore, "The third overwrite did not stick")
	TEST_ASSERT(!bimbo.check_cure(), "Pentacamphor removed permanent Bimbo")
	TEST_ASSERT_EQUAL(target.GetComponent(/datum/component/bimbo), bimbo, "The trauma lost its component")
	TEST_ASSERT_EQUAL(bimbo.get_intensity(), BIMBO_MAX_INTENSITY, "Permanent intensity dropped")

/// Fashion matters even when the rest of the shift stops bothering you.
/datum/unit_test/bimbo_bliss_balance

/datum/unit_test/bimbo_bliss_balance/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/bimbo = target.AddComponent(/datum/component/bimbo, BIMBO_QUIRK_MIN_INTENSITY)
	bimbo.adjust_bonus(10)
	bimbo.count_overwrite()
	var/datum/mood/mood = target.mob_mood
	mood.positive_mood_modifier = 2
	mood.negative_mood_modifier = 1
	target.add_mood_event("bimbo_fashion", /datum/mood_event/bimbo_ugly_outfit)
	target.add_mood_event("bimbo_test", /datum/mood_event/bimbo_ugly_outfit)
	var/datum/mood_event/worry = mood.get_mood_event("bimbo_test")
	worry.mood_change = -20
	bimbo.update_bliss()
	var/datum/mood_event/bliss = mood.get_mood_event("bimbo_bliss")
	TEST_ASSERT_EQUAL(bliss?.mood_change, 8, "Bliss did not offset exactly 80 percent of the ordinary penalty")
	worry.hidden = TRUE
	bimbo.update_bliss()
	TEST_ASSERT_NULL(mood.get_mood_event("bimbo_bliss"), "Hidden worries or fashion granted bliss")
	bimbo.adjust_bonus(-10)
	TEST_ASSERT(bimbo.bliss_fraction() < BIMBO_BLISS_OVERWRITE, "Cured baseline retained overwrite bliss")

/// A failed first attempt teaches the controls, as does using an already open UI.
/datum/unit_test/bimbo_console_session

/datum/unit_test/bimbo_console_session/Run()
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	var/datum/component/bimbo/effect = user.AddComponent(/datum/component/bimbo, BIMBO_MAX_INTENSITY)
	var/obj/machinery/computer/crew/first = allocate(/obj/machinery/computer/crew)
	var/obj/machinery/computer/crew/second = allocate(/obj/machinery/computer/crew)
	TEST_ASSERT_EQUAL(effect.check_console(first, 100, FALSE, 1), COMPONENT_CANT_USE_MACHINE_INTERACT, "Unfamiliar console never challenged the user")
	TEST_ASSERT_EQUAL(effect.check_console(first, 100, TRUE, 1), NONE, "An open UI was blocked")
	TEST_ASSERT_EQUAL(effect.check_console(second, 100, FALSE, 100), NONE, "Confusion spread to another machine")
	effect.buttons_confused_until = 0
	TEST_ASSERT_EQUAL(effect.check_console(first, 100, FALSE, 1), NONE, "Repeated roll after confusion")
	effect.familiar_consoles.Cut()
	TEST_ASSERT_EQUAL(effect.check_console(first, 100, TRUE, 1), NONE, "A long session rerolled")
	TEST_ASSERT_EQUAL(effect.check_console(first, 100, FALSE, 1), NONE, "Reopening forgot a just-used machine")
	effect.suspended_until = world.time + 5 SECONDS
	TEST_ASSERT_EQUAL(effect.on_try_use_machine(user, second), NONE, "Emergency prevented machine use")

/datum/unit_test/bimbo_size_limits

/datum/unit_test/bimbo_size_limits/Run()
	TEST_ASSERT_EQUAL(bimbo_onset_size(1, 5, 8), 5, "Below floor")
	TEST_ASSERT_EQUAL(bimbo_onset_size(5, 5, 8), 6, "Already at floor")
	TEST_ASSERT_EQUAL(bimbo_onset_size(7, 5, 8), 8, "Above floor")
	TEST_ASSERT_EQUAL(bimbo_onset_size(8, 5, 8), 8, "Maximum exceeded")
	TEST_ASSERT_EQUAL(bimbo_onset_size(12, 5, 8), 12, "An existing size was reduced")

/datum/unit_test/bimbo_perks

/datum/unit_test/bimbo_perks/Run()
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent)
	TEST_ASSERT(!bimbo_quirk_allowed(null), "No preferences allowed the quirk")
	// Without the pref the quirk attaches like any quirk but does nothing
	TEST_ASSERT(user.add_quirk(/datum/quirk/bimbo), "Quirk refused to attach without a client")
	TEST_ASSERT_NULL(user.GetComponent(/datum/component/bimbo), "Quirk acted without the Bimbofication pref")
	user.remove_quirk(/datum/quirk/bimbo)
	var/datum/component/bimbo/effect = user.AddComponent(/datum/component/bimbo, 10, FALSE, "#AA1155")
	TEST_ASSERT(!effect.baffles_rift(), "Low intensity ignored a rift")
	user.clean_lips()
	TEST_ASSERT_EQUAL(user.lip_color, "#AA1155", "Washing removed permanent lipstick")
	effect.adjust_bonus(90)
	TEST_ASSERT(effect.baffles_rift(), "Maximum intensity comprehended a rift")
	var/obj/item/clothing/shoes/high_heels/shoes = allocate(/obj/item/clothing/shoes/high_heels)
	user.equip_to_slot_if_possible(shoes, ITEM_SLOT_FEET)
	effect.update_heels_mood()
	TEST_ASSERT(user.mob_mood.get_mood_event("bimbo_heels"), "Ordinary heels gave no mood benefit")
	// Keep player-authored records intact when a replacement card or a photo refresh repeats the update.
	var/datum/record/crew/record = new(past_general_records = "Station engineer", past_medical_records = "Allergies")
	allocated += record
	effect.update_contract(record)
	effect.update_contract(record)
	TEST_ASSERT_EQUAL(findtext(record.past_general_records, "Station engineer"), 1, "Existing history lost")
	TEST_ASSERT_EQUAL(length(splittext(record.past_general_records, "LustWish")), 2, "Employment line missing or duplicated")
	TEST_ASSERT_EQUAL(record.past_medical_records, "Allergies", "Medical record changed")

	for(var/path in list(/obj/item/clothing/gloves/color/yellow, /obj/item/clothing/suit/bio_suit, /obj/item/clothing/mask/breath))
		var/obj/item/gear = allocate(path)
		TEST_ASSERT(!effect.can_transform(gear), "Overwrite would remove [gear]")

	var/datum/preferences/prefs = new(new /datum/client_interface)
	prefs.write_preference(GLOB.preference_entries[/datum/preference/toggle/master_erp_preferences], FALSE)
	prefs.all_quirks = list(/datum/quirk/bimbo::name)
	prefs.check_bimbo_selection()
	TEST_ASSERT(!(/datum/quirk/bimbo::name in prefs.all_quirks), "An old save kept the point credit with master preference off")

	qdel(effect)
	user.clean_lips()
	TEST_ASSERT_NULL(user.lip_style, "Gloss stayed locked after recovery")
