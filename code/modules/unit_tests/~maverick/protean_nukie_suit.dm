/// A protean given a nuke ops MODsuit by an outfit wears it switched on, sealed and in the suit's own look
/datum/unit_test/protean_nukie_suit

/// The lone op full kit, minus the uplink, implants and base loading that post_equip does
/datum/outfit/protean_nukie_suit_test
	name = "Protean nukie suit test"
	uniform = /obj/item/clothing/under/syndicate
	shoes = /obj/item/clothing/shoes/combat
	gloves = /obj/item/clothing/gloves/combat
	ears = /obj/item/radio/headset/syndicate/alt
	glasses = /obj/item/clothing/glasses/night
	mask = /obj/item/clothing/mask/gas/syndicate
	back = /obj/item/mod/control/pre_equipped/nuclear
	r_pocket = /obj/item/tank/internals/emergency_oxygen/engi
	internals_slot = ITEM_SLOT_RPOCKET
	belt = /obj/item/storage/belt/military
	box = /obj/item/storage/box/survival/syndie
	backpack_contents = list(
		/obj/item/pen/edagger = 1,
	)

/datum/unit_test/protean_nukie_suit/Run()
	var/mob/living/carbon/human/consistent/operative = allocate(/mob/living/carbon/human/consistent)
	operative.set_species(/datum/species/protean)
	var/datum/species/protean/species = operative.dna.species
	operative.equip_species_outfit(/datum/outfit/protean_nukie_suit_test)

	var/obj/item/mod/control/pre_equipped/protean/suit = species.species_modsuit
	TEST_ASSERT_NOTNULL(suit, "The protean has no suit")
	TEST_ASSERT_EQUAL(operative.back, suit, "The protean is not wearing its own suit on its back")
	TEST_ASSERT(istype(suit.stored_modsuit, /obj/item/mod/control/pre_equipped/nuclear), "The protean did not take in the nuke ops suit. Stored: [suit.stored_modsuit || "nothing"]")
	TEST_ASSERT_EQUAL(suit.skin, "syndicate", "The protean suit did not take the nuke ops suit's look")
	TEST_ASSERT(suit.active, "The protean suit did not switch on")
	TEST_ASSERT(locate(/obj/item/mod/module/jetpack) in suit.modules, "The protean suit has no jetpack after taking in the nuke ops suit")

	var/obj/item/helmet = suit.get_part_from_slot(ITEM_SLOT_HEAD)
	TEST_ASSERT_NOTNULL(helmet, "The protean suit has no helmet")
	TEST_ASSERT_EQUAL(operative.head, helmet, "The protean suit's helmet is not on the protean's head. Head: [operative.head || "nothing"]")
	TEST_ASSERT(suit.get_part_datum(helmet).sealed, "The protean suit's helmet is not sealed")
	TEST_ASSERT_EQUAL(helmet.icon_state, "syndicate-helmet-sealed", "The protean suit's helmet has the wrong look")

	// The visor is the nuke ops suit's built-in optical suite, drawn over the sealed helmet
	var/obj/item/mod/module/welding/syndicate/visor = locate() in suit.modules
	TEST_ASSERT_NOTNULL(visor, "The protean suit did not take the nuke ops suit's visor module")
	var/mutable_appearance/draw_target = mutable_appearance(helmet.worn_icon || helmet.icon, helmet.worn_icon_state || helmet.icon_state)
	var/mutable_appearance/standing = mutable_appearance()
	var/list/helmet_overlays = helmet.separate_worn_overlays(standing, draw_target, FALSE, helmet.worn_icon || helmet.icon)
	var/found_visor = FALSE
	for(var/mutable_appearance/overlay as anything in helmet_overlays)
		if(findtext(overlay.icon_state, "module_armorbooster"))
			found_visor = TRUE
			break
	TEST_ASSERT(found_visor, "The protean suit's helmet does not draw the visor")

	// The nuke ops suit pins its jetpack and jump jet for whoever wears it
	var/operative_ref = REF(operative)
	for(var/obj/item/mod/module/module in suit.modules)
		if(istype(module, /obj/item/mod/module/jetpack/advanced) || istype(module, /obj/item/mod/module/jump_jet))
			TEST_ASSERT(module.pinned_to[operative_ref], "[module] is not pinned on the protean suit")
