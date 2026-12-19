/**
 * Keeping out of live emitter beams.
 *
 * An engineer who knows the engine never walks through the line an emitter fires down. Every couple of seconds AMAS
 * traces the beam of each emitter that is on and has power, and marks the tiles it crosses. Units plan their routes
 * around marked tiles, never stop on one to work, and step off one they find themselves standing in.
 *
 * The marks are invisible and only AMAS units route around them. They stop nothing and nobody.
 */
/obj/effect/abstract/amas_beam_hazard
	name = "emitter beam path"
	invisibility = INVISIBILITY_ABSTRACT
	anchored = TRUE
	can_astar_pass = CANASTARPASS_ALWAYS_PROC

/obj/effect/abstract/amas_beam_hazard/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	var/mob/living/walker = pass_info.requester_ref?.resolve()
	return !(isliving(walker) && SSamas.brain_of(walker))

/datum/controller/subsystem/amas
	/// Tiles a live emitter beam crosses right now, each with its mark
	var/list/beam_hazards = list()
	/// How many times the beam marks were worked out this shift, and how long that took in all, in milliseconds
	var/beam_refreshes = 0
	var/beam_refresh_ms = 0
	/// How many emitter changes asked for a refresh, and how many of those changed nothing a beam cares about
	var/beam_change_calls = 0
	var/beam_change_skipped = 0

/obj/machinery/power/emitter
	/// What our beam looked like at the last refresh: where it starts and which way, or null with no beam
	var/amas_beam_state

/// Every tile a live emitter beam crosses right now
/proc/amas_live_beam_tiles()
	. = list()
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		if(!emitter.active || !emitter.powered || !emitter.anchored || !(emitter.dir in GLOB.cardinals))
			continue
		var/turf/muzzle = get_turf(emitter)
		if(isnull(muzzle))
			continue
		var/list/crossed = list()
		amas_trace_beam(muzzle, dir2angle(emitter.dir), emitter.projectile_type, muzzle, null, null, crossed, TRUE)
		for(var/turf/spot as anything in crossed)
			.[spot] = TRUE

/// Brings the beam marks up to date. Runs every AMAS_BEAM_WATCH_TIME, and only touches tiles that changed.
/datum/controller/subsystem/amas/proc/watch_beams()
	var/started = TICK_USAGE
	beam_refreshes++
	var/list/now = amas_live_beam_tiles()
	for(var/turf/spot as anything in beam_hazards)
		if(now[spot])
			continue
		qdel(beam_hazards[spot])
		beam_hazards -= spot
	for(var/turf/spot as anything in now)
		if(!beam_hazards[spot])
			beam_hazards[spot] = new /obj/effect/abstract/amas_beam_hazard(spot)
	for(var/obj/machinery/power/emitter/emitter as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/emitter))
		emitter.amas_beam_state = emitter.amas_current_beam_state()
	beam_refresh_ms += TICK_USAGE_TO_MS(started)

/**
 * An emitter changed: turned on or off, gained or lost power, was turned, moved, bolted or unbolted. The marks are
 * brought up to date at once, so no unit routes through a beam that just went live. The timer in watch_beams() still
 * runs, for what an emitter cannot tell us, like a wall built across a beam.
 */
/datum/controller/subsystem/amas/proc/beams_changed()
	if(!initialized)
		return
	watch_beams()

/// Where our beam starts and which way it goes, or null when we fire no beam
/obj/machinery/power/emitter/proc/amas_current_beam_state()
	if(!active || !powered || !anchored || !(dir in GLOB.cardinals) || !isturf(loc))
		return null
	return "[dir]|[REF(loc)]"

/**
 * Something about us changed. The beam marks are only worked out again when our own beam started, stopped or moved,
 * or when we moved through a live beam, which we might now block or free. An unwelded emitter updates its look on
 * every machine tick, and dragging one fires this on every step, so without the check the whole station's beams were
 * traced again each time for nothing.
 */
/obj/machinery/power/emitter/proc/amas_beam_check(turf/old_turf)
	SSamas.beam_change_calls++
	if(amas_current_beam_state() == amas_beam_state && !SSamas.beam_hazards[get_turf(src)] && !(old_turf && SSamas.beam_hazards[old_turf]))
		SSamas.beam_change_skipped++
		return
	SSamas.beams_changed()

// Each of these is how an emitter's beam starts, stops or moves. On, off and power all go through update_appearance().
/obj/machinery/power/emitter/update_appearance(updates)
	. = ..()
	amas_beam_check()

/obj/machinery/power/emitter/setDir(newdir)
	. = ..()
	amas_beam_check()

/obj/machinery/power/emitter/set_anchored(anchorvalue)
	. = ..()
	amas_beam_check()

/obj/machinery/power/emitter/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	amas_beam_check(isturf(old_loc) ? old_loc : null)

/obj/machinery/power/emitter/Destroy()
	. = ..()
	// Still listed as a machine until it is gone
	addtimer(CALLBACK(SSamas, TYPE_PROC_REF(/datum/controller/subsystem/amas, beams_changed)), 1)

/// Whether a live emitter beam crosses this tile
/proc/amas_in_beam(atom/spot)
	return !!SSamas.beam_hazards[get_turf(spot)]

/**
 * Called each think. A unit standing in a live beam steps off it at once, to the side, before anything else.
 * Returns TRUE if it moved.
 */
/datum/amas_brain/proc/check_beam()
	var/turf/here = get_turf(body)
	if(isnull(here) || !SSamas.beam_hazards[here] || !(body.mobility_flags & MOBILITY_MOVE))
		return FALSE
	for(var/direction in GLOB.cardinals)
		var/turf/aside = get_step(here, direction)
		if(isnull(aside) || SSamas.beam_hazards[aside] || !isopenturf(aside) || aside.is_blocked_turf(exclude_mobs = TRUE) || !amas_turf_is_safe(aside, body))
			continue
		stop_moving()
		if(body.Move(aside, direction))
			log_activity("Stepped out of a live emitter beam at [get_area_name(here, TRUE)].")
			return TRUE
	return FALSE
