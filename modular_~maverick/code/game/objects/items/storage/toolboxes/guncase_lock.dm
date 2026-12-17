// A lock shared by every gun case in the fork that wants one.
//
// This started on the signature cases. The Carwo gunsets then needed the same behaviour, and copying
// fifty lines of lock handling into a second case family is how two implementations drift apart, so it
// lives on the common guncase parent instead. It is off by default, so every other gun case in the
// game, upstream's included, behaves exactly as it did.
//
// How the lock decides who gets in:
//   keyed_to set    the person it was issued to, plus anyone holding the case's own access so that
//                   security can still confiscate one, unless allow_confiscation is switched off
//   required_trim   only that trim, access ignored
//   neither         ordinary access checking, and a case that sets no access at all is a public
//                   lock that any ID can work, the way an airlock with no access set is a public door
//
// The case is never destroyed by being hit. It keeps a tally of the beating and pops its lock when
// that gets high enough, so the contents are always reachable eventually and never simply deleted.

/obj/item/storage/toolbox/guncase
	/// Set TRUE to give this case a working lock. Everything below is inert while it is FALSE.
	var/case_lock = FALSE
	/// Is the lock currently engaged
	var/case_sealed = TRUE
	/// Registered name this case has been stamped to, the way a claimed personal locker is. Blank means
	/// unclaimed and the lock works on access alone. Set when a case is issued through the loadout.
	var/keyed_to
	/// Whether someone else holding the right access can still work the lock on a keyed case. Leaving
	/// this TRUE is what lets security confiscate one; FALSE makes a keyed case openable by its owner only.
	var/allow_confiscation = TRUE
	/// If set, only an ID with this trim works the lock, and access is ignored
	var/datum/id_trim/required_trim
	/// Whether the lock has been forced open
	var/case_lock_broken = FALSE
	/// Cosmetic damage tally. A locking case is indestructible, so nothing here is real integrity; it
	/// exists so the case can complain convincingly and so the lock has something to give way to.
	var/case_scuffing = 0
	/// BF-3 workaround. Two spare vars keep the -DUNIT_TESTS build under DreamMaker's 65468 unique variable
	/// definition limit. Delete both when BYOND 516.1690 is pinned. See claude/Blackflags.md.
	var/_bf3_spare_a
	var/_bf3_spare_b

/obj/item/storage/toolbox/guncase/Initialize(mapload)
	. = ..()
	// Engage the storage lock to match the lid from the start. Without this a fresh case showed a red
	// lamp but opened anyway until someone swiped it once.
	if(case_lock)
		sync_storage_lock()

/// Whether the storage inside is allowed to open once the lid is unlocked. Cases that have to be
/// unpacked before they hold anything override this.
/obj/item/storage/toolbox/guncase/proc/storage_ready()
	return TRUE

/// Re-applies the storage lock to match the state of the lid
/obj/item/storage/toolbox/guncase/proc/sync_storage_lock(mob/user)
	if(isnull(atom_storage))
		return
	atom_storage.set_locked(case_sealed || !storage_ready() ? STORAGE_FULLY_LOCKED : STORAGE_NOT_LOCKED)
	if(case_sealed && user)
		atom_storage.hide_contents(user)

/// Whether this ID is allowed to work the lock
/obj/item/storage/toolbox/guncase/proc/can_unlock(obj/item/card/id/id_card)
	if(keyed_to)
		if(id_card.registered_name == keyed_to)
			return TRUE
		// Not the owner. Anyone with the case's own access can still get it open unless that is switched off,
		// because a case literally nobody else can open is an antagonist's dream. A case with no access of its
		// own has nobody to confiscate it: check_access() passes everyone when nothing is required.
		if(!allow_confiscation || !(length(req_access) || length(req_one_access)))
			return FALSE
		return check_access(id_card)
	if(required_trim)
		return istype(id_card.trim, required_trim)
	return check_access(id_card)

/obj/item/storage/toolbox/guncase/proc/break_case_lock()
	if(case_lock_broken)
		return
	case_lock_broken = TRUE
	case_sealed = FALSE
	playsound(src, 'sound/effects/structure_stress/pop3.ogg', 60, TRUE)
	sync_storage_lock()
	update_appearance()

/// An emag shorts the lock out, the same as beating it open but quick and quiet
/obj/item/storage/toolbox/guncase/emag_act(mob/user, obj/item/card/emag/emag_card)
	if(!case_lock)
		return ..()
	if(case_lock_broken)
		balloon_alert(user, "lock already broken!")
		return FALSE
	do_sparks(3, TRUE, src)
	balloon_alert(user, "lock shorted out")
	break_case_lock()
	return TRUE

/obj/item/storage/toolbox/guncase/examine(mob/user)
	. = ..()
	if(!case_lock)
		return
	if(case_lock_broken)
		. += span_notice("The lock appears to be broken.")
	var/wear = (case_scuffing / max_integrity) * 100
	switch(wear)
		if(1 to 25)
			. += "It looks a little scuffed."
		if(25 to 60)
			. += "It looks slightly damaged."
		if(60 to 90)
			. += "It appears heavily damaged."
		if(90 to INFINITY)
			. += span_warning("It's falling apart!")

/obj/item/storage/toolbox/guncase/take_damage(damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armour_penetration)
	. = ..()
	if(!case_lock || isnull(damage_amount) || damage_amount <= 0)
		return
	case_scuffing += damage_amount
	if(case_scuffing < max_integrity)
		return
	case_scuffing = 0
	break_case_lock()

/obj/item/storage/toolbox/guncase/update_icon_state()
	. = ..()
	if(!case_lock || opened)
		return
	if(case_lock_broken)
		icon_state = "[initial(icon_state)]-broken"
		return
	if(case_sealed)
		return
	icon_state = "[initial(icon_state)]_unlocked"

/obj/item/storage/toolbox/guncase/add_context(atom/source, list/context, obj/item/held_item, mob/user)
	if(!case_lock)
		return ..()
	if(isnull(held_item) || case_lock_broken || isnull(held_item.GetID()))
		return NONE
	context[SCREENTIP_CONTEXT_LMB] = case_sealed ? "Unlock with ID" : "Lock with ID"
	return CONTEXTUAL_SCREENTIP_SET

/obj/item/storage/toolbox/guncase/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!case_lock)
		return ..()
	var/obj/item/card/id/id_card = tool.GetID()
	if(isnull(id_card))
		return NONE
	if(!can_unlock(id_card))
		balloon_alert(user, "access denied!")
		playsound(src, 'sound/machines/buzz/buzz-sigh.ogg', 30, TRUE)
		return ITEM_INTERACT_BLOCKING
	if(!case_sealed && opened)
		balloon_alert(user, "close the lid first!")
		return ITEM_INTERACT_BLOCKING
	if(case_lock_broken)
		balloon_alert(user, "lock is broken!")
		return ITEM_INTERACT_BLOCKING
	case_sealed = !case_sealed
	sync_storage_lock(user)
	balloon_alert(user, case_sealed ? "case locked" : "case unlocked")
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	update_appearance()
	return ITEM_INTERACT_SUCCESS

/obj/item/storage/toolbox/guncase/attack_self(mob/user)
	if(case_lock && case_sealed)
		balloon_alert(user, "it's locked!")
		return
	return ..()

/obj/item/storage/toolbox/guncase/click_alt(mob/user)
	if(case_lock && case_sealed)
		balloon_alert(user, "it's locked!")
		return CLICK_ACTION_BLOCKING
	return ..()

// A keyed case follows its owner's rename, the same way their ID and PDA do. Some names land after the
// loadout has already stamped the case: the clown's and mime's stage names, the Nameless quirk, a midround
// traitor's alias. Without this the case stayed keyed to the old name, the ID now carried the new one, and
// a case with no access of its own then had nobody at all who could open it.
/mob/replace_identification_name(oldname, newname)
	. = ..()
	for(var/obj/item/storage/toolbox/guncase/carried_case in get_all_contents())
		if(carried_case.keyed_to && carried_case.keyed_to == oldname)
			carried_case.keyed_to = newname
