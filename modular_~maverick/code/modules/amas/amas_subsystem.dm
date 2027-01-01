/**
 * AMAS: Automated Management And Staffing
 *
 * Watches the vital functions of the station and staffs them with automatons when the crew does not.
 * Automatons never take job slots and never count as players.
 */
SUBSYSTEM_DEF(amas)
	name = "AMAS"
	wait = 30 SECONDS
	runlevels = RUNLEVEL_GAME
	ss_flags = SS_BACKGROUND

	/// All watchdogs, keyed by type
	var/list/datum/amas_watchdog/watchdogs = list()
	/// Every automaton in the round, and the brain running it. Automatons an admin spawned by hand have no brain.
	var/list/mob/living/carbon/human/automatons = list()
	/// Every AMAS cyborg in the round, and the brain running it
	var/list/mob/living/silicon/robot/units = list()
	/// Set by an admin to stop every AMAS body and all new dispatches
	var/paused = FALSE
	/// Server time all brains spent thinking since the last fire, in milliseconds
	var/think_ms = 0
	/// Brain ticks spent on standby since the last fire
	var/dozing_ticks = 0
	/// Milliseconds of brain thinking per second, averaged over the last fire, for the MC tab and the panel
	var/think_ms_per_second = 0
	/// How many bodies were on standby at the last fire
	var/dozing_count = 0
	/// Department names an admin paused. Bodies of that department stop, and its watchdogs send nobody.
	var/list/paused_departments = list()
	/// Watchdogs waiting on the factory for a unit, first in line first. A watchdog shows up once per unit it waits on.
	var/list/datum/amas_watchdog/factory_queue = list()
	/// When the factory may build its next automatic unit
	var/next_factory_build_at = 0
	/// The timer that builds the next queued unit
	var/factory_timer
	/// Job types an admin set a headcount for, and how many automatons AMAS keeps in that job
	var/list/headcount_targets = list()
	/// Set once roundstart staffing ran, so it runs once
	var/roundstart_staffing_done = FALSE

/datum/controller/subsystem/amas/Initialize()
	if(CONFIG_GET(flag/maverick_amas_disabled))
		can_fire = FALSE
		return SS_INIT_NO_NEED

	security_handoff_delay = CONFIG_GET(number/maverick_amas_security_handoff_seconds) SECONDS
	for(var/watchdog_type in subtypesof(/datum/amas_watchdog))
		watchdogs[watchdog_type] = new watchdog_type
	RegisterSignal(SSticker, COMSIG_TICKER_ROUND_STARTING, PROC_REF(on_round_starting))
	RegisterSignal(SSdcs, COMSIG_GLOB_JOB_AFTER_SPAWN, PROC_REF(on_job_after_spawn))
	RegisterSignal(SSdcs, COMSIG_GLOB_MOB_LOGGED_IN, PROC_REF(on_mob_logged_in))
	RegisterSignal(SSsecurity_level, COMSIG_SECURITY_LEVEL_CHANGED, PROC_REF(on_alert_changed))
	watch_station_alarms()
	start_canary()
	addtimer(CALLBACK(src, PROC_REF(watch_beams)), AMAS_BEAM_WATCH_TIME, TIMER_LOOP)
	addtimer(CALLBACK(src, PROC_REF(watch_turrets)), AMAS_TURRET_WATCH_TIME, TIMER_LOOP)
	return SS_INIT_SUCCESS

/datum/controller/subsystem/amas/proc/on_round_starting()
	SIGNAL_HANDLER
	amas_place_fallback_factory()
	install_ai_core()
	INVOKE_ASYNC(src, PROC_REF(note_blueprints))
#ifndef UNIT_TESTS // The unit tests run on a live round. Units staffing it would get in their way.
	addtimer(CALLBACK(src, PROC_REF(roundstart_staffing)), AMAS_ROUNDSTART_STAFFING_DELAY)
#endif

/datum/controller/subsystem/amas/fire(resumed)
	track_security_response()
	check_pending_alert()
	check_station_damage()
	watch_blast_air()
	trace_power_breaks()
	watch_engine()
	plan_research()
	if(roundstart_staffing_done && can_dispatch_for(DEPARTMENT_ENGINEERING))
		check_shield_request()
	for(var/watchdog_type in watchdogs)
		var/datum/amas_watchdog/watchdog = watchdogs[watchdog_type]
		watchdog.evaluate()
	keep_headcounts()
	keep_unit_headcounts()
	keep_standing_units()
	check_lock_ons()
	check_fugitive_sightings()
	check_waves()
	check_casualty_event()
	prune_hit_ledger()
	sum_brain_load()

/datum/controller/subsystem/amas/stat_entry(msg)
	msg = "W:[length(watchdogs)]|A:[length(automatons)]|U:[length(units)]|Standby:[dozing_count]|Think:[round(think_ms_per_second, 0.01)]ms/s[paused ? "|PAUSED" : ""]"
	return ..()

/// Whether AMAS may send anyone for this department right now
/datum/controller/subsystem/amas/proc/can_dispatch_for(department)
	return can_fire && !paused && !paused_departments[department]

/**
 * Called by a watchdog when its function has been short for longer than its grace period.
 *
 * AMAS sends a cyborg or an automaton on the arrivals shuttle, whichever the watchdog has, picking by its unit_chance when it has both.
 * Nothing is sent if one is already working on that function. If nothing could be sent, the watchdog tries again on the next check.
 */
/datum/controller/subsystem/amas/proc/report_shortfall(datum/amas_watchdog/watchdog)
	if(watchdog.shortfall_answered())
		return
	if(!can_dispatch_for(watchdog.get_department()))
		return
	if(players_have_head_start(watchdog))
		return
	if(!watchdog.has_room())
		watchdog.shortfall_reported = TRUE
		return
	if(dispatch_body(watchdog))
		watchdog.shortfall_reported = TRUE
		watchdog.next_extra_dispatch = world.time + watchdog.grace_period
		return
	if(world.time >= watchdog.next_dispatch_failure_log)
		watchdog.next_dispatch_failure_log = world.time + 5 MINUTES
		log_game("AMAS: shortfall in [watchdog.name] ([watchdog.status_text]), nothing could be sent. Trying again.")

/**
 * Staffs vital jobs nobody took at roundstart, without waiting for a shortfall.
 *
 * Watchdogs with roundstart_staffing set get their bodies right away when no player works in their department.
 */
/datum/controller/subsystem/amas/proc/roundstart_staffing()
	if(roundstart_staffing_done)
		return
	roundstart_staffing_done = TRUE
	amas_note_armory_layout()
	// The standing borgs go to their posts first, so the staffing below adds the automatons beside them
	keep_standing_units()
	for(var/watchdog_type in watchdogs)
		var/datum/amas_watchdog/watchdog = watchdogs[watchdog_type]
		if(!watchdog.roundstart_staffing)
			continue
		var/datum/job/job = SSjob.get_job_type(watchdog.dispatch_job)
		if(isnull(job) || department_has_players(job.departments_bitflags))
			continue
		if(!can_dispatch_for(watchdog.get_department()))
			continue
		log_game("AMAS: no [LOWER_TEXT(job.title)]s or anyone else in their department at roundstart, staffing [watchdog.name] now.")
		for(var/i in 1 to watchdog.roundstart_bodies)
			if(!place_roundstart_body(watchdog, job))
				break
			watchdog.shortfall_reported = TRUE
			watchdog.next_extra_dispatch = world.time + watchdog.grace_period

/**
 * Starts one body for a function at its department as the shift begins, where crew in its job would start, so it
 * goes to work at once instead of being built at the factory or shipped in at arrivals and walking over.
 * A cyborg or an automaton by the watchdog's odds, falling back to the other. With nowhere free in the department,
 * it is dispatched the usual way. Returns the body, or null.
 */
/datum/controller/subsystem/amas/proc/place_roundstart_body(datum/amas_watchdog/watchdog, datum/job/job)
	var/turf/spot = amas_roundstart_spot(job)
	if(isnull(spot))
		return dispatch_body(watchdog)
	// With a standing borg already on the work, the next body is an automaton beside it
	var/want_unit = !watchdog.has_standing_unit() && prob(watchdog.unit_chance)
	var/mob/living/body = want_unit ? (place_roundstart_unit(watchdog, spot) || place_roundstart_automaton(watchdog, job, spot)) : (place_roundstart_automaton(watchdog, job, spot) || place_roundstart_unit(watchdog, spot))
	note_body_choice(watchdog, want_unit, body)
	return body || dispatch_body(watchdog)

/// A cyborg for the watchdog, started at the spot. Its factory is its home. Null with no model or no working factory.
/datum/controller/subsystem/amas/proc/place_roundstart_unit(datum/amas_watchdog/watchdog, turf/spot)
	if(isnull(watchdog.dispatch_unit_model) || !watchdog.has_room())
		return null
	var/obj/machinery/cyborg_factory/factory = pick_factory()
	if(isnull(factory))
		return null
	return factory.build_amas_unit(watchdog.dispatch_unit_model, watchdog.dispatch_brain, watchdog, spot)

/// An automaton in the watchdog's job, started at the spot like crew in that job
/datum/controller/subsystem/amas/proc/place_roundstart_automaton(datum/amas_watchdog/watchdog, datum/job/job, turf/spot)
	if(isnull(watchdog.dispatch_automaton_brain) || !watchdog.has_room())
		return null
	return hire_automaton(job, spot, watchdog, watchdog.dispatch_automaton_brain)

/// Job title with the station turfs its crew start on. Kept because the start landmarks are deleted once the round starts.
GLOBAL_LIST_EMPTY(amas_job_spots)

/obj/effect/landmark/start/Initialize(mapload)
	. = ..()
	var/turf/spot = get_turf(src)
	if(spot && is_station_level(spot.z))
		LAZYADD(GLOB.amas_job_spots[name], spot)

/**
 * Where crew in this job start the shift: a free job spawn point, or a free floor beside one when every one is taken.
 * Null if the job has no spawn point on the station.
 *
 * Round 71 staffed every automaton at arrivals and built every standing borg at the factory: the start landmarks are
 * gone by the time AMAS staffs, so this reads the spots noted when they loaded.
 */
/proc/amas_roundstart_spot(datum/job/job)
	var/list/spots = GLOB.amas_job_spots[job.title]
	if(!length(spots))
		return null
	var/list/free = list()
	for(var/turf/spot as anything in spots)
		if(!(locate(/mob/living) in spot))
			free += spot
	if(length(free))
		return pick(free)
	for(var/turf/spot as anything in shuffle(spots.Copy()))
		for(var/turf/open/floor/beside in orange(2, spot))
			if(!beside.is_blocked_turf(exclude_mobs = FALSE) && get_area(beside) == get_area(spot))
				return beside
	return null

/**
 * Players in a function's department get the first stretch of the round to do the work themselves, and AMAS keeps out
 * of their way. With nobody in the department, AMAS steps in from roundstart.
 */
/datum/controller/subsystem/amas/proc/players_have_head_start(datum/amas_watchdog/watchdog)
	if(STATION_TIME_PASSED() >= AMAS_PLAYER_HEAD_START)
		return FALSE
	var/datum/job/job = SSjob.get_job_type(watchdog.dispatch_job)
	return !isnull(job) && department_has_players(job.departments_bitflags)

/**
 * Whether any living player works in a department with these flags. Heads of staff do not count: a Chief Engineer
 * runs the department rather than doing its rounds, so one joining leaves the units at work.
 */
/datum/controller/subsystem/amas/proc/department_has_players(department_flags)
	if(!department_flags)
		return FALSE
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD || (player in automatons))
			continue
		var/datum/job/role = player.mind?.assigned_role
		if(isnull(role) || (role.job_flags & JOB_HEAD_OF_STAFF))
			continue
		if(role.departments_bitflags & department_flags)
			return TRUE
	return FALSE

/// Whether a living player holds any of these jobs. AMAS leaves a seat to its player.
/datum/controller/subsystem/amas/proc/job_has_players(list/job_types)
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD || (player in automatons))
			continue
		if(is_type_in_list(player.mind?.assigned_role, job_types))
			return TRUE
	return FALSE

/**
 * Builds a cyborg for the watchdog's function. Returns the unit, or null if none was built.
 * With wait set, as for automatic dispatches, the factory builds one unit at a time: while it is busy the order joins
 * its queue and this returns TRUE, and the unit rolls out when its turn comes. Admin builds never wait.
 */
/datum/controller/subsystem/amas/proc/dispatch_unit(datum/amas_watchdog/watchdog, wait = FALSE)
	if(isnull(watchdog.dispatch_unit_model))
		return null
	if(!watchdog.has_room())
		return null
	var/obj/machinery/cyborg_factory/factory = pick_factory()
	if(isnull(factory))
		log_game("AMAS: shortfall in [watchdog.name], but there is no working AMAS factory.")
		return null
	if(wait && (world.time < next_factory_build_at || length(factory_queue)))
		factory_queue += watchdog
		if(!factory_timer)
			factory_timer = addtimer(CALLBACK(src, PROC_REF(build_next_queued)), max(next_factory_build_at - world.time, 1), TIMER_STOPPABLE)
		log_game("AMAS: [watchdog.name] unit queued at the factory, [length(factory_queue)] in line.")
		return TRUE
	next_factory_build_at = world.time + AMAS_FACTORY_BUILD_GAP
	var/mob/living/silicon/robot/unit = factory.build_amas_unit(watchdog.dispatch_unit_model, watchdog.dispatch_brain, watchdog)
	// Only a measured shortfall is announced as one. Roundstart staffing and admin orders say why the unit really came.
	if(!isnull(watchdog.shortfall_started) && watchdog.health < watchdog.shortfall_threshold)
		minor_announce("Station [LOWER_TEXT(watchdog.name)] below operating threshold. Automated unit [unit.real_name] assembled at [get_area_name(factory, TRUE)] and assigned to restore it.", "Automated Management And Staffing:")
	else
		minor_announce("Automated unit [unit.real_name] assembled at [get_area_name(factory, TRUE)] and assigned to [LOWER_TEXT(watchdog.name)] duty.", "Automated Management And Staffing:")
	return unit

/// How many units for this watchdog wait in the factory queue
/datum/controller/subsystem/amas/proc/queued_for(datum/amas_watchdog/watchdog)
	var/count = 0
	for(var/datum/amas_watchdog/queued as anything in factory_queue)
		if(queued == watchdog)
			count++
	return count

/// The factory's turn comes round: build the next unit in line, if it is still wanted, then wait for the next
/datum/controller/subsystem/amas/proc/build_next_queued()
	factory_timer = null
	while(length(factory_queue))
		var/datum/amas_watchdog/watchdog = factory_queue[1]
		factory_queue.Cut(1, 2)
		if(QDELETED(watchdog) || !can_dispatch_for(watchdog.get_department()))
			continue
		if(dispatch_unit(watchdog))
			break
	if(length(factory_queue))
		factory_timer = addtimer(CALLBACK(src, PROC_REF(build_next_queued)), max(next_factory_build_at - world.time, 1), TIMER_STOPPABLE)

/**
 * A powered factory on a station level, or null.
 *
 * The AI satellite's factory comes first, the way cyborgs have always come from the satellite. Units ride the transit
 * tube or walk from there to their work. A factory in the main station, like one in the mech bay, is only a fallback
 * for maps with no working factory on the satellite.
 */
/datum/controller/subsystem/amas/proc/pick_factory()
	var/list/working = list()
	var/list/satellite = list()
	for(var/obj/machinery/cyborg_factory/factory as anything in GLOB.cyborg_factories)
		if(!is_station_level(factory.z) || (factory.machine_stat & NOPOWER))
			continue
		working += factory
		if(istype(get_area(factory), /area/station/ai))
			satellite += factory
	if(length(satellite))
		return pick(satellite)
	if(length(working))
		return pick(working)
	return null

/// Every brain in the round, cyborgs and automatons
/datum/controller/subsystem/amas/proc/all_brains()
	var/list/brains = list()
	for(var/mob/living/body as anything in units)
		if(units[body])
			brains += units[body]
	for(var/mob/living/body as anything in automatons)
		if(automatons[body])
			brains += automatons[body]
	return brains

/datum/controller/subsystem/amas/proc/register_unit(mob/living/silicon/robot/unit, datum/amas_brain/brain)
	var/known = (unit in units)
	units[unit] = brain
	if(known)
		return
	RegisterSignal(unit, COMSIG_QDELETING, PROC_REF(on_unit_deleted))

/datum/controller/subsystem/amas/proc/on_unit_deleted(mob/living/silicon/robot/unit)
	SIGNAL_HANDLER
	units -= unit

/datum/controller/subsystem/amas/proc/register_automaton(mob/living/carbon/human/automaton, datum/amas_brain/brain)
	var/known = (automaton in automatons)
	automatons[automaton] = brain
	if(known)
		return
	RegisterSignal(automaton, COMSIG_QDELETING, PROC_REF(on_automaton_deleted))

/datum/controller/subsystem/amas/proc/on_automaton_deleted(mob/living/carbon/human/automaton)
	SIGNAL_HANDLER
	automatons -= automaton
	drop_objective_mind(automaton)

/// Takes a deleted brain off its body's roster entry, so the body shows as having no brain
/datum/controller/subsystem/amas/proc/unregister_brain(datum/amas_brain/brain)
	if(brain.body in units)
		units[brain.body] = null
	if(brain.body in automatons)
		automatons[brain.body] = null

/// Sends a cyborg or an automaton for the watchdog, picking by its unit_chance and falling back to the other. Returns the body, or null.
/datum/controller/subsystem/amas/proc/dispatch_body(datum/amas_watchdog/watchdog)
	// With a standing borg already on the work, the next body is an automaton beside it
	var/want_unit = !watchdog.has_standing_unit() && prob(watchdog.unit_chance)
	var/mob/living/body = want_unit ? (dispatch_unit(watchdog, wait = TRUE) || dispatch_automaton(watchdog)) : (dispatch_automaton(watchdog) || dispatch_unit(watchdog, wait = TRUE))
	note_body_choice(watchdog, want_unit, body)
	return body

/**
 * Logs which kind of body a watchdog got and why: the roll against its cyborg odds, and when that kind was not to be
 * had, the other kind instead.
 */
/datum/controller/subsystem/amas/proc/note_body_choice(datum/amas_watchdog/watchdog, want_unit, mob/living/body)
	var/wanted = want_unit ? "a cyborg" : "an automaton"
	var/odds = "[watchdog.unit_chance]% cyborg odds"
	if(isnull(body))
		log_game("AMAS: [watchdog.name] rolled for [wanted] ([odds]) and could get neither.")
		return
	// A cyborg still on the factory line comes back as TRUE, not a body
	if(!isliving(body))
		log_game("AMAS: [watchdog.name] rolled for [wanted] ([odds]) and a cyborg is being built for it.")
		return
	var/got_unit = iscyborg(body)
	if(got_unit == want_unit)
		log_game("AMAS: [watchdog.name] rolled for [wanted] ([odds]) and got one: [body.real_name].")
		return
	var/why = want_unit ? (isnull(watchdog.dispatch_unit_model) ? "this job has no cyborg model" : (isnull(pick_factory()) ? "no working cyborg factory" : "no room for another cyborg")) : (isnull(watchdog.dispatch_automaton_brain) ? "this job has no automaton" : "no room for another automaton")
	log_game("AMAS: [watchdog.name] rolled for [wanted] ([odds]) but [why], so it got [body.real_name] instead.")

/// Builds a patrol cyborg of any station model at an AMAS factory. Returns the unit, or null with no working factory.
/datum/controller/subsystem/amas/proc/build_patrol_unit(model_type)
	var/obj/machinery/cyborg_factory/factory = pick_factory()
	if(isnull(factory))
		return null
	// Peacekeepers are security's support model, and keep an eye on wanted people (round 70)
	return factory.build_amas_unit(model_type, ispath(model_type, /mob/living/silicon/robot/model/peacekeeper) ? /datum/amas_brain/patrol_unit/peacekeeper : /datum/amas_brain/patrol_unit)
