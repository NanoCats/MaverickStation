/// Seamless Heels push your job shoes off to make room. You will never wear those shoes, so delete them instead of leaving them on the floor.
/// Anything tucked inside the shoes goes in your bag, or on the floor if the bag is full.
/datum/quirk/equipping/seamless_clothes/add_unique(client/client_source)
	. = ..()
	for(var/obj/item/displaced as anything in force_dropped_items.Copy())
		if(QDELETED(displaced) || !isturf(displaced.loc) || !istype(displaced, /obj/item/clothing/shoes))
			continue
		for(var/obj/item/tucked in displaced.contents)
			tucked.forceMove(displaced.loc)
			quirk_holder.equip_to_storage(tucked, ITEM_SLOT_BACK, indirect_action = TRUE)
		qdel(displaced) // dropped_items_cleanup takes it off force_dropped_items
