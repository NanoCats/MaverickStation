/**
 * Makeover: every bimbo can recolor any GAGS item, no spray can needed.
 *
 * Press the button, then click an item: in your hands, on your body through the inventory, or next to you.
 * Anything with greyscale colors opens the color menu. Anything else just won't take the color.
 * The overwrite outfit's own "makeover" lives in bimbo_makeover.dm; this is the one you do yourself.
 */
/datum/action/cooldown/bimbo_restyle
	name = "Makeover"
	desc = "Give something a cute new look. Click this, then click an item to change its colors."
	button_icon = 'icons/obj/cosmetic.dmi'
	button_icon_state = "dyespray"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_INCAPACITATED | AB_CHECK_HANDS_BLOCKED
	click_to_activate = TRUE
	cooldown_time = 1 SECONDS

/datum/action/cooldown/bimbo_restyle/set_click_ability(mob/on_who)
	. = ..()
	if(.)
		on_who.balloon_alert(on_who, "pick something to make over")

/datum/action/cooldown/bimbo_restyle/Activate(atom/target)
	var/mob/living/carbon/human/stylist = owner
	if(!isitem(target))
		stylist.balloon_alert(stylist, "pick an item!")
		return FALSE
	var/obj/item/item = target
	if(!stylist.can_perform_action(item, NEED_DEXTERITY|NEED_HANDS|FORBID_TELEKINESIS_REACH))
		return FALSE
	if(!initial(item.greyscale_config) || !item.greyscale_colors)
		stylist.balloon_alert(stylist, "it won't take the color!")
		to_chat(stylist, span_purple("You try really hard to make [item] cuter, but it, like, just won't change color. Rude."))
		return FALSE
	INVOKE_ASYNC(src, PROC_REF(open_menu), item)
	StartCooldown()
	return TRUE

/datum/action/cooldown/bimbo_restyle/proc/open_menu(obj/item/item)
	var/list/allowed_configs = list("[initial(item.greyscale_config)]")
	if(initial(item.greyscale_config_worn))
		allowed_configs += "[initial(item.greyscale_config_worn)]"
	if(initial(item.greyscale_config_inhand_left))
		allowed_configs += "[initial(item.greyscale_config_inhand_left)]"
	if(initial(item.greyscale_config_inhand_right))
		allowed_configs += "[initial(item.greyscale_config_inhand_right)]"
	var/datum/greyscale_modify_menu/bimbo_restyle/menu = new(
		item,
		owner,
		allowed_configs,
		CALLBACK(src, PROC_REF(apply_restyle), item),
		starting_icon_state = item::post_init_icon_state || item::icon_state,
		starting_config = initial(item.greyscale_config),
		starting_colors = item.greyscale_colors,
	)
	menu.ui_interact(owner)

/datum/action/cooldown/bimbo_restyle/proc/apply_restyle(obj/item/item, datum/greyscale_modify_menu/menu)
	var/mob/living/carbon/human/stylist = owner
	if(QDELETED(item) || isnull(stylist) || !stylist.can_perform_action(item, NEED_DEXTERITY|NEED_HANDS|FORBID_TELEKINESIS_REACH))
		menu.ui_close()
		return
	item.set_greyscale(menu.split_colors)
	item.update_slot_icon()
	playsound(item, 'sound/effects/spray.ogg', 15, TRUE, -4)
	stylist.visible_message(
		span_notice("[stylist] gives [item] a quick makeover."),
		span_purple(pick("So much cuter!", "Perfect. You're, like, a genius at this.", "Ooh, it's totally you now.")),
	)

/// The color menu, kept open only while the bimbo stays next to the item and can still use her hands
/datum/greyscale_modify_menu/bimbo_restyle

/datum/greyscale_modify_menu/bimbo_restyle/ui_status(mob/user, datum/ui_state/state)
	return min(
		ui_status_only_living(user, target),
		ui_status_user_is_abled(user, target),
		ui_status_user_strictly_adjacent(user, target),
	)
