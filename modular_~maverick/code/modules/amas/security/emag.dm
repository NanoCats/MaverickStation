/**
 * An emagged AMAS cyborg.
 *
 * Emagging unlocks the cyborg's hidden weapon modules, like it does for any cyborg. An AMAS unit drops its job,
 * follows whoever emagged it and fights anyone who hurts them or comes after them, with those weapons.
 * After a few minutes the hacked software crashes: the unit loses the weapons, goes back to its normal laws,
 * sits out a reboot and returns to work.
 *
 * Tampering with a station synthetic is a crime, if anyone saw it.
 */
/mob/living/silicon/robot/emag_act(mob/user, obj/item/card/emag/emag_card)
	var/was_emagged = emagged
	. = ..()
	if(!was_emagged && emagged)
		SEND_SIGNAL(src, COMSIG_AMAS_UNIT_EMAGGED, user)

/datum/amas_brain/proc/on_emagged(datum/source, mob/living/user)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(serve_emagger), user)

/datum/amas_brain/proc/serve_emagger(mob/living/user)
	if(!isliving(user) || QDELETED(body))
		return
	emag_master_ref = WEAKREF(user)
	emag_until = world.time + AMAS_EMAG_LOYALTY_TIME
	hostile_until -= WEAKREF(user)
	grievances -= WEAKREF(user)
	end_task()
	log_activity("Emagged by [user]. Serving them for [DisplayTimeText(AMAS_EMAG_LOYALTY_TIME)].")
	log_game("AMAS: [body.real_name] was emagged by [key_name(user)] and serves them for [DisplayTimeText(AMAS_EMAG_LOYALTY_TIME)].")
	SSamas.crime_seen(user, "Tampering with a station synthetic", 2, body)

/// Runs instead of normal danger checks while emagged: serve the master, and crash once the time runs out
/datum/amas_brain/proc/check_emag()
	var/mob/living/master = emag_master_ref?.resolve()
	if(world.time >= emag_until || isnull(master) || master.stat == DEAD)
		emag_crash()
		return
	if(istype(current_task, /datum/amas_task/serve_master))
		return
	var/datum/amas_task/serve_master/serve = new(src)
	serve.target = master
	give_task(serve)
	body.say(pick("New directive accepted.", "Awaiting your orders.", "Primary user updated."), forced = "AMAS emagged")

/// The hacked software gives out: weapons locked away, laws restored, a reboot, then back to work
/datum/amas_brain/proc/emag_crash()
	emag_master_ref = null
	emag_until = 0
	end_task()
	if(!iscyborg(body))
		return
	var/mob/living/silicon/robot/unit = body
	if(unit.stat == STABLE)
		unit.say("Fatal exception in unauthorized directive. Rebooting.", forced = "AMAS emagged")
	unit.SetEmagged(FALSE)
	unit.replace_law_set(get_round_default_lawset())
	unit.Unconscious(1 MINUTES)
	log_activity("Hacked software crashed. Rebooting and returning to work.")
	log_game("AMAS: [unit.real_name]'s emag wore off at [AREACOORD(unit)].")

/// Who is a threat to the master: anyone who hit them lately, or any unit going after them
/datum/amas_brain/proc/threat_to_master(mob/living/master)
	var/mob/living/closest
	for(var/mob/living/other in view(AMAS_WITNESS_RANGE, body))
		if(other == body || other == master || other.stat == DEAD)
			continue
		var/is_threat = SSamas.recent_hits(other, master, 10 SECONDS) || is_hostile_to(other)
		if(!is_threat)
			var/datum/amas_brain/other_brain = SSamas.brain_of(other)
			var/datum/amas_task/arrest/arrest = other_brain?.current_task
			is_threat = istype(arrest) && arrest.get_suspect() == master
		if(is_threat && (isnull(closest) || get_dist(body, other) < get_dist(body, closest)))
			closest = other
	return closest

/// The best weapon module we have: an emag gun that can shoot first, then any gun that can, then the hardest hitting thing we carry
/datum/amas_brain/proc/get_emag_weapon()
	if(!iscyborg(body))
		return null
	var/mob/living/silicon/robot/unit = body
	var/obj/item/gun/backup_gun
	var/obj/item/best
	for(var/obj/item/module as anything in unit.model?.modules)
		if(istype(module, /obj/item/gun))
			var/obj/item/gun/gun = module
			if(!gun.can_shoot())
				continue
			if(module in unit.model.emag_modules)
				return amas_hold_module(unit, gun) ? gun : null
			backup_gun ||= gun
			continue
		if(module.force > best?.force)
			best = module
	if(backup_gun)
		return amas_hold_module(unit, backup_gun) ? backup_gun : null
	return amas_hold_module(unit, best) ? best : null

/**
 * Follows the emagger around and fights for them.
 */
/datum/amas_task/serve_master
	name = "Serving whoever emagged it"
	continuous = TRUE

/datum/amas_task/serve_master/still_needed()
	return !QDELETED(target) && brain.emag_master_ref?.resolve() == target

/datum/amas_task/serve_master/act_from_range(mob/living/worker)
	var/mob/living/master = target
	var/mob/living/threat = brain.threat_to_master(master)
	if(isnull(threat))
		worker.set_combat_mode(FALSE)
		brain.set_doing("Following [master] (emagged)")
		// Stay close but out of the way
		return get_dist(worker, master) <= 2
	worker.set_combat_mode(TRUE)
	brain.set_doing("Defending [master] from [threat] (emagged)")
	var/obj/item/weapon = brain.get_emag_weapon()
	if(istype(weapon, /obj/item/gun))
		var/obj/item/gun/gun = weapon
		worker.face_atom(threat)
		if(gun.try_fire_gun(threat, worker))
			log_combat(worker, threat, "shot at", gun, "(emagged AMAS unit defending [master])")
		return TRUE
	if(worker.Adjacent(threat))
		worker.face_atom(threat)
		weapon?.melee_attack_chain(worker, threat)
		log_combat(worker, threat, "attacked", weapon, "(emagged AMAS unit defending [master])")
		return TRUE
	brain.head_to(threat)
	return TRUE

/datum/amas_task/serve_master/on_end(mob/living/worker)
	worker?.set_combat_mode(FALSE)

/datum/amas_task/serve_master/describe()
	return "serving [target] (emagged)"
