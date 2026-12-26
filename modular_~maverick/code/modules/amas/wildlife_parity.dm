/**
 * Wildlife treats AMAS units the way it treats players.
 *
 * Off the station, a mob's AI sleeps until a client comes near, to save processing. AMAS units have no client, so on
 * lavaland or in space the fauna slept right through a miner working next to them, and a goliath never noticed an AMAS
 * miner until a player walked up. Round 70, note 25.
 *
 * So an AMAS body counts as someone nearby for the AI's idle check, and an AMAS body off the station wakes the
 * sleeping AI around it every few seconds, the way a client walking into range does. Targeting itself was never the
 * problem: a carp or a goliath picks its target the same way for a player, a borg or an automaton.
 */

/// Whether an AMAS body stands within this many tiles of the spot, on the same z level
/proc/amas_body_near(atom/spot, range)
	var/turf/here = get_turf(spot)
	if(isnull(here) || !SSamas.initialized)
		return FALSE
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/mob/living/body = brain.body
		if(QDELETED(body) || body.stat == DEAD || body.z != here.z)
			continue
		if(get_dist(body, here) <= range)
			return TRUE
	return FALSE

/datum/ai_controller/has_nearby_client()
	. = ..()
	if(!.)
		return amas_body_near(pawn, interesting_dist)

/datum/amas_brain
	/// world.time we next wake the wildlife around us, when off the station
	var/next_wildlife_wake = 0

/**
 * Wakes the sleeping mob AI near our body, the way a client coming into range would. Only off the station:
 * AI standing on the station or a shuttle never sleeps.
 */
/datum/amas_brain/proc/wake_nearby_wildlife()
	if(world.time < next_wildlife_wake)
		return
	next_wildlife_wake = world.time + AMAS_WILDLIFE_WAKE_TIME
	var/turf/here = get_turf(body)
	if(isnull(here))
		return
	var/area/place = get_area(here)
	if(istype(place, /area/station) || istype(place, /area/shuttle))
		return
	if(here.z > length(SSai_controllers.ai_controllers_by_zlevel))
		return
	var/list/controllers = SSai_controllers.ai_controllers_by_zlevel[here.z]
	for(var/datum/ai_controller/controller as anything in controllers)
		if(controller.ai_status != AI_STATUS_OFF || controller.forced_off || isnull(controller.pawn))
			continue
		if(get_dist(controller.pawn, here) > controller.interesting_dist)
			continue
		controller.reset_ai_status()
