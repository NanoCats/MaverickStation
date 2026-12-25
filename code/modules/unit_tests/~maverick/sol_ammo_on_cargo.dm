/// Every kind of Sol ammunition box stays on the order console. These listings were lost once by accident
/// when an unrelated gun change rewrote the file they lived in; this fails the build if that happens again.
/datum/unit_test/sol_ammo_on_cargo

/datum/unit_test/sol_ammo_on_cargo/Run()
	var/list/wanted = list(
		/obj/item/ammo_box/c35sol,
		/obj/item/ammo_box/c35sol/incapacitator,
		/obj/item/ammo_box/c35sol/ripper,
		/obj/item/ammo_box/c40sol,
		/obj/item/ammo_box/c40sol/fragmentation,
		/obj/item/ammo_box/c40sol/incendiary,
		/obj/item/ammo_box/c40sol/pierce,
	)
	var/list/sold = list()
	for(var/pack_id in SSshuttle.supply_packs)
		var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_id]
		if(pack.order_flags & ORDER_INVISIBLE)
			continue
		for(var/content in pack.contains)
			sold[content] = TRUE
	for(var/box_type in wanted)
		TEST_ASSERT(sold[box_type], "[box_type] is not sold by any supply pack.")

	// The .40 armor-piercing round must actually pierce armor and must not ricochet
	var/obj/projectile/bullet/c40sol/pierce/ap_round = /obj/projectile/bullet/c40sol/pierce
	TEST_ASSERT(initial(ap_round.armour_penetration) > 0, ".40 Sol armor-piercing has no armor penetration.")
	TEST_ASSERT_EQUAL(initial(ap_round.ricochets_max), 0, ".40 Sol armor-piercing still ricochets.")
