/// A pride pin from the loadout, attached to the uniform, shows the flag that was picked and can still be reskinned
/datum/unit_test/pride_pin_preset

/datum/unit_test/pride_pin_preset/Run()
	var/mob/living/carbon/human/consistent/wearer = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/under/color/grey/suit = allocate(/obj/item/clothing/under/color/grey)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(suit, ITEM_SLOT_ICLOTHING, disable_warning = TRUE), "Could not put on the jumpsuit")
	var/obj/item/clothing/accessory/pride/pin = allocate(/obj/item/clothing/accessory/pride)
	TEST_ASSERT(suit.attach_accessory(pin), "Could not attach the pride pin")

	var/datum/loadout_item/entry = GLOB.all_loadout_datums[/obj/item/clothing/accessory/pride]
	TEST_ASSERT_NOTNULL(entry, "The pride pin is not in the loadout")
	entry.on_equip_item(pin, list(INFO_RESKIN = "Lesbian Pride"), wearer, null)
	TEST_ASSERT_EQUAL(pin.icon_state, "pride_lesbian", "The pin did not take the picked flag")
	var/list/overlays = suit.get_accessory_overlays()
	var/mutable_appearance/pin_overlay = overlays[1]
	TEST_ASSERT_EQUAL(pin_overlay.icon_state, "pride_lesbian", "The pin shows the wrong flag on the jumpsuit")
	TEST_ASSERT_EQUAL(length(pin.GetComponents(/datum/component/reskinable_item)), 1, "The pin lost its reskin after the loadout pick")
