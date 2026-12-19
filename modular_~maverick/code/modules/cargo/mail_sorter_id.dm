/// The sorter's own state names, which its file keeps to itself
#define MAIL_SORTER_IDLE "idle"
#define MAIL_SORTER_SORTING "sorting"

/**
 * Swipe an ID on the mail sorter and it spits out every letter addressed to whoever the ID belongs to, so nobody has
 * to dig through the whole department's pile for their own mail.
 */
/obj/machinery/mailsorter/item_interaction(mob/user, obj/item/thingy, params)
	var/obj/item/card/id/card = thingy.GetID()
	if(isnull(card) || istype(thingy, /obj/item/mail) || istype(thingy, /obj/item/storage/bag/mail))
		return ..()
	if(machine_stat & (NOPOWER|BROKEN))
		return ITEM_INTERACT_BLOCKING
	if(currentstate != MAIL_SORTER_IDLE)
		balloon_alert(user, "busy!")
		return ITEM_INTERACT_BLOCKING
	if(!card.registered_name)
		balloon_alert(user, "card has no name!")
		return ITEM_INTERACT_BLOCKING
	var/list/theirs = list()
	for(var/obj/item/mail/letter in mail_list)
		var/datum/mind/recipient = letter.recipient_ref?.resolve()
		if(recipient && recipient.name == card.registered_name)
			theirs += letter
	if(!length(theirs))
		playsound(src, 'sound/machines/buzz/buzz-sigh.ogg', 30, TRUE)
		balloon_alert(user, "no mail for [card.registered_name]")
		return ITEM_INTERACT_BLOCKING
	currentstate = MAIL_SORTER_SORTING
	update_appearance(UPDATE_OVERLAYS)
	playsound(src, 'sound/machines/mail_sort.ogg', 20, TRUE)
	balloon_alert(user, "finding your mail...")
	addtimer(CALLBACK(src, PROC_REF(eject_mail_for), user, theirs), 2 SECONDS)
	return ITEM_INTERACT_SUCCESS

/// Spits out the letters found for a swiped ID
/obj/machinery/mailsorter/proc/eject_mail_for(mob/user, list/letters)
	var/turf/unload_turf = get_unload_turf()
	var/ejected = 0
	for(var/obj/item/mail/letter as anything in letters)
		if(QDELETED(letter) || !(letter in mail_list))
			continue
		letter.forceMove(unload_turf)
		mail_list -= letter
		ejected++
	currentstate = MAIL_SORTER_IDLE
	update_appearance(UPDATE_OVERLAYS)
	if(ejected && user)
		to_chat(user, span_notice("[src] spits out [ejected] letter\s for you."))

#undef MAIL_SORTER_IDLE
#undef MAIL_SORTER_SORTING
