// A recolourable armor vest, so dressing for a fight doesn't mean dressing in black.

#define FASHION_VEST_DEFAULT_COLORS "#E590B9#2C2B32"

/obj/item/clothing/suit/armor/vest/fashion
	name = "fashion armor vest"
	desc = "A slim Type I armored vest with a dyeable shell. It stops the same bullets in any colour."
	// The map editor and spawn menu read this sheet, rendered from the same layers at the default colours
	icon = 'modular_~maverick/icons/obj/clothing/fashion_vest_preview.dmi'
	icon_state = "fashion_vest"
	worn_icon_state = "fashion_vest"
	greyscale_config = /datum/greyscale_config/fashion_vest
	greyscale_config_worn = /datum/greyscale_config/fashion_vest/worn
	greyscale_colors = FASHION_VEST_DEFAULT_COLORS
	flags_1 = parent_type::flags_1 | IS_PLAYER_COLORABLE_1 | NO_NEW_GAGS_PREVIEW_1
	supports_variations_flags = CLOTHING_DIGITIGRADE_VARIATION_NO_NEW_ICON
	dog_fashion = null

/obj/item/clothing/suit/armor/vest/fashion/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/gags_recolorable)

/datum/loadout_item/suit/fashion_vest
	name = "Fashion Armor Vest"
	item_path = /obj/item/clothing/suit/armor/vest/fashion
	restricted_roles = list(ALL_JOBS_SEC)

#undef FASHION_VEST_DEFAULT_COLORS
