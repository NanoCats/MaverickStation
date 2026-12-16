/**
 * Security crew can ask the warden for a weapon.
 *
 * On blue alert the armory stays shut, but a security officer can ask the warden, in person or on the security channel,
 * with something like "Warden, requesting a shotgun". The warden fetches one from the racks and leaves it on the armory
 * desk for them. It picks the weapon they named when the racks have one, else any gun. One weapon per person every ten
 * minutes. A weapon nobody collects goes back on the rack after five.
 *
 * On green the answer is no. From amber up the armory is open, so they get told to help themselves.
 */

/datum/controller/subsystem/amas
	/// Words that name a weapon in a request (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/weapon_words = list(
		"weapon", "weapons", "gun", "guns", "firearm", "rifle", "shotgun", "laser", "lasers", "disabler", "smg", "pistol",
		"sidearm", "lethals", "armory", "armoury", "ion", "carbine",
	)

/datum/controller/subsystem/amas
	/// Words that make it a request (an SSamas var, not a global: the test build sits at the engine limit on globals)
	var/list/request_words = list(
		"need", "request", "requesting", "requisition", "issue", "give", "get", "sign", "checkout", "borrow", "want", "can",
		"could", "send",
	)

/// Whether someone works in Security
/proc/amas_is_security_crew(mob/living/person)
	return !!(person.mind?.assigned_role?.departments_bitflags & DEPARTMENT_BITFLAG_SECURITY)

/datum/amas_brain/security/warden
	/// People we handed a weapon to, keyed by weakref, with the world.time they may ask again
	var/list/request_cooldowns = list()
	/// Weapons we left on the desk for someone, keyed by weakref, with the world.time they go back on the rack
	var/list/issued_weapons = list()

/datum/amas_brain/security/warden/Destroy()
	request_cooldowns = null
	issued_weapons = null
	return ..()

/datum/amas_brain/security/warden/take_call(mob/living/speaker, message, frequency, heard_name)
	if(take_weapon_request(speaker, message, frequency))
		return TRUE
	return ..()

/// Answers a security officer asking for a weapon. Returns TRUE if the message was one.
/datum/amas_brain/security/warden/proc/take_weapon_request(mob/living/speaker, message, frequency)
	if(frequency && frequency != FREQ_SECURITY)
		return FALSE
	var/list/words = amas_message_words(message)
	if(!length(words & SSamas.weapon_words) || !length(words & SSamas.request_words))
		return FALSE
	if(!amas_is_security_crew(speaker))
		return FALSE
	var/reply_channel = frequency == FREQ_SECURITY ? RADIO_CHANNEL_SECURITY : null
	var/speaker_name = first_name(speaker.real_name)
	if(SSsecurity_level.get_current_level_as_number() < AMAS_ARMORY_REQUEST_LEVEL)
		reply(reply_channel, "[speaker_name], negative. No weapons out of the armory on green.")
		return TRUE
	if(amas_armory_should_open())
		reply(reply_channel, "[speaker_name], the armory's open for the alert. Help yourself.")
		return TRUE
	var/datum/weakref/key = WEAKREF(speaker)
	if(world.time < request_cooldowns[key])
		reply(reply_channel, "[speaker_name], you already have one signed out.")
		return TRUE
	if(current_task && !istype(current_task, /datum/amas_task/man_post) && !istype(current_task, /datum/amas_task/patrol))
		reply(reply_channel, "[speaker_name], I'm tied up. Ask again in a minute.")
		return TRUE
	var/obj/item/weapon = find_weapon_for(words)
	if(isnull(weapon))
		reply(reply_channel, "[speaker_name], the racks are empty. Nothing to hand out.")
		return TRUE
	request_cooldowns[key] = world.time + AMAS_ARMORY_REQUEST_COOLDOWN
	var/datum/amas_task/issue_weapon/issue = new(src)
	issue.target = weapon
	issue.requester_ref = WEAKREF(speaker)
	give_task(issue)
	reply(reply_channel, "[speaker_name], copy. Bringing \a [weapon] to the armory desk.")
	log_activity("[speaker.real_name] asked for a weapon. Fetching \a [weapon].")
	return TRUE

/// A racked weapon to hand out: one the request names if we have it, else any gun, else any weapon
/datum/amas_brain/security/warden/proc/find_weapon_for(list/words)
	var/list/asked_for = words - SSamas.request_words - list("weapon", "weapons", "gun", "guns", "firearm", "armory", "armoury")
	var/obj/item/named
	var/obj/item/any_gun
	var/obj/item/any_weapon
	for(var/turf/spot as anything in armory_shelves())
		for(var/obj/item/item as anything in amas_armory_items_on(spot))
			if(amas_armory_category(item) != AMAS_ARMORY_WEAPONS || !is_reachable(item))
				continue
			if(isnull(named) && length(amas_message_words(item.name) & asked_for))
				named = item
			if(isnull(any_gun) && istype(item, /obj/item/gun))
				any_gun = item
			any_weapon ||= item
	return named || any_gun || any_weapon

/// Weapons left on the desk too long go back to the warden to rack
/datum/amas_brain/security/warden/check_urgent()
	. = ..()
	for(var/datum/weakref/weapon_ref as anything in issued_weapons.Copy())
		var/obj/item/weapon = weapon_ref.resolve()
		if(isnull(weapon) || !isturf(weapon.loc))
			issued_weapons -= weapon_ref
			continue
		if(world.time < issued_weapons[weapon_ref])
			continue
		issued_weapons -= weapon_ref
		SSamas.armory_turn_ins += weapon_ref
		log_activity("Nobody collected \a [weapon]. It goes back on the rack.")

/**
 * Takes a weapon off the rack and leaves it on the armory desk for whoever asked.
 */
/datum/amas_task/issue_weapon
	name = "Handing out a weapon"
	continuous = TRUE
	/// Who asked for it
	var/datum/weakref/requester_ref
	/// The weapon, once in hand
	var/obj/item/carried
	/// Set once it is on the desk
	var/done = FALSE

/datum/amas_task/issue_weapon/Destroy()
	carried = null
	requester_ref = null
	return ..()

/datum/amas_task/issue_weapon/still_needed()
	if(done || QDELETED(target))
		return FALSE
	if(carried)
		return !QDELETED(carried) && (carried in brain.body.held_items)
	var/obj/item/weapon = target
	return isturf(weapon.loc)

/datum/amas_task/issue_weapon/describe()
	if(carried)
		return "bringing \a [carried] to the armory desk"
	return "taking \a [target] off the rack"

// The desk can be a hatch, reached over from the office side
/datum/amas_task/issue_weapon/act_from_range(mob/living/worker)
	if(isnull(carried) || get_dist(worker, target) > 1 || worker.Adjacent(target))
		return FALSE
	do_job(worker)
	return TRUE

/datum/amas_task/issue_weapon/do_job(mob/living/worker)
	var/datum/amas_brain/security/warden/warden = brain
	if(isnull(carried))
		var/obj/item/weapon = target
		var/obj/structure/table/desk = warden.find_armory_desk()
		if(isnull(desk) || !worker.put_in_hands(weapon))
			done = TRUE
			return
		carried = weapon
		target = desk
		return
	var/turf/desk_turf = get_turf(target)
	if(!worker.transferItemToLoc(carried, desk_turf))
		done = TRUE
		return
	carried.pixel_x = rand(-4, 4)
	carried.pixel_y = rand(-2, 4)
	warden.issued_weapons[WEAKREF(carried)] = world.time + AMAS_ARMORY_ISSUE_HOLD
	var/mob/living/requester = requester_ref?.resolve()
	SSamas.security_radio(worker, "[requester ? first_name(requester.real_name) : "Officer"], \a [carried] is waiting on the armory desk.")
	warden.log_activity("Left \a [carried] on the armory desk for [requester ? requester.real_name : "an officer"].")
	carried = null
	done = TRUE

/datum/amas_task/issue_weapon/on_end(mob/living/worker)
	if(carried && (carried in worker.held_items))
		worker.dropItemToGround(carried)
	carried = null
