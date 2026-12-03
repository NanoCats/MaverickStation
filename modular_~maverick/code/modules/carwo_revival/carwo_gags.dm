// Carwo's guns shipped in SolGov blue and were flattened to grey downstream. The blue art is back,
// rebuilt as GAGS layers so the default is the original and anyone who liked the grey can set it.
// The sights ride their own colour channel.

#define CARWO_DEFAULT_COLORS "#30638D#77BD5D"

// Battle rifle, marksman and machinegun all inherit from here.

/obj/item/gun/ballistic/automatic/sol_rifle
	greyscale_config = /datum/greyscale_config/carwo_defense_systems_48
	greyscale_config_worn = /datum/greyscale_config/carwo_defense_systems_worn
	greyscale_config_inhand_left = /datum/greyscale_config/carwo_defense_systems_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/carwo_defense_systems_righthand
	greyscale_colors = CARWO_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/gun/ballistic/automatic/sol_rifle/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)

// The tacticool black variants are a deliberate look, so they keep their own sprites.

/obj/item/gun/ballistic/automatic/sol_rifle/evil
	greyscale_config = null
	greyscale_config_worn = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)


// Sindano

/obj/item/gun/ballistic/automatic/sol_smg
	greyscale_config = /datum/greyscale_config/carwo_defense_systems_32
	greyscale_config_inhand_left = /datum/greyscale_config/carwo_defense_systems_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/carwo_defense_systems_righthand
	greyscale_colors = CARWO_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/gun/ballistic/automatic/sol_smg/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)

/obj/item/gun/ballistic/automatic/sol_smg/evil
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)


// Kiboko

/obj/item/gun/ballistic/automatic/sol_grenade_launcher
	greyscale_config = /datum/greyscale_config/carwo_defense_systems_48
	greyscale_config_worn = /datum/greyscale_config/carwo_defense_systems_worn
	greyscale_config_inhand_left = /datum/greyscale_config/carwo_defense_systems_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/carwo_defense_systems_righthand
	greyscale_colors = CARWO_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

// Balance (leadership, after playtest consultation): a hit from the HE shell is usually the end of
// someone, so the launcher should cost something to carry. No back or suit storage slot, which leaves
// the hands, a MOD holster (it takes anything up to bulky) or its own gunset case. Kept bulky rather
// than huge on purpose, because huge would lock it out of the holster too.
/obj/item/gun/ballistic/automatic/sol_grenade_launcher
	slot_flags = NONE

/obj/item/gun/ballistic/automatic/sol_grenade_launcher/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)

/obj/item/gun/ballistic/automatic/sol_grenade_launcher/evil
	greyscale_config = null
	greyscale_config_worn = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)


// Renoster

/obj/item/gun/ballistic/shotgun/riot/sol
	greyscale_config = /datum/greyscale_config/carwo_defense_systems_48
	greyscale_config_worn = /datum/greyscale_config/carwo_defense_systems_worn
	greyscale_config_inhand_left = /datum/greyscale_config/carwo_defense_systems_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/carwo_defense_systems_righthand
	greyscale_colors = CARWO_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/gun/ballistic/shotgun/riot/sol/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)

/obj/item/gun/ballistic/shotgun/riot/sol/evil
	greyscale_config = null
	greyscale_config_worn = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)


// Sawing a gun off moves it to the belt and drops it onto the shared sprites: inhand and worn both
// become "gun". Carwo ships its own sheets, which have no such state, so the sawn-off Renoster ends
// up with no in-hand sprite and no belt sprite. It already has sawn-off inhand art that nothing was
// using, so point the hands back at that, and let the belt fall through to the shared sprite the
// way every other sawn-off gun does.

/obj/item/gun/ballistic/shotgun/riot/sol/do_sawoff()
	. = ..()
	if(!.)
		return
	lefthand_file = initial(lefthand_file)
	righthand_file = initial(righthand_file)
	inhand_icon_state = "renoster_sawed"
	worn_icon = null
	greyscale_config_worn = null
	update_greyscale()

// The Ystervark refit is its own orange paint job and is not part of this palette.

/obj/item/gun/ballistic/shotgun/riot/sol/lesslethal
	greyscale_config = null
	greyscale_config_worn = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)


#undef CARWO_DEFAULT_COLORS
