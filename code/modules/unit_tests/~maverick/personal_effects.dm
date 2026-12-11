/// The personal effects box goes in the bag even when the bag is already full, never into a hand.
/datum/unit_test/personal_effects_full_bag

/datum/unit_test/personal_effects_full_bag/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.equipOutfit(/datum/outfit/job/assistant/consistent)
	var/obj/item/storage/backpack/bag = target.back
	TEST_ASSERT(bag?.atom_storage, "The test mob has no bag")
	// Pack the bag until nothing else fits
	// Normal sized filler, because a backpack refuses anything bulkier (a toolbox never goes in)
	for(var/i in 1 to 30)
		var/obj/item/filler = new(null)
		filler.w_class = WEIGHT_CLASS_NORMAL
		if(!bag.atom_storage.attempt_insert(filler, target, messages = FALSE, force = STORAGE_FULLY_LOCKED))
			qdel(filler)
			break
	var/obj/item/pen/probe = new(null)
	TEST_ASSERT(!bag.atom_storage.attempt_insert(probe, target, messages = FALSE, force = STORAGE_FULLY_LOCKED), "The filler did not fill the bag, so this test proves nothing")
	qdel(probe)
	target.pack_personal_effects(list(/obj/item/pen, /obj/item/lighter, /obj/item/toy/figure/clown))
	var/obj/item/storage/box/personal_effects/box = locate() in bag
	TEST_ASSERT_NOTNULL(box, "The personal effects box is not in the bag")
	TEST_ASSERT(!target.is_holding(box), "The box ended up in a hand")
	TEST_ASSERT_EQUAL(length(box.contents), 3, "The box lost an item")
