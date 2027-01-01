/**
 * Disposing of a changeling. A changeling left on the floor gets back up, so once security has seen one use its powers
 * and put it down, an officer drags the body to whatever will finish it: the crematorium, or a gibber.
 *
 * It uses whatever is closest and still works. A crematorium that is locked, has lost its tray or whose igniter is
 * broken or out of reach is passed over, and so is a broken, unpowered or unbolted gibber, which is what a changeling
 * might do to one on its way past. If a machine fails on the try, the officer remembers that and tries the next one.
 *
 * It plays by the machines' own rules. The crematorium is locked against cyborgs, so a cyborg can only use one with
 * the tray already out. A gibber needs hands, so it is for automatons only, and it takes a stripped body unless its
 * servos are upgraded. With nothing working in reach, the officer radios for someone to deal with it.
 */

#define DISPOSAL_FETCH 1
#define DISPOSAL_STRIP 2
#define DISPOSAL_CARRY 3
#define DISPOSAL_LOAD 4
#define DISPOSAL_IGNITE 5

/datum/amas_task/dispose_changeling
	name = "Disposing of a changeling"
	continuous = TRUE
	/// The changeling's body
	var/mob/living/carbon/ling
	/// Which stage we are at
	var/stage = DISPOSAL_FETCH
	/// The crematorium or gibber we are using
	var/obj/method
	/// The crematorium's igniter button
	var/obj/machinery/button/crematorium/igniter

/datum/amas_task/dispose_changeling/Destroy()
	ling = null
	method = null
	igniter = null
	return ..()

/datum/amas_task/dispose_changeling/get_candidates()
	var/datum/amas_brain/security/officer = brain
	var/list/found = list()
	for(var/datum/weakref/body_ref as anything in officer.known_changelings)
		var/mob/living/carbon/body = body_ref.resolve()
		if(istype(body))
			found += body
	return brain.filter_locatable(found)

/datum/amas_task/dispose_changeling/needs_job(mob/living/carbon/body)
	if(!amas_changeling_is_down(body))
		return FALSE
	return isnull(body.pulledby) || body.pulledby == brain.body

/// The job is about the changeling, wherever we carry it
/datum/amas_task/dispose_changeling/claim_key()
	return ling

/datum/amas_task/dispose_changeling/pick_target()
	. = ..()
	if(.)
		ling = target

/datum/amas_task/dispose_changeling/still_needed()
	if(QDELETED(ling) || !amas_is_out_cold(ling) || QDELETED(target))
		return FALSE
	if(stage == DISPOSAL_IGNITE)
		return ling.loc == method
	return isturf(ling.loc) || ling.loc == method

/datum/amas_task/dispose_changeling/describe()
	switch(stage)
		if(DISPOSAL_STRIP)
			return "stripping [ling] for the gibber"
		if(DISPOSAL_CARRY, DISPOSAL_LOAD)
			return "dragging [ling] to the [method ? method.name : "crematorium"] in [method ? get_area_name(method, TRUE) : "the chapel"]"
		if(DISPOSAL_IGNITE)
			return "cremating [ling]"
	return "going to dispose of [ling]"

/datum/amas_task/dispose_changeling/do_job(mob/living/worker)
	switch(stage)
		if(DISPOSAL_FETCH)
			fetch(worker)
		if(DISPOSAL_STRIP)
			strip(worker)
		if(DISPOSAL_CARRY)
			arrive(worker)
		if(DISPOSAL_LOAD)
			load_crematorium(worker)
		if(DISPOSAL_IGNITE)
			ignite(worker)

/// We are by the body: pick what to use, strip it if the gibber wants that, and start dragging
/datum/amas_task/dispose_changeling/proc/fetch(mob/living/worker)
	if(!find_method(worker))
		no_method(worker)
		return
	if(istype(method, /obj/machinery/gibber) && length(strippable_items()))
		stage = DISPOSAL_STRIP
		work_time = 4 SECONDS
		worker.visible_message(span_warning("[worker] starts stripping [ling]."))
		return
	grab(worker)

/// What the gibber will not take, unless its servos are good enough to rip it off itself
/datum/amas_task/dispose_changeling/proc/strippable_items()
	var/obj/machinery/gibber/gibber = method
	if(!istype(gibber) || gibber.ignore_clothing)
		return list()
	var/list/items = list()
	for(var/obj/item/worn in ling.held_items + ling.get_equipped_items())
		if(!HAS_TRAIT(worn, TRAIT_NODROP))
			items += worn
	return items

/datum/amas_task/dispose_changeling/proc/strip(mob/living/worker)
	for(var/obj/item/worn as anything in strippable_items())
		ling.dropItemToGround(worn, force = TRUE)
	work_time = 0
	brain.log_activity("Stripped [ling] for the gibber.")
	grab(worker)

/datum/amas_task/dispose_changeling/proc/grab(mob/living/worker)
	worker.start_pulling(ling)
	if(worker.pulling != ling)
		brain.log_activity("Could not get a grip on [ling].")
		target = null
		return
	stage = DISPOSAL_CARRY
	target = method
	brain.log_activity("Dragging [ling] to the [method.name] in [get_area_name(method, TRUE)].")
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")
	worker.say(brain.amas_line("ling_disposal"), forced = "AMAS security")

/// We got the body to the machine
/datum/amas_task/dispose_changeling/proc/arrive(mob/living/worker)
	if(worker.pulling != ling)
		// Someone took the body off us, or it was knocked loose
		stage = DISPOSAL_FETCH
		target = ling
		return
	if(!can_use(method, worker))
		try_another(worker, "stopped working before we got there")
		return
	if(istype(method, /obj/machinery/gibber))
		INVOKE_ASYNC(src, PROC_REF(feed_gibber), worker)
		return
	var/obj/structure/bodycontainer/crematorium/oven = method
	if(oven.connected.loc == oven)
		oven.attack_hand(worker)
		if(oven.connected.loc == oven)
			try_another(worker, "would not open")
			return
	stage = DISPOSAL_LOAD
	target = oven.connected

/// We are by the open tray: lay the body on it and slide it in
/datum/amas_task/dispose_changeling/proc/load_crematorium(mob/living/worker)
	var/obj/structure/bodycontainer/crematorium/oven = method
	var/turf/tray_spot = get_turf(oven.connected)
	if(get_turf(ling) != tray_spot)
		if(worker.pulling != ling)
			stage = DISPOSAL_FETCH
			target = ling
			return
		worker.stop_pulling()
		ling.forceMove(tray_spot)
	// The tray was only just pulled out. It slides back in a moment later.
	if(!COOLDOWN_FINISHED(oven, open_close_cd))
		return
	if(iscyborg(worker))
		oven.connected.attack_robot(worker)
	else
		oven.attack_hand(worker)
	if(ling.loc != oven)
		try_another(worker, "would not close on [ling]")
		stage = DISPOSAL_FETCH
		return
	igniter = find_igniter(oven, worker)
	if(isnull(igniter))
		// It was there a moment ago. Get the body back out and try something else.
		oven.open()
		try_another(worker, "has no working igniter")
		stage = DISPOSAL_FETCH
		target = ling
		return
	stage = DISPOSAL_IGNITE
	target = igniter

/// We are by the igniter: press it
/datum/amas_task/dispose_changeling/proc/ignite(mob/living/worker)
	var/obj/structure/bodycontainer/crematorium/oven = method
	if(!igniter.initialized_button)
		igniter.setup_device()
	// The crematorium logs whoever pressed the button, and finds them through usr
	usr = worker
	igniter.attempt_press(worker)
	if(QDELETED(ling) || oven.locked)
		disposed_of(worker, "cremated")
		return
	// Nothing happened. Open it back up, the body is still in there.
	if(!iscyborg(worker))
		oven.open()
	try_another(worker, "would not light")
	if(isturf(ling.loc))
		stage = DISPOSAL_FETCH
		target = ling
	else
		no_method(worker)

/// Stuffs the body into the gibber and turns it on. Takes as long as it takes anyone.
/datum/amas_task/dispose_changeling/proc/feed_gibber(mob/living/worker)
	var/obj/machinery/gibber/gibber = method
	brain.working = TRUE
	gibber.attack_hand(worker)
	brain.working = FALSE
	if(QDELETED(src) || brain?.current_task != src)
		return
	if(ling.loc != gibber)
		try_another(worker, "would not take [ling]")
		stage = DISPOSAL_FETCH
		target = ling
		return
	gibber.attack_hand(worker)
	if(QDELETED(ling) || gibber.operating)
		disposed_of(worker, "fed into the gibber")
		return
	gibber.go_out()
	try_another(worker, "would not start")
	stage = DISPOSAL_FETCH
	target = ling

/datum/amas_task/dispose_changeling/proc/disposed_of(mob/living/worker, how)
	brain.log_activity("Disposed of a changeling: [how] in [get_area_name(method, TRUE)].")
	log_game("AMAS: [worker.real_name] disposed of a changeling ([how]) at [AREACOORD(method)].")
	worker.say(brain.amas_line("ling_disposed"), forced = "AMAS security")
	target = null

/// The machine let us down. Remember that, and take the body to the next best thing.
/datum/amas_task/dispose_changeling/proc/try_another(mob/living/worker, why)
	brain.log_activity("The [method.name] in [get_area_name(method, TRUE)] [why]. Trying something else.")
	brain.skip_until[REF(method)] = world.time + AMAS_CANCEL_SKIP_TIME
	if(igniter)
		brain.skip_until[REF(igniter)] = world.time + AMAS_CANCEL_SKIP_TIME
	method = null
	igniter = null
	if(!find_method(worker))
		no_method(worker)
		return
	target = method
	stage = DISPOSAL_CARRY

/// Nothing works. Leave it down and tell security.
/datum/amas_task/dispose_changeling/proc/no_method(mob/living/worker)
	if(worker.pulling == ling)
		worker.stop_pulling()
	brain.log_activity("Nothing to dispose of [ling] with: no working crematorium or gibber in reach.")
	SSamas.security_radio(worker, "Changeling down in [get_area_name(ling, TRUE)]. No working crematorium or gibber in reach, it needs disposing of by hand.")
	brain.skip_until[REF(ling)] = world.time + AMAS_CANCEL_SKIP_TIME
	target = null

/// Picks the closest crematorium or gibber to the body that we can actually use. Returns it, or null.
/datum/amas_task/dispose_changeling/proc/find_method(mob/living/worker)
	method = null
	var/best_distance = INFINITY
	var/list/candidates = GLOB.crematoriums + SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/gibber)
	for(var/obj/candidate as anything in candidates)
		if(candidate.z != worker.z)
			continue
		var/distance = get_dist(ling, candidate)
		if(distance >= best_distance || !can_use(candidate, worker))
			continue
		best_distance = distance
		method = candidate
	return method

/// Whether we can use this crematorium or gibber right now
/datum/amas_task/dispose_changeling/proc/can_use(obj/thing, mob/living/worker)
	if(QDELETED(thing) || thing.z != worker.z || !brain.is_reachable(thing))
		return FALSE
	if(istype(thing, /obj/structure/bodycontainer/crematorium))
		var/obj/structure/bodycontainer/crematorium/oven = thing
		if(oven.locked || QDELETED(oven.connected) || (locate(/mob/living) in (oven.contents - ling)))
			return FALSE
		// Locked against cyborgs: one can only slide a body in on a tray someone else pulled out
		if(iscyborg(worker) && oven.connected.loc == oven)
			return FALSE
		return !isnull(find_igniter(oven, worker))
	var/obj/machinery/gibber/gibber = thing
	if(!istype(gibber) || iscyborg(worker))
		return FALSE
	if((gibber.machine_stat & (NOPOWER|BROKEN)) || gibber.panel_open || !gibber.anchored || gibber.operating)
		return FALSE
	return isnull(gibber.occupant) || gibber.occupant == ling

/// The working igniter for this crematorium closest to it that we may press
/datum/amas_task/dispose_changeling/proc/find_igniter(obj/structure/bodycontainer/crematorium/oven, mob/living/worker)
	var/obj/machinery/button/crematorium/best
	var/best_distance = INFINITY
	for(var/obj/machinery/button/crematorium/button as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/button/crematorium))
		if(button.z != oven.z || (button.machine_stat & (NOPOWER|BROKEN)) || button.panel_open)
			continue
		var/obj/item/assembly/control/controller = button.device
		if((controller ? controller.id : button.id) != oven.id)
			continue
		if((iscyborg(worker) && button.silicon_access_disabled) || !button.allowed(worker) || !brain.is_reachable(button))
			continue
		var/distance = get_dist(oven, button)
		if(distance < best_distance)
			best_distance = distance
			best = button
	return best

/// A changeling put down for good enough to haul off: out cold, in its fake death, or dead
/proc/amas_changeling_is_down(mob/living/body)
	return !QDELETED(body) && isturf(body.loc) && amas_is_out_cold(body)

/// Out cold, in hard crit or dead: not getting up on its own any time soon
/proc/amas_is_out_cold(mob/living/body)
	return body.stat >= HARD_CRIT || HAS_TRAIT(body, TRAIT_KNOCKEDOUT)

/// Whether any security unit knows this body for a changeling
/datum/controller/subsystem/amas/proc/is_known_changeling(mob/living/body)
	var/datum/weakref/body_ref = WEAKREF(body)
	for(var/datum/amas_brain/security/officer in all_brains())
		if(officer.known_changelings[body_ref])
			return TRUE
	return FALSE

/// Takes a downed changeling we are arresting off to be disposed of instead. Returns TRUE if we started.
/datum/amas_brain/security/proc/start_disposal(mob/living/carbon/changeling)
	if(!istype(changeling) || !known_changelings[WEAKREF(changeling)] || !amas_changeling_is_down(changeling))
		return FALSE
	if(!(/datum/amas_task/dispose_changeling in task_types))
		return FALSE
	if(SSamas.claimed_targets(/datum/amas_task/dispose_changeling, src)[changeling])
		return FALSE
	var/datum/amas_task/dispose_changeling/disposal = new(src)
	disposal.ling = changeling
	disposal.target = changeling
	if(!disposal.find_method(body))
		qdel(disposal)
		return FALSE
	give_task(disposal)
	return TRUE

#undef DISPOSAL_FETCH
#undef DISPOSAL_STRIP
#undef DISPOSAL_CARRY
#undef DISPOSAL_LOAD
#undef DISPOSAL_IGNITE
