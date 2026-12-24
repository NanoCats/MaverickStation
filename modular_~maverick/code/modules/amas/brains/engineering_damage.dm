/**
 * Damage the engineers know about, and why they are not fixing it yet.
 *
 * Explosions reach the engineers through the explosion alarm. Meteors and space dust that punch through without a
 * blast never did: the hole showed up only while its room still leaked, and once the air was gone or a door shut on
 * it, the hull work vanished from every list and the engineers said all their tasks were done. Each meteor strike on
 * the station now marks a small damage zone, the same as a blast, so the hole stays known until it is fixed.
 *
 * A unit that knows of damage it cannot get to says why when it stands by, instead of reporting all tasks done:
 * no iron in the ore silo, something in the way, no route there, or a colleague on it.
 */

/datum/controller/subsystem/amas
	/// world.time each damage zone was marked, so a zone is not dropped before the damage behind it lands
	var/list/turf/blast_zone_times = list()

/// Rod impacts bypass the explosion alarm. Record the site before Bump deletes the window
/// or queues the turf for destruction. Reuse the blueprint scan and delayed damage grace period.
/obj/effect/immovablerod/Bump(atom/clong)
	if(isturf(clong) || istype(clong, /obj/structure/window) || istype(clong, /obj/structure/grille))
		var/turf/impact = get_turf(clong)
		if(impact && is_station_level(impact.z) && istype(impact.loc, /area/station))
			INVOKE_ASYNC(SSamas, TYPE_PROC_REF(/datum/controller/subsystem/amas, note_blast_zone), impact, 0, 0, 1)
	return ..()

/obj/effect/meteor/ram_turf(turf/rammed)
	. = ..()
	// The damage itself lands a moment later, through the explosion subsystem
	if(rammed && is_station_level(rammed.z) && istype(rammed.loc, /area/station))
		INVOKE_ASYNC(SSamas, TYPE_PROC_REF(/datum/controller/subsystem/amas, note_blast_zone), rammed, 0, 0, AMAS_METEOR_DAMAGE_REACH)

/**
 * Why the hull work this unit knows of is on hold, in plain words, or null when there is none or it can get on with it.
 * Counts each held job by the first thing holding it up.
 */
/datum/amas_brain/proc/hull_holdups()
	if(!length(SSamas.blast_zones) && !length(SSamas.leaking_rooms()))
		return null
	var/list/faults = SSamas.hull_faults()
	if(!length(faults))
		return null
	var/list/claimed = SSamas.claimed_targets(/datum/amas_task/seal_hull, src)
	var/list/reasons = list()
	var/list/codes = list()
	var/checked = 0
	for(var/turf/spot as anything in faults)
		if(++checked > AMAS_HOLDUP_SCAN_LIMIT)
			break
		var/fault = faults[spot]
		var/why
		var/code
		if(claimed[spot])
			why = "another engineer has it in hand"
			code = AMAS_REASON_CLAIMED
		else if(!is_reachable(spot))
			why = "no route there for now"
			code = AMAS_REASON_UNREACHABLE
		else if(!amas_hull_spot_clear(spot, fault))
			why = "something is in the way"
			code = AMAS_REASON_OBSTRUCTED
		else if(!amas_silo_has(amas_hull_cost(fault, spot)))
			why = "not enough [amas_hull_cost_words(fault, spot)] in the ore silo"
			code = AMAS_REASON_NO_MATERIALS
		else if(!is_station_level(spot.z) || spot.z != body.z)
			why = "on another level"
			code = AMAS_REASON_UNREACHABLE
		if(why)
			reasons[why] += 1
			codes[code] += 1
	if(!length(reasons))
		return null
	// The reason that holds up the most repairs is the one the status light shows
	var/most = 0
	for(var/code in codes)
		if(codes[code] > most)
			most = codes[code]
			hold_code = code
	var/list/parts = list()
	for(var/why in reasons)
		parts += "[reasons[why]] [why]"
	return "[length(faults)] hull [length(faults) == 1 ? "repair" : "repairs"] known, on hold: [jointext(parts, ", ")]"

/// The materials a hull job needs, in words: "iron and glass"
/proc/amas_hull_cost_words(fault, turf/spot)
	var/list/names = list()
	for(var/mat_type in amas_hull_cost(fault, spot))
		var/datum/material/mat = SSmaterials.get_material(mat_type)
		names += LOWER_TEXT(mat.name)
	return english_list(names, "materials")

/// Known work this unit has but cannot do yet, in plain words, or null. Said when it stands by, in place of "all tasks complete".
/datum/amas_brain/proc/work_on_hold()
	return null

/datum/amas_brain/engineering/work_on_hold()
	var/hull = hull_holdups()
	var/engine = engine_holdup()
	if(hull && engine)
		return "[hull]; [engine]"
	return hull || engine
