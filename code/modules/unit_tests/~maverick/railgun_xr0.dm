// The FLUX XR-0 forms each slug from its protean wielder's own metal. These tests check that it charges exactly once
// per slug it actually makes, never makes a slug for free, never starves its wielder, and only answers to whoever holds it.
// Timers are not waited on: each test calls the timer's callback itself, the way the timer would.

/datum/unit_test/railgun_xr0
	abstract_type = /datum/unit_test/railgun_xr0

/// Makes a protean holding a fresh XR-0, with the given refactory metal (in sheets).
/datum/unit_test/railgun_xr0/proc/xr0_protean(metal = 5)
	var/mob/living/carbon/human/consistent/protean = allocate(/mob/living/carbon/human/consistent)
	protean.set_species(/datum/species/protean)
	var/obj/item/organ/stomach/protean/refactory = protean.get_organ_slot(ORGAN_SLOT_STOMACH)
	refactory.metal = metal
	return protean

/datum/unit_test/railgun_xr0/proc/xr0_refactory(mob/living/carbon/human/protean)
	return protean.get_organ_slot(ORGAN_SLOT_STOMACH)

/// Fires the waiting slug without a target: the chamber empties and the gun starts forming the next one.
/datum/unit_test/railgun_xr0/proc/xr0_spend_slug(obj/item/gun/railgun_prototype/gun)
	QDEL_NULL(gun.chambered.loaded_projectile)
	gun.start_synthesis()

/// Tungsten costs 0.25 sheets, and the gun never takes metal that would leave the wielder starving (0.5 sheets or less).
/datum/unit_test/railgun_xr0/metal_thresholds

/datum/unit_test/railgun_xr0/metal_thresholds/Run()
	var/list/expected_by_metal = list("0.5" = FALSE, "0.75" = FALSE, "1" = TRUE)
	for(var/metal_text in expected_by_metal)
		var/metal = text2num(metal_text)
		var/mob/living/carbon/human/protean = xr0_protean(metal)
		var/obj/item/organ/stomach/protean/refactory = xr0_refactory(protean)
		var/obj/item/gun/railgun_prototype/gun = allocate(/obj/item/gun/railgun_prototype)
		protean.put_in_hands(gun)
		xr0_spend_slug(gun)
		var/should_form = expected_by_metal[metal_text]
		TEST_ASSERT_EQUAL(!isnull(gun.synth_timer), should_form, "At [metal] sheets the XR-0 [should_form ? "did not start" : "started"] forming a tungsten slug")
		gun.finish_synthesis()
		TEST_ASSERT_EQUAL(!isnull(gun.chambered.loaded_projectile), should_form, "At [metal] sheets the XR-0 [should_form ? "made no" : "made a"] tungsten slug")
		TEST_ASSERT_EQUAL(refactory.metal, should_form ? metal - 0.25 : metal, "At [metal] sheets the XR-0 charged the wrong amount for a tungsten slug")

/// Ion costs a full sheet, so it needs more than 1.5 sheets.
/datum/unit_test/railgun_xr0/ion_cost

/datum/unit_test/railgun_xr0/ion_cost/Run()
	var/mob/living/carbon/human/protean = xr0_protean(1.5)
	var/obj/item/organ/stomach/protean/refactory = xr0_refactory(protean)
	var/obj/item/gun/railgun_prototype/gun = allocate(/obj/item/gun/railgun_prototype)
	protean.put_in_hands(gun)
	gun.reform_slug(/obj/projectile/bullet/railgun/ion, protean)
	TEST_ASSERT(!gun.switching, "The XR-0 started an ion re-form that would starve its wielder")
	TEST_ASSERT_EQUAL(refactory.metal, 1.5, "A refused ion re-form charged metal")

	refactory.metal = 1.75
	gun.reform_slug(/obj/projectile/bullet/railgun/ion, protean)
	TEST_ASSERT(gun.switching, "The XR-0 did not start an ion re-form the wielder could pay for")
	gun.finish_reform()
	TEST_ASSERT(istype(gun.chambered.loaded_projectile, /obj/projectile/bullet/railgun/ion), "The ion re-form made no ion slug")
	TEST_ASSERT_EQUAL(refactory.metal, 0.75, "The ion re-form did not charge exactly one sheet")

/// A starving wielder cannot fire, form or re-form, but keeps the slug already in the rails.
/datum/unit_test/railgun_xr0/starving

/datum/unit_test/railgun_xr0/starving/Run()
	var/mob/living/carbon/human/protean = xr0_protean(0.4)
	var/obj/item/organ/stomach/protean/refactory = xr0_refactory(protean)
	var/obj/item/gun/railgun_prototype/gun = allocate(/obj/item/gun/railgun_prototype)
	protean.put_in_hands(gun)
	var/obj/projectile/waiting = gun.chambered.loaded_projectile
	TEST_ASSERT_NOTNULL(waiting, "The XR-0 started without a slug")
	TEST_ASSERT(!gun.can_shoot(), "A starving protean can fire the XR-0")
	TEST_ASSERT(!gun.can_reform(protean), "A starving protean can re-form the XR-0's slug")
	TEST_ASSERT_EQUAL(gun.chambered.loaded_projectile, waiting, "Starving lost the slug already in the rails")

	// Recovery: after eating, the trigger tries the waiting slug again.
	xr0_spend_slug(gun)
	TEST_ASSERT_NULL(gun.synth_timer, "A starving protean started forming a slug")
	refactory.metal = 5
	gun.shoot_with_empty_chamber(protean)
	TEST_ASSERT_NOTNULL(gun.synth_timer, "After eating, pulling the trigger did not start the waiting slug")
	gun.finish_synthesis()
	TEST_ASSERT_NOTNULL(gun.chambered.loaded_projectile, "After eating, the XR-0 made no slug")
	TEST_ASSERT_EQUAL(refactory.metal, 4.75, "After eating, the XR-0 charged the wrong amount")

/// No refactory, no slugs.
/datum/unit_test/railgun_xr0/no_refactory

/datum/unit_test/railgun_xr0/no_refactory/Run()
	var/mob/living/carbon/human/protean = xr0_protean(5)
	var/obj/item/organ/stomach/protean/refactory = xr0_refactory(protean)
	var/obj/item/gun/railgun_prototype/gun = allocate(/obj/item/gun/railgun_prototype)
	protean.put_in_hands(gun)
	qdel(refactory)
	TEST_ASSERT_NULL(xr0_refactory(protean), "The test could not take out the refactory")
	TEST_ASSERT(!gun.can_shoot(), "The XR-0 can fire for a protean with no refactory")
	xr0_spend_slug(gun)
	TEST_ASSERT_NULL(gun.synth_timer, "The XR-0 started forming a slug for a protean with no refactory")
	gun.finish_synthesis()
	TEST_ASSERT_NULL(gun.chambered.loaded_projectile, "The XR-0 made a free slug for a protean with no refactory")

/// Putting the gun down mid-form stops the job. A late callback makes nothing and charges nothing.
/datum/unit_test/railgun_xr0/interrupted

/datum/unit_test/railgun_xr0/interrupted/Run()
	var/mob/living/carbon/human/protean = xr0_protean(5)
	var/obj/item/organ/stomach/protean/refactory = xr0_refactory(protean)
	var/obj/item/gun/railgun_prototype/gun = allocate(/obj/item/gun/railgun_prototype)
	protean.put_in_hands(gun)
	xr0_spend_slug(gun)
	TEST_ASSERT_NOTNULL(gun.synth_timer, "The XR-0 did not start forming after a shot")
	protean.dropItemToGround(gun)
	TEST_ASSERT_NULL(gun.synth_timer, "Putting the XR-0 down did not stop the slug forming")
	gun.finish_synthesis()
	TEST_ASSERT_NULL(gun.chambered.loaded_projectile, "A late callback made a slug with nobody holding the gun")
	TEST_ASSERT_EQUAL(refactory.metal, 5, "A late callback charged metal with nobody holding the gun")

	protean.put_in_hands(gun)
	TEST_ASSERT_NOTNULL(gun.synth_timer, "Picking the XR-0 back up did not start the slug again")
	gun.finish_synthesis()
	TEST_ASSERT_NOTNULL(gun.chambered.loaded_projectile, "The restarted slug was not made")
	TEST_ASSERT_EQUAL(refactory.metal, 4.75, "The restarted slug was not charged exactly once")

/// A re-form takes over from the slug forming after a shot: one job, one slug, one charge.
/datum/unit_test/railgun_xr0/overlap

/datum/unit_test/railgun_xr0/overlap/Run()
	var/mob/living/carbon/human/protean = xr0_protean(5)
	var/obj/item/organ/stomach/protean/refactory = xr0_refactory(protean)
	var/obj/item/gun/railgun_prototype/gun = allocate(/obj/item/gun/railgun_prototype)
	protean.put_in_hands(gun)
	xr0_spend_slug(gun)
	gun.reform_slug(/obj/projectile/bullet/railgun/hedp, protean)
	TEST_ASSERT(gun.switching, "The XR-0 did not start the re-form")
	TEST_ASSERT_NULL(gun.synth_timer, "The re-form left the old forming job running")
	gun.finish_synthesis() // a late callback from the old job
	TEST_ASSERT_NULL(gun.chambered.loaded_projectile, "The superseded job still made a slug")
	TEST_ASSERT_EQUAL(refactory.metal, 5, "The superseded job still charged metal")
	gun.finish_reform()
	TEST_ASSERT(istype(gun.chambered.loaded_projectile, /obj/projectile/bullet/railgun/hedp), "The re-form made no HEDP slug")
	TEST_ASSERT_EQUAL(refactory.metal, 4.5, "The re-form did not charge exactly one HEDP slug")
	TEST_ASSERT(gun.can_shoot(), "The XR-0 cannot fire after the re-form landed")

/// Only the holder can re-form, a re-form ends when the gun changes hands, and a new holder is never charged for it.
/// A failed re-form keeps the slug already in the rails.
/datum/unit_test/railgun_xr0/handoff

/datum/unit_test/railgun_xr0/handoff/Run()
	var/mob/living/carbon/human/first = xr0_protean(5)
	var/mob/living/carbon/human/second = xr0_protean(5)
	var/obj/item/organ/stomach/protean/first_refactory = xr0_refactory(first)
	var/obj/item/organ/stomach/protean/second_refactory = xr0_refactory(second)
	var/obj/item/gun/railgun_prototype/gun = allocate(/obj/item/gun/railgun_prototype)
	first.put_in_hands(gun)
	TEST_ASSERT(!gun.can_reform(second), "A protean who is not holding the XR-0 can re-form it")

	var/obj/projectile/waiting = gun.chambered.loaded_projectile
	gun.reform_slug(/obj/projectile/bullet/railgun/mauler, first)
	first.dropItemToGround(gun)
	TEST_ASSERT(!gun.switching, "Letting go of the XR-0 did not call off the re-form")
	second.put_in_hands(gun)
	gun.finish_reform() // a late callback
	TEST_ASSERT_EQUAL(gun.chambered.loaded_projectile, waiting, "The handoff lost or replaced the slug already in the rails")
	TEST_ASSERT_EQUAL(first_refactory.metal, 5, "The first holder was charged for a re-form that never landed")
	TEST_ASSERT_EQUAL(second_refactory.metal, 5, "The new holder was charged for someone else's re-form")

	// The person who asked is still holding it, but can no longer pay: the paid slug stays and nothing is charged.
	gun.reform_slug(/obj/projectile/bullet/railgun/ion, second)
	second_refactory.metal = 1
	gun.finish_reform()
	TEST_ASSERT_EQUAL(gun.chambered.loaded_projectile, waiting, "A failed re-form lost the slug already in the rails")
	TEST_ASSERT_EQUAL(second_refactory.metal, 1, "A failed re-form charged metal")
