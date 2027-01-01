/**
 * Toolbelts in black, white or leather (Aeri, Dec 31: the colours toolbelts come in). Alt-click a toolbelt you are
 * holding to pick one. Alt-click on a worn or dropped toolbelt still opens it, as before. Leather is TG's sprite, the
 * black and white ones are recolours of it (maverick/ert-roboticist-tools/build_toolbelt_colours.py in the Claude
 * project files). Belts with a sprite of their own, like the chief engineer's, keep it.
 */
/obj/item/storage/belt/utility/Initialize(mapload)
	. = ..()
	if(initial(icon_state) != "utility" && !toolbelt_colour)
		return
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/toolbelt, infinite = TRUE, initial_skin = toolbelt_colour)
	var/datum/component/reskinable_item/skins = GetComponent(/datum/component/reskinable_item)
	if(isnull(skins))
		return
	// Alt-click stays the way to open a worn belt. The colour menu takes it only while the belt is in hand.
	skins.UnregisterSignal(src, COMSIG_CLICK_ALT)
	atom_storage.click_alt_open = FALSE

/obj/item/storage/belt/utility
	/// The preview name of the colour it starts in, or null for TG's leather
	var/toolbelt_colour

/obj/item/storage/belt/utility/click_alt(mob/user)
	var/datum/component/reskinable_item/skins = GetComponent(/datum/component/reskinable_item)
	if(isnull(skins))
		return ..()
	if(loc == user && (src in user.held_items))
		if(!user.can_perform_action(src, NEED_DEXTERITY))
			return CLICK_ACTION_BLOCKING
		INVOKE_ASYNC(skins, TYPE_PROC_REF(/datum/component/reskinable_item, reskin_obj), user)
		return CLICK_ACTION_SUCCESS
	return atom_storage.open_storage(user) ? CLICK_ACTION_SUCCESS : CLICK_ACTION_BLOCKING

/obj/item/storage/belt/utility/examine(mob/user)
	. = ..()
	if(GetComponent(/datum/component/reskinable_item))
		. += span_notice("Alt-click it while holding it to pick black, white or leather.")

/datum/atom_skin/toolbelt
	abstract_type = /datum/atom_skin/toolbelt
	change_inhand_icon_state = TRUE

/datum/atom_skin/toolbelt/leather
	preview_name = "Leather"
	new_icon = 'icons/obj/clothing/belts.dmi'
	new_icon_state = "utility"
	new_worn_icon = 'icons/mob/clothing/belt.dmi'
	new_lefthand_file = 'icons/mob/inhands/equipment/belt_lefthand.dmi'
	new_righthand_file = 'icons/mob/inhands/equipment/belt_righthand.dmi'

/datum/atom_skin/toolbelt/black
	preview_name = "Black"
	new_icon = 'modular_~maverick/icons/obj/clothing/toolbelts.dmi'
	new_icon_state = "utility_black"
	new_worn_icon = 'modular_~maverick/icons/mob/clothing/toolbelts.dmi'
	new_lefthand_file = 'modular_~maverick/icons/mob/inhands/toolbelts_lefthand.dmi'
	new_righthand_file = 'modular_~maverick/icons/mob/inhands/toolbelts_righthand.dmi'

/datum/atom_skin/toolbelt/white
	preview_name = "White"
	new_icon = 'modular_~maverick/icons/obj/clothing/toolbelts.dmi'
	new_icon_state = "utility_white"
	new_worn_icon = 'modular_~maverick/icons/mob/clothing/toolbelts.dmi'
	new_lefthand_file = 'modular_~maverick/icons/mob/inhands/toolbelts_lefthand.dmi'
	new_righthand_file = 'modular_~maverick/icons/mob/inhands/toolbelts_righthand.dmi'
