/**
 * The RCD, recolourable (Aeri, Dec 31 and Jan 1). The layers come from the professional RCD's art, which recolours more
 * cleanly than the standard RCD's brown to yellow shell. Colour 1 is the casing, colour 2 the frame (blue trim, navy
 * grip and nozzle), colour 3 the charge bar. Outlines and the yellow and red lights stay as drawn.
 * The professional RCD keeps its own colours, reproduced exactly. The standard RCD takes the same shape in yellow and
 * grey. Layers made by maverick/rcd-tools/build_rcd_gags.py in the Claude project files. RCDs with their own sprites
 * (improved, combat, ARCD, the robotics and Skyrat variants) keep them.
 */
#define RCD_GAGS_DEFAULT_COLORS "#FFD24A#A7AAB4#2CC6FF"
#define RCD_GAGS_PROFESSIONAL_COLORS "#FFFFFF#9BBAFF#2CC6FF"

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

// The professional RCD is the art the layers come from: it recolours too, starting in its own colours
/obj/item/construction/rcd/ce
	icon_state = "cercd"
	inhand_icon_state = "rcd"
	inside_belt_icon_state = "rcd"
	// The charge bar is drawn before the icon state switches over, so name the recoloured states outright
	charge_icon_state = "rcd"
	greyscale_colors = RCD_GAGS_PROFESSIONAL_COLORS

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
#undef RCD_GAGS_PROFESSIONAL_COLORS
