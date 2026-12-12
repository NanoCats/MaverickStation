/// Seamless Heels push your job shoes off to make room. Put those shoes in the bag instead of leaving them on the floor.
/// If the bag is full or missing they stay on the floor, same as before.
/datum/quirk/equipping/seamless_clothes/add_unique(client/client_source)
	. = ..()
	for(var/obj/item/displaced as anything in force_dropped_items)
		if(QDELETED(displaced) || !isturf(displaced.loc))
			continue
		quirk_holder.equip_to_storage(displaced, ITEM_SLOT_BACK, indirect_action = TRUE)
