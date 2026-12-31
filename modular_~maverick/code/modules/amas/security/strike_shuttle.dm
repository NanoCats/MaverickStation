/**
 * Strike shuttles: how outside AMAS teams reach the station and leave it.
 *
 * A MaxTac squad or a reinforcement team flies in on its own shuttle, a fresh copy of the CentCom ferry built from
 * the ferry's template, not the real ferry. It docks where the ferry docks, the team deploys, and when the job is done
 * they walk back aboard. Once everyone is aboard, or stragglers have had long enough, it flies off and is gone.
 * Nobody else rides it: before it leaves, the crew aboard grab anyone who boarded and drag them back onto the dock.
 * "Authorized personnel only!" While the team is out on the job and the shuttle sits empty, nobody minds who walks
 * around in it. It does not fly off with someone aboard who is not one of ours.
 *
 * When the ferry's dock is taken (the real ferry is there) or the station has none, teams pod into arrivals instead.
 */

/// The ferry templates to try, best first. The first one that fits the station's ferry dock is kept for the round.
#define AMAS_STRIKE_SHUTTLE_TEMPLATES list("ferry_skyrat", "ferry_base", "ferry_fancy", "ferry_nebula", "ferry_kilo", "ferry_northstar")

/datum/controller/subsystem/amas
	/// The strike shuttle on its way in, at the station, or on its way out
	var/datum/amas_strike_shuttle/strike_shuttle
	/// The ferry template that fits this station's ferry dock, once found. FALSE when none fits.
	var/strike_shuttle_template_id
	/// Set while a strike shuttle is being built, so a second team waits for it
	var/strike_shuttle_loading = FALSE
	/// Teams waiting on the shuttle being built: lists of the drop_team arguments
	var/list/strike_shuttle_queue = list()

/datum/amas_brain
	/// The strike shuttle that brought us, while we ride it in or out
	var/datum/amas_strike_shuttle/riding_shuttle
	/// Someone not of ours we are dragging off the strike shuttle
	var/datum/weakref/evicting

/// The holding spot a strike shuttle starts and ends at, off in a reserved patch of space
/obj/docking_port/stationary/amas_strike_bay
	name = "AMAS strike bay"
	shuttle_id = "amas_strike_bay"
	hidden = TRUE

/datum/amas_strike_shuttle
	/// The shuttle itself
	var/obj/docking_port/mobile/shuttle
	/// Where it waits off the station
	var/obj/docking_port/stationary/amas_strike_bay/bay
	/// The station dock it flies to
	var/obj/docking_port/stationary/dock
	/// The space it was built in
	var/datum/turf_reservation/reservation
	/// AMAS_STRIKE_INBOUND, AMAS_STRIKE_DOCKED or AMAS_STRIKE_OUTBOUND
	var/state = AMAS_STRIKE_INBOUND
	/// Everyone who flew in on it, as weakrefs to their bodies
	var/list/datum/weakref/crew = list()
	/// When it set off for the station, to give up on a flight that never lands
	var/launched_at = 0
	/// When everyone fit was recalled, to stop waiting for stragglers
	var/first_back_at
	/// Riders we told to get off, keyed by REF(), with when we may tell them again
	var/list/warned = list()
	/// Teams that boarded on the way in, as lists of the team and what to do once they are on the ground
	var/list/arrivals = list()
	/// The ferry template it was built from
	var/template_id
	/// Every seat aboard, reachable or not
	var/total_seats = 0
	/// Seats the team could walk out from, with their own access, when the first member boarded
	var/usable_seats = 0
	/// Members strapped into a seat
	var/assigned_seats = 0
	/// Members who rode in standing, with the seats taken
	var/standing = 0
	/// Members with no room aboard, who podded in instead
	var/podded = 0
	/// Members who walked off the shuttle after it docked, as weakrefs
	var/list/datum/weakref/disembarked = list()

/datum/amas_strike_shuttle/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	if(SSamas.strike_shuttle == src)
		SSamas.strike_shuttle = null
	for(var/datum/weakref/member_ref as anything in crew)
		var/mob/living/member = member_ref.resolve()
		var/datum/amas_brain/brain = member && SSamas.brain_of(member)
		if(brain?.riding_shuttle == src)
			brain.riding_shuttle = null
	crew.Cut()
	arrivals.Cut()
	if(!QDELETED(shuttle))
		shuttle.jumpToNullSpace()
	shuttle = null
	if(!QDELETED(bay))
		qdel(bay, force = TRUE)
	bay = null
	dock = null
	QDEL_NULL(reservation)
	return ..()

/// Every turf of the shuttle
/datum/amas_strike_shuttle/proc/shuttle_turfs()
	return QDELETED(shuttle) ? list() : shuttle.return_turfs()

/// Whether something stands aboard
/datum/amas_strike_shuttle/proc/is_aboard(atom/thing)
	var/turf/spot = get_turf(thing)
	return spot && (spot in shuttle_turfs())

/**
 * The part of the shuttle someone can walk out of: every tile from which they reach an outer airlock, going through only
 * the doors their own access opens, the way the pathfinder plans their route. A strike team carries the key to its own
 * shuttle (AMAS_STRIKE_SHUTTLE_ACCESS), so a station officer sent as backup can use the CentCom bridge door on this copy of
 * the ferry, and on no other door. With nobody given, the zone is worked out for the key alone.
 */
/datum/amas_strike_shuttle/proc/open_zone(mob/living/passenger)
	var/list/turfs = shuttle_turfs()
	var/list/aboard = list()
	for(var/turf/spot as anything in turfs)
		aboard[spot] = TRUE
	var/datum/can_pass_info/pass_info = new(passenger, passenger ? amas_carried_access(passenger) : list(AMAS_STRIKE_SHUTTLE_ACCESS))
	var/list/zone = list()
	var/list/queue = list()
	for(var/turf/spot as anything in exits())
		zone[spot] = TRUE
		queue += spot
	var/index = 1
	while(index <= length(queue))
		var/turf/spot = queue[index]
		index++
		for(var/dir in GLOB.cardinals)
			var/turf/next = get_step(spot, dir)
			if(isnull(next) || !aboard[next] || zone[next] || next.density)
				continue
			// Walking out goes from next to spot
			if(next.LinkBlockedWithAccess(spot, pass_info))
				continue
			zone[next] = TRUE
			queue += next
	return zone

/// The airlock tiles on the edge of the shuttle, that lead off it
/datum/amas_strike_shuttle/proc/exits()
	var/list/turfs = shuttle_turfs()
	var/list/aboard = list()
	for(var/turf/spot as anything in turfs)
		aboard[spot] = TRUE
	. = list()
	for(var/turf/spot as anything in turfs)
		if(!(locate(/obj/machinery/door/airlock) in spot))
			continue
		for(var/dir in GLOB.cardinals)
			var/turf/outside = get_step(spot, dir)
			if(outside && !aboard[outside] && !isclosedturf(outside))
				. += spot
				break

/// Seats aboard with nobody in them or standing on them, but for the one asking, that the one asking can walk out from
/datum/amas_strike_shuttle/proc/free_seats(mob/living/for_whom)
	var/list/seats = list()
	var/list/zone = open_zone(for_whom)
	for(var/turf/spot as anything in zone)
		var/taken = FALSE
		for(var/mob/living/someone in spot)
			if(someone != for_whom)
				taken = TRUE
				break
		if(taken)
			continue
		for(var/obj/structure/chair/seat in spot)
			if(!length(seat.buckled_mobs))
				seats += seat
	return seats

/// Every seat aboard, reachable or not
/datum/amas_strike_shuttle/proc/count_seats()
	. = 0
	for(var/turf/spot as anything in shuttle_turfs())
		for(var/obj/structure/chair/seat in spot)
			.++

/// Sits a member down and straps them in, the way a team rides in and out (Aeri)
/proc/amas_strap_in(mob/living/member, obj/structure/chair/seat)
	if(QDELETED(seat) || length(seat.buckled_mobs))
		return FALSE
	if(member.loc != seat.loc)
		member.forceMove(seat.loc)
	return seat.buckle_mob(member, force = TRUE, check_loc = FALSE)

/// Free floor aboard for someone to stand on, that they can walk out from. Never a doorway.
/datum/amas_strike_shuttle/proc/free_floors(mob/living/for_whom)
	var/list/floors = list()
	var/list/zone = open_zone(for_whom)
	for(var/turf/open/floor/spot in zone)
		if(locate(/obj/machinery/door) in spot)
			continue
		if(!spot.is_blocked_turf(exclude_mobs = FALSE, source_atom = for_whom))
			floors += spot
	return floors

/// Gives the door keys of this shuttle to whoever rides it: each door with access also opens for AMAS_STRIKE_SHUTTLE_ACCESS.
/// A door that needs several accesses at once keeps them as they are, since an either-or list cannot say that.
/datum/amas_strike_shuttle/proc/key_doors()
	for(var/turf/spot as anything in shuttle_turfs())
		for(var/obj/machinery/door/door in spot)
			if(!door.requires_access())
				continue
			if(length(door.req_access) > 1 || (length(door.req_access) && length(door.req_one_access)))
				log_game("AMAS: the [door.name] on the strike shuttle needs several accesses at once, so the team has no key for it.")
				continue
			var/list/either = (door.req_one_access || list()) + (door.req_access || list())
			either |= AMAS_STRIKE_SHUTTLE_ACCESS
			door.req_access = null
			door.req_one_access = either

/// What the strike shuttle did, for the logs and the tests
/datum/amas_strike_shuttle/proc/report()
	return "[template_id]: [total_seats] seats, [usable_seats] usable, [assigned_seats] assigned, [standing] standing, [podded] podded in, [length(disembarked)] of [length(crew)] walked off"

/**
 * Builds a strike shuttle in a reserved patch of space, ready to fly to the station's ferry dock.
 * Returns null when no ferry template fits the dock, or the dock is taken.
 */
/datum/controller/subsystem/amas/proc/build_strike_shuttle()
	var/obj/docking_port/stationary/dock = SSshuttle.getDock(AMAS_STRIKE_SHUTTLE_DOCK)
	if(isnull(dock) || !is_station_level(dock.z) || dock.get_docked())
		return null
	if(strike_shuttle_template_id == FALSE)
		return null
	var/list/to_try = strike_shuttle_template_id ? list(strike_shuttle_template_id) : AMAS_STRIKE_SHUTTLE_TEMPLATES
	for(var/template_id in to_try)
		var/datum/map_template/shuttle/template = SSmapping.shuttle_templates[template_id]
		if(isnull(template))
			continue
		var/datum/amas_strike_shuttle/run = load_strike_shuttle(template, dock)
		if(run)
			strike_shuttle_template_id = template_id
			return run
	strike_shuttle_template_id = FALSE
	log_game("AMAS: no ferry template fits [AMAS_STRIKE_SHUTTLE_DOCK]. Strike teams will pod in.")
	return null

/// Loads one ferry template and checks it fits the dock. Returns the run, or null after cleaning up.
/datum/controller/subsystem/amas/proc/load_strike_shuttle(datum/map_template/shuttle/template, obj/docking_port/stationary/dock)
	var/datum/turf_reservation/reservation = SSmapping.request_turf_block_reservation(template.width, template.height, 1, reservation_type = /datum/turf_reservation/transit)
	if(isnull(reservation))
		return null
	var/turf/bottom_left = reservation.bottom_left_turfs[1]
	if(!template.load(bottom_left, centered = FALSE, register = TRUE))
		qdel(reservation)
		return null
	var/obj/docking_port/mobile/shuttle
	for(var/turf/spot as anything in template.get_affected_turfs(bottom_left, centered = FALSE))
		shuttle = locate() in spot
		if(shuttle)
			break
	if(isnull(shuttle))
		for(var/turf/spot as anything in template.get_affected_turfs(bottom_left, centered = FALSE))
			spot.empty()
		qdel(reservation)
		return null
	template.post_load(shuttle)
	var/fits = shuttle.canDock(dock)
	if(fits != SHUTTLE_CAN_DOCK)
		log_game("AMAS: the [template.name] does not fit [AMAS_STRIKE_SHUTTLE_DOCK] ([fits]).")
		shuttle.jumpToNullSpace()
		qdel(reservation)
		return null
	var/datum/amas_strike_shuttle/run = new
	run.template_id = "[template.shuttle_id] ([template.name])"
	run.shuttle = shuttle
	run.dock = dock
	run.reservation = reservation
	shuttle.name = "AMAS strike shuttle"
	// Nobody flies it but the AMAS core
	for(var/turf/spot as anything in shuttle.return_turfs())
		for(var/obj/machinery/computer/shuttle/console in spot)
			qdel(console)
	run.key_doors()
	run.total_seats = run.count_seats()
	var/obj/docking_port/stationary/amas_strike_bay/bay = new(get_turf(shuttle))
	bay.setDir(shuttle.dir)
	bay.width = shuttle.width
	bay.height = shuttle.height
	bay.dwidth = shuttle.dwidth
	bay.dheight = shuttle.dheight
	bay.area_type = SHUTTLE_DEFAULT_UNDERLYING_AREA
	run.bay = bay
	return run

/**
 * Sends a team in on a strike shuttle. The shuttle is built if none is on its way, and the team boards it.
 * A shuttle already at the station takes the team aboard as if it had brought them.
 * Falls back to pods into arrivals when there is no shuttle to be had. Returns TRUE if the team is coming by shuttle.
 */
/datum/controller/subsystem/amas/proc/fly_team_in(datum/amas_wanted/entry, count, brain_type, list/roles, datum/callback/on_arrival)
	if(strike_shuttle?.state == AMAS_STRIKE_OUTBOUND)
		return FALSE
	if(strike_shuttle)
		strike_shuttle.board_team(entry, count, brain_type, roles, on_arrival)
		return TRUE
	strike_shuttle_queue += list(list(entry, count, brain_type, roles, on_arrival))
	if(!strike_shuttle_loading)
		strike_shuttle_loading = TRUE
		INVOKE_ASYNC(src, PROC_REF(launch_strike_shuttle))
	return TRUE

/// Builds the shuttle, boards the waiting teams and sends it off. Teams pod in if it cannot be built.
/datum/controller/subsystem/amas/proc/launch_strike_shuttle()
	var/datum/amas_strike_shuttle/run = build_strike_shuttle()
	strike_shuttle_loading = FALSE
	var/list/waiting = strike_shuttle_queue
	strike_shuttle_queue = list()
	if(isnull(run))
		for(var/list/team_args as anything in waiting)
			pod_team_in(arglist(team_args))
		return
	strike_shuttle = run
	for(var/list/team_args as anything in waiting)
		run.board_team(arglist(team_args))
	run.launch()

/// The old way in: pods into arrivals
/datum/controller/subsystem/amas/proc/pod_team_in(datum/amas_wanted/entry, count, brain_type, list/roles, datum/callback/on_arrival)
	var/turf/drop_zone = amas_arrivals_turf() || entry.last_seen_turf
	var/list/team = drop_team(entry, count, drop_zone, brain_type, roles)
	on_arrival?.Invoke(team)

/**
 * Puts a team aboard. Each member waits until the shuttle docks. Every member gets the key to the shuttle's doors, steps in
 * at an airlock, and takes the nearest seat they could walk out from with their own access, or else floor they could walk
 * out from. With neither left, the rest of the team pods into arrivals, rather than being stood where they could not leave.
 */
/datum/amas_strike_shuttle/proc/board_team(datum/amas_wanted/entry, count, brain_type, list/roles, datum/callback/on_arrival)
	var/list/team = list()
	var/list/turfs = shuttle_turfs()
	var/list/doorways = exits()
	var/turf/way_in = length(doorways) ? doorways[1] : null
	var/left_over = 0
	for(var/i in 1 to count)
		if(isnull(way_in))
			left_over = count - i + 1
			break
		var/mob/living/carbon/human/member = SSamas.make_team_member(way_in, entry, brain_type, roles[(i - 1) % length(roles) + 1])
		amas_give_strike_key(member)
		// A crowbar for doors with no power, and for tactical teams a charge for a door that will not open at all
		amas_give_breach_kit(member, ispath(brain_type, /datum/amas_brain/security/enforcer) ? 1 : 0)
		var/list/seats = free_seats(member)
		if(!length(team) && !assigned_seats && !standing)
			usable_seats = length(seats)
		var/obj/structure/chair/seat = get_closest_atom(/obj/structure/chair, seats, member)
		var/turf/spot = seat ? get_turf(seat) : null
		if(isnull(spot))
			var/list/floors = free_floors(member)
			spot = length(floors) ? get_closest_atom(/turf, floors, member) : null
		if(isnull(spot) || !(spot in turfs))
			// No room aboard: this one and the rest go by pod
			qdel(member)
			left_over = count - i + 1
			break
		member.forceMove(spot)
		if(seat && amas_strap_in(member, seat))
			assigned_seats++
		else
			standing++
		var/datum/amas_brain/brain = SSamas.brain_of(member)
		brain.riding_shuttle = src
		brain.home = dock
		crew += WEAKREF(member)
		team += member
	if(length(team))
		log_game("AMAS: [length(team)] [ispath(brain_type, /datum/amas_brain/security/enforcer) ? "enforcers" : "officers"] for [entry.name] boarded the strike shuttle. [report()]")
		SSamas.tell_ghosts_team_sent(entry, team, brain_type, roles)
		// A radio call from the shuttle in flight reaches nobody, so the team calls in once it is on the ground
		if(state == AMAS_STRIKE_DOCKED)
			// Already at the station: off the shuttle and onto the job, the way the first team got off when it docked
			radio_arrival(team, entry, on_arrival)
			for(var/mob/living/member as anything in team)
				deploy_member(member)
		else
			arrivals += list(list(team, entry, on_arrival))
	if(left_over)
		podded += left_over
		var/list/rest_roles = list()
		for(var/i in 1 to length(roles))
			rest_roles += roles[(count - left_over + i - 1) % length(roles) + 1]
		log_game("AMAS: no room left on the strike shuttle. [left_over] of the team for [entry.name] pod in instead. [report()]")
		// The ones aboard make the arrival call; the podded ones only get the job
		SSamas.pod_team_in(entry, left_over, brain_type, rest_roles, length(team) ? null : on_arrival)

/// Sets off for the station
/datum/amas_strike_shuttle/proc/launch()
	launched_at = world.time
	state = AMAS_STRIKE_INBOUND
	START_PROCESSING(SSprocessing, src)
	shuttle.request(dock)

/// Whether the shuttle sits at the dock it was sent to
/datum/amas_strike_shuttle/proc/docked_at(obj/docking_port/stationary/port)
	return !QDELETED(shuttle) && shuttle.mode == SHUTTLE_IDLE && shuttle.get_docked() == port

/datum/amas_strike_shuttle/process(seconds_per_tick)
	if(QDELETED(shuttle))
		qdel(src)
		return PROCESS_KILL
	switch(state)
		if(AMAS_STRIKE_INBOUND)
			if(docked_at(dock))
				arrive()
			else if(world.time - launched_at > AMAS_STRIKE_SHUTTLE_ARRIVAL_LIMIT)
				// The flight never came: the team pods in where the shuttle should have docked
				log_game("AMAS: the strike shuttle never reached the station. The team is podding in.")
				for(var/mob/living/member in crew_bodies())
					member.buckled?.unbuckle_mob(member)
					podspawn(list("target" = amas_arrivals_turf() || get_turf(dock), "style" = /datum/pod_style/deathsquad, "spawn" = member))
				deploy_all()
				qdel(src)
		if(AMAS_STRIKE_DOCKED)
			note_disembarked()
			if(ready_to_leave())
				depart()
		if(AMAS_STRIKE_OUTBOUND)
			if(docked_at(bay))
				log_game("AMAS: the strike shuttle is away.")
				for(var/mob/living/member in crew_bodies())
					if(is_aboard(member))
						amas_remove_body(member)
				qdel(src)

/// Everyone still around who came on this shuttle
/datum/amas_strike_shuttle/proc/crew_bodies()
	var/list/bodies = list()
	for(var/datum/weakref/member_ref as anything in crew.Copy())
		var/mob/living/member = member_ref.resolve()
		if(QDELETED(member))
			crew -= member_ref
			continue
		bodies += member
	return bodies

/datum/amas_strike_shuttle/proc/arrive()
	state = AMAS_STRIKE_DOCKED
	log_game("AMAS: the strike shuttle docked at [AREACOORD(dock)]. [report()]")
	deploy_all()

/// Counts each member who has walked off the shuttle since it docked
/datum/amas_strike_shuttle/proc/note_disembarked()
	for(var/mob/living/member in crew_bodies())
		var/datum/weakref/member_ref = WEAKREF(member)
		if(!(member_ref in disembarked) && !is_aboard(member) && isturf(member.loc))
			disembarked += member_ref
			var/datum/amas_brain/member_brain = SSamas.brain_of(member)
			member_brain?.log_activity("Off the strike shuttle.")
			// The search clock starts once the team sets foot on the station, not when it unstraps. Boss Rush 145: the clock
			// ran out while a MaxTac team was still shut in on its shuttle.
			var/datum/amas_brain/security/enforcer/enforcer = member_brain
			var/datum/amas_wanted/entry = istype(enforcer) ? enforcer.get_target_entry() : null
			if(entry)
				entry.team_since = world.time

/// A team on the ground tells security it is here and who it is after
/datum/amas_strike_shuttle/proc/radio_arrival(list/team, datum/amas_wanted/entry, datum/callback/on_arrival)
	var/list/standing = list()
	for(var/mob/living/member as anything in team)
		if(!QDELETED(member) && member.stat == STABLE)
			standing += member
	if(!length(standing))
		return
	if(on_arrival)
		on_arrival.Invoke(standing)
		return
	if(QDELETED(entry))
		return
	var/turf/last_seen = entry.last_seen_turf
	SSamas.security_radio(standing[1], "Response team on station at [get_area_name(standing[1], TRUE)]. Moving on [entry.spoken_name()][last_seen ? ", last seen in [get_area_name(last_seen, TRUE)]" : ""].")

/// Lets the team off the shuttle and onto the job
/datum/amas_strike_shuttle/proc/deploy_all()
	var/list/landed = arrivals
	arrivals = list()
	for(var/list/arrival as anything in landed)
		radio_arrival(arrival[1], arrival[2], arrival[3])
	for(var/mob/living/member in crew_bodies())
		deploy_member(member)

/// Unbuckles one member who came on this shuttle and sends them out
/datum/amas_strike_shuttle/proc/deploy_member(mob/living/member)
	var/datum/amas_brain/brain = SSamas.brain_of(member)
	if(QDELETED(member) || brain?.riding_shuttle != src)
		return
	member.buckled?.unbuckle_mob(member)
	brain.wake_up()
	brain.log_activity("Unstrapped. Heading off the strike shuttle.")

/// Whether the shuttle may go: everyone who can walk is aboard, or stragglers had their chance
/datum/amas_strike_shuttle/proc/ready_to_leave()
	// Not with a stowaway aboard: the crew drag them off first, and an empty shuttle waits for them to step off
	if(length(riders_aboard()))
		return FALSE
	var/out = 0
	for(var/mob/living/member in crew_bodies())
		var/datum/amas_brain/brain = SSamas.brain_of(member)
		// Anyone down cannot walk back aboard, so the shuttle does not wait on them
		if(member.stat != STABLE || isnull(brain))
			continue
		if(!brain.leaving)
			return FALSE
		if(!is_aboard(member))
			out++
	// The straggler clock starts once everyone fit is recalled, not when the first one is back aboard. Boss Rush 145: two
	// officers repaired in Robotics could not get back, nobody else was left, and the shuttle waited for them for good.
	if(isnull(first_back_at))
		first_back_at = world.time
	if(!out)
		return TRUE
	return first_back_at && world.time - first_back_at > AMAS_STRIKE_SHUTTLE_STRAGGLER_WAIT

/datum/amas_strike_shuttle/proc/depart()
	// Anyone of ours left on the station slips away the old way
	for(var/mob/living/member in crew_bodies())
		var/datum/amas_brain/brain = SSamas.brain_of(member)
		if(!is_aboard(member) && brain?.riding_shuttle == src)
			brain.riding_shuttle = null
	note_disembarked()
	state = AMAS_STRIKE_OUTBOUND
	log_game("AMAS: the strike shuttle is leaving. [report()]")
	shuttle.request(bay)

/// Everyone aboard, living or dead, who is not one of ours
/datum/amas_strike_shuttle/proc/riders_aboard()
	var/list/riders = list()
	for(var/turf/spot as anything in shuttle_turfs())
		for(var/mob/living/rider in spot)
			if(!SSamas.brain_of(rider) && !(WEAKREF(rider) in crew))
				riders += rider
	return riders

/// The nearest of the crew to someone, to do the talking
/datum/amas_strike_shuttle/proc/closest_crew_to(atom/thing)
	var/mob/living/closest
	for(var/mob/living/member in crew_bodies())
		if(member.stat != STABLE || member.z != thing.z)
			continue
		if(isnull(closest) || get_dist(member, thing) < get_dist(closest, thing))
			closest = member
	return closest

/// The nearest clear floor that is not part of the shuttle
/datum/amas_strike_shuttle/proc/find_spot_off(atom/thing, list/turfs)
	var/turf/best
	for(var/turf/open/spot in range(6, thing))
		if(spot in turfs)
			continue
		if(isspaceturf(spot) && !isnull(best))
			continue
		if(spot.is_blocked_turf(exclude_mobs = TRUE))
			continue
		if(isnull(best) || (isspaceturf(best) && !isspaceturf(spot)) || get_dist(spot, thing) < get_dist(best, thing))
			best = spot
	return best

// While the shuttle flies in, its crew sits tight
/datum/amas_brain/check_doze()
	if(riding_shuttle && riding_shuttle.state == AMAS_STRIKE_INBOUND)
		set_doing("On the strike shuttle, inbound")
		return TRUE
	return ..()

/// Heads back aboard the shuttle that brought us. Returns FALSE when there is no shuttle to go back to.
/datum/amas_brain/proc/board_strike_shuttle()
	var/datum/amas_strike_shuttle/run = riding_shuttle
	if(QDELETED(run) || run.state != AMAS_STRIKE_DOCKED)
		return FALSE
	if(evict_rider())
		return TRUE
	if(istype(body.buckled, /obj/structure/chair) && run.is_aboard(body))
		stop_moving()
		set_doing("Strapped in on the strike shuttle, waiting to leave")
		return TRUE
	// Back in a seat for the ride out (Aeri). Standing room only when the seats are taken.
	var/obj/structure/chair/chair = get_closest_atom(/obj/structure/chair, run.free_seats(body), body)
	if(chair && get_dist(body, chair) <= 1 && amas_strap_in(body, chair))
		stop_moving()
		set_doing("Strapped in on the strike shuttle, waiting to leave")
		return TRUE
	if(isnull(chair) && run.is_aboard(body))
		stop_moving()
		set_doing("Aboard the strike shuttle, waiting to leave")
		return TRUE
	var/turf/seat = chair ? get_turf(chair) : null
	// Only floor we could walk off again. With none left, we stay behind and slip away when the shuttle leaves.
	if(isnull(seat))
		seat = get_closest_atom(/turf, run.free_floors(body), body)
	if(isnull(seat) || seat.z != body.z)
		return FALSE
	// No way back aboard from here, with the access we carry: leave the station the way anyone else does, rather than stand
	// about heading back forever. Boss Rush 145: two officers stood in Robotics "heading back to the strike shuttle".
	if(!is_reachable(seat))
		log_activity("No way back to the strike shuttle from [get_area_name(body, TRUE)]. Leaving the station another way.")
		riding_shuttle = null
		return FALSE
	set_doing("Heading back to the strike shuttle")
	head_to(seat)
	return TRUE

/**
 * Grabs someone who boarded the strike shuttle and drags them back out onto the dock, the way a player would.
 * Only a unit already aboard picks someone, so a unit still walking back does not run ahead of the job.
 * Returns TRUE while busy with it.
 */
/datum/amas_brain/proc/evict_rider()
	var/datum/amas_strike_shuttle/run = riding_shuttle
	var/mob/living/rider = evicting?.resolve()
	if(QDELETED(run) || run.state != AMAS_STRIKE_DOCKED || body.incapacitated)
		stop_evicting(rider)
		return FALSE
	if(QDELETED(rider) || !run.is_aboard(rider))
		if(!QDELETED(rider) && body.pulling == rider)
			body.visible_message(span_warning("[body] puts [rider] down on the dock."))
			amas_note("RIDER [amas_note_who(rider)] dragged off the strike shuttle by [body.real_name]")
		stop_evicting(rider)
		if(!run.is_aboard(body))
			return FALSE
		rider = null
		for(var/mob/living/candidate as anything in run.riders_aboard())
			if(candidate.pulledby && candidate.pulledby != body)
				continue
			if(isnull(rider) || get_dist(body, candidate) < get_dist(body, rider))
				rider = candidate
		if(isnull(rider))
			return FALSE
		evicting = WEAKREF(rider)
		if(rider.stat != DEAD && world.time >= run.warned[REF(rider)])
			run.warned[REF(rider)] = world.time + AMAS_STRIKE_SHUTTLE_WARN_COOLDOWN
			body.say("Authorized personnel only!", forced = "AMAS strike shuttle")
	if(body.buckled)
		body.buckled.unbuckle_mob(body)
	set_doing("Putting [rider] off the strike shuttle")
	if(body.pulling != rider)
		if(!body.Adjacent(rider))
			head_to(rider)
			return TRUE
		stop_moving()
		rider.buckled?.unbuckle_mob(rider, force = TRUE)
		if(!body.start_pulling(rider))
			return TRUE
		body.setGrabState(GRAB_AGGRESSIVE)
		log_combat(body, rider, "grabbed to drag off the strike shuttle")
		return TRUE
	var/list/turfs = run.shuttle_turfs()
	if(!run.is_aboard(body))
		// Out the door: pull them the last step onto the dock beside us
		for(var/turf/open/spot in orange(1, body))
			if((spot in turfs) || isspaceturf(spot) || !rider.Adjacent(spot) || spot.is_blocked_turf())
				continue
			if(rider.Move(spot, get_dir(rider, spot)))
				return TRUE
	var/turf/off = run.find_spot_off(body, turfs)
	if(isnull(off))
		stop_evicting(rider)
		return FALSE
	head_to(off)
	return TRUE

/// Lets go of whoever we were putting off the shuttle
/datum/amas_brain/proc/stop_evicting(mob/living/rider)
	if(!isnull(rider) && body.pulling == rider)
		body.stop_pulling()
	evicting = null

/datum/amas_brain/security/enforcer/leave_station()
	if(fetch_dropped_kit() || board_strike_shuttle())
		return
	return ..()

/datum/amas_brain/security/reinforcement/leave_station()
	if(fetch_dropped_kit() || board_strike_shuttle())
		return
	return ..()

/datum/amas_brain/Destroy()
	riding_shuttle = null
	return ..()

#undef AMAS_STRIKE_SHUTTLE_TEMPLATES

/// The doors of a strike shuttle open for its own team: they carry its key on their ID, and the key opens nothing else
/proc/amas_give_strike_key(mob/living/member)
	var/obj/item/card/id/card = member.get_idcard(hand_first = FALSE)
	if(card)
		card.access |= AMAS_STRIKE_SHUTTLE_ACCESS

/// The access someone carries on their ID, the way the pathfinder sees it
/proc/amas_carried_access(mob/living/someone)
	if(iscyborg(someone))
		return SSid_access.get_region_access_list(list(REGION_ALL_STATION))
	var/obj/item/card/id/card = someone.get_idcard(hand_first = FALSE)
	return card ? card.GetAccess() : list()
