/**
 * Units switch on a light in the dark, the way a player does to see where they are going (Aeri, round 70).
 *
 * In a dark spot an automaton turns on the light it has: a light on the gun in its hands first, then a flashlight
 * it carries, then its PDA's light. Back in a lit place for a while, it switches the light off again. Cyborgs have
 * their own lamp and switch it the same way.
 */
/datum/amas_brain
	/// When we next look at how dark it is
	var/next_light_check = 0
	/// The light we switched on, to switch off later
	var/datum/weakref/our_light_ref
	/// When we came into the light, for switching ours off once we have been there a while
	var/lit_since = 0

/datum/amas_brain/proc/check_flashlight()
	if(world.time < next_light_check)
		return
	next_light_check = world.time + AMAS_LIGHT_CHECK_TIME
	var/turf/here = get_turf(body)
	if(isnull(here))
		return
	var/dark = here.get_lumcount() < AMAS_DARK_LUMCOUNT
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		if(dark != unit.lamp_enabled && (dark || world.time - lit_since >= AMAS_LIGHT_OFF_DELAY))
			unit.toggle_headlamp()
		if(!dark && !lit_since)
			lit_since = world.time
		else if(dark)
			lit_since = 0
		return
	var/atom/movable/our_light = our_light_ref?.resolve()
	if(dark)
		lit_since = 0
		if(our_light && amas_light_on(our_light) && get(our_light, /mob/living) == body)
			return
		our_light = find_light_to_switch_on()
		if(our_light && amas_toggle_light(our_light, body))
			our_light_ref = WEAKREF(our_light)
		return
	if(isnull(our_light))
		return
	if(!lit_since)
		lit_since = world.time
		return
	if(world.time - lit_since < AMAS_LIGHT_OFF_DELAY)
		return
	if(amas_light_on(our_light) && get(our_light, /mob/living) == body)
		amas_toggle_light(our_light, body)
	our_light_ref = null

/// A light we carry that is off: on the gun in hand, then a flashlight, then the PDA
/datum/amas_brain/proc/find_light_to_switch_on()
	for(var/obj/item/held in body.held_items)
		var/datum/component/seclite_attachable/mount = held.GetComponent(/datum/component/seclite_attachable)
		if(mount?.light)
			return held
	for(var/obj/item/flashlight/light in body.get_all_contents())
		// A flare or a glowstick is used up once lit, and a light on a gun is switched through the gun
		if(istype(light, /obj/item/flashlight/flare) || istype(light, /obj/item/flashlight/glowstick) || istype(light.loc, /obj/item/gun))
			continue
		return light
	for(var/obj/item/modular_computer/pda in body.get_all_contents())
		if(pda.has_light)
			return pda
	return null

/// Whether a light we carry is on
/proc/amas_light_on(atom/movable/light)
	var/obj/item/gun/gun = light
	if(istype(gun))
		var/datum/component/seclite_attachable/mount = gun.GetComponent(/datum/component/seclite_attachable)
		return mount?.light?.light_on
	var/obj/item/flashlight/torch = light
	if(istype(torch))
		return torch.light_on
	var/obj/item/modular_computer/pda = light
	if(istype(pda))
		return pda.light_on
	return FALSE

/// Switches a light we carry, the way its owner would. Returns TRUE if it changed.
/proc/amas_toggle_light(atom/movable/light, mob/living/user)
	var/obj/item/gun/gun = light
	if(istype(gun))
		var/datum/component/seclite_attachable/mount = gun.GetComponent(/datum/component/seclite_attachable)
		return mount?.toggle_light(user)
	var/obj/item/flashlight/torch = light
	if(istype(torch))
		return torch.toggle_light(user)
	var/obj/item/modular_computer/pda = light
	if(istype(pda))
		return pda.toggle_flashlight(user)
	return FALSE
