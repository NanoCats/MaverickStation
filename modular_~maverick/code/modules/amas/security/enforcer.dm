/**
 * The Justice Enforcer Team: AMAS automatons in MaxTac kit, sent at six stars.
 *
 * They hunt fairly. They land at arrivals and go where the target was last reported: by officers, cameras, witnesses
 * and suit sensors. Once they see the target they shoot to kill and take no prisoners. Each fights with its own role's
 * kit: rifles and pistols for most, mantis blades up close, and the medic keeps the squad standing.
 * When the job is over they walk back to arrivals and a pod takes them home.
 */
/datum/amas_brain/security/enforcer
	name = "Justice Enforcer"
	lethal_force = TRUE
	task_types = list(
		/datum/amas_task/maxtac_patch_up,
		/datum/amas_task/hunt,
		/datum/amas_task/patrol,
	)
	/// The person we were sent for
	var/datum/weakref/target_entry_ref
	/// Our squad role, which picks our kit and how we fight
	var/role = AMAS_MAXTAC_ASSAULT
	/// Where we wait for the pod home
	var/turf/extraction_spot
	/// When we called the pod home, or null
	var/pod_called_at

/datum/amas_brain/security/enforcer/Destroy()
	target_entry_ref = null
	extraction_spot = null
	return ..()

/datum/amas_brain/security/enforcer/set_target_entry(datum/amas_wanted/entry)
	target_entry_ref = WEAKREF(entry)

/// Enforcers bring their own kit
/datum/amas_brain/security/enforcer/setup_body()
	return

/datum/amas_brain/security/enforcer/process(seconds_per_tick)
	// Picked up by the pod home
	if(leaving && pod_called_at && istype(body.loc, /obj/structure/closet/supplypod))
		log_game("AMAS: [body.real_name] was extracted by pod.")
		amas_remove_body(body)
		return
	// Still in the pod on the way in
	if(!isturf(body.loc))
		return
	if(!leaving)
		var/datum/amas_wanted/entry = target_entry_ref?.resolve()
		// With the Fleshmind still on the station the team stays to take creature reports, then goes once it is gone
		if((QDELETED(entry) || !still_wanted(entry)) && !amas_fleshmind_active())
			dismiss("the target was cleared")
	return ..()

/datum/amas_brain/security/enforcer/wants_entry(datum/amas_wanted/entry)
	return still_wanted(entry)

/// Whether the person we came for is still ours to hunt: locked on, or hunted off the station
/datum/amas_brain/security/enforcer/proc/still_wanted(datum/amas_wanted/entry)
	return entry.locked_on || entry.hunted

/datum/amas_brain/security/enforcer/halt_line(mob/living/suspect)
	return pick("Target acquired.", "Contact. Weapons free.", "Eyes on the target. Engaging.", "There you are. Light them up.")

/// Sends the enforcer home
/datum/amas_brain/security/enforcer/proc/dismiss(reason)
	stand_down(pick("Target neutralized. Returning to base.", "Situation resolved. Squad, pull out.", "Job's done. Heading for extraction."), reason)

/// The person we were sent for, if we know where they are
/datum/amas_brain/security/enforcer/proc/get_target_entry()
	return target_entry_ref?.resolve()

/**
 * Walks back to arrivals and calls a pod. The pod lands on us, picks us up and flies off. If no pod can reach us,
 * or it is taking too long, we slip away when nobody is looking.
 */
/datum/amas_brain/security/enforcer/leave_station()
	if(isnull(extraction_spot))
		var/turf/arrivals = amas_arrivals_turf()
		extraction_spot = (arrivals && arrivals.z == body.z && is_reachable(arrivals)) ? arrivals : get_turf(body)
	if(isnull(pod_called_at) && get_dist(body, extraction_spot) > 1 && is_reachable(extraction_spot))
		set_doing("Heading to arrivals for extraction")
		head_to(extraction_spot)
		return
	stop_moving()
	if(isnull(pod_called_at))
		pod_called_at = world.time
		set_doing("Waiting for the extraction pod")
		new /obj/effect/pod_landingzone(get_turf(body), new /obj/structure/closet/supplypod/amas_extraction())
		return
	if(world.time - pod_called_at > AMAS_EXTRACTION_TIMEOUT && !amas_is_observed(body))
		log_game("AMAS: [body.real_name] slipped away from [AREACOORD(body)] after the extraction pod did not come.")
		amas_remove_body(body)

/// Our gun for the fight. Mantis operatives close in with their blades instead.
/datum/amas_brain/security/enforcer/get_gun(lethal)
	if(role == AMAS_MAXTAC_MANTIS)
		return null
	retract_blades()
	retract_medbeam()
	var/obj/item/gun/gun = find_ready_gun()
	if(isnull(gun))
		return null
	if(!(gun in body.held_items))
		if(!free_a_hand() || !body.put_in_hands(gun))
			return null
	// Rifles need the other hand free to fire. A one-handed gun keeps a riot shield up in the other hand.
	var/obj/item/shield/shield = gun.weapon_weight < WEAPON_HEAVY ? find_shield() : null
	for(var/obj/item/held in body.held_items)
		if(held != gun && held != shield)
			stash(held)
	if(shield)
		raise_shield(shield)
	var/gun_hand = body.get_held_index_of_item(gun)
	if(gun_hand && body.active_hand_index != gun_hand)
		body.swap_hand(gun_hand)
	if(istype(gun, /obj/item/gun/energy))
		amas_set_gun_mode(gun, TRUE)
	return gun

/**
 * The best gun we carry that can fire, reloading one if we have to: a held gun first, then whatever is in the kit.
 * Ion guns come last, since they do little to a person.
 */
/datum/amas_brain/security/enforcer/proc/find_ready_gun()
	var/list/guns = list()
	for(var/obj/item/gun/gun in body.held_items)
		guns += gun
	for(var/obj/item/gun/gun in body.get_all_contents())
		if(!(gun in guns) && !istype(gun.loc, /obj/item/mod/module))
			guns += gun
	var/obj/item/gun/fallback
	for(var/obj/item/gun/gun as anything in guns)
		if(istype(gun, /obj/item/gun/ballistic))
			reload(gun)
		if(!gun.can_shoot())
			continue
		if(istype(gun, /obj/item/gun/energy/ionrifle))
			fallback ||= gun
			continue
		return gun
	return fallback

/// A riot shield we carry, or null
/datum/amas_brain/security/enforcer/proc/find_shield()
	var/obj/item/shield/shield = locate() in body.held_items
	return shield || (locate(/obj/item/shield) in body.get_all_contents())

/// Takes the shield in the free hand and opens it out if it folds
/datum/amas_brain/security/enforcer/proc/raise_shield(obj/item/shield/shield)
	if(!(shield in body.held_items) && !body.put_in_hands(shield))
		return FALSE
	if(istype(shield, /obj/item/shield/riot/tele) && !HAS_TRAIT(shield, TRAIT_TRANSFORM_ACTIVE))
		shield.attack_self(body)
	return TRUE

/// Puts something we hold away in our kit, or drops it if there is no room
/datum/amas_brain/security/enforcer/proc/stash(obj/item/held)
	if(HAS_TRAIT(held, TRAIT_NODROP))
		return
	// A telescopic shield folds up to fit back in the bag
	if(istype(held, /obj/item/shield/riot/tele) && HAS_TRAIT(held, TRAIT_TRANSFORM_ACTIVE))
		held.attack_self(body)
	var/mob/living/carbon/human/operative = body
	for(var/obj/item/storage_item in list(operative.back, operative.belt))
		if(storage_item.atom_storage?.attempt_insert(held, body, messages = FALSE))
			return
	// A rifle too big for the bag still goes on the back or in suit storage, not on the floor (Aeri)
	if(operative.equip_to_appropriate_slot(held, indirect_action = TRUE))
		return
	body.dropItemToGround(held)

/// Our arm blade, out and in hand, for the fight up close
/datum/amas_brain/security/enforcer/proc/get_blade()
	var/obj/item/held_blade = locate(/obj/item/melee/implantarmblade) in body.held_items
	if(held_blade)
		return held_blade
	var/mob/living/carbon/operative = body
	for(var/obj/item/organ/cyberimp/arm/toolkit/kit in operative.organs)
		if(!istype(kit, /obj/item/organ/cyberimp/arm/toolkit/armblade) || kit.active_item)
			continue
		var/obj/item/blade = locate(/obj/item/melee/implantarmblade) in kit
		if(isnull(blade))
			continue
		// Clear that side's hand so the blade has somewhere to go
		var/side = kit.zone == BODY_ZONE_R_ARM ? RIGHT_HANDS : LEFT_HANDS
		for(var/obj/item/held in body.get_held_items_for_side(side, all = TRUE))
			stash(held)
		kit.Extend(blade)
		if(blade in body.held_items)
			return blade
	return null

/// Puts the arm blades away, so both hands are free for a gun
/datum/amas_brain/security/enforcer/proc/retract_blades()
	var/mob/living/carbon/operative = body
	for(var/obj/item/organ/cyberimp/arm/toolkit/armblade/kit in operative.organs)
		if(kit.active_item)
			kit.Retract()

/// The suit's medbeam module, if the suit is on and has the charge to run it
/datum/amas_brain/security/enforcer/proc/get_medbeam_module()
	var/mob/living/carbon/human/operative = body
	var/obj/item/mod/control/suit = istype(operative) ? operative.back : null
	if(!istype(suit) || !suit.active || !suit.get_charge())
		return null
	return locate(/obj/item/mod/module/medbeam) in suit.modules

/// Puts the suit's medbeam back on the wrist so both hands are free for the gun. The beam drops when it goes back.
/datum/amas_brain/security/enforcer/proc/retract_medbeam()
	var/obj/item/mod/module/medbeam/module = get_medbeam_module()
	if(module?.active)
		module.deactivate(body, display_message = FALSE)

/// Up close the blade comes out. Mantis operatives fight with nothing else.
/datum/amas_brain/security/enforcer/strike(mob/living/target)
	return hit_with(get_blade(), target, "(AMAS Justice Enforcer, [LOWER_TEXT(role)])")

/datum/amas_brain/security/enforcer/shoot_at(mob/living/target, lethal)
	if(role == AMAS_MAXTAC_MANTIS)
		return FALSE
	return shoot_with(get_gun(TRUE), target, "(AMAS Justice Enforcer, [LOWER_TEXT(role)])")

/**
 * Hunts the target by leads: goes where they were last reported, looks around, and moves on to any fresher report.
 * Once the target is in sight, the arrest task takes over and the shooting starts.
 */
/datum/amas_task/hunt
	name = "Hunting a target"
	continuous = TRUE
	/// The report we are following
	var/turf/lead
	/// The closest spot we can reach to a report we cannot get to, and the report it stands in for
	var/turf/near_lead
	var/turf/near_lead_for
	/// Where we are sweeping when there is no report on our level
	var/turf/sweep_spot

/datum/amas_task/hunt/Destroy()
	lead = null
	near_lead = null
	near_lead_for = null
	sweep_spot = null
	return ..()

/datum/amas_task/hunt/pick_target()
	var/turf/fresh_lead = get_lead()
	if(isnull(fresh_lead))
		return FALSE
	lead = fresh_lead
	target = fresh_lead
	return TRUE

/**
 * Where to look next: where the target was last reported. If we cannot get there, the nearest spot we can reach
 * around it. With no report on our level at all, we sweep the station's halls rather than stand at the drop point.
 */
/datum/amas_task/hunt/proc/get_lead()
	var/datum/amas_brain/security/enforcer/enforcer = brain
	var/datum/amas_wanted/entry = enforcer.get_target_entry()
	if(isnull(entry))
		return null
	var/turf/reported = entry.last_seen_turf
	if(reported && reported.z == brain.body.z)
		if(brain.is_reachable(reported))
			return reported
		if(near_lead && near_lead_for == reported && brain.is_reachable(near_lead))
			return near_lead
		near_lead_for = reported
		near_lead = amas_reachable_spot_near(brain, reported, 8)
		if(near_lead)
			return near_lead
	if(sweep_spot && brain.is_reachable(sweep_spot) && get_dist(brain.body, sweep_spot) > 2)
		return sweep_spot
	sweep_spot = amas_sweep_spot(brain)
	if(sweep_spot)
		brain.log_activity("No lead on [entry.name] here. Sweeping [get_area_name(sweep_spot, TRUE)].")
	return sweep_spot

/// The closest floor around a spot that we have not already failed to reach, or null
/proc/amas_reachable_spot_near(datum/amas_brain/brain, turf/center, radius)
	var/turf/best
	for(var/turf/open/floor/spot in RANGE_TURFS(radius, center))
		if(spot.is_blocked_turf() || !brain.is_reachable(spot))
			continue
		if(isnull(best) || get_dist(spot, center) < get_dist(best, center))
			best = spot
	return best

/// A hallway floor on our level to sweep through, when nobody knows where the target went
/proc/amas_sweep_spot(datum/amas_brain/brain)
	var/list/spots = list()
	for(var/area/station/hallway/hall in GLOB.areas)
		for(var/turf/open/floor/spot in hall.get_turfs_by_zlevel(brain.body.z))
			if(get_dist(spot, brain.body) > 10)
				spots += spot
	for(var/i in 1 to 5)
		if(!length(spots))
			break
		var/turf/spot = pick_n_take(spots)
		if(brain.is_reachable(spot) && !spot.is_blocked_turf())
			return spot
	return null

/datum/amas_task/hunt/still_needed()
	var/datum/amas_brain/security/enforcer/enforcer = brain
	var/datum/amas_wanted/entry = enforcer.get_target_entry()
	return !brain.leaving && entry && enforcer.still_wanted(entry) && !QDELETED(target)

/// A fresher report sends us straight there
/datum/amas_task/hunt/act_from_range(mob/living/worker)
	var/turf/fresh_lead = get_lead()
	if(fresh_lead && fresh_lead != lead)
		lead = fresh_lead
		target = fresh_lead
	return FALSE

/// At the reported spot and nobody here: check the rooms around it
/datum/amas_task/hunt/do_job(mob/living/worker)
	var/list/spots = list()
	var/turf/center = lead || get_turf(worker)
	for(var/turf/open/spot in RANGE_TURFS(7, center))
		if(!isspaceturf(spot) && !spot.is_blocked_turf() && brain.is_reachable(spot))
			spots += spot
	if(length(spots))
		target = pick(spots)

/datum/amas_task/hunt/describe()
	var/datum/amas_brain/security/enforcer/enforcer = brain
	var/datum/amas_wanted/entry = enforcer.get_target_entry()
	return "hunting [entry ? entry.name : "a target"] around [get_area_name(target, TRUE)]"

/**
 * The squad medic patches up a hurt squadmate: the suit's medbeam from range first, then the combat hypospray, then the medkit.
 * The hypospray goes back in the kit after each shot, so the medic never ends up fighting with it.
 */
/datum/amas_task/maxtac_patch_up
	name = "Patching up a squadmate"
	work_time = 1 SECONDS

/datum/amas_task/maxtac_patch_up/pick_target()
	var/datum/amas_brain/security/enforcer/enforcer = brain
	if(enforcer.role != AMAS_MAXTAC_MEDIC || isnull(get_medicine()))
		return FALSE
	return ..()

/datum/amas_task/maxtac_patch_up/get_candidates()
	var/list/squad = list()
	for(var/datum/amas_brain/brain_seen as anything in SSamas.all_brains())
		if(istype(brain_seen, /datum/amas_brain/security/enforcer) && brain_seen.body && brain_seen.body.z == brain.body.z)
			squad += brain_seen.body
	return squad

/datum/amas_task/maxtac_patch_up/needs_job(mob/living/squadmate)
	if(squadmate.stat == DEAD || get_dist(brain.body, squadmate) > 9)
		return FALSE
	return squadmate.health < squadmate.maxHealth * AMAS_MAXTAC_HEAL_BELOW

/// What the medic treats with: the suit's medbeam, then something in the kit
/datum/amas_task/maxtac_patch_up/proc/get_medicine()
	var/datum/amas_brain/security/enforcer/enforcer = brain
	var/obj/item/mod/module/medbeam/module = enforcer.get_medbeam_module()
	// Two medbeams that cross blow up, so a beam that would cross another one stays off and the medic uses the kit
	if(module && !amas_medbeam_would_cross(brain.body, target, module.device))
		return module
	if(module)
		enforcer.retract_medbeam()
	for(var/obj/item/reagent_containers/hypospray/hypo in brain.body.get_all_contents())
		if(hypo.reagents?.total_volume)
			return hypo
	for(var/obj/item/stack/medical/treatment in brain.body.get_all_contents())
		if(treatment.get_amount())
			return treatment
	return null

/datum/amas_task/maxtac_patch_up/start_job(mob/living/worker)
	if(istype(get_medicine(), /obj/item/mod/module/medbeam))
		return
	worker.visible_message(span_notice("[worker] kneels by [target] and gets to work."))

/datum/amas_task/maxtac_patch_up/do_job(mob/living/worker)
	var/datum/amas_brain/security/enforcer/enforcer = brain
	var/medicine = get_medicine()
	if(isnull(medicine))
		return
	if(istype(medicine, /obj/item/mod/module/medbeam))
		beam_target(worker, medicine)
		return
	var/obj/item/treatment = medicine
	if(!(treatment in worker.held_items))
		for(var/obj/item/held in worker.held_items)
			enforcer.stash(held)
		if(!worker.put_in_hands(treatment))
			return
	treatment.melee_attack_chain(worker, target)
	if(istype(treatment, /obj/item/reagent_containers/hypospray))
		enforcer.stash(treatment)
	brain.log_activity("Treated [target].")

/**
 * Whether a medbeam from someone to a target would cross another medbeam already up, which blows both up. Boss Rush 145:
 * leadership wants medics using their beams, but never into a crossing.
 */
/proc/amas_medbeam_would_cross(atom/from, atom/target, obj/item/gun/medbeam/own)
	if(isnull(from) || isnull(target))
		return FALSE
	var/datum/beam/own_beam = own?.current_beam
	for(var/turf/spot as anything in get_line(get_turf(from), get_turf(target)))
		for(var/obj/effect/ebeam/medical/segment in spot)
			if(QDELETED(segment) || isnull(segment.owner))
				continue
			if(own_beam && segment.owner.origin == own_beam.origin)
				continue
			return TRUE
	return FALSE

/// Puts the suit's medbeam out on the wrist and keeps it on the squadmate. Anything else in hand goes back in the kit for now.
/datum/amas_task/maxtac_patch_up/proc/beam_target(mob/living/worker, obj/item/mod/module/medbeam/module)
	var/datum/amas_brain/security/enforcer/enforcer = brain
	var/obj/item/gun/medbeam/beam = module.device
	if(!(beam in worker.held_items))
		if(!enforcer.has_free_hand())
			for(var/obj/item/held in worker.held_items)
				enforcer.stash(held)
		if(!module.activate(worker))
			return
	if(beam.current_target != target)
		beam.process_fire(target, worker)
		brain.log_activity("Put the medbeam on [target].")

/// The pod that takes the squad home. It only picks up AMAS units, never someone who wandered under it.
/obj/structure/closet/supplypod/amas_extraction
	name = "MaxTac extraction pod"
	style = /datum/pod_style/deathsquad
	bluespace = TRUE
	explosionSize = list(0, 0, 0, 0)
	reversing = TRUE
	delays = list(POD_TRANSIT = 20, POD_FALLING = 4, POD_OPENING = 20, POD_LEAVING = 10)
	reverse_option_list = list("Mobs" = TRUE, "Objects" = FALSE, "Anchored" = FALSE, "Underfloor" = FALSE, "Wallmounted" = FALSE, "Floors" = FALSE, "Walls" = FALSE, "Mecha" = FALSE)
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF

/obj/structure/closet/supplypod/amas_extraction/insertion_allowed(atom/to_insert)
	if(ismob(to_insert) && isnull(SSamas.brain_of(to_insert)))
		return FALSE
	return ..()
