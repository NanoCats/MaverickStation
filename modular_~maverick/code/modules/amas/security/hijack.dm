/**
 * Shuttle hijacking.
 *
 * Someone overriding the emergency shuttle's console is a five star crime, called in like a nukie sighting: any AMAS
 * body that sees them at it calls it in, and an AMAS officer who sees it goes straight for them. Each stage of a hijack
 * makes the console announce a navigation error to everyone aboard, the way a player hears it, so the AMAS core sends
 * officers to the console to look. It asks for no alert: by then the round is ending.
 */
/obj/machinery/computer/emergency_shuttle/attempt_hijack_stage(mob/living/user)
	// The override starts inside the parent proc, which then waits on the hack: look a moment after it starts
	addtimer(CALLBACK(src, PROC_REF(amas_check_hijack), WEAKREF(user)), 0.5 SECONDS)
	return ..()

/obj/machinery/computer/emergency_shuttle/increase_hijack_stage()
	. = ..()
	if(hijack_announce)
		SSamas.hijack_stage_announced(src)

/// Someone is at the console overriding it right now: anyone watching sees it
/obj/machinery/computer/emergency_shuttle/proc/amas_check_hijack(datum/weakref/user_ref)
	var/mob/living/user = user_ref?.resolve()
	if(hijack_hacking && !QDELETED(user) && user.Adjacent(src))
		SSamas.hijacking_seen(user, src)

/// Calls in someone seen overriding the shuttle console. Returns TRUE if anyone saw it.
/datum/controller/subsystem/amas/proc/hijacking_seen(mob/living/hijacker, obj/machinery/computer/emergency_shuttle/console)
	. = crime_seen(hijacker, "Shuttle hijacking", AMAS_HIJACK_STARS, null, "HIJACKER")
	if(.)
		log_game("AMAS: [key_name(hijacker)] was seen overriding [console] at [AREACOORD(console)].")

/// The console announced a hijack stage: send officers to the console, once per cooldown
/datum/controller/subsystem/amas/proc/hijack_stage_announced(obj/machinery/computer/emergency_shuttle/console)
	var/turf/spot = get_turf(console)
	if(isnull(spot) || !core_online() || !alarm_off_cooldown(spot, "hijack"))
		return 0
	var/sent = send_officers(spot, 2)
	security_radio(ai_core, "Emergency shuttle navigation tampered with in [get_area_name(spot, TRUE)].[sent ? " [sent] sent to secure the console." : " All units, secure the shuttle console."]")
	log_game("AMAS: answered a shuttle hijack stage at [AREACOORD(spot)], sent [sent].")
	return sent
