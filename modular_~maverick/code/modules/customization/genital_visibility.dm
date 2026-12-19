/**
 * "Hidden by clothes" genitals also hide behind underwear, going by the underwear the character has picked.
 * A species that cannot wear underwear never shows it, but the picked underwear stays on the mob and still hid
 * the genitals. The body looked bare and showed nothing. With no underwear to wear, only clothes can cover them.
 */
/datum/sprite_accessory/genital/is_hidden(mob/living/carbon/human/target_mob)
	if(!HAS_TRAIT(target_mob, TRAIT_NO_UNDERWEAR))
		return ..()
	var/obj/item/organ/genital/genital = target_mob.get_organ_slot(associated_organ_slot)
	if(genital?.visibility_preference != GENITAL_HIDDEN_BY_CLOTHES)
		return ..()
	if((target_mob.w_uniform && target_mob.w_uniform.body_parts_covered & genital_location) || (target_mob.wear_suit && target_mob.wear_suit.body_parts_covered & genital_location))
		return TRUE
	if(istype(target_mob.wear_suit, /obj/item/clothing/suit/toggle/labcoat/hospitalgown))
		return TRUE
	return FALSE
