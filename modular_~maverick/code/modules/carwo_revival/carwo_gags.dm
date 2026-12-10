// Carwo's guns shipped in SolGov blue and were flattened to grey downstream. The blue art is back,
// rebuilt as GAGS layers so the default is the original and anyone who liked the grey can set it.
// The sights ride their own colour channel.

#define CARWO_DEFAULT_COLORS "#396E80#77BD5D"
/// The Sindano's own sprite uses a darker navy ramp than the rest of the family. This is the lowest colour
/// that reaches both that ramp and the family one its inhands use, so every shade lands exactly.
#define CARWO_SINDANO_COLORS "#486E80#77BD5D"
// The layers are solved so these defaults reproduce the original art pixel for pixel. The spawn menu
// and map editor read the compile time icon, so point it at sheets rendered from the same layers at the
// same defaults: what the menu shows is what spawns. Variants with their own paint go back to upstream.
#define CARWO_PREVIEW_48 'modular_~maverick/icons/obj/carwo_preview_48.dmi'
#define CARWO_PREVIEW_32 'modular_~maverick/icons/obj/carwo_preview_32.dmi'
#define CARWO_UPSTREAM_48 'modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/guns48x.dmi'
#define CARWO_UPSTREAM_32 'modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/carwo_defense_systems/guns32x.dmi'

// Battle rifle, marksman and machinegun all inherit from here.

/obj/item/gun/ballistic/automatic/sol_rifle
	icon = CARWO_PREVIEW_48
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
	icon = CARWO_UPSTREAM_48
	greyscale_config = null
	greyscale_config_worn = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)


// Sindano

/obj/item/gun/ballistic/automatic/sol_smg
	icon = CARWO_PREVIEW_32
	greyscale_config = /datum/greyscale_config/carwo_defense_systems_32
	greyscale_config_inhand_left = /datum/greyscale_config/carwo_defense_systems_lefthand
	greyscale_config_inhand_right = /datum/greyscale_config/carwo_defense_systems_righthand
	greyscale_colors = CARWO_SINDANO_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/gun/ballistic/automatic/sol_smg/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)

/obj/item/gun/ballistic/automatic/sol_smg/evil
	icon = CARWO_UPSTREAM_32
	greyscale_config = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)


// Kiboko

/obj/item/gun/ballistic/automatic/sol_grenade_launcher
	icon = CARWO_PREVIEW_48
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
	icon = CARWO_UPSTREAM_48
	greyscale_config = null
	greyscale_config_worn = null
	greyscale_config_inhand_left = null
	greyscale_config_inhand_right = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)


// Renoster

/obj/item/gun/ballistic/shotgun/riot/sol
	icon = CARWO_PREVIEW_48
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
	icon = CARWO_UPSTREAM_48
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

// The Ystervark refit keeps its safety orange by default, but it is the same family and recolours the
// same way. Its orange is too saturated for the solved layers the rest of the family uses, which baked
// orange into every recolour, so its layers are true greyscale from its own art (it has no barrel
// threading, so the Renoster's do not fit). The art's light shades lift toward yellow, which no single
// colour reaches, so a fixed white sheen layer sits over them: the default lands within a couple of points
// of the art, and a recolour keeps its highlights. The compile time icon stays the upstream sheet.
#define YSTERVARK_COLORS "#FF5600#0A64FF"

/obj/item/gun/ballistic/shotgun/riot/sol/lesslethal
	icon = CARWO_UPSTREAM_48
	greyscale_colors = YSTERVARK_COLORS

/obj/item/gun/ballistic/shotgun/riot/sol/lesslethal/do_sawoff()
	. = ..()
	if(!.)
		return
	// The parent points the hands at the Renoster's sawn-off art; the Ystervark has its own.
	lefthand_file = initial(lefthand_file)
	righthand_file = initial(righthand_file)
	inhand_icon_state = "renosterlesslethal_sawn"
	update_greyscale()

#undef YSTERVARK_COLORS


#undef CARWO_DEFAULT_COLORS
#undef CARWO_SINDANO_COLORS
#undef CARWO_PREVIEW_48
#undef CARWO_PREVIEW_32
#undef CARWO_UPSTREAM_48
#undef CARWO_UPSTREAM_32
