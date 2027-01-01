/**
 * Department-paid crates open for Central Command's responders. Bubber locks a crate bought from a department budget
 * to whoever that department pays, and an ERT is paid by nobody here, so Aeri's ERT roboticist was turned away from
 * Engineering's sheet crates (Dec 31) while every door opened. A responsory ERT ID (special operations access) now
 * opens department crates. Crates someone bought for themselves stay theirs.
 */
/datum/component/locked_to_account/account_matches(mob/living/user, obj/structure/closet/source, silent = TRUE)
	if(!isnull(user) && istype(buyer_account, /datum/bank_account/department))
		var/obj/item/card/id/id_card = user.get_idcard(TRUE)
		if(id_card && (ACCESS_CENT_SPECOPS in id_card.GetAccess()))
			return TRUE
	return ..()
