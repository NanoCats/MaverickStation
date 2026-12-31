// The Iconoclast slug lodges in people, wizard robes or not, shows that it has, and suppresses magic until it comes out. Things it cannot
// lodge in get a timed suppression instead. Firing either railgun also lights its coils with a short blue arc.

/datum/unit_test/railgun_iconoclast
	abstract_type = /datum/unit_test/railgun_iconoclast

/// Puts a protean with an XR-0 loaded with an Iconoclast slug at the bottom left, facing right.
/datum/unit_test/railgun_iconoclast/proc/iconoclast_shooter(row)
	var/mob/living/carbon/human/consistent/gunner = allocate(/mob/living/carbon/human/consistent, locate(run_loc_floor_bottom_left.x, run_loc_floor_bottom_left.y + row, run_loc_floor_bottom_left.z))
	gunner.set_species(/datum/species/protean)
	var/obj/item/organ/stomach/protean/refactory = gunner.get_organ_slot(ORGAN_SLOT_STOMACH)
	refactory.metal = 5
	var/obj/item/gun/railgun_prototype/gun = allocate(/obj/item/gun/railgun_prototype)
	gunner.put_in_hands(gun, forced = TRUE)
	gun.chambered.projectile_type = /obj/projectile/bullet/railgun/iconoclast
	QDEL_NULL(gun.chambered.loaded_projectile)
	gun.chambered.newshot()
	gun.chambered.loaded_projectile.def_zone = BODY_ZONE_CHEST
	gunner.set_combat_mode(FALSE)
	return gunner

/// The slug lodged in a robed wizard keeps them suppressed for as long as it stays, and the suppression ends when it falls out.
/datum/unit_test/railgun_iconoclast/lodges

/datum/unit_test/railgun_iconoclast/lodges/Run()
	var/mob/living/carbon/human/gunner = iconoclast_shooter(0)
	var/obj/item/gun/railgun_prototype/gun = gunner.get_active_held_item()
	var/mob/living/carbon/human/consistent/wizard = allocate(/mob/living/carbon/human/consistent, locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y, run_loc_floor_bottom_left.z))
	wizard.equip_to_slot_or_del(new /obj/item/clothing/suit/wizrobe(wizard), ITEM_SLOT_OCLOTHING)
	wizard.equip_to_slot_or_del(new /obj/item/clothing/head/wizard(wizard), ITEM_SLOT_HEAD)
	TEST_ASSERT(gun.melee_attack_chain(gunner, wizard), "The XR-0 did not fire its Iconoclast slug")
	var/obj/item/shrapnel/bullet/iconoclast/slug
	for(var/obj/item/bodypart/limb as anything in wizard.bodyparts)
		for(var/obj/item/lodged in limb.embedded_objects)
			if(istype(lodged, /obj/item/shrapnel/bullet/iconoclast))
				slug = lodged
	TEST_ASSERT_NOTNULL(slug, "The Iconoclast slug did not lodge in a robed wizard")
	var/datum/status_effect/iconoclast/suppression = wizard.has_status_effect(/datum/status_effect/iconoclast)
	TEST_ASSERT_NOTNULL(suppression, "A lodged Iconoclast slug did not suppress magic")
	TEST_ASSERT_EQUAL(suppression.duration, STATUS_EFFECT_PERMANENT, "A lodged Iconoclast slug put a timer on the suppression")
	TEST_ASSERT_NOTNULL(wizard.alerts[ALERT_EMBEDDED_OBJECT], "A lodged Iconoclast slug gave its victim no embedded object alert")
	TEST_ASSERT(!slug.get_embed().stealthy_embed, "A lodged Iconoclast slug is hidden from examine, like an ordinary bullet")
	TEST_ASSERT(slug.get_embed().jostle_chance > 0, "A lodged Iconoclast slug does not jostle")
	TEST_ASSERT(gun.arcing, "The XR-0 did not light its coils with an arc when it fired")
	gun.end_arc()
	TEST_ASSERT(!gun.arcing, "The XR-0's arc did not end")
	slug.get_embed().fall_out()
	TEST_ASSERT_NULL(wizard.has_status_effect(/datum/status_effect/iconoclast), "The suppression stayed after the Iconoclast slug fell out")

/// Something the slug cannot lodge in, like a basic mob wizard, is suppressed for a set time.
/datum/unit_test/railgun_iconoclast/loose

/datum/unit_test/railgun_iconoclast/loose/Run()
	var/mob/living/carbon/human/gunner = iconoclast_shooter(2)
	var/obj/item/gun/railgun_prototype/gun = gunner.get_active_held_item()
	var/mob/living/basic/wizard/wizard = allocate(/mob/living/basic/wizard, locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z))
	TEST_ASSERT(gun.melee_attack_chain(gunner, wizard), "The XR-0 did not fire its Iconoclast slug")
	var/datum/status_effect/iconoclast/suppression = wizard.has_status_effect(/datum/status_effect/iconoclast)
	TEST_ASSERT_NOTNULL(suppression, "The Iconoclast slug did not suppress a basic mob wizard")
	TEST_ASSERT(suppression.duration != STATUS_EFFECT_PERMANENT, "A basic mob wizard was suppressed for good, with nothing lodged in it")
