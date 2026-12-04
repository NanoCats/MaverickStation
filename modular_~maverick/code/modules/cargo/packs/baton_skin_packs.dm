/*
 * Acquisition for the stun baton skin system (see modular_~maverick/code/modules/security/baton_skins.dm).
 * TF2 crate/key split: the case itself is sold cheap and open to anyone with cargo access, same as any
 * other goody pack. No hack needed to buy it. It's close to worthless without a key, and the key is
 * where the real cost sits.
 * Six-pack crate: a normal security department order, gated by ACCESS_SECURITY like any other sec gear,
 * same as the rest of /datum/supply_pack/security.
 */

/datum/supply_pack/goody/baton_key
	name = "Baton Case Key (ON SALE FOR 249 CREDITS!!!)"
	desc = "A baton case key, for opening baton cases earned through Security. No refunds. All sales final."
	cost = 249 // if it's not 250 people will think it's cheaper because marketing
	contains = list(/obj/item/baton_key)

/datum/supply_pack/goody/baton_briefcase
	name = "\"Lost\" Security Briefcase"
	desc = "A single baton briefcase that fell off the back of a supply shuttle. Needs a key, sold separately."
	cost = 10
	order_flags = ORDER_GOODY
	contains = list(/obj/structure/mystery_box/baton_briefcase)

/datum/supply_pack/security/baton_briefcase_sixpack
	name = "Baton Briefcase Crate"
	desc = "A secure crate holding six baton briefcases. Keys sold separately from cargo."
	cost = CARGO_CRATE_VALUE * 2
	contains = list(/obj/structure/mystery_box/baton_briefcase = 6)
	crate_name = "baton briefcase crate"
