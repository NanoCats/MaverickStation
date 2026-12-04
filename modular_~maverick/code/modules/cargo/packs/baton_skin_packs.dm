/*
 * Acquisition for the stun baton skin system (see modular_~maverick/code/modules/security/baton_skins.dm).
 * Single briefcase: ORDER_EMAG_ONLY, so the cargo console has to be hacked first before this even shows up.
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
	desc = "A single baton briefcase that fell off the back of a supply shuttle. Nobody will miss it. Needs a key, sold separately."
	cost = 10
	order_flags = ORDER_GOODY | ORDER_EMAG_ONLY
	contains = list(/obj/structure/mystery_box/baton_briefcase)

/datum/supply_pack/security/baton_briefcase_sixpack
	name = "Baton Briefcase Crate"
	desc = "A secure crate holding six baton briefcases. Keys sold separately from cargo."
	cost = CARGO_CRATE_VALUE * 2
	contains = list(/obj/structure/mystery_box/baton_briefcase = 6)
	crate_name = "baton briefcase crate"
