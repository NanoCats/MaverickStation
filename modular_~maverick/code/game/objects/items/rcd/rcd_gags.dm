/**
 * The standard RCD, recolourable (Aeri, Dec 31). Colour 1 is the casing, colour 2 the frame. Outlines, lights and the
 * charge bar stay as drawn. The casing is stored as lightness, so recolours come out clean, and the default yellow is
 * a close fit to TG's art rather than pixel for pixel: its brown to yellow ramp cannot be reproduced by one colour.
 * The frame is grey and reproduces exactly. Layers made by maverick/rcd-tools/build_rcd_gags.py in the Claude project
 * files. RCDs with their own sprites (CE, improved, combat, ARCD, the robotics and Skyrat variants) keep them.
 */
#define RCD_GAGS_DEFAULT_COLORS "#FFD95E#BBC5C7"

/obj/item/construction/rcd
	// Painted at the default colours, so spawn menus and the map editor show what spawns
	icon = 'modular_~maverick/icons/obj/tools/rcd_preview.dmi'
	post_init_icon_state = "rcd"
	greyscale_config = /datum/greyscale_config/rcd
	greyscale_config_inhand_left = /datum/greyscale_config/rcd_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/rcd_righthand
	greyscale_config_worn = /datum/greyscale_config/rcd_worn
	greyscale_config_belt = /datum/greyscale_config/rcd_belt
	greyscale_colors = RCD_GAGS_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/construction/rcd/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)

// The charge bar is drawn from the current icon, so a recolour redraws it
/obj/item/construction/rcd/update_greyscale()
	. = ..()
	if(flags_1 & INITIALIZED_1)
		update_appearance(UPDATE_OVERLAYS)

// RCDs with their own sprites keep them, without recolouring
/obj/item/construction/rcd/borg/syndicate
	icon = 'icons/obj/tools.dmi'
	post_init_icon_state = null
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_config_worn = null
	greyscale_config_belt = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)

/obj/item/construction/rcd/ce
	icon = 'icons/obj/tools.dmi'
	post_init_icon_state = null
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_config_worn = null
	greyscale_config_belt = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)

/obj/item/construction/rcd/combat
	icon = 'icons/obj/tools.dmi'
	post_init_icon_state = null
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_config_worn = null
	greyscale_config_belt = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)

/obj/item/construction/rcd/improved
	icon = 'icons/obj/tools.dmi'
	post_init_icon_state = null
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_config_worn = null
	greyscale_config_belt = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)

// These set their own icon file upstream
/obj/item/construction/rcd/arcd
	post_init_icon_state = null
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_config_worn = null
	greyscale_config_belt = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)

/obj/item/construction/rcd/robotics_rcd
	post_init_icon_state = null
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_config_worn = null
	greyscale_config_belt = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)

/obj/item/construction/rcd/borg/robotics_rcd
	post_init_icon_state = null
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_config_worn = null
	greyscale_config_belt = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)

/datum/greyscale_config/rcd
	name = "Rapid Construction Device"
	icon_file = 'modular_~maverick/icons/obj/tools/rcd_gags.dmi'
	json_config = 'modular_~maverick/code/datums/greyscale/json_configs/rcd_gags.json'

/datum/greyscale_config/rcd_lefthand
	name = "Rapid Construction Device (Left Hand)"
	icon_file = 'modular_~maverick/icons/mob/inhands/rcd_gags_lefthand.dmi'
	json_config = 'modular_~maverick/code/datums/greyscale/json_configs/rcd_gags_lefthand.json'

/datum/greyscale_config/rcd_righthand
	name = "Rapid Construction Device (Right Hand)"
	icon_file = 'modular_~maverick/icons/mob/inhands/rcd_gags_righthand.dmi'
	json_config = 'modular_~maverick/code/datums/greyscale/json_configs/rcd_gags_righthand.json'

/datum/greyscale_config/rcd_worn
	name = "Rapid Construction Device (Worn)"
	icon_file = 'modular_~maverick/icons/mob/clothing/rcd_gags_worn.dmi'
	json_config = 'modular_~maverick/code/datums/greyscale/json_configs/rcd_gags_worn.json'

/datum/greyscale_config/rcd_belt
	name = "Rapid Construction Device (Belt)"
	icon_file = 'modular_~maverick/icons/obj/clothing/rcd_gags_belt.dmi'
	json_config = 'modular_~maverick/code/datums/greyscale/json_configs/rcd_gags_belt.json'

#undef RCD_GAGS_DEFAULT_COLORS
