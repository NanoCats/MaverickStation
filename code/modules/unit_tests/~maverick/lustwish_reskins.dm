/// LustWish headphones offer their styles in the loadout, take the picked one, and still show their on state afterwards
/datum/unit_test/lustwish_reskins

/datum/unit_test/lustwish_reskins/Run()
	var/mob/living/carbon/human/consistent/wearer = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/ears/kinky_headphones/phones = allocate(/obj/item/clothing/ears/kinky_headphones)
	TEST_ASSERT_EQUAL(length(phones.GetComponents(/datum/component/reskinable_item)), 1, "The headphones have no reskin component")

	var/datum/loadout_item/entry = GLOB.all_loadout_datums[/obj/item/clothing/ears/kinky_headphones]
	TEST_ASSERT_NOTNULL(entry, "The headphones are not in the loadout")
	entry.try_detect_reskin()
	TEST_ASSERT_EQUAL(length(entry.get_reskin_options()), 2, "The loadout does not offer both headphone styles")

	entry.on_equip_item(phones, list(INFO_RESKIN = "Teal"), wearer, null)
	TEST_ASSERT_EQUAL(phones.icon_state, "kinkphones_teal_off", "The headphones did not take the picked style")
	TEST_ASSERT(phones.color_changed, "The headphones still offer their old colour picker after the loadout pick")

	phones.kinky_headphones_on = TRUE
	phones.update_appearance()
	TEST_ASSERT_EQUAL(phones.icon_state, "kinkphones_teal_on", "The headphones lost their on state after the reskin")

	// The donator headphones only come in black
	var/obj/item/clothing/ears/kinky_headphones/sharkenning/donator_phones = allocate(/obj/item/clothing/ears/kinky_headphones/sharkenning)
	TEST_ASSERT_EQUAL(length(donator_phones.GetComponents(/datum/component/reskinable_item)), 0, "The donator headphones can be reskinned")

	// The second alt-click option on the buttplug still works once its colour is picked
	var/obj/item/clothing/sextoy/buttplug/plug = allocate(/obj/item/clothing/sextoy/buttplug)
	var/list/plug_reskins = plug.GetComponents(/datum/component/reskinable_item)
	TEST_ASSERT_EQUAL(length(plug_reskins), 1, "The buttplug has no reskin component")
	var/datum/component/reskinable_item/plug_reskin = plug_reskins[1]
	plug_reskin.set_skin_by_name("Metal")
	TEST_ASSERT_EQUAL(plug.icon_state, "buttplug_metal_small", "The buttplug did not take the picked style")
	plug.current_size = "big"
	plug.update_appearance()
	TEST_ASSERT_EQUAL(plug.icon_state, "buttplug_metal_big", "The buttplug lost its picked style when resized")

	// Subtypes with their own sprites keep their own styles
	var/obj/item/clothing/sextoy/eggvib/signalvib/signal_egg = allocate(/obj/item/clothing/sextoy/eggvib/signalvib)
	var/list/egg_reskins = signal_egg.GetComponents(/datum/component/reskinable_item)
	TEST_ASSERT_EQUAL(length(egg_reskins), 1, "The signal egg has no reskin component")
	var/datum/component/reskinable_item/egg_reskin = egg_reskins[1]
	TEST_ASSERT_EQUAL(egg_reskin.get_base_reskin_type(), /datum/atom_skin/lustwish/signalvib, "The signal egg uses the plain egg's styles")
	var/obj/item/clothing/sextoy/dildo/double_dildo/double = allocate(/obj/item/clothing/sextoy/dildo/double_dildo)
	TEST_ASSERT_EQUAL(length(double.GetComponents(/datum/component/reskinable_item)), 0, "The double dildo picked up the plain dildo's styles")
