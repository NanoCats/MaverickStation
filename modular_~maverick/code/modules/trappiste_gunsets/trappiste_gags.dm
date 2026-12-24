// Trappiste Fabriek's guns, recolourable. The layers are solved so these defaults reproduce the original
// art (within one shade from rounding), at the cost of a faint tint in recolours where a ramp shifts hue,
// the same trade leadership took for the Carwo guns. The spawn menu and map editor read the compile time
// icon, so it points at a sheet rendered from the same layers at the same defaults.

/// Gunmetal, brown furniture, green sights
#define TRAPPISTE_DEFAULT_COLORS "#7C8287#796755#77BD5D"
#define TRAPPISTE_PREVIEW_32 'modular_~maverick/icons/obj/trappiste_preview_32.dmi'
#define TRAPPISTE_UPSTREAM_32 'modular_skyrat/modules/modular_weapons/icons/obj/company_and_or_faction_based/trappiste_fabriek/guns32x.dmi'

// Wespe

/obj/item/gun/ballistic/automatic/pistol/sol
	icon = TRAPPISTE_PREVIEW_32
	greyscale_config = /datum/greyscale_config/trappiste_fabriek_32
	greyscale_colors = TRAPPISTE_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/gun/ballistic/automatic/pistol/sol/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)
		update_appearance(UPDATE_OVERLAYS)

/obj/item/gun/ballistic/automatic/pistol/sol/update_greyscale()
	. = ..()
	if(greyscale_config && (flags_1 & INITIALIZED_1))
		update_appearance(UPDATE_OVERLAYS)

// The tacticool black Wespe is a deliberate look, so it keeps its own sprites.
/obj/item/gun/ballistic/automatic/pistol/sol/evil
	icon = TRAPPISTE_UPSTREAM_32
	greyscale_config = null
	greyscale_colors = null
	flags_1 = parent_type::flags_1 & ~(IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1)

// Eland

/obj/item/gun/ballistic/revolver/sol
	icon = TRAPPISTE_PREVIEW_32
	greyscale_config = /datum/greyscale_config/trappiste_fabriek_32
	greyscale_colors = TRAPPISTE_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/gun/ballistic/revolver/sol/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)
		update_appearance(UPDATE_OVERLAYS)

/obj/item/gun/ballistic/revolver/sol/update_greyscale()
	. = ..()
	if(greyscale_config && (flags_1 & INITIALIZED_1))
		update_appearance(UPDATE_OVERLAYS)

// Skild

/obj/item/gun/ballistic/automatic/pistol/trappiste
	icon = TRAPPISTE_PREVIEW_32
	greyscale_config = /datum/greyscale_config/trappiste_fabriek_32
	greyscale_colors = TRAPPISTE_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/gun/ballistic/automatic/pistol/trappiste/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)
		update_appearance(UPDATE_OVERLAYS)

/obj/item/gun/ballistic/automatic/pistol/trappiste/update_greyscale()
	. = ..()
	if(greyscale_config && (flags_1 & INITIALIZED_1))
		update_appearance(UPDATE_OVERLAYS)

// Takbok

/obj/item/gun/ballistic/revolver/takbok
	icon = TRAPPISTE_PREVIEW_32
	greyscale_config = /datum/greyscale_config/trappiste_fabriek_32
	greyscale_colors = TRAPPISTE_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1

/obj/item/gun/ballistic/revolver/takbok/Initialize(mapload)
	. = ..()
	if(greyscale_config)
		AddElement(/datum/element/gags_recolorable)
		update_appearance(UPDATE_OVERLAYS)

/obj/item/gun/ballistic/revolver/takbok/update_greyscale()
	. = ..()
	if(greyscale_config && (flags_1 & INITIALIZED_1))
		update_appearance(UPDATE_OVERLAYS)

#undef TRAPPISTE_DEFAULT_COLORS
#undef TRAPPISTE_PREVIEW_32
#undef TRAPPISTE_UPSTREAM_32
