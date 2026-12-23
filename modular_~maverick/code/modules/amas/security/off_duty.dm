/**
 * Handing security over to players, and going off duty.
 *
 * Once player security has been on duty for a while (a minute by default, admins can change it on SSamas), an AMAS
 * officer stops making new arrests. It finishes the one it is on, then goes off duty: it leaves its weapons on the armory
 * desk in the warden's office, puts the rest of its gear in a security locker, and heads home. The warden racks the
 * turned-in weapons like any other stray armory gear.
 *
 * Any other recall goes the same way, so an officer never walks off with the station's guns. Security cyborgs, the
 * warden and the teams AMAS sends at high wanted levels are not covered here.
 */

/datum/controller/subsystem/amas
	/// How long AMAS officers keep working once player security is on duty. Admins can change it.
	var/security_handoff_delay = AMAS_SECURITY_HANDOFF_DELAY
	/// Weapons officers left on the armory desk for the warden to rack, as weakrefs
	var/list/armory_turn_ins = list()

/// Whether an officer turned this in and it still waits to be racked
/datum/controller/subsystem/amas/proc/is_turned_in(obj/item/item)
	return (WEAKREF(item) in armory_turn_ins) && isturf(item.loc)

/// Every turned-in weapon still lying where it was left. Drops the ones that are gone or were picked up.
/datum/controller/subsystem/amas/proc/turned_in_items()
	var/list/items = list()
	for(var/datum/weakref/item_ref as anything in armory_turn_ins.Copy())
		var/obj/item/item = item_ref.resolve()
		if(QDELETED(item) || !isturf(item.loc))
			armory_turn_ins -= item_ref
			continue
		items += item
	return items

/// Whether this is the plain AMAS officer that hands over to player security
/datum/amas_brain/security/proc/hands_off_to_players()
	return type == /datum/amas_brain/security && ishuman(body) && istype(assignment, /datum/amas_watchdog/security)

/datum/amas_brain/security
	/// world.time player security was first seen on duty, or null
	var/player_security_since
	/// Set once we stop making new arrests for player security
	var/handing_off = FALSE
	/// Set while we turn in our gear on the way out
	var/going_off_duty = FALSE
	/// Why we are going off duty, for the recall once the gear is in
	var/off_duty_reason
	/// The turn-in steps we already tried, so one that cannot be done is not tried again
	var/list/turn_in_tried = list()

/datum/amas_brain/security/check_recall()
	if(going_off_duty)
		return work_off_duty()
	if(leaving || !hands_off_to_players())
		return ..()
	if(!SSamas.department_has_players(DEPARTMENT_BITFLAG_SECURITY) || SSamas.security_failing())
		player_security_since = null
		handing_off = FALSE
		return ..()
	if(isnull(player_security_since))
		player_security_since = world.time
	if(!handing_off)
		if(world.time - player_security_since < SSamas.security_handoff_delay)
			return ..()
		handing_off = TRUE
		log_activity("Player security is on duty. Finishing up, no new arrests.")
	var/datum/amas_task/arrest/arrest = current_task
	if(istype(arrest) && arrest.still_needed())
		return FALSE
	go_off_duty("player security is on duty")
	return TRUE

/// An officer turns in its gear before it leaves
/datum/amas_brain/security/recall(reason)
	if(leaving || going_off_duty)
		return
	if(type != /datum/amas_brain/security || !ishuman(body) || turn_in_tried["done"])
		return ..()
	go_off_duty(reason)

/// Stops working and starts turning in gear
/datum/amas_brain/security/proc/go_off_duty(reason)
	going_off_duty = TRUE
	handing_off = TRUE
	off_duty_reason = reason
	end_task()
	body.say(amas_line("off_duty"), forced = "AMAS security")
	log_activity("Going off duty: [reason].")

/// Runs the turn-in steps one after another, then leaves. Returns TRUE once we are on our way out.
/datum/amas_brain/security/proc/work_off_duty()
	if(current_task)
		return FALSE
	var/datum/amas_task/task = next_turn_in_task()
	if(task)
		give_task(task)
		return FALSE
	going_off_duty = FALSE
	turn_in_tried["done"] = TRUE
	recall(off_duty_reason)
	return TRUE

/// The next turn-in step, or null when there is nothing left we can do
/datum/amas_brain/security/proc/next_turn_in_task()
	if(!turn_in_tried["desk"])
		turn_in_tried["desk"] = TRUE
		var/obj/structure/table/desk = find_armory_desk()
		if(desk && length(weapons_to_turn_in()))
			var/datum/amas_task/turn_in_weapons/weapons_task = new(src)
			weapons_task.target = desk
			return weapons_task
	if(!turn_in_tried["locker"])
		turn_in_tried["locker"] = TRUE
		var/obj/structure/closet/secure_closet/locker = find_gear_locker()
		if(locker && length(gear_to_turn_in()))
			var/datum/amas_task/turn_in_gear/gear_task = new(src)
			gear_task.target = locker
			return gear_task
	return null

/// Guns, batons and ammo we carry, anywhere on us
/datum/amas_brain/security/proc/weapons_to_turn_in()
	var/list/weapons = list()
	for(var/obj/item/item in body.get_all_contents())
		// Only what we hold, wear or carry in a bag, not parts of other things like a gun's cell
		if(item.loc != body && !item.loc?.atom_storage)
			continue
		var/kind = amas_armory_category(item)
		if(kind == AMAS_ARMORY_WEAPONS || kind == AMAS_ARMORY_AMMO)
			weapons += item
	return weapons

/// Armor and kit we wear: vest, helmet, belt, HUD, mask
/datum/amas_brain/security/proc/gear_to_turn_in()
	var/list/gear = list()
	var/mob/living/carbon/human/officer = body
	for(var/obj/item/item as anything in officer.get_equipped_items())
		var/kind = amas_armory_category(item)
		if(kind == AMAS_ARMORY_ARMOR || kind == AMAS_ARMORY_TACTICAL)
			gear += item
	return gear

/// Takes an item off us, from a hand, a slot or a bag, and puts it down here
/datum/amas_brain/security/proc/hand_over(obj/item/item, atom/destination)
	// A cyborg carries evidence inside its chassis, not in an inventory slot
	if(item.loc == body && iscyborg(body))
		item.forceMove(destination)
		return TRUE
	if(item.loc == body)
		return body.transferItemToLoc(item, destination)
	if(item.loc?.atom_storage)
		return item.loc.atom_storage.attempt_remove(item, destination)
	item.forceMove(destination)
	return TRUE

/// The table weapons get turned in at: in the warden's office, else in the security office. Null if there is none.
/datum/amas_brain/security/proc/find_armory_desk()
	for(var/area_type in list(/area/station/security/warden, /area/station/security/office))
		var/obj/structure/table/best
		for(var/area/place as anything in GLOB.areas)
			if(!istype(place, area_type))
				continue
			for(var/turf/spot as anything in place.get_turfs_by_zlevel(body.z))
				var/obj/structure/table/table = locate() in spot
				if(isnull(table) || !is_reachable(table))
					continue
				if(isnull(best) || get_dist(body, table) < get_dist(body, best))
					best = table
		if(best)
			return best
	return null

/// A security locker we can open, the closest first. Null if there is none.
/datum/amas_brain/security/proc/find_gear_locker()
	var/obj/structure/closet/secure_closet/security/best
	for(var/area/station/security/place in GLOB.areas)
		for(var/turf/spot as anything in place.get_turfs_by_zlevel(body.z))
			for(var/obj/structure/closet/secure_closet/security/locker in spot)
				if(locker.broken || (locker.locked && locker.id_card) || !is_reachable(locker))
					continue
				if(isnull(best) || get_dist(body, locker) < get_dist(body, best))
					best = locker
	return best

/**
 * Leaves our weapons on the armory desk for the warden to rack.
 */
/datum/amas_task/turn_in_weapons
	name = "Turning in weapons"

/datum/amas_task/turn_in_weapons/still_needed()
	var/datum/amas_brain/security/officer = brain
	return !QDELETED(target) && length(officer.weapons_to_turn_in())

/datum/amas_task/turn_in_weapons/describe()
	return "turning in weapons at the armory desk in [get_area_name(target, TRUE)]"

// A desk behind a hatch can be reached over, from the other side of the window
/datum/amas_task/turn_in_weapons/act_from_range(mob/living/worker)
	if(get_dist(worker, target) > 1 || worker.Adjacent(target))
		return FALSE
	do_job(worker)
	return TRUE

/datum/amas_task/turn_in_weapons/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/turf/desk = get_turf(target)
	var/list/names = list()
	for(var/obj/item/weapon as anything in officer.weapons_to_turn_in())
		if(!officer.hand_over(weapon, desk))
			continue
		weapon.pixel_x = rand(-6, 6)
		weapon.pixel_y = rand(-4, 6)
		SSamas.armory_turn_ins += WEAKREF(weapon)
		names += "\a [weapon]"
	if(!length(names))
		return
	worker.visible_message(span_notice("[worker] sets [english_list(names)] down on [target]."))
	officer.log_activity("Turned in [english_list(names)] at [get_area_name(desk, TRUE)].")

/**
 * Puts our armor and kit in a security locker.
 */
/datum/amas_task/turn_in_gear
	name = "Stowing gear"

/datum/amas_task/turn_in_gear/still_needed()
	var/datum/amas_brain/security/officer = brain
	return !QDELETED(target) && length(officer.gear_to_turn_in())

/datum/amas_task/turn_in_gear/describe()
	return "stowing gear in a locker in [get_area_name(target, TRUE)]"

/datum/amas_task/turn_in_gear/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/obj/structure/closet/secure_closet/locker = target
	var/was_locked = locker.locked
	if(was_locked)
		locker.togglelock(worker, silent = TRUE)
		if(locker.locked)
			return
	if(!locker.opened && !locker.open(worker))
		return
	var/turf/spot = get_turf(locker)
	var/list/names = list()
	for(var/obj/item/gear as anything in officer.gear_to_turn_in())
		if(officer.hand_over(gear, spot))
			names += "\a [gear]"
	locker.close(worker)
	if(was_locked && !locker.opened)
		locker.togglelock(worker, silent = TRUE)
	if(length(names))
		officer.log_activity("Stowed [english_list(names)] in [locker] in [get_area_name(locker, TRUE)].")
