/**
 * Pathfinding fixes AMAS found the hard way.
 *
 * Plastic flaps stop anyone standing up who is not tiny, a ventcrawler or a bot, but the pathfinder let every
 * other living mob plan a route through them. AMAS units then walked into the flaps forever. Paths now go around
 * flaps for the same mobs the flaps really stop. Bots, ventcrawlers, tiny mobs and PASSFLAPS movers still path through.
 */
/obj/structure/plasticflaps/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(require_resting && pass_info.is_living && !pass_info.is_bot && !(pass_info.pass_flags & PASSFLAPS) && !pass_info.can_ventcrawl && pass_info.mob_size != MOB_SIZE_TINY)
		return FALSE
	return ..()

/**
 * A wall-mounted closet hangs on the wall over the floor, and anyone walks across that floor (see the closet's
 * CanAllowThrough). It is still dense, so the pathfinder treated the tile as a wall. On shuttles that put lockers over
 * seats, units planned no route to those seats. A seat under a locker is now a place to walk to.
 * Only over a seat: the Monarch also hangs lockers over two bare dead-end tiles beside its bridge door, behind a
 * directional window, and opening those up made the pathfinder lose its way out of the bridge. Nobody needs to stand there.
 */
/obj/structure/closet/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(wall_mounted && (locate(/obj/structure/chair) in loc))
		return TRUE
	return ..()

/**
 * A welded airlock does not open for anyone, but the pathfinder let anyone with access plan a route through it.
 * Units then walked into the weld over and over in maintenance. Paths now go around welded airlocks.
 */
/obj/machinery/door/airlock/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(density && (welded || (seal && amas_route_worker(pass_info))))
		return FALSE
	// Destination objects receive the direction back toward the tile being left.
	if(density && !locked && (unres_sides & to_dir) && hasPower() && amas_route_worker(pass_info))
		return TRUE
	if(density && locked && cycle_pump && !pass_info.no_id && check_access_list(pass_info.access) && amas_miner_may_unbolt(amas_route_worker(pass_info)))
		return TRUE
	if(density && amas_cycles_for(pass_info))
		return TRUE
	// A door the core would open for us on request is a way through, the way crew plan on asking the AI. On the walk the
	// unit asks at the door (check_stuck, request_route_door). Round 70: a janitor asked its way into the cargo office,
	// planned no way back out, and was shut in.
	if(density && !locked && !welded && !seal && !pass_info.no_id && !check_access_list(pass_info.access) && amas_core_doors_planned(pass_info) && amas_core_would_open(src, amas_route_worker(pass_info)))
		return TRUE
	return ..()

/datum/can_pass_info
	/// Whether this is a walking route being planned, rather than a check of what lies within reach
	var/amas_route_plan = FALSE

/datum/pathfind/jps/setup(atom/movable/requester, list/access, max_distance, simulated_only, avoid, list/datum/callback/on_finish, atom/goal, mintargetdist, skip_first, diagonal_handling)
	. = ..()
	pass_info?.amas_route_plan = TRUE

/**
 * Leadership's call after snapshot 132: a unit plans its walk with its own ID first, and counts on the core opening
 * doors for it only when no route its ID opens gets there, as when the place it is going needs the core. Before, a door
 * the core would open cost the same as an open one: an atmos tech with no business there cut through the kitchen
 * freezer, asking the core to let it in and out.
 */
/proc/amas_core_doors_planned(datum/can_pass_info/pass_info)
	if(!pass_info.amas_route_plan)
		return TRUE
	var/mob/living/worker = amas_route_worker(pass_info)
	var/datum/amas_brain/brain = worker && SSamas.brain_of(worker)
	return brain?.core_doors_ok()

/datum/amas_brain
	/// The target, by ref, that our own ID found no route to, so the walk there may count on the core opening doors
	var/core_doors_target

/// Whether the walk we are planning may count on the core opening doors for us
/datum/amas_brain/proc/core_doors_ok()
	return !isnull(path_for) && core_doors_target == REF(path_for)

/// Whether the core would open this airlock for a unit on its way somewhere: powered, AI control intact, and an access it opens freely
/proc/amas_core_would_open(obj/machinery/door/airlock/door, mob/living/worker)
	if(!ishuman(worker) || !door.hasPower() || door.aiControlDisabled != AI_WIRE_NORMAL || door.isElectrified())
		return FALSE
	if(!SSamas.core_online() || SSamas.player_ai_on_duty() || SSamas.stars_on(worker) > 0)
		return FALSE
	return door.amas_route_access_ok(worker)

/**
 * A cycling airlock, like the ones at the mining dock, sits bolted until someone walks up to it and its pump cycles
 * the air. To a person it is a door: they walk up, wait for the cycle and go through. The pathfinder sees a bolted
 * door and gives up, so units planned no route on or off a docked shuttle. For an AMAS unit with access, such an
 * airlock counts as a way through. Walking into it starts the cycle, the way it does for anyone.
 * A door bolted by hand, welded, sealed or without power is still no way through.
 */
/obj/machinery/door/airlock/proc/amas_cycles_for(datum/can_pass_info/pass_info)
	if(!locked || welded || seal || isnull(cycle_pump) || !hasPower() || pass_info.no_id)
		return FALSE
	if(!cycle_pump.cycling_set_up || !cycle_pump.is_operational)
		return FALSE
	var/mob/living/walker = pass_info.requester_ref?.resolve()
	if(!isliving(walker) || isnull(SSamas.brain_of(walker)))
		return FALSE
	return check_access_list(pass_info.access)

/**
 * Getting past each other.
 *
 * The pathfinder ignores mobs. Units never trade places on a bump, because two robots teleporting through each other
 * all day looks broken. When a unit walks into another one, one of them steps aside: the one in the way moves off our
 * route if it can, otherwise we step off theirs and wait a moment while they pass. A unit standing still at work gets
 * walked around first. Only in a one tile wide spot with no room for either does a unit squeeze past.
 * Anyone else in the way, or a body, gets walked around: the unit plans a route that skips that tile. Only when there
 * is no other way does a crewmember get a polite word and a moment to move. Nothing there means the route itself is
 * bad, so the unit drops the path and plans a new one, and counts it as a failed try at that target.
 */
/datum/amas_brain
	/// The turf we were on when we last checked for being stuck
	var/turf/stuck_turf
	/// When we got to that turf
	var/stuck_since = 0
	/// How many times in a row we found ourselves stuck on the same turf
	var/stuck_count = 0
	/// When we may next ask a crewmember to let us past
	var/next_excuse_me_at = 0
	/// A tile someone is standing on, that our route goes around for a while
	var/turf/avoid_turf
	/// When we stop going around it
	var/avoid_until = 0
	/// A tile we found no way around, so whoever stands there gets asked to move instead
	var/turf/no_detour_turf
	/// We stepped aside for another unit, and stand still until then so it can pass
	var/hold_until = 0
	/// When we may next react to walking into another unit
	var/next_bump_react_at = 0
	/// How many times we squeezed past another unit, for the snapshot and telemetry
	var/squeezes = 0
	/// How many times we made way for each other without squeezing
	var/sidesteps = 0

/datum/amas_brain
	/// The last unit we went round, when, and how many times in a row
	var/datum/weakref/went_around_ref
	var/went_around_at = 0
	var/went_around_count = 0

/// Called every tick we are walking somewhere. Returns TRUE if it did something about being stuck.
/datum/amas_brain/proc/check_stuck(atom/target)
	var/turf/here = get_turf(body)
	// Stop the movement loop at the first restricted crossing instead of bumping
	// the door for three seconds before asking the core. Only use a confirmed step.
	if(ishuman(body) && length(move_loop?.movement_path) && world.time >= door_retry_at)
		var/turf/crossing = next_step_towards(target)
		if(crossing && get_dist(here, crossing) == 1)
			for(var/obj/machinery/door/airlock/gate in crossing)
				if(gate.density && !gate.operating && !gate.allowed(body) && !gate.unrestricted_side(body) && request_route_door(target, crossing))
					return TRUE
	if(here != stuck_turf)
		stuck_turf = here
		stuck_since = world.time
		stuck_count = 0
		no_detour_turf = null
		return FALSE
	if(world.time - stuck_since < AMAS_STUCK_TIME || body.pulledby || body.buckled)
		return FALSE
	stuck_since = world.time
	stuck_count++
	var/turf/next = next_step_towards(target)
	if(isnull(next))
		return FALSE
	if(istype(src, /datum/amas_brain/mining) && iscyborg(body))
		for(var/obj/machinery/door/airlock/door in next)
			if(door.amas_miner_open(body))
				return TRUE
	if(request_route_door(target, next))
		return TRUE
	var/mob/living/blocker = locate(/mob/living) in next
	if(blocker && blocker != body)
		return get_past(blocker, next)
	// Nothing in the way, so the route is wrong: plan another, and count it against the target
	if(stuck_count >= 2)
		stop_moving()
		give_up(target)
		return TRUE
	return FALSE

/// The next turf on our route, or the turf towards the target if we have no route yet
/datum/amas_brain/proc/next_step_towards(atom/target)
	var/turf/here = get_turf(body)
	for(var/turf/step as anything in move_loop?.movement_path)
		if(step != here)
			return step
	if(isnull(target) || get_turf(target) == here)
		return null
	return get_step_towards(body, target)

/// Gets past someone standing in our way. Returns TRUE if we moved or asked.
/datum/amas_brain/proc/get_past(mob/living/blocker, turf/next)
	var/turf/here = get_turf(body)
	if(!here.Adjacent(next))
		return FALSE
	var/datum/amas_brain/other = SSamas.brain_of(blocker)
	if(other && !blocker.buckled && !blocker.has_buckled_mobs() && !blocker.pulledby && blocker.stat != DEAD)
		// Going round the same unit again and again means there is no real way round: ask it to move. Round 70: an
		// officer dragging Aeri to perma went round an idle officer in the security office doorway for two minutes.
		var/datum/weakref/blocker_ref = WEAKREF(blocker)
		if(went_around_ref == blocker_ref && world.time - went_around_at < AMAS_GO_AROUND_MEMORY)
			went_around_count++
		else
			went_around_ref = blocker_ref
			went_around_count = 1
		went_around_at = world.time
		// An idle unit, or one we keep meeting, steps aside. A unit busy in one spot gets walked around, as a crewman would be.
		// A paused unit (held by an admin or a test) cannot answer, so it always gets walked around.
		var/idle = !other.paused && (isnull(other.current_task) || istype(other.current_task, /datum/amas_task/patrol) || other.dozing || other.standing_by())
		if(!idle && went_around_count <= AMAS_GO_AROUND_LIMIT && isnull(other.move_loop) && next != no_detour_turf && (avoid_turf != next || world.time >= avoid_until))
			avoid_turf = next
			avoid_until = world.time + AMAS_AVOID_TIME
			stop_moving()
			log_activity("Going around [blocker].")
			return TRUE
		return make_way_with(other, blocker, next)
	// Find a way around them first, the way anyone would before asking
	if(next != no_detour_turf && (avoid_turf != next || world.time >= avoid_until))
		avoid_turf = next
		avoid_until = world.time + AMAS_AVOID_TIME
		stop_moving()
		log_activity("Going around [blocker].")
		return TRUE
	// After trying a detour, guide a loose pet one step aside without moving players or riders.
	if(istype(blocker, /mob/living/basic/pet) && !blocker.client && !blocker.mind && !blocker.pulledby && !blocker.buckled && !blocker.has_buckled_mobs() && blocker.stat == STABLE && !blocker.anchored)
		for(var/direction in GLOB.cardinals)
			var/turf/open/aside = get_step(next, direction)
			if(!istype(aside) || aside == here || aside == step_after(next) || get_area(aside) != get_area(next) || isspaceturf(aside) || aside.is_blocked_turf(exclude_mobs = FALSE))
				continue
			if((locate(/obj/effect/hotspot) in aside) || (locate(/obj/machinery/door) in aside) || !amas_turf_is_safe(aside, blocker) || !amas_spot_holds_air(aside))
				continue
			if(blocker.Move(aside, direction))
				log_activity("Guided [blocker] out of the way.")
				return TRUE
	if(blocker.stat != STABLE || world.time < next_excuse_me_at)
		return FALSE
	next_excuse_me_at = world.time + 8 SECONDS
	body.face_atom(blocker)
	body.say(amas_line("excuse_me"), forced = "AMAS stuck")
	return TRUE

/**
 * Two units in each other's way. The one in the way steps off our route, or we step off theirs and wait for them.
 * Only when neither has room do they squeeze past each other.
 */
/datum/amas_brain/proc/make_way_with(datum/amas_brain/other, mob/living/blocker, turf/next)
	var/turf/here = get_turf(body)
	var/turf/beyond = step_after(next)
	// They move off our route
	if(other.step_aside(list(here, next, beyond)))
		other.hold_until = world.time + 1 SECONDS
		other.sidesteps++
		log_activity("[blocker] stepped aside for us.")
		body.Move(next, get_dir(here, next))
		return TRUE
	// We move off theirs and let them by. Someone standing still is going nowhere, so waiting for them only loops.
	var/turf/their_next = other.move_loop ? other.next_step_towards(other.move_loop.target) : null
	if(their_next && step_aside(list(here, next, their_next, other.step_after(their_next))))
		hold_until = world.time + 1.5 SECONDS
		sidesteps++
		log_activity("Stepped aside for [blocker].")
		return TRUE
	// One tile wide with no room for either: squeeze past. Whatever either was pulling comes along.
	if(!amas_turf_is_safe(here, blocker) || !amas_turf_is_safe(next, body))
		return FALSE
	var/atom/movable/our_load = body.pulling
	var/atom/movable/their_load = blocker.pulling
	blocker.forceMove(here)
	body.forceMove(next)
	if(our_load)
		body.start_pulling(our_load)
	if(their_load)
		blocker.start_pulling(their_load)
	squeezes++
	log_activity("No room to pass [blocker]. Squeezed past.")
	return TRUE

/// The turf after the given one on our route, or null
/datum/amas_brain/proc/step_after(turf/step)
	if(isnull(step) || isnull(move_loop))
		return null
	var/list/path = move_loop.movement_path
	if(!length(path))
		return null
	var/index = path.Find(step)
	if(!index || index >= length(path))
		return null
	return path[index + 1]

/**
 * Steps onto a free floor tile next to us that is not in the list, sideways first. Returns TRUE if we moved.
 * Never into space, a doorway, a hazard or onto someone else.
 */
/datum/amas_brain/proc/step_aside(list/keep_clear)
	if(body.buckled || body.pulledby || body.stat != STABLE || body.has_buckled_mobs())
		return FALSE
	var/turf/here = get_turf(body)
	var/list/dirs = list()
	var/facing = body.dir
	dirs += turn(facing, 90)
	dirs += turn(facing, -90)
	dirs += turn(facing, 180)
	dirs += facing
	for(var/dir in dirs)
		var/turf/spot = get_step(here, dir)
		if(isnull(spot) || (spot in keep_clear) || spot.density || isspaceturf(spot) || isopenspaceturf(spot) || isgroundlessturf(spot))
			continue
		if(locate(/mob/living) in spot)
			continue
		if(locate(/obj/machinery/door) in spot)
			continue
		if(!amas_turf_is_safe(spot, body))
			continue
		stop_moving()
		if(body.Move(spot, dir) && get_turf(body) == spot)
			return TRUE
	return FALSE

/// Walked into another unit: deal with it now, rather than after standing there for the stuck time
/datum/amas_brain/proc/bumped_unit(mob/living/other_body)
	if(world.time < next_bump_react_at || isnull(move_loop) || world.time < hold_until)
		return
	next_bump_react_at = world.time + 1 SECONDS
	INVOKE_ASYNC(src, PROC_REF(get_past), other_body, get_turf(other_body))

/// Units never swap or shove each other on a bump. The one walking deals with it in get_past.
/mob/living/MobBump(mob/bumped)
	if(isliving(bumped) && SSamas?.brain_of(src) && SSamas.brain_of(bumped))
		var/datum/amas_brain/brain = SSamas.brain_of(src)
		brain.bumped_unit(bumped)
		return TRUE
	// Nor do they shove a person busy at something, like surgery. Snapshot 189: "I would STRONGLY prefer it if the bots
	// were smart enough not to bump me around while I was trying to do surgery." They go round, or ask.
	if(isliving(bumped) && amas_busy_person(bumped) && SSamas?.brain_of(src))
		var/datum/amas_brain/brain = SSamas.brain_of(src)
		if(world.time >= brain.next_bump_react_at && brain.move_loop)
			brain.next_bump_react_at = world.time + 1 SECONDS
			INVOKE_ASYNC(brain, TYPE_PROC_REF(/datum/amas_brain, get_past), bumped, get_turf(bumped))
		return TRUE
	return ..()

/// Whether someone is in the middle of something a shove would spoil: a timed action, or tending a patient on a table or bed
/proc/amas_busy_person(mob/living/person)
	if(LAZYLEN(person.do_afters) || person.pulling)
		return TRUE
	for(var/turf/beside as anything in RANGE_TURFS(1, person))
		var/obj/structure/table/optable/table = locate() in beside
		if(table && (locate(/mob/living) in beside))
			return TRUE
	return FALSE

/mob/living/can_mobswap_with(mob/other)
	if(SSamas?.brain_of(src) && SSamas.brain_of(other))
		return FALSE
	if(isliving(other) && amas_busy_person(other) && SSamas?.brain_of(src))
		return FALSE
	return ..()

/// The tile our route steers around right now, or null
/datum/amas_brain/proc/current_avoid_turf()
	if(avoid_turf && world.time < avoid_until)
		return avoid_turf
	avoid_turf = null
	return null

/**
 * A route that steers around someone found no way through. Forget the detour and take the usual route,
 * so the next time we are stuck behind them we ask them to move.
 */
/datum/amas_brain/proc/detour_failed()
	if(isnull(current_avoid_turf()))
		return FALSE
	var/obj/machinery/door/gate = denied_gate?.resolve()
	if(gate?.density && world.time < door_retry_at && get_turf(gate) == avoid_turf)
		hold_until = max(hold_until, door_retry_at)
	no_detour_turf = avoid_turf
	avoid_turf = null
	stop_moving()
	return TRUE

/**
 * Adrift: floating in open space with nothing to hold on to and nothing to push off. No route reaches anywhere from
 * there, so the unit stops trying jobs, calls engineering for a pickup once, and notes it in the log so we learn how it
 * got out there. A unit with thrusters, or with lattice or a wall in reach, is not adrift.
 */
/datum/amas_brain
	/// When we found ourselves adrift, or 0
	var/adrift_since = 0
	/// Whether we already called for a pickup this time
	var/adrift_called = FALSE

/// Returns TRUE while we are adrift, so no job is tried
/datum/amas_brain/proc/check_adrift()
	var/turf/here = get_turf(body)
	if(isnull(here) || !isspaceturf(here) || (locate(/obj/structure/lattice) in here) || body.buckled || body.pulledby || body.Process_Spacemove(NONE))
		adrift_since = 0
		adrift_called = FALSE
		return FALSE
	if(!adrift_since)
		adrift_since = world.time
		return FALSE
	if(world.time - adrift_since < AMAS_STUCK_TIME * 3)
		return FALSE
	stop_moving()
	if(!adrift_called)
		adrift_called = TRUE
		log_activity("Adrift in open space at [amas_note_where(body)]. Calling for a pickup.")
		amas_note("ADRIFT [amas_note_who(body)] at [amas_note_where(body)], last job: [current_task ? current_task.describe() : "none"]")
		set_doing("Adrift in space, waiting for a pickup")
		call_for_pickup(here)
	return TRUE

/// Who we ask to come and get us out of space. The crew asks Engineering.
/datum/amas_brain/proc/call_for_pickup(turf/here)
	SSamas.dispatch_radio(body, "[body.name] adrift in space near [amas_spoken_place(here)], requesting a pickup.", RADIO_CHANNEL_ENGINEERING)

/**
 * Path timing, to see where AMAS units stand still. A unit with no route yet waits on the station's shared pathfinder
 * queue, and with many units moving at once those waits add up. Shown in the control panel and the telemetry snapshot.
 */
/datum/amas_brain
	/// world.time we last asked the pathfinder for a route
	var/path_asked_at = 0

/datum/amas_brain/proc/on_repath(datum/source)
	SIGNAL_HANDLER
	path_asked_at = world.time
	SSamas.path_repaths++

/// Whether the body is standing still, waiting for a route
/datum/amas_brain/proc/waiting_on_path()
	return move_loop && move_loop.is_pathing && !length(move_loop.movement_path)

/datum/controller/subsystem/amas
	/// Routes asked for since the last count
	var/path_requests = 0
	/// Routes asked for again on the way, since the last count
	var/path_repaths = 0
	/// Total time spent waiting on routes since the last count, in deciseconds
	var/path_wait_total = 0
	/// Longest wait on a route since the last count, in deciseconds
	var/path_wait_longest = 0
	/// Times a unit was seen standing still for a route, and times one was seen walking, since the last count
	var/path_stalled_seen = 0
	var/path_walking_seen = 0
	/// Route searches we dropped because the unit no longer wanted them
	var/path_cancelled = 0
	/// The last full count, as text for the panel
	var/path_report = "No routes yet."

/datum/controller/subsystem/amas/proc/note_path_wait(wait)
	path_requests++
	path_wait_total += wait
	path_wait_longest = max(path_wait_longest, wait)

/// Sums up the path timing since the last count and starts a new one
/datum/controller/subsystem/amas/proc/count_path_stats()
	var/seen = path_stalled_seen + path_walking_seen
	var/average = path_requests ? path_wait_total / path_requests : 0
	path_report = "Routes: [path_requests] planned, [path_repaths] replanned on the way. Wait for a route: [round(average / 10, 0.01)]s on average, [round(path_wait_longest / 10, 0.01)]s at worst. Time walking units spent standing still for a route: [seen ? round(path_stalled_seen / seen * 100) : 0]%. Pathfinder queue: [length(SSpathfinder.active_pathing)]. Dropped searches nobody needed: [path_cancelled]."
	path_requests = 0
	path_repaths = 0
	path_wait_total = 0
	path_wait_longest = 0
	path_stalled_seen = 0
	path_walking_seen = 0
	path_cancelled = 0

/**
 * Drops route searches nobody is waiting for any more. A move loop shares its callback list with its pending search,
 * and deleting the loop only empties that list, so the search would keep eating pathfinder time for nothing.
 */
/proc/amas_cancel_pathfinds(list/callbacks)
	if(isnull(callbacks))
		return
	for(var/datum/pathfind/search as anything in SSpathfinder.active_pathing)
		if(search.on_finish == callbacks)
			SSamas.path_cancelled++
			qdel(search)

/**
 * Finding the way back in. The station's route finder never plans over open space, so a unit left out on a catwalk
 * platform, as after a job outside or a drift, can see no route anywhere and would stand there for good. It climbs
 * back along the catwalks to the nearest station floor instead, hand over hand, the way a person would.
 */
/datum/amas_brain
	/// The tiles still to climb on the way back inside, in order
	var/list/turf/way_in

/// Plans the climb back inside when we stand outside the station and a route failed. Returns TRUE if there is one.
/datum/amas_brain/proc/plan_way_in()
	var/turf/here = get_turf(body)
	if(isnull(here) || length(way_in))
		return FALSE
	// Out in space, or in a hut like Delta's Space Observatory that only a catwalk joins to the station
	var/area/place = get_area(here)
	if(!istype(place, /area/space) && !(istype(place, /area/station) && !amas_station_mainland(here)))
		return FALSE
	var/list/turf/found = amas_eva_way_in(here, unbolt = issilicon(body))
	if(!length(found))
		return FALSE
	way_in = found
	set_doing("Climbing back inside along the catwalks")
	log_activity("Outside the station at [amas_note_where(body)] with no route; climbing back in along the catwalks.")
	return TRUE

/// One step of the climb back inside. Returns TRUE while climbing, so no job is tried.
/datum/amas_brain/proc/climb_in()
	if(!length(way_in))
		return FALSE
	var/turf/next = way_in[1]
	if(get_turf(body) == next)
		way_in.Cut(1, 2)
		return TRUE
	if(get_dist(body, next) > 1)
		way_in = null
		return FALSE
	stop_moving()
	for(var/obj/machinery/door/door in next)
		if(!door.density)
			continue
		var/obj/machinery/door/airlock/airlock = door
		if(istype(airlock) && airlock.locked && issilicon(body) && amas_can_unbolt(airlock))
			airlock.unbolt()
		else if(door.allowed(body) && !door.welded && !door.locked && !door.operating)
			door.bumpopen(body)
		else
			way_in = null
		return TRUE
	// Over a railing if need be: anyone can climb one
	if(!body.Move(next, get_dir(body, next)) && get_turf(body) != next)
		body.forceMove(next)
	amas_hold_on(body)
	way_in.Cut(1, 2)
	return TRUE

/// Stops a drift once the body has something to hold, as a person grabs the catwalk they land on
/proc/amas_hold_on(mob/living/body)
	var/turf/here = get_turf(body)
	if(isnull(body.drift_handler) || isnull(here))
		return
	if(!isspaceturf(here) || (locate(/obj/structure/lattice) in here))
		QDEL_NULL(body.drift_handler)

/// The tiles to climb from a spot outside to the nearest station floor, over catwalks, lattice and open doors, or null
/proc/amas_eva_way_in(turf/from, max_length = AMAS_WAY_IN_MAX, unbolt = FALSE)
	var/list/came_from = list()
	var/list/depth = list()
	came_from[from] = from
	depth[from] = 0
	var/list/queue = list(from)
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || came_from[next] || !amas_eva_walkable(next, unbolt = unbolt, from = current))
				continue
			came_from[next] = current
			depth[next] = depth[current] + 1
			if(!isspaceturf(next) && isnull(locate(/obj/machinery/door) in next) && amas_station_mainland(next))
				var/list/path = list()
				var/turf/step_back = next
				while(step_back != from)
					path.Insert(1, step_back)
					step_back = came_from[step_back]
				return path
			if(depth[next] < max_length)
				queue += next
	return null

/// Whether a station floor tile joins up with the rest of the station without crossing space, by tile
/datum/amas_globals/var/list/mainland_tiles = list()
/// When the tiles above were last forgotten, since walls and floors change during a round
/datum/amas_globals/var/mainland_since = 0

/**
 * Whether a station floor tile is part of the station proper: it reaches at least AMAS_MAINLAND_SIZE floor tiles
 * through rooms and doors without crossing space. A hut out on a catwalk, like Delta's Space Observatory, is station
 * ground but no way back inside, since the station's route finder can go nowhere from it. So is a nook walled in by
 * a machine. Remembered per tile for a few minutes.
 */
/proc/amas_station_mainland(turf/spot)
	if(!istype(get_area(spot), /area/station) || isspaceturf(spot) || !isopenturf(spot))
		return FALSE
	if(world.time - GLOB.amas.mainland_since > 5 MINUTES)
		GLOB.amas.mainland_tiles.Cut()
		GLOB.amas.mainland_since = world.time
	var/known = GLOB.amas.mainland_tiles[spot]
	if(!isnull(known))
		return known
	var/list/seen = list()
	seen[spot] = TRUE
	var/list/queue = list(spot)
	var/index = 1
	var/mainland = FALSE
	while(index <= length(queue) && !mainland)
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || seen[next])
				continue
			seen[next] = TRUE
			if(!amas_mainland_floor(next))
				continue
			queue += next
			if(length(queue) >= AMAS_MAINLAND_SIZE)
				mainland = TRUE
				break
	// Everything the search went through is on the same side of space as where it started
	for(var/turf/reached as anything in queue)
		GLOB.amas.mainland_tiles[reached] = mainland
	return mainland

/// Whether a person could get across a tile inside the station: open floor, not space, nothing fixed and solid on it but doors, railings and what can be climbed over
/proc/amas_mainland_floor(turf/spot)
	if(!isopenturf(spot) || isspaceturf(spot) || spot.density)
		return FALSE
	for(var/atom/movable/thing as anything in spot)
		if(!thing.density || !thing.anchored || ismob(thing) || (thing.flags_1 & ON_BORDER_1) || istype(thing, /obj/machinery/door) || HAS_TRAIT(thing, TRAIT_CLIMBABLE))
			continue
		return FALSE
	return TRUE

// The pathfinder treats lava as floor, so its shortest route on lavaland often ran straight through a lava river.
// AMAS threw that route away and gave up on the target, though a walk around the river would have got there.
// Miners stranded themselves this way out in the wastes. Lava now asks whether the walker is an AMAS body that would
// get hurt, so the pathfinder routes AMAS around it and leaves everyone else's pathing as it was.
// Chasms need nothing: they are dense to the pathfinder already.
/turf/open/lava
	pathing_pass_method = TURF_PATHING_PASS_PROC

/turf/open/lava/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	return amas_path_can_cross(src, pass_info) && ..()

/// Whether a path may cross this turf: FALSE only when an AMAS body would come to harm on it
/proc/amas_path_can_cross(turf/crossed, datum/can_pass_info/pass_info)
	var/mob/living/walker = pass_info.requester_ref?.resolve()
	if(!isliving(walker) || !(SSamas.units[walker] || SSamas.automatons[walker]))
		return TRUE
	return amas_turf_is_safe(crossed, walker)

/**
 * The closest tile by route that a check accepts, searching outward from where we stand for at most max_steps steps.
 * It walks by the same rules as the route finder: our access, doors that cycle for us, live beams and lava we keep out
 * of. So a tile it finds is one we can really walk to, not one that only looks close. Null if none is in reach.
 * The check is a callback that takes the turf and returns TRUE to accept it.
 */
/datum/amas_brain/proc/nearest_by_route(max_steps, datum/callback/accept)
	var/turf/from = get_turf(body)
	if(isnull(from))
		return null
	var/datum/can_pass_info/pass_info = new(body, get_path_access())
	var/list/depth = list()
	depth[from] = 0
	var/list/queue = list(from)
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		if(current != from && accept.Invoke(current))
			return current
		var/steps = depth[current]
		if(steps >= max_steps)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(isnull(next) || !isnull(depth[next]) || next.density || !amas_turf_is_safe(next, body) || current.LinkBlockedWithAccess(next, pass_info))
				continue
			depth[next] = steps + 1
			queue += next
	return null

/datum/amas_brain
	/// For machines we may walk up to: REF to list(whether some side of it opens onto the rest of the station for us, when to look again)
	var/list/open_side_cache = list()

/**
 * Whether a machine has a side we could stand on that is not shut in: from some open tile beside it, with our own
 * access, we can walk to a good number of tiles. A console behind a counter or in a sealed nook has only a few.
 * Kept for a few minutes, since rooms rarely change.
 */
/datum/amas_brain/proc/can_work_from_open_side(atom/machine)
	var/list/cached = open_side_cache[REF(machine)]
	if(cached && world.time < cached[2])
		return cached[1]
	var/datum/can_pass_info/pass_info = new(body, get_path_access())
	var/result = FALSE
	var/turf/machine_turf = get_turf(machine)
	for(var/turf/side in get_adjacent_open_turfs(machine))
		if(side.density || side.is_blocked_turf(exclude_mobs = TRUE))
			continue
		// Only a side we can step to from the machine's own tile counts: no reaching over a corner of a counter
		if(side.x != machine_turf.x && side.y != machine_turf.y)
			continue
		var/list/seen = list()
		seen[side] = TRUE
		var/list/queue = list(side)
		var/index = 1
		while(index <= length(queue) && length(seen) < AMAS_OPEN_SIDE_TILES)
			var/turf/current = queue[index++]
			for(var/direction in GLOB.cardinals)
				var/turf/next = get_step(current, direction)
				if(isnull(next) || seen[next] || next == machine_turf || next.density || current.LinkBlockedWithAccess(next, pass_info))
					continue
				seen[next] = TRUE
				queue += next
		if(length(seen) >= AMAS_OPEN_SIDE_TILES)
			result = TRUE
			break
	open_side_cache[REF(machine)] = list(result, world.time + AMAS_OPEN_SIDE_RECHECK)
	return result

/// Vines are non-dense. Make the pathfinder consult them even when they are young.
/obj/structure/spacevine
	can_astar_pass = CANASTARPASS_ALWAYS_PROC

/obj/structure/spacevine/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	var/mob/living/worker = amas_route_worker(pass_info)
	if(!worker)
		return ..()
	// Someone out cutting vines with a blade or a welder plans through vines it can cut, and cuts them as it reaches them.
	// Soak with a fixed outbreak: the vines closed the hallway, every route to the far edge went round through the
	// kitchen, and units were shut in there over and over while the patch grew from 21 vines to 165.
	var/datum/amas_brain/brain = SSamas.brain_of(worker)
	var/datum/amas_task/cut_vines/cutting = brain?.current_task
	return istype(cutting) && cutting.can_cut_through(src) && ..()

/// Guard against a new vine growing across a path between planning and movement. A unit out cutting vines cuts that one.
/datum/amas_brain/proc/avoid_live_vines(mob/living/worker, atom/destination)
	SIGNAL_HANDLER
	if(!SSamas.active_vines || worker.client || worker.pulledby || !isturf(destination))
		return
	var/obj/structure/spacevine/vine = locate() in destination
	if(!vine)
		return
	var/datum/amas_task/cut_vines/cutting = current_task
	if(istype(cutting) && cutting.target != vine && cutting.can_cut_through(vine))
		cutting.cut_into(vine)
	return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/// Only autonomous crew use the additional route permissions.
/proc/amas_route_worker(datum/can_pass_info/info)
	var/mob/living/worker = info.requester_ref?.resolve()
	if(isliving(worker) && !worker.client && SSamas.brain_of(worker))
		return worker

/datum/amas_brain
	/// Keep a short watch on a blocked crossing, including doors opened by players.
	var/datum/weakref/waiting_door
	var/datum/weakref/waiting_target
	var/door_retry_at = 0
	/// If a detour fails, wait for the denied crossing instead of immediately walking into it again.
	var/datum/weakref/denied_gate

/datum/amas_brain/proc/request_route_door(atom/goal, turf/next)
	if(!ishuman(body) || body.client || world.time < door_retry_at || !isturf(body.loc) || !goal || goal.z != body.z)
		return FALSE
	var/turf/here = body.loc
	var/best_distance = abs(here.x - goal.x) + abs(here.y - goal.y)
	var/obj/machinery/door/best
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(here, direction)
		if(!step || (next && next != step) || (!next && abs(step.x - goal.x) + abs(step.y - goal.y) >= best_distance))
			continue
		var/list/edge = amas_edge(here, step, direction)
		if(!islist(edge))
			continue
		for(var/obj/machinery/door/door as anything in edge)
			if(!door.density || door.operating || door.welded || !door.hasPower() || istype(door, /obj/machinery/door/window/brigdoor))
				continue
			if(!istype(door, /obj/machinery/door/window) && !istype(door, /obj/machinery/door/airlock))
				continue
			best = door
			best_distance = abs(step.x - goal.x) + abs(step.y - goal.y)
	if(!best)
		return FALSE
	var/obj/machinery/door/airlock/airlock = best
	if(istype(airlock) && (airlock.locked || airlock.seal || airlock.isElectrified()))
		return FALSE
	door_retry_at = world.time + 10 SECONDS
	if(best.allowed(body) || best.unrestricted_side(body))
		INVOKE_ASYNC(best, TYPE_PROC_REF(/atom, Bumped), body)
	else if(!best.amas_route_assistance(body) || !SSamas.let_out(src, list(best), route_request = TRUE))
		if(routine_route() || istype(current_task, /datum/amas_task/draw_armory_gun))
			give_up(goal, hopeless = TRUE)
			return TRUE
		if(next)
			stop_moving()
			avoid_turf = next
			denied_gate = WEAKREF(best)
			avoid_until = door_retry_at
			return TRUE
		return FALSE
	denied_gate = null
	waiting_door = WEAKREF(best)
	waiting_target = WEAKREF(goal)
	stop_moving()
	hold_until = world.time + 3 SECONDS
	return TRUE

/datum/amas_brain/proc/routine_route()
	return current_task && !current_task.ordered && !current_task.head_order && (istype(current_task, /datum/amas_task/patrol) || istype(current_task, /datum/amas_task/scan_machine) || istype(current_task, /datum/amas_task/upgrade_machine))

/datum/amas_brain/proc/check_route_door()
	var/obj/machinery/door/door = waiting_door?.resolve()
	var/atom/goal = waiting_target?.resolve()
	if(door?.density && goal && world.time > door_retry_at && current_task?.target == goal && (routine_route() || istype(current_task, /datum/amas_task/draw_armory_gun)))
		give_up(goal, hopeless = TRUE)
	if(door && goal && world.time <= door_retry_at && get_dist(body, door) <= 1 && body.z == door.z)
		if(door.density)
			return
		unreachable -= REF(goal)
		skip_until -= REF(goal)
		unreachable_areas -= get_area(goal)
		shut_room_entrances -= get_area(goal)
		shut_room_recheck_at -= get_area(goal)
		stranded_until = 0
		give_ups_in_a_row = 0
		hold_until = 0
		// Into the doorway at once, where it cannot shut on us, then plan the rest of the way from there
		if(get_dist(body, door) == 1 && isturf(body.loc) && !body.buckled && !body.pulledby)
			stop_moving()
			step_towards(body, door)
		wake_up()
	waiting_door = null
	waiting_target = null

/// A shortcut request must respect access restrictions even when the worker is not trapped.
/obj/machinery/door/proc/amas_route_assistance(mob/living/worker)
	if(!worker || worker.client || worker.z != z || get_dist(worker, src) > 1)
		return FALSE
	return amas_route_access_ok(worker)

/// Whether the core opens this door for a unit without the access: a low-stakes access, or a paramedic fetching a body
/obj/machinery/door/proc/amas_route_access_ok(mob/living/worker)
	if(amas_door_guards_room(src) || istype(src, /obj/machinery/door/window/brigdoor))
		return FALSE
	// Optional jobs plan routes with their own access. Trapped crew can still request an exit.
	var/datum/amas_brain/asking = SSamas.brain_of(worker)
	if(asking?.routine_route() || istype(asking?.current_task, /datum/amas_task/patrol))
		return FALSE
	// A paramedic fetching a body gets into security and other departments, as the AI would open for one (round 70:
	// crit officers lay in the brig and nobody came). Cells, the prison and the rooms the core guards stay shut.
	if(istype(asking?.current_task, /datum/amas_task/recover_body) && !istype(get_area(src), /area/station/security/prison))
		return TRUE
	for(var/access in req_access)
		if(!amas_door_access_lenient(access))
			return FALSE
	for(var/access in req_one_access)
		if(!amas_door_access_lenient(access))
			return FALSE
	return TRUE

/// A windoor occupies an edge. The caller knows whether we are leaving or entering its tile.
/obj/machinery/door/window/proc/amas_free_exit(datum/can_pass_info/info, from_side)
	return (unres_sides & from_side) && !delayed_unres_open && hasPower() && !welded && amas_route_worker(info)
