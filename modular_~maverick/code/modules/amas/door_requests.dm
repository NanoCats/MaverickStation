/**
 * Door requests: the AMAS core answers the right-click "request the AI open this" on an airlock.
 *
 * It answers only while no player AI is aboard to do it. Like a player AI, it has to see the person on a camera, and it
 * can only work an airlock whose AI control wire is intact. It opens the door for anyone whose ID the door would accept,
 * and turns away anyone wanted by security, saying why through the door's speaker.
 *
 * Someone without access gets judgment, the way a fair station AI would use it. Maintenance and EVA doors open most of the time,
 * ordinary department doors less often, and secure doors (command, security, dangerous labs, storage of anything worth
 * stealing) never. When players are working in the department behind the door, the core is much less willing: those
 * people can let the visitor in themselves. It sticks to its answer for a few minutes, so asking again does not help.
 *
 * A bolted door, like the vault, gets unbolted and opened. Once the person has gone through and come back out, or
 * never went in, the core closes and bolts it again.
 */
/obj/machinery/door/airlock/attack_hand_secondary(mob/living/user, list/modifiers)
	var/asked_before = requesters[user.name]
	. = ..()
	if(requesters[user.name] == world.time && asked_before != world.time)
		SSamas.door_requested(src, user)

/datum/controller/subsystem/amas
	/// Bolted doors the core opened for someone, to bolt again once they are done
	var/list/datum/amas_door_escort/door_escorts = list()
	/// The core's recent answers to people without access, keyed by door and person, as list(expires at, opened)
	var/list/door_favors = list()

/// Whether a player AI is aboard to answer door requests itself
/datum/controller/subsystem/amas/proc/player_ai_on_duty()
	for(var/mob/living/silicon/ai/ai as anything in GLOB.ai_list)
		if(ai.stat != DEAD && ai.mind && !ai.control_disabled)
			return TRUE
	return FALSE

/// Someone asked the AI to open a door. The core answers after a moment, the way a person would.
/datum/controller/subsystem/amas/proc/door_requested(obj/machinery/door/airlock/door, mob/living/requester)
	if(!core_online() || player_ai_on_duty())
		return FALSE
	addtimer(CALLBACK(src, PROC_REF(answer_door_request), WEAKREF(door), WEAKREF(requester)), rand(1 SECONDS, 3 SECONDS))
	return TRUE

/**
 * Why the core will not open this door for this person, or null if it will. The reason is said aloud through the door.
 */
/datum/controller/subsystem/amas/proc/door_request_refusal(obj/machinery/door/airlock/door, mob/living/requester)
	if(!door.hasPower())
		return "the airlock has no power"
	if(door.aiControlDisabled != AI_WIRE_NORMAL)
		return "the airlock is not answering"
	if(door.welded)
		return "the airlock is welded shut"
	if(requester.invisibility || requester.alpha <= 50 || !isturf(requester.loc) || isnull(amas_camera_on(requester)))
		return "you are not on camera"
	var/leaving_department = amas_door_releases(door, requester)
	// A trespasser who was told to leave, and is leaving, gets let out. Round 70: a fine for being in cargo, and no way out.
	if(stars_on(requester) > 1 || (stars_on(requester) == 1 && !leaving_department))
		return "you are wanted by security"
	if(!door.allowed(requester))
		// Someone heading out of a restricted area toward the public halls is let out, the way a crew AI would
		if(leaving_department)
			return null
		return door_favor_refusal(door, requester)
	return null

/**
 * Whether opening this door lets the requester out of a restricted area toward the public halls. Leadership's
 * playtest (Dec 27): the core usually refused to let her out of a restricted room into a public one. Before, it only
 * let people out across a department's outer edge, and never through any door with a security access on it.
 * Now it lets them out when the far side is public, leaves the department, or is somewhere they can walk on to the
 * public halls with their own ID. Prisoners stay in: anyone cuffed, held in a cell or the permanent brig, or on the
 * record as a prisoner or with charges against them, is not let out through a door that keeps prisoners in.
 */
/proc/amas_door_releases(obj/machinery/door/airlock/door, mob/living/requester)
	var/turf/far_side = get_step(door, get_dir(requester, door))
	var/area/from = get_area(requester)
	var/area/to_area = get_area(far_side)
	if(isnull(far_side) || isnull(from) || isnull(to_area) || from == to_area)
		return FALSE
	// Walking further in is never being let out
	if(SSamas.public_areas?[from] && !SSamas.public_areas[to_area])
		return FALSE
	if(amas_door_holds_prisoners(door) && amas_may_be_prisoner(requester))
		return FALSE
	if(amas_door_leads_to_public(far_side) || amas_door_leads_out(from, to_area))
		return TRUE
	// An inner room opening onto its department's own rooms: let out if those rooms lead on out for them
	return isnull(amas_trapped_exits(requester, far_side))

/// Whether someone could be a prisoner the brig means to keep: cuffed, in a cell or the permanent brig, charged, or on the record as one
/proc/amas_may_be_prisoner(mob/living/person)
	var/mob/living/carbon/held = person
	if(istype(held) && held.handcuffed)
		return TRUE
	if(is_type_in_list(get_area(person), list(/area/station/security/prison, /area/station/security/holding_cell, /area/station/security/interrogation, /area/station/security/execution)))
		return TRUE
	var/datum/amas_wanted/entry = SSamas.find_wanted(person)
	if(entry && (entry.stars > 0 || entry.jailed))
		return TRUE
	var/datum/record/crew/record = find_record(person.real_name)
	return record?.wanted_status == WANTED_PRISONER

/// Accesses on a door that keeps people in, not out: the core never opens one of these for someone without the ID, from either side
/datum/amas_globals/var/list/door_prisoner_access = list(
	ACCESS_ARMORY,
	ACCESS_BRIG,
	ACCESS_BRIG_ENTRANCE,
	ACCESS_SECURITY,
)

/// Whether a door needs a security access to open, so the people behind it may be prisoners
/proc/amas_door_holds_prisoners(obj/machinery/door/airlock/door)
	return length((door.req_access || list()) & GLOB.amas.door_prisoner_access) || length((door.req_one_access || list()) & GLOB.amas.door_prisoner_access)

/// Whether walking from one area into another leaves a department's rooms, for someone asking to be let out
/proc/amas_door_leads_out(area/from, area/to_area)
	if(isnull(from) || isnull(to_area) || from == to_area)
		return FALSE
	var/department = amas_area_department(from)
	return !isnull(department) && amas_area_department(to_area) != department

/// Station accesses the core never opens a door for without the ID to match: security, dangerous labs, and stores worth stealing from
/datum/amas_globals/var/list/door_guarded_access = list(
	ACCESS_ARMORY,
	ACCESS_BRIG,
	ACCESS_BRIG_ENTRANCE,
	ACCESS_DETECTIVE,
	ACCESS_EXTERNAL_AIRLOCKS,
	ACCESS_GATEWAY,
	ACCESS_MECH_SECURITY,
	ACCESS_MORGUE_SECURE,
	ACCESS_ORDNANCE,
	ACCESS_ORDNANCE_STORAGE,
	ACCESS_PHARMACY,
	ACCESS_SECURITY,
	ACCESS_TECH_STORAGE,
	ACCESS_VIROLOGY,
	ACCESS_WEAPONS,
	ACCESS_XENOBIOLOGY,
)

/// Low-stakes accesses: the core opens these doors as readily as it opens maintenance
/datum/amas_globals/var/list/door_low_stakes_access = list(
	ACCESS_EVA,
	ACCESS_MAINT_TUNNELS,
)

/// Whether the core would ever open a door needing this access for someone without it
/proc/amas_door_access_lenient(access)
	if(access in GLOB.amas.door_low_stakes_access)
		return TRUE
	return (access in COMMON_ACCESS) && !(access in GLOB.amas.door_guarded_access)

/**
 * The percent chance the core opens this door for someone whose ID lacks the access. Zero for secure doors.
 * With staffed set, players work in the department behind the door, and the chance drops.
 */
/datum/controller/subsystem/amas/proc/door_favor_chance(obj/machinery/door/airlock/door, staffed = FALSE)
	var/list/needs_all = door.req_access || list()
	var/list/needs_one = door.req_one_access || list()
	for(var/access in needs_all)
		if(!amas_door_access_lenient(access))
			return 0
	if(length(needs_one))
		var/any_lenient = FALSE
		for(var/access in needs_one)
			if(amas_door_access_lenient(access))
				any_lenient = TRUE
				break
		if(!any_lenient)
			return 0
	// Low stakes when every access the door insists on is low stakes, and it needs one of them
	var/low_stakes = length(needs_all & GLOB.amas.door_low_stakes_access) || length(needs_one & GLOB.amas.door_low_stakes_access)
	if(low_stakes)
		for(var/access in needs_all)
			if(!(access in GLOB.amas.door_low_stakes_access))
				low_stakes = FALSE
				break
	var/chance = low_stakes ? AMAS_DOOR_FAVOR_MAINT : AMAS_DOOR_FAVOR_DEPARTMENT
	if(staffed)
		chance = round(chance / AMAS_DOOR_FAVOR_STAFFED_DIVISOR)
	return chance

/// The department whose rooms this area is part of, or null for halls, maintenance and anywhere else
/proc/amas_area_department(area/place)
	if(isnull(place))
		return null
	for(var/department in list(DEPARTMENT_ENGINEERING, DEPARTMENT_MEDICAL, DEPARTMENT_SCIENCE, DEPARTMENT_CARGO, DEPARTMENT_SECURITY, DEPARTMENT_SERVICE, DEPARTMENT_COMMAND))
		for(var/root in amas_department_area_roots(department))
			if(istype(place, root))
				return department
	return null

/// Whether a living player works in the department behind this door, as seen from where the requester stands
/datum/controller/subsystem/amas/proc/door_department_staffed(obj/machinery/door/airlock/door, mob/living/requester)
	var/list/departments = list()
	var/area/door_area = get_area(door)
	var/area/far_area = get_area(get_step(door, get_dir(requester, door)))
	for(var/area/place in list(door_area, far_area))
		if(place == get_area(requester))
			continue
		var/department = amas_area_department(place)
		if(department)
			departments |= department
	if(!length(departments))
		return FALSE
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD || (player in automatons) || isnull(player.mind?.assigned_role))
			continue
		if(amas_job_department(player.mind.assigned_role) in departments)
			return TRUE
	return FALSE

/// Why the core will not open this door for someone without access, or null when it decides to let them in anyway
/datum/controller/subsystem/amas/proc/door_favor_refusal(obj/machinery/door/airlock/door, mob/living/requester)
	var/key = "[REF(door)]|[REF(requester)]"
	var/list/answer = door_favors[key]
	if(isnull(answer) || world.time > answer[1])
		var/staffed = door_department_staffed(door, requester)
		var/chance = door_favor_chance(door, staffed)
		var/reason = null
		if(!prob(chance))
			reason = (staffed && chance) ? "the staff inside can let you in" : "your ID does not have access here"
		answer = list(world.time + AMAS_DOOR_FAVOR_MEMORY, reason)
		door_favors[key] = answer
		if(length(door_favors) > 200)
			prune_door_favors()
	return answer[2]

/// Forgets answers that have run out
/datum/controller/subsystem/amas/proc/prune_door_favors()
	for(var/key in door_favors)
		if(world.time > door_favors[key][1])
			door_favors -= key

/datum/controller/subsystem/amas/proc/answer_door_request(datum/weakref/door_ref, datum/weakref/requester_ref)
	var/obj/machinery/door/airlock/door = door_ref?.resolve()
	var/mob/living/requester = requester_ref?.resolve()
	if(QDELETED(door) || QDELETED(requester) || requester.stat == DEAD || get_dist(door, requester) > 2)
		return FALSE
	if(!core_online() || player_ai_on_duty() || !COOLDOWN_FINISHED(door, answer_cd))
		return FALSE
	COOLDOWN_START(door, answer_cd, 10 SECONDS)
	var/refusal = door_request_refusal(door, requester)
	if(refusal)
		playsound(door, 'sound/machines/buzz/buzz-sigh.ogg', 25, FALSE, SILENCED_SOUND_EXTRARANGE, ignore_walls = FALSE)
		door.say("Request denied: [refusal].", forced = "AMAS door request")
		log_game("AMAS: the core refused to open [door] at [AREACOORD(door)] for [key_name(requester)]: [refusal].")
		return FALSE
	var/was_bolted = door.locked
	if(was_bolted)
		door.unbolt()
		new /datum/amas_door_escort(door, requester)
	INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door/airlock, open))
	playsound(door, 'sound/machines/ping.ogg', 50, FALSE, SILENCED_SOUND_EXTRARANGE, ignore_walls = FALSE)
	var/favor = door.allowed(requester) ? "" : ", who had no access"
	log_game("AMAS: the core opened [was_bolted ? "and unbolted " : ""][door] at [AREACOORD(door)] for [key_name(requester)][favor].")
	return TRUE

/**
 * A bolted door the core opened for someone. It stays unbolted while they are on the far side, so they can get back
 * out, then closes and bolts again once they come back out or if they never go in.
 */
/datum/amas_door_escort
	var/datum/weakref/door_ref
	var/datum/weakref/requester_ref
	/// The area on the far side of the door, or null when the door sits inside one area
	var/area/inside
	/// Whether they have gone through yet
	var/went_in = FALSE
	/// When the door was opened
	var/opened_at

/datum/amas_door_escort/New(obj/machinery/door/airlock/door, mob/living/requester)
	door_ref = WEAKREF(door)
	requester_ref = WEAKREF(requester)
	opened_at = world.time
	var/turf/far_side = get_step(door, get_dir(requester, door))
	var/area/far_area = get_area(far_side)
	if(far_area != get_area(requester))
		inside = far_area
	SSamas.door_escorts += src
	addtimer(CALLBACK(src, PROC_REF(check)), AMAS_DOOR_ESCORT_CHECK)

/datum/amas_door_escort/Destroy()
	SSamas.door_escorts -= src
	inside = null
	return ..()

/// Whether the person is through the door, on the far side
/datum/amas_door_escort/proc/is_inside(mob/living/requester, obj/machinery/door/airlock/door)
	if(inside)
		return get_area(requester) == inside
	return get_turf(requester) == get_turf(door)

/datum/amas_door_escort/proc/check()
	var/obj/machinery/door/airlock/door = door_ref?.resolve()
	if(QDELETED(door) || door.locked)
		// Gone, or someone bolted it already
		qdel(src)
		return
	var/mob/living/requester = requester_ref?.resolve()
	var/done = QDELETED(requester)
	if(!done)
		if(is_inside(requester, door))
			went_in = TRUE
		else if(went_in)
			done = get_dist(requester, door) > 1
		else
			done = world.time > opened_at + AMAS_DOOR_ESCORT_WAIT
	if(done && reseal(door))
		qdel(src)
		return
	addtimer(CALLBACK(src, PROC_REF(check)), AMAS_DOOR_ESCORT_CHECK)

/// Closes and bolts the door. Returns TRUE once it is bolted, FALSE if something is in the way and we try again later.
/datum/amas_door_escort/proc/reseal(obj/machinery/door/airlock/door)
	if(!door.density)
		door.close()
		if(!door.density)
			return FALSE
	door.bolt()
	log_game("AMAS: the core bolted [door] at [AREACOORD(door)] again.")
	return TRUE
