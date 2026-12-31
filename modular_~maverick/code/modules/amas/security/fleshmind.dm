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
 * - Engineers cut reported wireweed with any wirecutting tool, a cyborg's cutting jaws or omnitool included, starting
 *   at the exposed edges and skipping tiles a creature or turret has covered.
 * - With no suspect to chase, security heads for the Fleshmind's source: a called-in core, or else the deepest wireweed.
 * - A Mechiver turns an AMAS automaton into a fleshmind mob, and an AMAS cyborg into a hiborg (Bubber already does
 *   that one). The old body rides inside the new mob. The unit's brain never works for the crew while the Fleshmind
 *   has it, but the mob holding it speaks the unit's lines, wrong, and its status reads wrong. When that mob dies, or
 *   a corrupted body is freed, Robotics repairs the body and the same brain goes back to work.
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

// An AMAS unit comes out of the Mechiver as one of the Fleshmind's own. Its brain stays with the body, idle, for when it comes back.
/mob/living/basic/fleshmind/mechiver/convert_mob(mob/living/mob_to_convert)
	var/datum/amas_brain/brain = SSamas?.brain_of(mob_to_convert)
	if(brain)
		brain.log_activity("Taken by the Fleshmind.")
		log_game("AMAS: [mob_to_convert.real_name] was converted by the Fleshmind at [AREACOORD(src)].")
	if(!is_amas_automaton(mob_to_convert))
		return ..()
	ai_controller.clear_blackboard_key(BB_MECHIVER_CONTAINED_MOB)
	log_combat(mob_to_convert, src, "converted", "Merchiver Convert", "[mob_to_convert] has been converted to the fleshmind.")
	create_mob(/mob/living/basic/fleshmind/himan, mob_to_convert)

/datum/amas_brain
	/// What our status reads while the Fleshmind has us, picked once when it takes us
	var/fleshmind_status
	/// When the Fleshmind mob holding us next speaks one of our lines
	var/next_fleshmind_line = 0
	/// The status light we put over the fleshmind mob holding us, so the diagnostic HUD still shows us at work
	var/image/fleshmind_status_image
	/// The mob that light is on
	var/datum/weakref/fleshmind_lit_ref

/// The fleshmind mob holding our body, or null
/datum/amas_brain/proc/fleshmind_holder()
	return istype(body?.loc, /mob/living/basic/fleshmind) ? body.loc : null

/// Whether the Fleshmind has us: held inside one of its mobs, or corrupted
/datum/amas_brain/proc/taken_by_fleshmind()
	return !isnull(fleshmind_holder()) || !isnull(body?.GetComponent(/datum/component/human_corruption))

/**
 * A unit the Fleshmind has never works for the crew. It keeps talking and keeps a status, just not the right ones.
 * Once the mob holding it dies or the corruption ends, the body comes back like any destroyed unit, Robotics repairs
 * it, and the same brain picks up where it left off.
 */
/datum/amas_brain/can_work()
	if(!taken_by_fleshmind())
		return ..()
	if(current_task)
		end_task()
	var/mob/living/holder = fleshmind_holder()
	if(holder && holder.stat != DEAD && world.time >= next_fleshmind_line)
		next_fleshmind_line = world.time + rand(AMAS_FLESHMIND_LINE_GAP_MIN, AMAS_FLESHMIND_LINE_GAP_MAX)
		INVOKE_ASYNC(src, PROC_REF(fleshmind_speak), holder, amas_line("fleshmind_taken", list("%place%" = get_area_name(holder, TRUE))))
	return FALSE

/// The mob holding us says one of our lines. Speech can sleep, so this runs on its own.
/datum/amas_brain/proc/fleshmind_speak(mob/living/holder, line)
	if(!QDELETED(holder) && holder.stat != DEAD)
		holder.say(line, forced = "AMAS unit taken by the Fleshmind")

/// The status a taken unit shows, picked the first time it is asked for
/datum/amas_brain/proc/get_fleshmind_status()
	fleshmind_status ||= amas_line("fleshmind_status")
	return fleshmind_status

// Whatever we were doing, the Fleshmind's status shows instead while it has us
/datum/amas_brain/set_doing(text)
	if(taken_by_fleshmind())
		text = get_fleshmind_status()
	return ..()

/**
 * While the Fleshmind has us, we read as hard at work: a green light, and a cheerful task that is the Fleshmind's.
 * The light goes over the mob holding us too, since our own body is inside it where nobody can see.
 */
/datum/amas_brain/refresh_status()
	if(QDELETED(body) || !taken_by_fleshmind())
		fleshmind_status = null
		clear_fleshmind_light()
		return ..()
	set_status(AMAS_STATUS_WORKING, null, get_fleshmind_status(), null)
	update_fleshmind_light()

/datum/amas_brain/update_status_hud()
	. = ..()
	if(status_image && fleshmind_status)
		status_image.maptext = MAPTEXT_TINY_UNICODE("<span style='text-align:center;color:[amas_status_color(AMAS_STATUS_WORKING)]'>[fleshmind_status]</span>")

/// Puts our status light over the mob holding us, or moves it there if a new one holds us
/datum/amas_brain/proc/update_fleshmind_light()
	var/mob/living/holder = fleshmind_holder()
	var/mob/living/lit = fleshmind_lit_ref?.resolve()
	if(lit == holder)
		return
	clear_fleshmind_light()
	if(isnull(holder))
		return
	fleshmind_status_image = image(AMAS_STATUS_HUD_DMI, holder, "amas_[AMAS_STATUS_WORKING]")
	fleshmind_status_image.appearance_flags = RESET_COLOR|PIXEL_SCALE|KEEP_APART
	fleshmind_status_image.maptext_width = 160
	fleshmind_status_image.maptext_height = 16
	fleshmind_status_image.maptext_x = -64
	fleshmind_status_image.maptext_y = -12
	fleshmind_status_image.maptext = MAPTEXT_TINY_UNICODE("<span style='text-align:center;color:[amas_status_color(AMAS_STATUS_WORKING)]'>[get_fleshmind_status()]</span>")
	LAZYINITLIST(holder.hud_list)
	holder.hud_list[AMAS_STATUS_HUD] = fleshmind_status_image
	holder.set_hud_image_active(AMAS_STATUS_HUD, update_huds = FALSE)
	var/datum/atom_hud/diagnostic = GLOB.huds[DATA_HUD_DIAGNOSTIC]
	diagnostic.add_atom_to_hud(holder)
	fleshmind_lit_ref = WEAKREF(holder)

/// Takes our status light off the mob that held us
/datum/amas_brain/proc/clear_fleshmind_light()
	var/mob/living/lit = fleshmind_lit_ref?.resolve()
	fleshmind_lit_ref = null
	fleshmind_status_image = null
	if(QDELETED(lit))
		return
	lit.set_hud_image_inactive(AMAS_STATUS_HUD)
	LAZYREMOVE(lit.hud_list, AMAS_STATUS_HUD)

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

/**
 * What keeps an engineer off a wireweed tile: a live creature right next to it, or a turret that can see it.
 * Creatures further off are security's job and get called in, so the cutting goes on around them.
 */
/proc/amas_wireweed_guard(obj/structure/fleshmind/wireweed/weed)
	for(var/mob/living/basic/fleshmind/creature in range(AMAS_WIREWEED_CREATURE_RANGE, weed))
		if(creature.stat != DEAD)
			return creature
	for(var/obj/structure/fleshmind/structure/turret/turret in view(DEFAULT_VIEW_RANGE, weed))
		return turret
	return null

/// Whether a wireweed tile is at the edge of the growth, next to open floor without wireweed. Cutting from the edge keeps engineers off the deep weed.
/proc/amas_wireweed_edge(obj/structure/fleshmind/wireweed/weed)
	var/turf/here = get_turf(weed)
	for(var/turf/open/next in get_adjacent_open_turfs(here))
		if(!(locate(/obj/structure/fleshmind/wireweed) in next))
			return TRUE
	return FALSE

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

/// Cuts a tile of wireweed with a wirecutting tool. Takes as long as it takes a player.
/datum/amas_task/cut_wireweed
	name = "Cutting wireweed"
	work_time = WIREWEED_WIRECUTTER_KILL_TIME

/datum/amas_task/cut_wireweed/get_candidates()
	if(!length(SSamas.wireweed_reports) || isnull(brain.wirecutting_tool()))
		return list()
	return SSamas.wireweed_reports

/datum/amas_task/cut_wireweed/needs_job(obj/structure/fleshmind/wireweed/weed)
	return !QDELETED(weed) && isturf(weed.loc) && isnull(amas_wireweed_guard(weed))

/// Edges first: a tile deep in the growth costs as much as one a few steps further at the edge
/datum/amas_task/cut_wireweed/candidate_cost(atom/candidate)
	return ..() + (amas_wireweed_edge(candidate) ? 0 : AMAS_WIREWEED_DEEP_COST)

/datum/amas_task/cut_wireweed/pick_target()
	. = ..()
	if(. || !length(SSamas.wireweed_reports) || world.time < brain.next_wireweed_skip_log)
		return
	brain.next_wireweed_skip_log = world.time + 1 MINUTES
	brain.log_activity(wireweed_skip_report())

/// Why no reported tile could be cut, by reason, for the unit's log
/datum/amas_task/cut_wireweed/proc/wireweed_skip_report()
	if(isnull(brain.wirecutting_tool()))
		return "Can't cut wireweed: no wirecutting tool. [length(SSamas.wireweed_reports)] tiles reported."
	var/list/counts = list("guarded" = 0, "danger" = 0, "unreachable" = 0, "elsewhere" = 0, "taken" = 0)
	var/list/claimed = SSamas.claimed_targets(type, brain)
	for(var/obj/structure/fleshmind/wireweed/weed as anything in SSamas.wireweed_reports)
		if(QDELETED(weed) || weed.z != brain.body.z)
			counts["elsewhere"]++
		else if(claimed[weed])
			counts["taken"]++
		else if(amas_wireweed_guard(weed))
			counts["guarded"]++
		else if(brain.in_danger_zone(weed))
			counts["danger"]++
		else if(!brain.is_reachable(weed))
			counts["unreachable"]++
	var/list/parts = list()
	for(var/reason in counts)
		if(counts[reason])
			parts += "[counts[reason]] [reason]"
	return "Can't cut any of [length(SSamas.wireweed_reports)] reported wireweed tiles: [english_list(parts, nothing_text = "no reason found")]."

/datum/amas_task/cut_wireweed/start_job(mob/living/worker)
	if(brain.hold_wirecutting_tool())
		worker.visible_message(span_notice("[worker] starts cutting through [target]."))

/datum/amas_task/cut_wireweed/do_job(mob/living/worker)
	var/obj/item/tool = brain.wirecutting_tool()
	if(QDELETED(target) || !(tool in worker.held_items) || tool.tool_behaviour != TOOL_WIRECUTTER)
		return
	playsound(target, 'sound/items/tools/wirecutter.ogg', 50, TRUE)
	brain.log_activity("Cut wireweed in [get_area_name(target, TRUE)].")
	qdel(target)

/datum/amas_task/cut_wireweed/describe()
	return "cutting wireweed in [target ? get_area_name(target, TRUE) : "nowhere"]"

/datum/amas_brain
	/// When we may next log why no wireweed could be cut
	var/next_wireweed_skip_log = 0

/**
 * Something we carry that cuts wire, or can be set to. A cyborg's cutting jaws and engineering omnitool count,
 * since both switch to cutters. Engineering cyborgs carry no plain wirecutters at all.
 */
/datum/amas_brain/proc/wirecutting_tool()
	return amas_wirecutting_tool(body)

/// A body's wirecutting tool, or null. See wirecutting_tool().
/proc/amas_wirecutting_tool(mob/living/body)
	var/list/kit = iscyborg(body) ? body.model_modules() : body.get_all_contents()
	for(var/obj/item/thing in kit)
		if(thing.tool_behaviour == TOOL_WIRECUTTER || istype(thing, /obj/item/crowbar/cyborg/power))
			return thing
		if(istype(thing, /obj/item/borg/cyborg_omnitool))
			var/obj/item/borg/cyborg_omnitool/omnitool = thing
			for(var/option in omnitool.omni_toolkit)
				if(ispath(option, /obj/item/wirecutters))
					return thing
	return null

/// Takes the wirecutting tool in hand and sets it to cut. Returns TRUE if it is in hand and cutting.
/datum/amas_brain/proc/hold_wirecutting_tool()
	var/obj/item/tool = wirecutting_tool()
	if(isnull(tool))
		return FALSE
	if(!(tool in body.held_items))
		if(iscyborg(body))
			if(!amas_hold_module(body, tool))
				return FALSE
		else if(!free_a_hand() || !body.put_in_hands(tool))
			return FALSE
	if(tool.tool_behaviour == TOOL_WIRECUTTER)
		return TRUE
	if(istype(tool, /obj/item/crowbar/cyborg/power))
		tool.attack_self(body)
	else if(istype(tool, /obj/item/borg/cyborg_omnitool))
		var/obj/item/borg/cyborg_omnitool/omnitool = tool
		for(var/obj/item/option as anything in omnitool.omni_toolkit)
			if(ispath(option, /obj/item/wirecutters))
				omnitool.set_internal_tool(option)
				break
	return tool.tool_behaviour == TOOL_WIRECUTTER

/// A cyborg's modules, or nothing for any other body
/mob/living/proc/model_modules()
	return list()

/mob/living/silicon/robot/model_modules()
	return model?.modules || list()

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

// With no suspect left to search for, security goes after the Fleshmind's source
/datum/amas_brain/security/New(mob/living/new_body, atom/new_home, datum/amas_watchdog/new_assignment, datum/job/new_job)
	task_types = amas_add_fleshmind_sweep(task_types)
	return ..()

/// A copy of a task list with the Fleshmind hunt right after searching for suspects. A list with no search is left as it is.
/proc/amas_add_fleshmind_sweep(list/task_types)
	var/list/types = task_types.Copy()
	var/after = types.Find(/datum/amas_task/search)
	if(after)
		types.Insert(after + 1, /datum/amas_task/sweep_fleshmind)
	return types

/**
 * Walks toward the Fleshmind's source so the machines there come into view: a processor core someone called in, or
 * failing that the reported wireweed deepest in the growth, which is where it grew from. Once a core, turret or
 * assembler is in sight, shooting it takes over. Creatures met on the way get culled as usual.
 */
/datum/amas_task/sweep_fleshmind
	name = "Hunting the Fleshmind"
	shared_target = TRUE

/datum/amas_task/sweep_fleshmind/get_candidates()
	if(!amas_fleshmind_active())
		return list()
	var/list/cores = list()
	for(var/obj/structure/fleshmind/structure/core/core as anything in GLOB.fleshmind_cores)
		if(SSamas.fleshmind_cores_called[REF(core)])
			cores += core
	return length(cores) ? cores : SSamas.wireweed_reports

/datum/amas_task/sweep_fleshmind/needs_job(atom/candidate)
	return !QDELETED(candidate) && isturf(candidate.loc) && brain.skip_until[REF(candidate)] <= world.time

/// A called-in core by distance. Wireweed by how close it is to the core it grew from, so we walk into the growth.
/datum/amas_task/sweep_fleshmind/candidate_cost(atom/candidate)
	var/obj/structure/fleshmind/wireweed/weed = candidate
	if(!istype(weed))
		return ..()
	var/depth = INFINITY
	for(var/obj/structure/fleshmind/structure/core/core as anything in weed.our_controller?.cores)
		if(core.z == weed.z)
			depth = min(depth, get_dist(weed, core))
	return depth == INFINITY ? ..() + AMAS_WIREWEED_DEEP_COST : depth

/// Standing at the spot is the job: what we see from here takes over. Wireweed we reached is left alone for a while.
/datum/amas_task/sweep_fleshmind/do_job(mob/living/worker)
	if(!istype(target, /obj/structure/fleshmind/structure/core))
		brain.skip_until[REF(target)] = world.time + 2 MINUTES
	brain.log_activity("Swept into the Fleshmind in [get_area_name(target, TRUE)].")

/datum/amas_task/sweep_fleshmind/describe()
	return "hunting the Fleshmind in [target ? get_area_name(target, TRUE) : "nowhere"]"

/// A Wirepriest in its robes: the Fleshmind's own, and a fight on sight
/datum/amas_threat/wire_priest
	name = "Wirepriest"
	callout = "WIREPRIEST"
	stars = 5
	raises_alert = SEC_LEVEL_RED
	worn = list(/obj/item/clothing/suit/hooded/techpriest/fleshmind)
