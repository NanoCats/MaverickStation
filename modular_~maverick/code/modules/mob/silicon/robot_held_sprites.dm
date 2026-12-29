// A cyborg being deleted drops its model before it drops its tools, and Skyrat's held item sprite check
// then reads the missing model. A cyborg with no model has no held item sprites.
/mob/living/silicon/robot/check_held_item_sprites(obj/item/O)
	if(isnull(model))
		return FALSE
	return ..()
