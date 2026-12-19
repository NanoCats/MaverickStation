// What makes going full bimbo hurt: butterfingers, too many buttons, and compulsions.
// All of these switch on at the top tiers only. Below that the quirk stays flavor.

/datum/component/bimbo
	/// Limits butterfingers
	COOLDOWN_DECLARE(butterfingers_cooldown)
	/// Limits compulsions
	COOLDOWN_DECLARE(compulsion_cooldown)
	/// Consoles stay usable until this time without another roll
	var/buttons_ok_until = 0
	/// Consoles refuse to work until this time
	var/buttons_confused_until = 0

/// Called from on_life
/datum/component/bimbo/proc/handle_cripples()
	if(is_suspended())
		return
	var/intensity = get_effective_intensity()
	if(intensity < BIMBO_BUBBLEHEADED_INTENSITY)
		return
	try_butterfingers(intensity)
	try_compulsion(intensity)

/// Bubbleheaded: now and then you forget what you were doing and set your item down on a table next to you.
/datum/component/bimbo/proc/try_butterfingers(intensity)
	if(!COOLDOWN_FINISHED(src, butterfingers_cooldown) || !prob((intensity - BIMBO_BUBBLEHEADED_INTENSITY) / 10))
		return
	var/mob/living/carbon/human/holder = parent
	var/obj/item/held = holder.get_active_held_item() || holder.get_inactive_held_item()
	if(!held || HAS_TRAIT(held, TRAIT_NODROP))
		return
	var/obj/structure/table/table = locate() in orange(1, holder)
	if(!table || !holder.transferItemToLoc(held, get_turf(table)))
		return
	COOLDOWN_START(src, butterfingers_cooldown, BIMBO_BUTTERFINGERS_COOLDOWN)
	holder.visible_message(
		span_notice("[holder] absentmindedly sets [held] down on [table]."),
		span_userlove(pick("You forget what you were doing and set [held] down on [table].", "Wait, why were you holding [held]? You put it on [table].")),
	)

/// Bubbleheaded: you sometimes wander toward a mirror or someone cute, and giggle about it.
/datum/component/bimbo/proc/try_compulsion(intensity)
	if(!COOLDOWN_FINISHED(src, compulsion_cooldown) || !prob(intensity / 40))
		return
	var/mob/living/carbon/human/holder = parent
	if(holder.incapacitated || holder.buckled || holder.pulledby || !(holder.mobility_flags & MOBILITY_MOVE))
		return
	var/atom/lure = find_lure()
	if(!lure)
		return
	COOLDOWN_START(src, compulsion_cooldown, BIMBO_COMPULSION_COOLDOWN)
	if(istype(lure, /obj/structure/mirror))
		// Finding the way there can take a moment, so it runs on its own
		INVOKE_ASYNC(src, PROC_REF(walk_to_mirror), lure)
		return
	interrupt_long_actions()
	to_chat(holder, span_userlove(pick("[lure] is sooo cute... you just have to get closer.", "Your feet carry you toward [lure] all on their own.")))
	// Someone cute gets a couple of steps
	for(var/step in 1 to BIMBO_COMPULSION_STEPS)
		addtimer(CALLBACK(src, PROC_REF(compulsion_step), lure), step * 0.4 SECONDS)
	if(prob(50))
		holder.emote("giggle")

/datum/component/bimbo/proc/compulsion_step(atom/lure)
	var/mob/living/carbon/human/holder = parent
	if(QDELETED(lure) || holder.incapacitated || admiring)
		return
	if(get_dist(holder, lure) > 1)
		step_towards(holder, lure)

/**
 * A mirror pulls you all the way to it, walking the real route (doors included) to the tile you look into it from.
 * A mirror you can see but can't get to, like one on the far side of a window, doesn't pull at all.
 */
/datum/component/bimbo/proc/walk_to_mirror(obj/structure/mirror/mirror)
	var/mob/living/carbon/human/holder = parent
	var/turf/spot = bimbo_mirror_spot(mirror)
	if(!spot)
		return
	var/list/route = list()
	if(get_turf(holder) != spot)
		var/obj/item/card/id/card = holder.get_idcard()
		route = get_path_to(holder, spot, BIMBO_MIRROR_PATH_LIMIT, access = card?.GetAccess() || list())
		if(!length(route))
			return
	if(QDELETED(src) || QDELETED(mirror) || holder.incapacitated || admiring)
		return
	interrupt_long_actions()
	to_chat(holder, span_userlove(pick("Ooh, a mirror! You just need one little look.", "You totally have to check your makeup in [mirror].")))
	if(prob(50))
		holder.emote("giggle")
	for(var/turf/next as anything in route)
		// A door can take a moment to open, so give each step a few tries
		for(var/attempt in 1 to 3)
			if(QDELETED(src) || QDELETED(mirror) || holder.incapacitated || admiring || !holder.Adjacent(next))
				return
			holder.Move(next, get_dir(holder, next))
			if(get_turf(holder) == next)
				break
			sleep(0.4 SECONDS)
		if(get_turf(holder) != next)
			return
		sleep(0.4 SECONDS)
	if(QDELETED(src) || QDELETED(mirror) || get_turf(holder) != spot)
		return
	admire_mirror(mirror)

/**
 * Where you stand to look in a mirror. A wall mirror sits on the floor tile in front of its wall, so that tile,
 * unless something is in the way. Then a free tile next to it that isn't the wall side.
 */
/proc/bimbo_mirror_spot(obj/structure/mirror/mirror)
	var/turf/front = get_turf(mirror)
	if(!front)
		return null
	if(!front.is_blocked_turf(exclude_mobs = TRUE))
		return front
	for(var/direction in GLOB.cardinals)
		if(direction == mirror.dir)
			continue
		var/turf/beside = get_step(front, direction)
		if(beside && !beside.is_blocked_turf(exclude_mobs = TRUE))
			return beside
	return null

/datum/component/bimbo
	/// Set while a mirror has you
	var/admiring = FALSE

/// You face the mirror and stand there admiring yourself for a bit. Moving away cuts it short.
/datum/component/bimbo/proc/admire_mirror(obj/structure/mirror/mirror)
	var/mob/living/carbon/human/holder = parent
	if(admiring)
		return
	admiring = TRUE
	holder.face_atom(mirror)
	holder.Immobilize(BIMBO_MIRROR_ADMIRE_TIME)
	holder.balloon_alert(holder, "admiring yourself...")
	holder.visible_message(
		span_notice("[holder] stops in front of [mirror] and gazes at [holder.p_them()]self, lost in it."),
		span_userlove("You stop and look. And look. And look."),
	)
	var/finished = do_after(holder, BIMBO_MIRROR_ADMIRE_TIME, mirror)
	admiring = FALSE
	if(!finished || QDELETED(src))
		return
	holder.add_mood_event("bimbo_mirror", /datum/mood_event/bimbo_mirror)
	to_chat(holder, span_userlove(pick("You look sooo good. Like, wow.", "Okay, yeah. You'd totally do you.", "Lips: perfect. Hair: perfect. Everything: perfect.", "You blow yourself a kiss. Hot.", "You practice your pout. Fifteen times. For science.", "You look like someone's favorite toy. Good.")))
	holder.emote("giggle")

/// A mirror, or someone cute nearby
/datum/component/bimbo/proc/find_lure()
	for(var/obj/structure/mirror/mirror in view(BIMBO_COMPULSION_RANGE, parent))
		return mirror
	var/mob/living/carbon/human/holder = parent
	var/attraction = holder.client?.prefs?.read_preference(/datum/preference/choiced/attraction) || "Unset"
	var/own_class = bimbo_gender_class(holder)
	var/list/candidates = list()
	for(var/mob/living/carbon/human/other in view(BIMBO_COMPULSION_RANGE, parent))
		if(other == parent || other.stat || ismonkey(other))
			continue
		if(!bimbo_attracted_to(attraction, own_class, bimbo_gender_class(other)))
			continue
		candidates += other
	return length(candidates) ? pick(candidates) : null

/// Sorts someone into man, woman or nonbinary for the compulsion. Their shown gender pref wins, else the body's.
/proc/bimbo_gender_class(mob/living/carbon/human/person)
	var/shown = person.client?.prefs?.read_preference(/datum/preference/choiced/display_gender)
	switch(shown)
		if("Male", "Transmasc", "Andromorph")
			return BIMBO_GENDER_MAN
		if("Female", "Transfem", "Gynomorph")
			return BIMBO_GENDER_WOMAN
		if("Nonbinary", "Genderfluid", "Agender", "Plural", "Omnigender")
			return BIMBO_GENDER_NONBINARY
	switch(person.gender)
		if(MALE)
			return BIMBO_GENDER_MAN
		if(FEMALE)
			return BIMBO_GENDER_WOMAN
	return BIMBO_GENDER_NONBINARY

/// Whether the attraction pref lets someone of own_class be drawn to someone of their_class.
/proc/bimbo_attracted_to(attraction, own_class, their_class)
	switch(attraction)
		if("Asexual", "Aromantic", "Aro/Ace")
			return FALSE
		if("Straight")
			if(own_class == BIMBO_GENDER_NONBINARY)
				return their_class != BIMBO_GENDER_NONBINARY
			return their_class != own_class && their_class != BIMBO_GENDER_NONBINARY
		if("Gay")
			return their_class == own_class
		if("Lesbian")
			return their_class != BIMBO_GENDER_MAN
		if("Skoliosexual")
			return their_class == BIMBO_GENDER_NONBINARY
	return TRUE

/// Bimbo tier and up: consoles and computers sometimes have way too many buttons.
/datum/component/bimbo/proc/on_try_use_machine(datum/source, obj/machinery/machine)
	SIGNAL_HANDLER
	if(!istype(machine, /obj/machinery/computer) && !istype(machine, /obj/machinery/modular_computer))
		return NONE
	if(is_suspended())
		return NONE
	if(is_brainmelted() || world.time < buttons_confused_until)
		return COMPONENT_CANT_USE_MACHINE_INTERACT
	if(world.time < buttons_ok_until)
		return NONE
	var/intensity = get_effective_intensity()
	if(intensity < BIMBO_BIMBO_INTENSITY)
		return NONE
	// One roll covers a stretch of use, so open windows do not flicker
	if(!prob((intensity - BIMBO_BIMBO_INTENSITY) / 2))
		buttons_ok_until = world.time + BIMBO_BUTTONS_OK_TIME
		return NONE
	buttons_confused_until = world.time + BIMBO_BUTTONS_CONFUSED_TIME
	var/mob/living/holder = parent
	holder.apply_status_effect(/datum/status_effect/bimbo_buttons)
	to_chat(parent, span_userlove(pick("Ugh, there are, like, way too many buttons.", "Which one was the... um. Hmm.", "You poke at [machine] and it beeps at you. Rude.", "You stare at [machine] until somebody smart shows up. Nobody does.", "Numbers? On [machine]? Hard pass.", "You press the shiniest button on [machine]. Nothing good happens.")))
	return COMPONENT_CANT_USE_MACHINE_INTERACT

/// Shows on the HUD while consoles are too confusing to use, so it doesn't look like the console is broken
/datum/status_effect/bimbo_buttons
	id = "bimbo_buttons"
	duration = BIMBO_BUTTONS_CONFUSED_TIME
	status_type = STATUS_EFFECT_REFRESH
	tick_interval = STATUS_EFFECT_NO_TICK
	show_duration = TRUE
	alert_type = /atom/movable/screen/alert/status_effect/bimbo_buttons

/atom/movable/screen/alert/status_effect/bimbo_buttons
	name = "Confused (Bimbo)"
	desc = "How am I supposed to use this stupid thing?"
	icon = 'modular_~maverick/icons/hud/bimbo_alert.dmi'
	icon_state = "bimbo_confused"

/// Taking real damage snaps you out of it for a while, so you are never completely defenseless
/datum/component/bimbo
	/// Bimbo effects are paused until this time
	var/suspended_until = 0

/datum/component/bimbo/proc/on_damaged(datum/source, damage, damagetype)
	SIGNAL_HANDLER
	if(damage < BIMBO_SUSPEND_MIN_DAMAGE || !(damagetype in list(BRUTE, BURN)))
		return
	if(!is_suspended())
		to_chat(parent, span_warning("The pain snaps you out of the pink haze!"))
	suspended_until = world.time + BIMBO_COMBAT_SUSPEND

/datum/component/bimbo/proc/is_suspended()
	return world.time < suspended_until
