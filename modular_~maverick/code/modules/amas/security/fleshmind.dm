/**
 * AMAS against the Fleshmind (wireweed).
 *
 * The Fleshmind, its wireweed, structures, mobs, the Mechiver and the Tyrant are Bubber's code
 * (modular_zubbers/code/game/gamemodes/fleshmind/), which came from Skyrat. This file is Maverick's: how AMAS units
 * see it, call it in and fight it, and what happens to an AMAS unit the Fleshmind takes.
 *
 * - Fleshmind mobs are monsters (see monsters.dm): crew scream, call them in and run, security shoots to kill.
 * - Units that see wireweed call it in once in a while, and remember the tiles they saw for the engineers.
 * - A unit that sees a processor core calls it in and the AMAS core asks for red alert.
 * - Security shoots fleshmind structures it can see once no creature needs it more: turrets first, then cores.
 * - Engineers cut reported wireweed with wirecutters, as long as no fleshmind creature or turret is close by.
 * - A Mechiver turns an AMAS automaton into a fleshmind mob, and an AMAS cyborg into a hiborg (Bubber already does
 *   that one). The unit's AMAS brain lets go of the body, so AMAS counts the unit as lost.
 */

/// Fleshmind creatures, the Tyrant aside
/datum/amas_monster/fleshmind
	name = "Fleshmind creature"
	callout = "FLESHMIND"
	mob_types = list(/mob/living/basic/fleshmind)
	raises_alert = SEC_LEVEL_AMBER
	harm_alert = SEC_LEVEL_RED

/datum/amas_monster/fleshmind/matches(mob/living/creature)
	return ..() && !istype(creature, /mob/living/basic/fleshmind/tyrant)

/// The Fleshmind's walking fortress
/datum/amas_monster/fleshmind_tyrant
	name = "Tyrant"
	callout = "TYRANT"
	mob_types = list(/mob/living/basic/fleshmind/tyrant)
	raises_alert = SEC_LEVEL_RED
	harm_alert = SEC_LEVEL_RED

// A Mechiver pulling someone inside counts as the Fleshmind taking them
/mob/living/basic/fleshmind/mechiver/consume_mob(mob/living/target_mob)
	. = ..()
	if(contained_mob == target_mob)
		SSamas?.monster_struck(src, target_mob, "took")

// An AMAS unit comes out of the Mechiver as one of the Fleshmind's own, and its AMAS brain lets go of it
/mob/living/basic/fleshmind/mechiver/convert_mob(mob/living/mob_to_convert)
	var/datum/amas_brain/brain = SSamas?.brain_of(mob_to_convert)
	if(brain)
		brain.log_activity("Taken by the Fleshmind.")
		log_game("AMAS: [mob_to_convert.real_name] was converted by the Fleshmind at [AREACOORD(src)].")
		qdel(brain)
	if(!is_amas_automaton(mob_to_convert))
		return ..()
	ai_controller.clear_blackboard_key(BB_MECHIVER_CONTAINED_MOB)
	log_combat(mob_to_convert, src, "converted", "Merchiver Convert", "[mob_to_convert] has been converted to the fleshmind.")
	create_mob(/mob/living/basic/fleshmind/himan, mob_to_convert)

// Wireweed tiles counted the same way as space vines, so units only look for them while there are some
/datum/controller/subsystem/amas
	/// Wireweed tiles that exist right now
	var/active_wireweed = 0
	/// Wireweed tiles units have seen, for the engineers to cut
	var/list/wireweed_reports = list()
	/// When wireweed may be called in on the radio again
	var/next_wireweed_alert = 0
	/// Processor cores that were already called in, by ref
	var/list/fleshmind_cores_called = list()

/obj/structure/fleshmind/wireweed/Initialize(mapload, starting_alpha = 255, datum/fleshmind_controller/incoming_controller)
	. = ..()
	if(SSamas)
		SSamas.active_wireweed++

/obj/structure/fleshmind/wireweed/Destroy()
	if(SSamas)
		SSamas.active_wireweed--
		SSamas.wireweed_reports -= src
	return ..()

/// Whether anything of the Fleshmind is on the station for units to look out for
/proc/amas_fleshmind_active()
	return SSamas?.active_wireweed > 0 || length(GLOB.fleshmind_cores)

/// A fleshmind creature or turret within range of a spot, or null
/proc/amas_fleshmind_guard_near(atom/spot, range = DEFAULT_VIEW_RANGE)
	for(var/mob/living/basic/fleshmind/creature in range(range, spot))
		if(creature.stat != DEAD)
			return creature
	for(var/obj/structure/fleshmind/structure/turret/turret in range(range, spot))
		return turret
	return null

/datum/amas_brain
	/// When we next look around for wireweed
	var/next_wireweed_survey = 0

/datum/amas_brain/check_urgent()
	. = ..()
	if(world.time < next_wireweed_survey || !amas_fleshmind_active())
		return
	next_wireweed_survey = world.time + 5 SECONDS
	survey_wireweed()

/// Whether this brain reports the Fleshmind: crew do, NPC antagonists like the Wirepriest never do
/datum/amas_brain/proc/reports_fleshmind()
	return !istype(src, /datum/amas_brain/pve)

/// Looks around for the Fleshmind. Wireweed goes on the list for the engineers, a processor core gets called in.
/datum/amas_brain/proc/survey_wireweed()
	if(!reports_fleshmind() || !isturf(body.loc) || !is_station_level(body.z) || emag_master_ref)
		return
	for(var/obj/structure/fleshmind/thing in view(6, body))
		if(istype(thing, /obj/structure/fleshmind/structure/core))
			SSamas.fleshmind_core_seen(src, thing)
			continue
		if(!istype(thing, /obj/structure/fleshmind/wireweed))
			continue
		if(!length(SSamas.wireweed_reports) && world.time >= SSamas.next_wireweed_alert)
			SSamas.next_wireweed_alert = world.time + 1 MINUTES
			SSamas.dispatch_radio(body, "Wireweed in [amas_spoken_place(thing)]. Requesting engineering.", null)
			log_activity("Called in wireweed.")
		if(length(SSamas.wireweed_reports) >= 128)
			break
		SSamas.wireweed_reports |= thing

/// A unit saw a processor core: it goes out on the radio once per core, and the AMAS core asks for red alert
/datum/controller/subsystem/amas/proc/fleshmind_core_seen(datum/amas_brain/witness, obj/structure/fleshmind/structure/core/core)
	if(!witness?.reports_fleshmind())
		return FALSE
	var/key = REF(core)
	if(fleshmind_cores_called[key])
		return FALSE
	fleshmind_cores_called[key] = TRUE
	var/place = get_area_name(core, TRUE)
	var/channel = istype(witness, /datum/amas_brain/security) ? RADIO_CHANNEL_SECURITY : null
	dispatch_radio(witness.body, "FLESHMIND CORE in [amas_spoken_place(place)]!", channel)
	witness.log_activity("Called in a fleshmind core.")
	log_game("AMAS: [witness.body.real_name] called in a fleshmind core at [AREACOORD(core)].")
	request_alert(SEC_LEVEL_RED, "fleshmind core sighted at [AREACOORD(core)]")
	return TRUE

// Engineers cut wireweed between hull breaches and the rest of their work
/datum/amas_brain/engineering/New(mob/living/new_body, atom/new_home, datum/amas_watchdog/new_assignment, datum/job/new_job)
	task_types = amas_add_wireweed_task(task_types)
	return ..()

/// A copy of a task list with wireweed cutting right after sealing hull breaches, or first if there is no hull work
/proc/amas_add_wireweed_task(list/task_types)
	var/list/types = task_types.Copy()
	var/after = types.Find(/datum/amas_task/seal_hull)
	types.Insert(after ? after + 1 : 1, /datum/amas_task/cut_wireweed)
	return types

/// Cuts a tile of wireweed with wirecutters. Takes as long as it takes a player.
/datum/amas_task/cut_wireweed
	name = "Cutting wireweed"
	work_time = WIREWEED_WIRECUTTER_KILL_TIME

/datum/amas_task/cut_wireweed/get_candidates()
	if(!length(SSamas.wireweed_reports) || !brain.has_wirecutters())
		return list()
	return SSamas.wireweed_reports

/datum/amas_task/cut_wireweed/needs_job(obj/structure/fleshmind/wireweed/weed)
	return !QDELETED(weed) && isturf(weed.loc) && isnull(amas_fleshmind_guard_near(weed))

/datum/amas_task/cut_wireweed/start_job(mob/living/worker)
	if(brain.hold_tool(/obj/item/wirecutters))
		worker.visible_message(span_notice("[worker] starts cutting through [target]."))

/datum/amas_task/cut_wireweed/do_job(mob/living/worker)
	if(QDELETED(target) || !(locate(/obj/item/wirecutters) in worker.held_items))
		return
	playsound(target, 'sound/items/tools/wirecutter.ogg', 50, TRUE)
	brain.log_activity("Cut wireweed in [get_area_name(target, TRUE)].")
	qdel(target)

/datum/amas_task/cut_wireweed/describe()
	return "cutting wireweed in [target ? get_area_name(target, TRUE) : "nowhere"]"

/// Whether we carry wirecutters
/datum/amas_brain/proc/has_wirecutters()
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		return !isnull(locate(/obj/item/wirecutters) in unit.model?.modules)
	return !isnull(locate(/obj/item/wirecutters) in body.get_all_contents())

// Security shoots the Fleshmind's machines once no creature needs it more
/datum/amas_brain/security/check_wildlife(mob/living/close_menace)
	if(close_menace || !amas_fleshmind_active() || istype(current_task, /datum/amas_task/arrest) || istype(current_task, /datum/amas_task/cull_wildlife))
		return ..()
	if(closest_dangerous_wildlife(loose_counts = TRUE))
		return ..()
	if(istype(current_task, /datum/amas_task/destroy_fleshmind_structure))
		return
	var/obj/structure/fleshmind/structure/target = closest_fleshmind_structure()
	if(isnull(target))
		return ..()
	var/datum/amas_task/destroy_fleshmind_structure/destroy = new(src)
	destroy.set_structure(target)
	give_task(destroy)
	log_activity("Going after [target].")

/// Fleshmind structures security shoots on sight, most dangerous first
GLOBAL_LIST_INIT(amas_fleshmind_target_order, list(
	/obj/structure/fleshmind/structure/turret,
	/obj/structure/fleshmind/structure/core,
	/obj/structure/fleshmind/structure/screamer,
	/obj/structure/fleshmind/structure/whisperer,
	/obj/structure/fleshmind/structure/assembler,
	/obj/structure/fleshmind/structure/modulator,
	/obj/structure/fleshmind/structure/babbler,
))

/// The fleshmind structure we should shoot first among those we can see, or null
/datum/amas_brain/security/proc/closest_fleshmind_structure()
	var/obj/structure/fleshmind/structure/best
	var/best_rank = INFINITY
	for(var/obj/structure/fleshmind/structure/thing in view(AMAS_WITNESS_RANGE, body))
		if(skip_until[REF(thing)] > world.time)
			continue
		var/rank = 0
		for(var/index in 1 to length(GLOB.amas_fleshmind_target_order))
			if(istype(thing, GLOB.amas_fleshmind_target_order[index]))
				rank = index
				break
		if(!rank)
			continue
		if(!amas_clear_shot(body, thing) && !is_reachable(thing))
			continue
		if(rank < best_rank || (rank == best_rank && get_dist(body, thing) < get_dist(body, best)))
			best = thing
			best_rank = rank
	return best

/// Fires at a fleshmind structure once our reflexes allow. Returns TRUE if the shot goes off now or very soon.
/datum/amas_brain/security/proc/shoot_structure(obj/structure/fleshmind/structure/target)
	var/obj/item/gun/gun = get_gun(TRUE)
	if(isnull(gun) || !gun.can_shoot())
		return FALSE
	return attack_when_ready(target, CALLBACK(src, PROC_REF(fire_at_structure), WEAKREF(gun), WEAKREF(target)))

/datum/amas_brain/security/proc/fire_at_structure(datum/weakref/gun_ref, datum/weakref/target_ref)
	var/obj/item/gun/gun = gun_ref.resolve()
	var/obj/structure/fleshmind/structure/target = target_ref.resolve()
	if(QDELETED(gun) || QDELETED(target) || get(gun, /mob/living) != body || !gun.can_shoot())
		return FALSE
	if(target.z != body.z || !(target in view(AMAS_WITNESS_RANGE, body)) || !amas_clear_shot(body, target))
		return FALSE
	body.face_atom(target)
	if(!gun.try_fire_gun(target, body))
		return FALSE
	log_combat(body, target, "shot at", gun, "(AMAS security, fleshmind structure)")
	return TRUE

/// Shoots a fleshmind structure until it breaks, we lose sight of it, or our guns are not doing it
/datum/amas_task/destroy_fleshmind_structure
	name = "Destroying a fleshmind structure"
	continuous = TRUE
	/// When we last saw it
	var/last_seen_at = 0
	/// Shots spent on it so far
	var/attacks = 0

/datum/amas_task/destroy_fleshmind_structure/pick_target()
	return FALSE

/datum/amas_task/destroy_fleshmind_structure/proc/set_structure(obj/structure/fleshmind/structure/structure)
	target = structure
	last_seen_at = world.time

/datum/amas_task/destroy_fleshmind_structure/still_needed()
	if(QDELETED(target) || target.z != brain.body.z)
		return FALSE
	if(attacks >= AMAS_CULL_ATTACK_BUDGET)
		brain.skip_until[REF(target)] = world.time + AMAS_CULL_GIVE_UP_TIME
		brain.log_activity("Spent [attacks] shots on [target] and it still stands. Leaving it for [DisplayTimeText(AMAS_CULL_GIVE_UP_TIME)].")
		return FALSE
	if(target in view(AMAS_WITNESS_RANGE, brain.body))
		last_seen_at = world.time
	return world.time - last_seen_at <= AMAS_PURSUIT_MEMORY

/datum/amas_task/destroy_fleshmind_structure/act_from_range(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	if(!(target in view(AMAS_WITNESS_RANGE, worker)) || !amas_clear_shot(worker, target))
		return FALSE
	if(officer.shoot_structure(target))
		attacks++
		brain.stop_moving()
		return TRUE
	return FALSE

/datum/amas_task/destroy_fleshmind_structure/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	if(officer.shoot_structure(target))
		attacks++

/datum/amas_task/destroy_fleshmind_structure/describe()
	return "destroying [target] in [target ? get_area_name(target, TRUE) : "nowhere"]"

/// A Wirepriest in its robes: the Fleshmind's own, and a fight on sight
/datum/amas_threat/wire_priest
	name = "Wirepriest"
	callout = "WIREPRIEST"
	stars = 5
	raises_alert = SEC_LEVEL_RED
	worn = list(/obj/item/clothing/suit/hooded/techpriest/fleshmind)
