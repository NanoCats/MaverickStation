/**
 * The RCD, recolourable (Aeri, Dec 31 and Jan 1). The layers come from the industrial RCD, the red and black one cargo
 * sells. Colour 1 is the casing, colour 2 the stripe, colour 3 the frame (navy grip, nozzle and metal), colour 4 the
 * charge bar. Outlines and the indicator lights stay as drawn.
 * The industrial RCDs keep their own colours, reproduced exactly on the casing and frame and closely on the stripe
 * and charge bar. The standard RCD takes the same shape in yellow and grey. Layers made by
 * maverick/rcd-tools/build_rcd_gags.py in the Claude project files. RCDs with their own sprites (professional, ARCD,
 * the robotics and Skyrat variants) keep them.
 */
#define RCD_GAGS_DEFAULT_COLORS "#FFD24A#C07A1E#A7AAB4#11CBFF"
#define RCD_GAGS_INDUSTRIAL_COLORS "#7B7B7B#E71A1C#BBC5C7#11CBFF"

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

// The professional RCD keeps its own sprite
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

// The industrial RCDs are the art the layers come from: they recolour too, starting in their own colours.
// The charge bar is drawn before the icon state switches over, so the recoloured states are named outright.
/obj/item/construction/rcd/combat
	icon_state = "ircd"
	inhand_icon_state = "rcd"
	inside_belt_icon_state = "rcd"
	charge_icon_state = "rcd"
	greyscale_colors = RCD_GAGS_INDUSTRIAL_COLORS

/obj/item/construction/rcd/improved
	icon_state = "ircd"
	inhand_icon_state = "rcd"
	inside_belt_icon_state = "rcd"
	charge_icon_state = "rcd"
	greyscale_colors = RCD_GAGS_INDUSTRIAL_COLORS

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
#undef RCD_GAGS_INDUSTRIAL_COLORS
