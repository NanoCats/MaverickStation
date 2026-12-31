/**
 * The station's core air loop, as an atmos tech understands it. (Aeri's notes, Dec 30.)
 *
 * Most of atmospherics is room for whatever a player tech wants to build, so AMAS leaves it alone. One loop it looks
 * after: the oxygen and nitrogen chambers feed the air mixer through their "to Airmix" pumps, the mixer fills the air
 * tank, and the air supply pump sends the tank's air out on the blue distro pipes to every vent. The red scrubber pipes
 * bring waste back to the filters. The air supply pump is set by set_up_distro; this file keeps the feed side running.
 *
 * The loop is found by its pipes, not by names on a map: an air mixer on the station, and the pressure pumps whose
 * output is one of the mixer's two input lines.
 *
 * Two improvements, each done at most once per pump and written to the unit's log:
 * - A feed pump that was running at the start of the shift and got turned off goes back on.
 * - A feed pump that is a plain pressure pump is swapped for a volume pump. Both move one pipe section of gas a
 *   second, but a pressure pump stops at 4500 kPa and a volume pump packs its line to 9000 kPa, so the mixer has twice
 *   the gas to draw from when the air tank runs low.
 */
/datum/controller/subsystem/amas
	/// Feed pumps of the air loop, as pump to whether it was on when an atmos unit first looked
	var/list/obj/machinery/atmospherics/components/binary/loop_feeds_seen = list()
	/// Feed pumps an atmos unit took out to fit a volume pump, as turf to list(name, dir, piping layer, colour, was on)
	var/list/turf/loop_swaps = list()
	/// Turfs where an atmos unit already fitted a volume pump this shift, so it never swaps the same spot twice
	var/list/turf/loop_swapped = list()

/// The station's air mixers: the ones mixing oxygen and nitrogen for the air tank
/proc/amas_air_mixers()
	var/list/mixers = list()
	for(var/obj/machinery/atmospherics/components/trinary/mixer/airmix/mixer as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/atmospherics/components/trinary/mixer/airmix))
		if(is_station_level(mixer.z) && istype(get_area(mixer), /area/station) && mixer.parents[1] && mixer.parents[2])
			mixers += mixer
	return mixers

/// The pumps feeding the station's air mixers: binary pumps, pressure or volume, whose output is a mixer input line
/proc/amas_air_loop_feeds()
	var/list/feeds = list()
	for(var/obj/machinery/atmospherics/components/trinary/mixer/airmix/mixer as anything in amas_air_mixers())
		for(var/index in 1 to 2)
			var/datum/pipeline/line = mixer.parents[index]
			for(var/obj/machinery/atmospherics/components/binary/pump in line.other_atmos_machines)
				if(!istype(pump, /obj/machinery/atmospherics/components/binary/pump) && !istype(pump, /obj/machinery/atmospherics/components/binary/volume_pump))
					continue
				if(pump.parents[2] != line || pump.parents[1] == line)
					continue
				feeds |= pump
				if(isnull(SSamas.loop_feeds_seen[pump]))
					SSamas.loop_feeds_seen[pump] = pump.on
	return feeds

/// What a feed pump of the air loop needs, if anything: "on" to go back on, "swap" for a volume pump, or null
/proc/amas_loop_feed_need(obj/machinery/atmospherics/components/binary/pump)
	if(QDELETED(pump) || !pump.is_operational)
		return null
	if(!pump.on && SSamas.loop_feeds_seen[pump])
		return "on"
	if(istype(pump, /obj/machinery/atmospherics/components/binary/pump) && !SSamas.loop_swapped[get_turf(pump)])
		return "swap"
	return null

/datum/amas_task/keep_air_loop
	name = "Looking after the air loop"
	work_time = 3 SECONDS
	tool_type = /obj/item/wrench

/datum/amas_task/keep_air_loop/get_candidates()
	var/list/candidates = list()
	// A feed pump that is out waiting for its volume pump comes first
	for(var/turf/spot as anything in SSamas.loop_swaps)
		candidates += spot
	if(length(candidates))
		return candidates
	return amas_air_loop_feeds()

/datum/amas_task/keep_air_loop/needs_job(atom/candidate)
	if(isturf(candidate))
		return !isnull(SSamas.loop_swaps[candidate])
	var/need = amas_loop_feed_need(candidate)
	if(need == "swap")
		// Pulling a pump while the pipe nets settle could leave a machine between them
		return !length(SSair.rebuild_queue) && !length(SSair.expansion_queue)
	return !isnull(need)

/datum/amas_task/keep_air_loop/describe()
	var/turf/spot = get_turf(target)
	if(isnull(spot))
		return "swapping a feed pump for a volume pump"
	if(isturf(target))
		return "fitting a volume pump in [get_area_name(spot, TRUE)]"
	var/obj/machinery/atmospherics/components/binary/pump = target
	if(amas_loop_feed_need(pump) == "on")
		return "turning [pump?.name] back on in [get_area_name(spot, TRUE)]"
	return "swapping [pump?.name] for a volume pump in [get_area_name(spot, TRUE)]"

/datum/amas_task/keep_air_loop/do_job(mob/living/worker)
	if(!still_needed())
		return
	if(isturf(target))
		fit_volume_pump(worker, target)
		return
	var/obj/machinery/atmospherics/components/binary/pump = target
	switch(amas_loop_feed_need(pump))
		if("on")
			pump.set_on(TRUE)
			pump.update_appearance()
			pump.investigate_log("was turned back on by AMAS unit [key_name(worker)].", INVESTIGATE_ATMOS)
			brain.log_activity("Turned [pump.name] back on in [get_area_name(pump, TRUE)]. It feeds the air mixer.")
		if("swap")
			pull_pump(worker, pump)

/// Takes a pressure pump out of the loop, noting how it sat so a volume pump goes in its place on the next visit
/datum/amas_task/keep_air_loop/proc/pull_pump(mob/living/worker, obj/machinery/atmospherics/components/binary/pump/pump)
	var/turf/spot = get_turf(pump)
	SSamas.loop_swaps[spot] = list(pump.name, pump.dir, pump.piping_layer, pump.pipe_color, pump.on)
	SSamas.loop_swapped[spot] = TRUE
	SSamas.loop_feeds_seen -= pump
	pump.investigate_log("was taken out by AMAS unit [key_name(worker)] to fit a volume pump.", INVESTIGATE_ATMOS)
	worker.visible_message(span_notice("[worker] shuts off [pump] and unbolts it from the pipe."))
	brain.log_activity("Took out [pump.name] in [get_area_name(spot, TRUE)] to fit a volume pump, which keeps the air mixer's line fuller.")
	qdel(pump)

/// Fits the volume pump where a feed pump came out, once the pipe nets have settled
/datum/amas_task/keep_air_loop/proc/fit_volume_pump(mob/living/worker, turf/spot)
	var/list/swap = SSamas.loop_swaps[spot]
	if(length(SSair.rebuild_queue) || length(SSair.expansion_queue))
		return
	var/obj/item/pipe/directional/part = new(spot, /obj/machinery/atmospherics/components/binary/volume_pump, swap[2], null, swap[4])
	part.set_piping_layer(swap[3])
	part.pipename = swap[1]
	var/obj/item/wrench/wrench = new(null)
	part.wrench_act(worker, wrench)
	qdel(wrench)
	if(!QDELETED(part))
		qdel(part)
		return
	for(var/obj/machinery/atmospherics/components/binary/volume_pump/pump in spot)
		pump.override_naming = TRUE
		pump.name = swap[1]
		pump.transfer_rate = MAX_TRANSFER_RATE
		if(swap[5])
			pump.set_on(TRUE)
		pump.update_appearance()
		SSamas.loop_feeds_seen[pump] = swap[5]
		pump.investigate_log("was fitted by AMAS unit [key_name(worker)] in place of a pressure pump.", INVESTIGATE_ATMOS)
		break
	SSamas.loop_swaps -= spot
	worker.visible_message(span_notice("[worker] bolts a volume pump into the line."))
	brain.log_activity("Fitted a volume pump as [swap[1]] in [get_area_name(spot, TRUE)].")
	log_game("AMAS: [worker.real_name] swapped [swap[1]] for a volume pump at [AREACOORD(spot)].")
