/**
 * Real guns from the armory.
 *
 * An officer starts its shift with an energy gun holstered. Once the armory opens at amber alert, each officer walks in
 * and takes a real gun off the racks, with spare magazines if it uses them, and holsters it. That gun is what it fires
 * when lethal force is called for. Its own lethal energy gun stays on the rack in its place, so it never walks about with
 * two. When the alert drops and the armory shuts, it hands the gun back at the armory desk, where the warden racks it
 * again, and takes its own gun back. Nothing is made from thin air: if the racks are bare, the officer makes do.
 */
/datum/amas_brain/security
	/// The real gun we took from the armory, if we carry one
	var/datum/weakref/armory_gun_ref
	/// Our own lethal gun, left on the armory rack while we carry the armory one
	var/datum/weakref/deposited_gun_ref

/// A gun that kills: a loaded or loadable firearm, or an energy gun with a harmful shot. Not toys, disablers or ion guns.
/proc/amas_is_real_gun(obj/item/gun/gun)
	if(!istype(gun) || istype(gun, /obj/item/gun/energy/ionrifle) || istype(gun, /obj/item/gun/ballistic/automatic/toy) || istype(gun, /obj/item/gun/ballistic/shotgun/toy))
		return FALSE
	if(istype(gun, /obj/item/gun/ballistic))
		return TRUE
	if(istype(gun, /obj/item/gun/energy))
		var/obj/item/gun/energy/energy_gun = gun
		for(var/obj/item/ammo_casing/energy/shot as anything in energy_gun.ammo_type)
			if(shot.harmful)
				return TRUE
	return FALSE

/// The armory gun we carry, or null
/datum/amas_brain/security/proc/armory_gun()
	var/obj/item/gun/gun = armory_gun_ref?.resolve()
	if(QDELETED(gun) || get(gun, /mob/living) != body)
		armory_gun_ref = null
		return null
	return gun

/// Whether this officer goes to the armory for a real gun: a plain officer or the warden, not a pod team with its own kit
/datum/amas_brain/security/proc/draws_from_armory()
	return ishuman(body) && !istype(src, /datum/amas_brain/security/enforcer) && !emag_master_ref

/// Our armory gun, ready to fire, or null if we have none or it is dry
/datum/amas_brain/security/proc/ready_armory_gun()
	var/obj/item/gun/gun = armory_gun()
	if(isnull(gun))
		return null
	if(istype(gun, /obj/item/gun/ballistic))
		reload(gun)
	if(!gun.can_shoot())
		return null
	if(!(gun in body.held_items) && (!free_a_hand() || !body.put_in_hands(gun)))
		return null
	if(istype(gun, /obj/item/gun/energy))
		amas_set_gun_mode(gun, TRUE)
	return gun

/// Swaps in a fresh magazine from our kit when a gun runs dry, and racks it. Returns TRUE if the gun can fire.
/datum/amas_brain/security/proc/reload(obj/item/gun/ballistic/gun)
	if(gun.can_shoot())
		return TRUE
	if(gun.internal_magazine || isnull(gun.accepted_magazine_type))
		return FALSE
	if(gun.magazine?.ammo_count())
		gun.rack(body)
		return gun.can_shoot()
	var/obj/item/ammo_box/magazine/fresh
	for(var/obj/item/ammo_box/magazine/mag in body.get_all_contents())
		if(mag != gun.magazine && istype(mag, gun.accepted_magazine_type) && mag.ammo_count())
			fresh = mag
			break
	if(isnull(fresh))
		return FALSE
	if(gun.magazine)
		var/obj/item/ammo_box/magazine/spent = gun.magazine
		gun.magazine = null
		spent.forceMove(body.drop_location())
	fresh.forceMove(body)
	gun.magazine = fresh
	fresh.forceMove(gun)
	playsound(gun, gun.load_sound, gun.load_sound_volume, gun.load_sound_vary)
	gun.chamber_round()
	if(!gun.chambered)
		gun.rack(body)
	gun.update_appearance()
	body.visible_message(span_warning("[body] slaps a fresh magazine into [gun]."))
	return gun.can_shoot()

/// Puts a gun or magazine we just took somewhere on us: a holster or suit storage for guns, then the belt, then the bag
/datum/amas_brain/security/proc/stow(obj/item/item)
	var/mob/living/carbon/human/officer = body
	if(istype(item, /obj/item/gun) && officer.equip_to_slot_if_possible(item, ITEM_SLOT_SUITSTORE, disable_warning = TRUE))
		return TRUE
	if(officer.belt?.atom_storage?.attempt_insert(item, body, messages = FALSE))
		return TRUE
	if(officer.back?.atom_storage?.attempt_insert(item, body, messages = FALSE))
		return TRUE
	return officer.equip_to_slot_if_possible(item, ITEM_SLOT_BACK, disable_warning = TRUE)

/// Leaves our own lethal guns on the armory rack we took a gun from. Returns the one we left, or null.
/datum/amas_brain/security/proc/deposit_own_gun(turf/rack)
	var/obj/item/gun/drawn = armory_gun()
	var/obj/item/gun/left
	for(var/obj/item/gun/own in body.get_all_contents())
		if(own == drawn || own.loc == drawn || !amas_is_real_gun(own) || istype(own.loc, /obj/machinery/recharger))
			continue
		if(!hand_over(own, rack))
			continue
		// Left on the rack on purpose: whoever picks it up there did not take it from us
		stop_guarding_sidearm(WEAKREF(own))
		own.pixel_x = rand(-6, 6)
		own.pixel_y = rand(-4, 6)
		deposited_gun_ref = WEAKREF(own)
		left = own
	return left

/**
 * Takes back our own gun from the armory once we hand the armory gun in. The warden passes it over the desk, so we only
 * take it while nobody can see it lie in the armory, and only if it still lies loose there.
 * Returns the gun we took back, or null.
 */
/datum/amas_brain/security/proc/take_back_own_gun()
	var/obj/item/gun/own = deposited_gun_ref?.resolve()
	if(QDELETED(own) || !isturf(own.loc) || !amas_is_armory(own.loc))
		deposited_gun_ref = null
		return null
	if(amas_is_observed(own))
		return null
	deposited_gun_ref = null
	own.pixel_x = 0
	own.pixel_y = 0
	if(!stow(own) && !body.put_in_hands(own))
		own.forceMove(body.drop_location())
	return own

/**
 * Takes a real gun off the armory's racks and tables while the armory is open, and a couple of spare magazines for it.
 */
/datum/amas_task/draw_armory_gun
	name = "Drawing a gun from the armory"
	work_time = 2 SECONDS

/datum/amas_task/draw_armory_gun/pick_target()
	var/datum/amas_brain/security/officer = brain
	if(!istype(officer) || !officer.draws_from_armory() || !amas_armory_should_open() || officer.armory_gun())
		return FALSE
	return ..()

/// Prefer a charged energy gun for an infestation when the armory is already open.
/datum/amas_task/draw_armory_gun/candidate_cost(obj/item/gun/gun)
	if(brain.body.Adjacent(gun))
		return ..() - 2 * (world.maxx + world.maxy)
	var/obj/item/gun/energy/laser = gun
	if(length(SSamas.vine_reports) && istype(laser) && amas_gun_has_mode(laser, TRUE) && laser.can_shoot())
		return ..() - world.maxx - world.maxy
	return ..()

/datum/amas_task/draw_armory_gun/get_candidates()
	var/list/guns = list()
	for(var/area/station/security/armory/armory in GLOB.areas)
		for(var/turf/spot as anything in armory.get_turfs_by_zlevel(brain.body.z))
			for(var/obj/item/gun/gun in spot)
				guns += gun
	return guns

/datum/amas_task/draw_armory_gun/needs_job(obj/item/gun/gun)
	if(!isturf(gun.loc) || gun.anchored || !amas_is_real_gun(gun) || !amas_is_armory(gun.loc))
		return FALSE
	// Three identical rifles can share a rack. A failed approach rules out that spot
	// until the retry expires, but never blocks a gun we can now pick up directly.
	if(!brain.body.Adjacent(gun))
		for(var/obj/item/gun/other in gun.loc)
			if(brain.skip_until[REF(other)] > world.time)
				return FALSE
	// A firearm with nothing to fire is dead weight: it has to be loaded, or have magazines for it in the armory
	var/obj/item/gun/ballistic/firearm = gun
	if(istype(firearm) && !firearm.can_shoot() && !length(amas_armory_magazines_for(firearm, 1)))
		return FALSE
	return TRUE

/// Loaded magazines for a firearm lying in the armory, up to the count asked for
/proc/amas_armory_magazines_for(obj/item/gun/ballistic/firearm, count)
	. = list()
	if(isnull(firearm.accepted_magazine_type) || firearm.internal_magazine)
		return
	var/turf/gun_turf = get_turf(firearm)
	var/area/armory = get_area(gun_turf)
	for(var/turf/spot as anything in armory.get_turfs_by_zlevel(gun_turf.z))
		for(var/obj/item/ammo_box/magazine/mag in spot)
			if(istype(mag, firearm.accepted_magazine_type) && mag.ammo_count())
				. += mag
				if(length(.) >= count)
					return

/datum/amas_task/draw_armory_gun/still_needed()
	var/datum/amas_brain/security/officer = brain
	return !QDELETED(target) && needs_job(target) && amas_armory_should_open() && !officer.armory_gun()

/datum/amas_task/draw_armory_gun/describe()
	return "drawing \a [target] from the armory"

/datum/amas_task/draw_armory_gun/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/obj/item/gun/gun = target
	var/turf/rack = get_turf(gun)
	if(!istype(gun) || !needs_job(gun) || !officer.free_a_hand() || !worker.put_in_hands(gun))
		return
	officer.armory_gun_ref = WEAKREF(gun)
	var/list/taken = list("\a [gun]")
	var/obj/item/gun/own_gun = officer.deposit_own_gun(rack)
	if(own_gun)
		worker.visible_message(span_notice("[worker] leaves [own_gun] on the rack."))
		officer.log_activity("Left [own_gun] on the armory rack.")
	if(istype(gun, /obj/item/gun/ballistic))
		var/obj/item/gun/ballistic/firearm = gun
		var/spares = 0
		// The spares sit on the same racks and tables as the guns, not always right beside this one
		var/list/mags = list()
		for(var/obj/item/ammo_box/magazine/mag in range(1, get_turf(worker)))
			if(isturf(mag.loc) && amas_is_armory(mag.loc) && firearm.accepted_magazine_type && istype(mag, firearm.accepted_magazine_type) && mag.ammo_count())
				mags += mag
		if(length(mags) < 2)
			mags |= amas_armory_magazines_for(firearm, 2)
		for(var/obj/item/ammo_box/magazine/mag as anything in mags)
			if(spares >= 2)
				break
			if(officer.stow(mag))
				spares++
		if(spares)
			taken += "[spares] spare [spares == 1 ? "magazine" : "magazines"]"
	officer.stow(gun)
	worker.visible_message(span_notice("[worker] takes [english_list(taken)] from the armory."))
	officer.log_activity("Drew [english_list(taken)] from the armory.")
	log_game("AMAS: [worker.real_name] drew [gun] from the armory at [AREACOORD(worker)].")

/**
 * Hands the armory gun back at the armory desk once the armory has shut again and things are calm.
 */
/datum/amas_task/return_armory_gun
	name = "Returning an armory gun"

/datum/amas_task/return_armory_gun/pick_target()
	var/datum/amas_brain/security/officer = brain
	if(!istype(officer) || amas_armory_should_open() || isnull(officer.armory_gun()) || world.time - officer.last_hit_at < AMAS_HOLSTER_CALM_TIME)
		return FALSE
	target = officer.find_armory_desk()
	return !isnull(target)

/datum/amas_task/return_armory_gun/still_needed()
	var/datum/amas_brain/security/officer = brain
	return !QDELETED(target) && !amas_armory_should_open() && officer.armory_gun()

/datum/amas_task/return_armory_gun/describe()
	return "returning a gun to the armory desk in [get_area_name(target, TRUE)]"

// A desk behind a hatch can be reached over, from the other side of the window
/datum/amas_task/return_armory_gun/act_from_range(mob/living/worker)
	if(get_dist(worker, target) > 1 || worker.Adjacent(target))
		return FALSE
	do_job(worker)
	return TRUE

/datum/amas_task/return_armory_gun/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/obj/item/gun/gun = officer.armory_gun()
	var/turf/desk = get_turf(target)
	if(isnull(gun) || isnull(desk))
		return
	var/list/returned = list(gun)
	if(istype(gun, /obj/item/gun/ballistic))
		var/obj/item/gun/ballistic/firearm = gun
		for(var/obj/item/ammo_box/magazine/mag in worker.get_all_contents())
			if(mag.loc != gun && firearm.accepted_magazine_type && istype(mag, firearm.accepted_magazine_type))
				returned += mag
	var/list/names = list()
	for(var/obj/item/item as anything in returned)
		if(!officer.hand_over(item, desk))
			continue
		item.pixel_x = rand(-6, 6)
		item.pixel_y = rand(-4, 6)
		SSamas.armory_turn_ins += WEAKREF(item)
		names += "\a [item]"
	officer.armory_gun_ref = null
	if(length(names))
		worker.visible_message(span_notice("[worker] sets [english_list(names)] down on [target]."))
		officer.log_activity("Returned [english_list(names)] to the armory desk.")
	var/obj/item/gun/own_gun = officer.take_back_own_gun()
	if(own_gun)
		worker.visible_message(span_notice("[worker] takes [own_gun] back across [target]."))
		officer.log_activity("Took [own_gun] back from the armory desk.")
