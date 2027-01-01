/**
 * Security officers in space. Leadership's call after snapshot 93: officer automatons are built with the security MODsuit
 * in their frame, the way the paramedic and the atmospheric technician carry theirs, and its ion jetpack module takes
 * them outside after whatever went out there. The suit stays folded indoors, and comes out before a walk into space. Routes only cross open space when the target is out there, in space or on the lattices and catwalks around the hull,
 * so patrols stay indoors.
 */
/datum/amas_brain/security
	built_in_suit = /obj/item/mod/control/pre_equipped/security/amas_officer

/**
 * The security MODsuit as built into an officer's frame. Its storage takes the officer's whole backpack, so it has the
 * full-size storage module in place of the compact one, which still fits the suit's complexity.
 */
/obj/item/mod/control/pre_equipped/security/amas_officer
	applied_modules = list(
		/obj/item/mod/module/storage/large_capacity,
		/obj/item/mod/module/magnetic_harness,
		/obj/item/mod/module/flashlight,
		/obj/item/mod/module/jetpack,
		/obj/item/mod/module/pepper_shoulders,
		/obj/item/mod/module/criminalcapture,
		/obj/item/mod/module/quick_cuff,
		/obj/item/mod/module/headprotector,
	)

/// The warden keeps the armory and wears its own kit
/datum/amas_brain/security/warden
	built_in_suit = null

/// The Justice Enforcer Team and the relief officers arrive in their own suits
/datum/amas_brain/security/enforcer
	built_in_suit = null

/datum/amas_brain/security/reinforcement
	built_in_suit = null

/// The built-in suit's chestplate holds the officer's sidearm, as the armor vest it replaced did
/datum/amas_brain/security/proc/fit_suit_holster()
	var/mob/living/carbon/human/officer = body
	if(!istype(officer))
		return
	var/obj/item/mod/control/suit = officer.back
	if(!amas_is_built_in_suit(suit))
		return
	var/obj/item/clothing/suit/mod/chestplate = suit.get_part_from_slot(ITEM_SLOT_OCLOTHING)
	if(istype(chestplate))
		chestplate.allowed |= GLOB.security_vest_allowed

/// The MODsuit jetpack module on our back, if we wear a running suit that has one
/proc/amas_suit_jetpack(mob/living/carbon/human/wearer)
	if(!istype(wearer))
		return null
	var/obj/item/mod/control/suit = wearer.back
	if(!istype(suit) || !suit.active || suit.activating || suit.wearer != wearer)
		return null
	return locate(/obj/item/mod/module/jetpack) in suit.modules

/// Switches our suit's jetpack on. Returns TRUE once it is running. Never sleeps, so path callbacks can ask.
/datum/amas_brain/proc/start_jetpack()
	var/obj/item/mod/module/jetpack/jetpack = amas_suit_jetpack(body)
	if(isnull(jetpack))
		// The jetpack only runs with the suit on: a folded built-in suit comes out first
		var/obj/item/mod/control/suit = own_built_in_suit()
		if(suit && (locate(/obj/item/mod/module/jetpack) in suit.modules))
			want_suit()
		return FALSE
	if(!jetpack.active)
		INVOKE_ASYNC(jetpack, TYPE_PROC_REF(/obj/item/mod/module, activate), body)
	return jetpack.active

/// Whether we can fly through open space under our own power right now
/datum/amas_brain/proc/can_fly()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		if(!unit.ionpulse || !unit.cell?.charge)
			return FALSE
		if(!unit.ionpulse_on)
			unit.toggle_ionpulse()
		return unit.ionpulse_on
	return start_jetpack()

/// Whether we carry a way to fly at all, even if the suit is folded away for now
/datum/amas_brain/proc/could_fly()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return unit.ionpulse
	if(amas_suit_jetpack(body))
		return TRUE
	var/obj/item/mod/control/suit = own_built_in_suit()
	return suit && (locate(/obj/item/mod/module/jetpack) in suit.modules)

/// Whether a body is flying a running suit jetpack, without switching anything on
/proc/amas_flying(mob/living/walker)
	var/obj/item/mod/module/jetpack/jetpack = amas_suit_jetpack(walker)
	return jetpack?.active

/// Whether a route to the target may cross open space: only if we can fly, and we or the target are out there
/datum/amas_brain/proc/may_cross_space(atom/target)
	if(!route_through_space(target))
		return FALSE
	return can_fly()

/**
 * Whether the way to the target goes through space: we or the target are out there, or the target is somewhere we found
 * no way to on foot or by tube, like the station from the AI satellite once the transit tube is gone (Aeri, Dec 31).
 */
/datum/amas_brain/proc/route_through_space(atom/target)
	var/turf/goal = get_turf(target)
	if(isnull(goal) || goal.z != body.z)
		return FALSE
	return amas_out_in_space(goal) || amas_out_in_space(get_turf(body)) || (!isnull(cut_off_from) && cut_off_from == REF(target))

/datum/amas_brain
	/// REF() of a target we found no way to on foot or by tube, so the next route there may fly out through space
	var/cut_off_from

/**
 * The walk to a target found no path, and no tube trip helps. If the target stands on floor cut off from ours and we can
 * fly, plan again out through an airlock and across space. Returns TRUE if we will try that.
 */
/datum/amas_brain/proc/try_space_route(atom/target)
	if(isnull(target) || cut_off_from == REF(target) || !could_fly())
		return FALSE
	var/turf/here = get_turf(body)
	var/turf/there = get_turf(target)
	if(isnull(here) || isnull(there) || here.z != there.z)
		return FALSE
	var/list/island = amas_island_from(there, here)
	if(isnull(island) || island[here])
		return FALSE
	cut_off_from = REF(target)
	log_activity("No way to [target] on foot. Going out through space.")
	stop_moving()
	path_to(target)
	return TRUE

/// Whether a tile is out in space: open space, or the lattices and catwalks around the hull
/proc/amas_out_in_space(turf/spot)
	return !isnull(spot) && (isspaceturf(spot) || istype(get_area(spot), /area/space))

/**
 * Brings the officer's suit back out if something shut it down or pulled a part in while the suit is needed, like an
 * EMP out in space. Returns TRUE if it had to.
 */
/datum/amas_brain/security/proc/check_officer_suit()
	var/mob/living/carbon/human/officer = body
	if(!istype(officer) || officer.stat >= SOFT_CRIT)
		return FALSE
	var/obj/item/mod/control/suit = own_built_in_suit()
	if(isnull(suit) || suit.activating || !needs_built_in_suit() || amas_suit_fully_out(suit))
		return FALSE
	deploy_built_in_suit()
	log_activity("Brought my suit back up.")
	return TRUE
