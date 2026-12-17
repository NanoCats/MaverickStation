/**
 * Security during an evacuation.
 *
 * While the shuttle waits at the dock, an arrest ends in its brig: cuffed and buckled to a seat there.
 * The prisoner goes with the shuttle, so no station cell or sentence is needed.
 */
/datum/amas_task/arrest
	/// The shuttle brig seat this prisoner goes to, if the arrest ends aboard
	var/obj/structure/chair/evac_brig_seat

/datum/amas_task/arrest/Destroy()
	evac_brig_seat = null
	return ..()

/// A free seat in the shuttle brig, closest to us, or null
/datum/amas_task/arrest/proc/find_evac_brig_seat(obj/docking_port/mobile/emergency/shuttle)
	var/obj/structure/chair/best
	for(var/turf/open/spot as anything in amas_shuttle_brig_floor(shuttle))
		for(var/obj/structure/chair/seat in spot)
			if(amas_free_seat(seat) && (isnull(best) || get_dist(brain.body, seat) < get_dist(brain.body, best)))
				best = seat
	return best

/datum/amas_task/arrest/start_escort(mob/living/worker)
	var/obj/docking_port/mobile/emergency/shuttle = brain.evac_shuttle()
	var/obj/structure/chair/seat = shuttle ? find_evac_brig_seat(shuttle) : null
	if(isnull(seat))
		return ..()
	var/datum/amas_brain/security/officer = brain
	var/mob/living/suspect = get_suspect()
	evac_brig_seat = seat
	cell_turf = get_turf(seat)
	cell_timer_ref = null
	stage = ARREST_ESCORT
	target = cell_turf
	worker.start_pulling(suspect)
	worker.say(officer.amas_line("arrest"), forced = "AMAS security")
	officer.set_doing("Taking [suspect] to the shuttle brig ([officer.get_reason()])")

/datum/amas_task/arrest/jail(mob/living/worker)
	if(isnull(evac_brig_seat))
		return ..()
	var/datum/amas_brain/security/officer = brain
	var/mob/living/carbon/prisoner = get_suspect()
	var/datum/amas_wanted/entry = get_entry()
	worker.stop_pulling()
	// Someone else sat down there on the way: use another seat if there is one
	if(QDELETED(evac_brig_seat) || !amas_free_seat(evac_brig_seat))
		var/obj/docking_port/mobile/emergency/shuttle = brain.evac_shuttle()
		evac_brig_seat = shuttle ? find_evac_brig_seat(shuttle) : null
		if(isnull(evac_brig_seat))
			evac_brig_seat = null
			return ..()
		cell_turf = get_turf(evac_brig_seat)
		target = cell_turf
		worker.start_pulling(prisoner)
		return
	entry?.identify(prisoner)
	SSamas.pardon_threats(prisoner)
	prisoner.forceMove(get_turf(evac_brig_seat))
	evac_brig_seat.buckle_mob(prisoner, force = TRUE)
	if(entry)
		entry.jailed = TRUE
		entry.active = FALSE
		entry.hide_stars()
	var/datum/record/crew/record = entry?.get_record()
	if(record)
		set_wanted_status(record, WANTED_PRISONER, "AMAS")
	worker.say(officer.amas_line("jailed"), forced = "AMAS security")
	SSamas.security_radio(worker, "[entry ? entry.name : prisoner.name] held in the shuttle brig.")
	officer.log_activity("Held [prisoner] in the shuttle brig.")
	log_game("AMAS: [worker.real_name] cuffed [key_name(prisoner)] to a seat in the shuttle brig.")
	SSamas.update_banner()
	officer.finish_task()

/// An arrest goes on. One already on its way to a station cell turns for the shuttle brig if it has a free seat.
/datum/amas_task/arrest/evac_ok(obj/docking_port/mobile/emergency/shuttle)
	if(stage == ARREST_ESCORT && isnull(evac_brig_seat) && !amas_on_shuttle(cell_turf, shuttle))
		var/obj/structure/chair/seat = find_evac_brig_seat(shuttle)
		if(seat)
			evac_brig_seat = seat
			cell_turf = get_turf(seat)
			cell_timer_ref = null
			target = cell_turf
			brain.set_doing("Taking [get_suspect()] to the shuttle brig ([brain.get_reason()])")
	return TRUE
