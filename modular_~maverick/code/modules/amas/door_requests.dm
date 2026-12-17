/**
 * Door requests: the AMAS core answers the right-click "request the AI open this" on an airlock.
 *
 * It answers only while no player AI is aboard to do it. Like a player AI, it has to see the person on a camera, and it
 * can only work an airlock whose AI control wire is intact. It opens the door for anyone whose ID the door would accept,
 * and turns away anyone wanted by security or without access, saying why through the door's speaker.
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
	if(stars_on(requester) > 0)
		return "you are wanted by security"
	if(!door.allowed(requester))
		return "your ID does not have access here"
	return null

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
	log_game("AMAS: the core opened [was_bolted ? "and unbolted " : ""][door] at [AREACOORD(door)] for [key_name(requester)].")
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
