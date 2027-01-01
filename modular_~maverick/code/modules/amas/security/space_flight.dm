/**
 * Security officers in space. Leadership's call after snapshot 93: officer automatons are built with the security MODsuit
 * in their frame, the way the paramedic and the atmospheric technician carry theirs, and its ion jetpack module takes
 * them outside after whatever went out there. The jetpack stays switched on, so an officer never drifts off a step it
 * took into space. Routes only cross open space when the target is out there, in space or on the lattices and catwalks around the hull,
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
		return FALSE
	if(!jetpack.active)
		INVOKE_ASYNC(jetpack, TYPE_PROC_REF(/obj/item/mod/module, activate), body)
	return jetpack.active

/// Whether we can fly through open space under our own power right now
/datum/amas_brain/proc/can_fly()
	return start_jetpack()

/// Whether a body is flying a running suit jetpack, without switching anything on
/proc/amas_flying(mob/living/walker)
	var/obj/item/mod/module/jetpack/jetpack = amas_suit_jetpack(walker)
	return jetpack?.active

/// Whether a route to the target may cross open space: only if we can fly, and we or the target are out there
/datum/amas_brain/proc/may_cross_space(atom/target)
	var/turf/goal = get_turf(target)
	if(isnull(goal) || goal.z != body.z)
		return FALSE
	if(!amas_out_in_space(goal) && !amas_out_in_space(get_turf(body)))
		return FALSE
	return can_fly()

/// Whether a tile is out in space: open space, or the lattices and catwalks around the hull
/proc/amas_out_in_space(turf/spot)
	return !isnull(spot) && (isspaceturf(spot) || istype(get_area(spot), /area/space))

/**
 * Keeps the officer's suit in a safe state: running, every part out, jetpack on. An EMP or anything else that shuts the
 * suit down or pulls a part in would otherwise leave the officer going out into space with no helmet or no thrust.
 */
/datum/amas_brain/security/think()
	check_officer_suit()
	return ..()

/// Brings our built-in suit back up if something shut it down or pulled a part in. Returns TRUE if it had to.
/datum/amas_brain/security/proc/check_officer_suit()
	var/mob/living/carbon/human/officer = body
	if(!istype(officer) || officer.stat >= SOFT_CRIT)
		return FALSE
	var/obj/item/mod/control/suit = officer.back
	if(!amas_is_built_in_suit(suit) || suit.wearer != officer || suit.activating)
		return FALSE
	var/restored = !suit.active
	for(var/obj/item/part as anything in suit.get_parts())
		if(part.loc == suit)
			restored = TRUE
			break
	if(restored)
		INVOKE_ASYNC(suit, TYPE_PROC_REF(/obj/item/mod/control, quick_activation))
		log_activity("Brought my suit back up.")
		return TRUE
	start_jetpack()
	return FALSE
