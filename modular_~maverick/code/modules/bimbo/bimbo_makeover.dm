// What a Bimbonium overdose turns your clothes and ID into.

/obj/item/clothing/under/stripper_outfit/bimbo
	desc = "Glossy latex and very little of it. It used to be a much more sensible piece of clothing."

/obj/item/clothing/under/stripper_outfit/bimbo/Initialize(mapload)
	. = ..()
	// The Latex skin is already in LustWish colors
	for(var/datum/component/reskinable_item/reskin as anything in GetComponents(/datum/component/reskinable_item))
		reskin.set_skin_by_name(BIMBO_STRIPPER_SKIN)

/// The collar the overwrite locks on. Indestructible, and it won't come off.
/obj/item/clothing/neck/human_petcollar/bimbo
	name = "collar"
	desc = "A glossy black collar with a purple heart-shaped tag. It doesn't seem to have a clasp anymore."
	greyscale_colors = BIMBO_COLLAR_COLORS
	// Only spawned by the makeover, never mapped, so it needs no map preview icon.
	flags_1 = parent_type::flags_1 | NO_NEW_GAGS_PREVIEW_1
	tagname = BIMBO_ID_ASSIGNMENT
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF

/obj/item/clothing/neck/human_petcollar/bimbo/Initialize(mapload)
	. = ..()
	name = "[initial(name)] - [tagname]"

/obj/item/clothing/neck/human_petcollar/bimbo/equipped(mob/user, slot)
	. = ..()
	if(slot & ITEM_SLOT_NECK)
		ADD_TRAIT(src, TRAIT_NODROP, BIMBO_TRAIT_SOURCE)

/obj/item/clothing/shoes/high_heels/bimbo
	name = "pink high heels"
	desc = "Tall, glossy and pink. They used to be a much more sensible pair of shoes."
	greyscale_colors = BIMBO_LUSTWISH_PINK
	flags_1 = parent_type::flags_1 | NO_NEW_GAGS_PREVIEW_1

/// Cosmetic trim for the makeover. Applied as an override, so the card keeps its real trim and access underneath.
/datum/id_trim/maverick_bimbo
	assignment = BIMBO_ID_ASSIGNMENT
	trim_icon = 'modular_~maverick/icons/obj/card/bimbo_trim.dmi'
	trim_state = "trim_slut"
	department_color = BIMBO_MAKEOVER_PINK
	subdepartment_color = BIMBO_MAKEOVER_PINK
	department_state = "department"
	sechud_icon = 'modular_~maverick/icons/obj/card/bimbo_hud.dmi'
	sechud_icon_state = "hudslut"

// Trim overrides only carry the sechud icon state, not the file. Point at our file while the makeover state is showing.
/obj/item/card/id/advanced/get_trim_sechud_icon()
	if(sechud_icon_state_override == "hudslut")
		return 'modular_~maverick/icons/obj/card/bimbo_hud.dmi'
	return ..()
