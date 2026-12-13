// A mob can lose its AI controller while it still has this element (a player takes it over, or the
// controller is deleted). Treat that mob as holding nothing instead of reading a null blackboard.

/datum/element/ai_held_item/get_held_item(mob/living/source)
	if(isnull(source.ai_controller))
		return null
	return ..()

/datum/element/ai_held_item/on_click(mob/living/source, mob/living/user)
	SIGNAL_HANDLER
	if(isnull(source.ai_controller))
		return
	return ..()
