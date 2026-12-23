// Replacement Pingsky.
//
// Officer Pingsky is a one-per-station securitron with no recipe of its own, so once it was
// destroyed it was gone for the round. Robotics can now print a Pingsky personality chip at the
// exosuit fabricator (starting Robotics research) and install it in a plain securitron. The
// securitron becomes Officer Pingsky: same stats as before, radio on the AI channel, stays at
// its post instead of patrolling.

/obj/item/bot_personality_chip
	name = "bot personality chip"
	desc = "A personality chip for a station bot."
	icon = 'icons/obj/devices/circuitry_n_data.dmi'
	icon_state = "secmodschematic"
	w_class = WEIGHT_CLASS_SMALL
	/// Exact bot type the chip can be installed in. Subtypes (Beepsky, ED-209) are refused.
	var/base_bot_type
	/// Bot type the chip turns it into.
	var/result_bot_type

/obj/item/bot_personality_chip/pingsky
	name = "Pingsky personality chip"
	desc = "Install it in a finished securitron to make it Officer Pingsky, guard of the AI satellite. It reports on the AI channel and stays at its post."
	custom_materials = list(/datum/material/iron = HALF_SHEET_MATERIAL_AMOUNT, /datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT)
	base_bot_type = /mob/living/basic/bot/secbot
	result_bot_type = /mob/living/basic/bot/secbot/pingsky

/obj/item/bot_personality_chip/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(interacting_with.type != base_bot_type)
		return NONE
	var/mob/living/basic/bot/old_bot = interacting_with
	if(old_bot.client || old_bot.stat == DEAD)
		to_chat(user, span_warning("[old_bot] won't accept a new personality right now."))
		return ITEM_INTERACT_BLOCKING
	if(old_bot.bot_access_flags & BOT_COVER_EMAGGED)
		to_chat(user, span_warning("[old_bot]'s corrupted firmware rejects [src]."))
		return ITEM_INTERACT_BLOCKING
	user.visible_message(span_notice("[user] starts installing [src] in [old_bot]."), span_notice("You start installing [src] in [old_bot]."))
	if(!do_after(user, 3 SECONDS, target = old_bot))
		return ITEM_INTERACT_BLOCKING
	if(QDELETED(old_bot) || QDELETED(src))
		return ITEM_INTERACT_BLOCKING
	var/turf/bot_turf = get_turf(old_bot)
	var/old_dir = old_bot.dir
	qdel(old_bot)
	var/mob/living/basic/bot/new_bot = new result_bot_type(bot_turf)
	new_bot.setDir(old_dir)
	user.visible_message(span_notice("[user] installs [src], and [new_bot] boots up."), span_notice("You install [src]. [new_bot] boots up."))
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/datum/design/pingsky_chip
	name = "Pingsky Personality Chip"
	desc = "Turns a finished securitron into Officer Pingsky, the AI satellite's guard."
	build_type = MECHFAB
	build_path = /obj/item/bot_personality_chip/pingsky
	materials = list(
		/datum/material/iron = HALF_SHEET_MATERIAL_AMOUNT,
		/datum/material/glass = HALF_SHEET_MATERIAL_AMOUNT,
	)
	construction_time = 5 SECONDS
	category = list(
		RND_CATEGORY_MECHFAB_CYBORG + RND_SUBCATEGORY_MECHFAB_CYBORG_CONTROL_INTERFACES
	)

/datum/techweb_node/robotics/New()
	unlocked_designs += list(/datum/design/pingsky_chip)
	. = ..()
