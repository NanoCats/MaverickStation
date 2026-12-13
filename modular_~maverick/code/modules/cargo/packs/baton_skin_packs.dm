/*
 * Acquisition for the stun baton skin system (see modular_~maverick/code/modules/security/baton_skins.dm).
 * TF2 crate/key split: the case itself is sold cheap, and the key is where the real cost sits.
 * Everything here is security only: the case, the key and the six-pack crate all need ACCESS_SECURITY
 * to order, so guards and officers can buy them and the rest of the crew can't.
 */

/datum/supply_pack/goody/baton_key
	name = "Baton Case Key (ON SALE FOR 249 CREDITS!!!)"
	desc = "A baton case key, for opening baton cases earned through Security. No refunds. All sales final."
	cost = 249 // if it's not 250 people will think it's cheaper because marketing
	access_view = ACCESS_SECURITY
	contains = list(/obj/item/baton_key)

/datum/supply_pack/goody/baton_briefcase
	name = "\"Lost\" Security Briefcase"
	desc = "A single baton briefcase that fell off the back of a supply shuttle. Needs a key, sold separately."
	cost = 10
	order_flags = ORDER_GOODY
	access_view = ACCESS_SECURITY
	contains = list(/obj/item/baton_briefcase)

/datum/supply_pack/security/baton_briefcase_sixpack
	name = "Baton Briefcase Crate"
	desc = "A secure crate holding six baton briefcases. Keys sold separately from cargo."
	cost = CARGO_CRATE_VALUE * 2
	access_view = ACCESS_SECURITY
	contains = list(/obj/item/baton_briefcase = 6)
	crate_name = "baton briefcase crate"

/// Lets Security spend its department order freebie on keys instead of anything useful.
/datum/supply_pack/security/baton_key_threepack
	name = "Baton Case Key Crate"
	desc = "Three baton case keys, priced at a generous 249 credits each. No refunds. All sales final."
	cost = 747
	access_view = ACCESS_SECURITY
	contains = list(/obj/item/baton_key = 3)
	crate_name = "baton key crate"
