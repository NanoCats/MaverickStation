// The FLUX railguns on the body: suit storage, the sprite shown there, and the hum that follows the wielder.

/datum/unit_test/railgun_vest_storage

/datum/unit_test/railgun_vest_storage/Run()
	var/list/guns = list(/obj/item/gun/ballistic/automatic/railgun, /obj/item/gun/railgun_prototype)
	var/list/vests = list(
		/obj/item/clothing/suit/armor/vest,
		/obj/item/clothing/suit/armor/vest/alt,
		/obj/item/clothing/suit/armor/vest/alt/sec,
		/obj/item/clothing/suit/armor/vest/blueshirt,
		/obj/item/clothing/suit/armor/vest/det_suit,
		/obj/item/clothing/suit/hooded/wintercoat/security,
	)
	for(var/gun_type in guns)
		for(var/vest_type in vests)
			var/mob/living/carbon/human/consistent/wearer = allocate(/mob/living/carbon/human/consistent)
			var/obj/item/clothing/suit/vest = allocate(vest_type)
			TEST_ASSERT(wearer.equip_to_slot_if_possible(vest, ITEM_SLOT_OCLOTHING), "Could not put [vest_type] on")
			var/obj/item/gun = allocate(gun_type)
			TEST_ASSERT(wearer.equip_to_slot_if_possible(gun, ITEM_SLOT_SUITSTORE), "[gun_type] does not fit in the suit storage of [vest_type]")
			var/mutable_appearance/worn = wearer.overlays_standing[SUIT_STORE_LAYER]
			TEST_ASSERT_NOTNULL(worn, "[gun_type] shows no sprite in the suit storage of [vest_type]")
			TEST_ASSERT(icon_exists(worn.icon, worn.icon_state), "[gun_type] in suit storage uses icon state \"[worn.icon_state]\", which its worn icon does not have")

/// The hum plays from whoever holds the railgun, so it follows them, and stops when the gun leaves their hands.
/datum/unit_test/railgun_hum_follows_wielder

/datum/unit_test/railgun_hum_follows_wielder/Run()
	for(var/gun_type in list(/obj/item/gun/ballistic/automatic/railgun, /obj/item/gun/railgun_prototype))
		var/mob/living/carbon/human/consistent/first = allocate(/mob/living/carbon/human/consistent)
		var/mob/living/carbon/human/consistent/second = allocate(/mob/living/carbon/human/consistent)
		var/obj/item/gun/gun = allocate(gun_type)
		var/datum/looping_sound/railgun_hum/hum = gun.vars["hum"]
		first.put_in_hands(gun)
		TEST_ASSERT(hum.is_active(), "[gun_type] does not hum when picked up")
		TEST_ASSERT_EQUAL(hum.parent, first, "[gun_type] hums from somewhere other than its wielder")
		first.dropItemToGround(gun)
		TEST_ASSERT(!hum.is_active(), "[gun_type] keeps humming after it is put down")
		second.put_in_hands(gun)
		TEST_ASSERT_EQUAL(hum.parent, second, "[gun_type] hums from its last wielder after a handoff")
		second.dropItemToGround(gun)
