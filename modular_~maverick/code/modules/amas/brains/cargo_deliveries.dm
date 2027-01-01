/**
 * Following a delivery through to the end.
 *
 * Handing a crate to a MULEbot is not the same as delivering it. Every crate a cargo automaton sends off goes in a
 * ledger, and the ledger only closes when the crate sits in the room it was ordered for. A MULE that gives up, drops
 * the crate at a department door, or sits at home still loaded leaves the crate stranded. A cargo automaton then
 * fetches it: into the room if it is close by, back to the bay for another MULE otherwise. After a few tries the crate
 * stays in the bay for the crew, and the automaton says so on the supply channel.
 *
 * Crates that came in on the supply shuttle and were emptied also go back: once one has sat empty for a while,
 * a cargo automaton drags it onto the docked supply shuttle, where it is sold with the next run.
 */

/// How many times a crate goes out on a MULE before we stop sending it
#define AMAS_DELIVERY_SENDS 2
/// A MULE still carrying a crate after this long has not managed to deliver it
#define AMAS_DELIVERY_TIMEOUT (6 MINUTES)
/// How far from its room a stranded crate can be for us to drag it the rest of the way, in tiles
#define AMAS_DELIVERY_LAST_LEG 15
/// How long a shipped crate sits empty before it goes back for export
#define AMAS_EMPTY_CRATE_WAIT (3 MINUTES)
/// How often the ledger is looked over
#define AMAS_DELIVERY_CHECK_TIME (5 SECONDS)

/// One crate sent off to a department
/datum/amas_delivery
	var/datum/weakref/crate_ref
	/// The area type the crate belongs in
	var/goal
	/// The room's name, for logs and the radio
	var/goal_name
	/// The MULE it went out on last
	var/datum/weakref/mule_ref
	/// When it last went out
	var/sent_at = 0
	/// How many times it went out on a MULE
	var/sends = 0
	var/state = AMAS_DELIVERY_SENT

/// Every crate we sent off and have not seen arrive, by crate ref
/datum/amas_globals/var/list/deliveries = list()
/// Crates that came in on the supply shuttle this shift, by weakref, with when we first saw each one empty (0 while full)
/datum/amas_globals/var/list/shipped_crates = list()
/// Empty crates we put on the supply shuttle to be sold, so nobody unloads them again
/datum/amas_globals/var/list/export_crates = list()
/// Running counts for the control panel and the logs: sent, delivered, stranded, recovered, left, exported
/datum/amas_globals/var/list/cargo_counts = list("sent" = 0, "delivered" = 0, "stranded" = 0, "recovered" = 0, "left" = 0, "exported" = 0)
/datum/amas_globals/var/deliveries_checked_at = 0

/// Notes a crate going out on a MULE
/proc/amas_delivery_sent(obj/structure/closet/crate/crate, mob/living/basic/bot/mulebot/custom/mule)
	var/datum/amas_delivery/entry = GLOB.amas.deliveries[REF(crate)]
	if(isnull(entry))
		entry = new
		entry.crate_ref = WEAKREF(crate)
		GLOB.amas.deliveries[REF(crate)] = entry
	entry.goal = mule.auto_goal_area || mule_custom_get_delivery_goal(crate)
	var/area/goal_area = GLOB.areas_by_type[entry.goal]
	entry.goal_name = goal_area?.name || "its department"
	entry.mule_ref = WEAKREF(mule)
	entry.sent_at = world.time
	entry.sends++
	entry.state = AMAS_DELIVERY_SENT
	GLOB.amas.cargo_counts["sent"]++
	amas_note_shipped(crate)

/// Remembers a crate as one that came in on the supply shuttle, so it can go back for export once emptied
/proc/amas_note_shipped(obj/structure/closet/crate/crate)
	var/datum/weakref/crate_weakref = WEAKREF(crate)
	if(isnull(GLOB.amas.shipped_crates[crate_weakref]))
		GLOB.amas.shipped_crates[crate_weakref] = 0

/// Whether a crate sits in the room it belongs in
/proc/amas_crate_arrived(obj/structure/closet/crate/crate, goal)
	return isturf(crate.loc) && goal && istype(get_area(crate), goal)

/// Looks over every open delivery: closes the ones that arrived and marks the ones that went astray
/proc/amas_check_deliveries(force = FALSE)
	if(!force && world.time < GLOB.amas.deliveries_checked_at + AMAS_DELIVERY_CHECK_TIME)
		return
	GLOB.amas.deliveries_checked_at = world.time
	for(var/key in GLOB.amas.deliveries.Copy())
		var/datum/amas_delivery/entry = GLOB.amas.deliveries[key]
		var/obj/structure/closet/crate/crate = entry.crate_ref?.resolve()
		if(QDELETED(crate))
			GLOB.amas.deliveries -= key
			continue
		if(amas_crate_arrived(crate, entry.goal))
			GLOB.amas.deliveries -= key
			GLOB.amas.cargo_counts["delivered"]++
			log_game("AMAS: delivery of [crate] to [entry.goal_name] confirmed at [AREACOORD(crate)] after [entry.sends] send\s.")
			continue
		// Someone opened it on the way: whoever wanted it has it now
		if(crate.opened)
			GLOB.amas.deliveries -= key
			log_game("AMAS: [crate] for [entry.goal_name] was opened short of it, at [AREACOORD(crate)].")
			continue
		if(entry.state != AMAS_DELIVERY_SENT)
			continue
		var/mob/living/basic/bot/mulebot/custom/mule = entry.mule_ref?.resolve()
		var/on_mule = istype(crate.loc, /mob/living/basic/bot/mulebot)
		// Back in the bay, it waits in line for the next free MULE
		if(!on_mule && amas_in_cargo_bay(crate))
			if(entry.sends >= AMAS_DELIVERY_SENDS && world.time - entry.sent_at > 10 SECONDS)
				entry.state = AMAS_DELIVERY_LEFT
				GLOB.amas.cargo_counts["left"]++
				log_game("AMAS: [crate] for [entry.goal_name] came back to the bay after [entry.sends] sends and waits for the crew.")
			continue
		var/still_going = on_mule && !QDELETED(mule) && crate.loc == mule && mule.auto_deliver && mule.mode != BOT_IDLE && world.time - entry.sent_at < AMAS_DELIVERY_TIMEOUT
		if(still_going)
			continue
		entry.state = AMAS_DELIVERY_STRANDED
		GLOB.amas.cargo_counts["stranded"]++
		log_game("AMAS: delivery of [crate] to [entry.goal_name] did not arrive. It is at [AREACOORD(crate)][on_mule ? ", still on [crate.loc]" : ""].")

/// The open delivery for a crate, if any
/proc/amas_delivery_of(obj/structure/closet/crate/crate)
	return GLOB.amas.deliveries[REF(crate)]

// Sent off: into the ledger
/datum/amas_task/load_mule/load_and_send(mob/living/worker)
	var/obj/structure/closet/crate/sent = crate
	var/mob/living/basic/bot/mulebot/custom/sent_on = mule
	. = ..()
	if(!QDELETED(sent) && !QDELETED(sent_on) && sent_on.load == sent && sent_on.auto_deliver)
		amas_delivery_sent(sent, sent_on)

// A crate we gave up sending stays in the bay for the crew
/datum/amas_task/load_mule/needs_job(obj/structure/closet/crate/candidate)
	var/datum/amas_delivery/entry = amas_delivery_of(candidate)
	if(entry?.state == AMAS_DELIVERY_LEFT)
		return FALSE
	return ..()

// Unloading the shuttle notes what came in, and leaves alone what we put aboard to sell
/datum/amas_task/unload_supply_shuttle/needs_job(obj/structure/closet/crate/candidate)
	if(GLOB.amas.export_crates[candidate])
		return FALSE
	. = ..()
	if(. && istype(candidate))
		amas_note_shipped(candidate)

#define RECOVER_FETCH 1
#define RECOVER_DRAG 2

/**
 * Fetches a crate whose delivery went astray: off a MULE that came home still loaded, or off the floor where it was
 * dropped. A crate near its room goes the rest of the way in; anything else goes back to the bay for another MULE.
 */
/datum/amas_task/recover_delivery
	name = "Recovering a delivery"
	continuous = TRUE
	var/obj/structure/closet/crate/crate
	var/stage = RECOVER_FETCH
	/// Whether we are taking it into its room rather than back to the bay
	var/last_leg = FALSE

/datum/amas_task/recover_delivery/Destroy()
	crate = null
	return ..()

/datum/amas_task/recover_delivery/get_candidates()
	amas_check_deliveries()
	. = list()
	for(var/key in GLOB.amas.deliveries)
		var/datum/amas_delivery/entry = GLOB.amas.deliveries[key]
		if(entry.state != AMAS_DELIVERY_STRANDED)
			continue
		var/obj/structure/closet/crate/stranded = entry.crate_ref?.resolve()
		if(stranded)
			. += stranded

/datum/amas_task/recover_delivery/needs_job(obj/structure/closet/crate/candidate)
	var/datum/amas_delivery/entry = amas_delivery_of(candidate)
	if(entry?.state != AMAS_DELIVERY_STRANDED || candidate.opened)
		return FALSE
	var/atom/holder = candidate.loc
	// On a MULE: only one that has stopped, so we do not pull it off one still on its way
	if(istype(holder, /mob/living/basic/bot/mulebot))
		var/mob/living/basic/bot/mulebot/carrier = holder
		return carrier.mode == BOT_IDLE || carrier.mode == BOT_GO_HOME
	if(!isturf(holder) || candidate.anchored)
		return FALSE
	return isnull(candidate.pulledby) || candidate.pulledby == brain.body

// The crate may ride a MULE: walk to whatever holds it
/datum/amas_task/recover_delivery/pick_target()
	. = ..()
	if(.)
		crate = target
		stage = RECOVER_FETCH
		if(!isturf(crate.loc))
			target = crate.loc

/datum/amas_task/recover_delivery/still_needed()
	if(QDELETED(crate) || QDELETED(target))
		return FALSE
	if(stage == RECOVER_DRAG)
		return crate.pulledby == brain.body
	return needs_job(crate)

/datum/amas_task/recover_delivery/describe()
	var/datum/amas_delivery/entry = crate && amas_delivery_of(crate)
	if(stage == RECOVER_DRAG)
		return last_leg ? "taking [crate] the rest of the way to [entry?.goal_name || "its room"]" : "bringing [crate] back to the bay"
	return "fetching [crate || "a crate"] that never arrived"

/datum/amas_task/recover_delivery/do_job(mob/living/worker)
	if(stage == RECOVER_FETCH)
		fetch(worker)
		return
	worker.stop_pulling()
	if(crate.loc != target && crate.z == target.z && get_dist(crate, target) <= 2 && (last_leg || amas_clear_bay_spot(target)))
		crate.forceMove(target)
	if(crate.loc != target)
		brain.log_activity("Could not put [crate] at [AREACOORD(target)]. Retrying delivery.")
		brain.skip_until[REF(crate)] = world.time + 10 SECONDS
		target = null
		return
	var/datum/amas_delivery/entry = amas_delivery_of(crate)
	if(entry)
		GLOB.amas.cargo_counts["recovered"]++
		if(last_leg)
			brain.log_activity("Took [crate] the rest of the way to [entry.goal_name].")
		else if(entry.sends >= AMAS_DELIVERY_SENDS)
			entry.state = AMAS_DELIVERY_LEFT
			GLOB.amas.cargo_counts["left"]++
			brain.log_activity("Brought [crate] back to the bay. It went out [entry.sends] times and never arrived, so it waits for the crew.")
			amas_cargo_radio(worker, "A crate for [entry.goal_name] could not be delivered after [entry.sends] tries. It is waiting in the cargo bay.")
		else
			entry.state = AMAS_DELIVERY_SENT
			brain.log_activity("Brought [crate] back to the bay for another MULEbot.")
		amas_check_deliveries(force = TRUE)
	crate = null
	target = null

/// Next to the crate or the MULE carrying it: take it off and start dragging it where it goes next
/datum/amas_task/recover_delivery/proc/fetch(mob/living/worker)
	if(istype(crate.loc, /mob/living/basic/bot/mulebot))
		var/mob/living/basic/bot/mulebot/carrier = crate.loc
		carrier.unload(get_dir(carrier, worker))
		if(crate.loc == carrier)
			brain.log_activity("[carrier] would not let go of [crate].")
			brain.skip_until[REF(crate)] = world.time + 1 MINUTES
			target = null
			return
		worker.visible_message(span_notice("[worker] takes [crate] off [carrier]."))
	worker.start_pulling(crate)
	if(worker.pulling != crate)
		brain.skip_until[REF(crate)] = world.time + 1 MINUTES
		target = null
		return
	var/datum/amas_delivery/entry = amas_delivery_of(crate)
	var/turf/spot = entry && last_leg_spot(entry)
	last_leg = !isnull(spot)
	if(isnull(spot))
		spot = amas_bay_drop_spot(crate, brain) || amas_bay_drop_spot_anywhere(crate.z, brain)
	if(isnull(spot))
		worker.stop_pulling()
		brain.skip_until[REF(crate)] = world.time + 1 MINUTES
		target = null
		return
	stage = RECOVER_DRAG
	target = spot
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/// A free floor tile in the crate's room close enough to drag it to, that we have not failed to reach. Null if none.
/datum/amas_task/recover_delivery/proc/last_leg_spot(datum/amas_delivery/entry)
	var/area/goal_area = GLOB.areas_by_type[entry.goal]
	if(isnull(goal_area))
		return null
	var/turf/best
	var/best_score = INFINITY
	for(var/turf/open/floor/spot in goal_area.get_turfs_by_zlevel(crate.z))
		if(get_dist(crate, spot) > AMAS_DELIVERY_LAST_LEG)
			continue
		// Same choice as a MULE: marked delivery tiles first, never next to the SMES bank
		var/score = mule_custom_drop_spot_score(spot, crate)
		if(isnull(score) || score >= best_score || !brain.is_reachable(spot))
			continue
		best = spot
		best_score = score
	return best

/datum/amas_task/recover_delivery/on_end(mob/living/worker)
	if(!QDELETED(crate) && worker?.pulling == crate)
		worker.stop_pulling()
	crate = null
	stage = RECOVER_FETCH
	last_leg = FALSE

/// Says something on the supply channel through the worker's own headset, or out loud without one
/proc/amas_cargo_radio(mob/living/worker, message)
	var/obj/item/radio/headset
	if(ishuman(worker))
		var/mob/living/carbon/human/person = worker
		headset = person.ears
	else if(iscyborg(worker))
		var/mob/living/silicon/robot/unit = worker
		headset = unit.radio
	if(istype(headset))
		headset.talk_into(worker, message, headset.channels[RADIO_CHANNEL_SUPPLY] ? RADIO_CHANNEL_SUPPLY : null)
	else
		worker.say(message, forced = "AMAS radio")

/// A clear bay floor tile anywhere in cargo, for a crate brought from far off
/proc/amas_bay_drop_spot_anywhere(z_level, datum/amas_brain/worker)
	var/turf/fallback
	for(var/area/place as anything in GLOB.areas)
		if(!istype(place, /area/station/cargo) || istype(place, /area/station/cargo/lobby))
			continue
		for(var/turf/open/spot as anything in place.get_turfs_by_zlevel(z_level))
			if(!amas_clear_bay_spot(spot) || (worker && (!worker.is_reachable(spot) || !amas_turf_is_safe(spot, worker.body))))
				continue
			var/marking = amas_bay_marking(spot)
			if(marking > 0)
				return spot
			if(!marking && !fallback)
				fallback = spot
	return fallback

#undef RECOVER_FETCH
#undef RECOVER_DRAG

#define EXPORT_FETCH 1
#define EXPORT_DRAG 2

/**
 * Takes a crate that came in on the supply shuttle, and has sat empty for a while, back onto the docked shuttle to be
 * sold with the next run. Only crates we saw come in: a crate someone built or brought, or one still holding things,
 * stays where it is.
 */
/datum/amas_task/export_empty_crate
	name = "Returning an empty crate"
	continuous = TRUE
	var/obj/structure/closet/crate/crate
	var/stage = EXPORT_FETCH

/datum/amas_task/export_empty_crate/Destroy()
	crate = null
	return ..()

/**
 * Whether a crate is empty and fit to sell. Closed, nothing may be inside but its manifest. Open, nothing may lie on its
 * tile either, since closing it would sweep up whatever is there, like someone's gear set down beside it.
 * A crate the cargo shuttle will not take, like an unopened order, never counts.
 */
/proc/amas_crate_empty(obj/structure/closet/crate/crate)
	if(HAS_TRAIT(crate, TRAIT_BANNED_FROM_CARGO_SHUTTLE))
		return FALSE
	for(var/atom/movable/inside in crate)
		if(istype(inside, /obj/item/paper/fluff/jobs/cargo/manifest))
			continue
		return FALSE
	if(crate.opened && isturf(crate.loc))
		for(var/atom/movable/beside in crate.loc)
			if(beside == crate || beside.anchored || iseffect(beside) || istype(beside, /obj/item/paper/fluff/jobs/cargo/manifest) || isobserver(beside) || (isliving(beside) && ((beside in SSamas.automatons) || (beside in SSamas.units))))
				continue
			if(isitem(beside) || isliving(beside) || istype(beside, /obj/structure/closet))
				return FALSE
	return TRUE

/datum/amas_task/export_empty_crate/get_candidates()
	. = list()
	if(!amas_supply_shuttle_ready())
		return
	for(var/datum/weakref/crate_weakref as anything in GLOB.amas.shipped_crates.Copy())
		var/obj/structure/closet/crate/shipped = crate_weakref.resolve()
		if(QDELETED(shipped))
			GLOB.amas.shipped_crates -= crate_weakref
			continue
		if(!amas_crate_empty(shipped))
			GLOB.amas.shipped_crates[crate_weakref] = 0
			continue
		var/datum/amas_receipt/receipt = SSamas.receiving[crate_weakref]
		if(receipt)
			// Give the recipient first chance to stage it, then allow the usual Cargo pickup.
			if(!receipt.staging_since)
				receipt.staging_since = world.time
			if(world.time < receipt.staging_since + AMAS_EMPTY_CRATE_WAIT || shipped.pulledby)
				continue
			SSamas.receiving -= crate_weakref
		if(istype(get_area(shipped), /area/shuttle/supply))
			continue
		if(!GLOB.amas.shipped_crates[crate_weakref])
			GLOB.amas.shipped_crates[crate_weakref] = world.time
		if(world.time - GLOB.amas.shipped_crates[crate_weakref] >= AMAS_EMPTY_CRATE_WAIT)
			. += shipped

/// Whether the supply shuttle sits at the station, not moving, to put crates on
/proc/amas_supply_shuttle_ready()
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	return shuttle && is_station_level(shuttle.z) && shuttle.mode == SHUTTLE_IDLE

/datum/amas_task/export_empty_crate/needs_job(obj/structure/closet/crate/candidate)
	if(!istype(candidate) || candidate.anchored || !isturf(candidate.loc) || GLOB.amas.export_crates[candidate] || amas_delivery_of(candidate))
		return FALSE
	if(istype(get_area(candidate), /area/shuttle/supply) || !amas_crate_empty(candidate))
		return FALSE
	return !amas_freight_moving(candidate) && (isnull(candidate.pulledby) || candidate.pulledby == brain.body)

/// Another worker or the crew may already be unloading this shipment.
/proc/amas_inbound_crates()
	if(!amas_supply_shuttle_ready())
		return FALSE
	for(var/turf/spot as anything in SSshuttle.supply.return_turfs())
		for(var/obj/structure/closet/crate/box in spot)
			if(!box.anchored && !amas_outgoing_crate(box))
				return TRUE
	return FALSE

/datum/amas_task/export_empty_crate/pick_target()
	. = ..()
	if(. && amas_inbound_crates())
		target = null
		return FALSE
	if(.)
		crate = target
		stage = EXPORT_FETCH

/datum/amas_task/export_empty_crate/still_needed()
	if(QDELETED(crate) || QDELETED(target) || !amas_supply_shuttle_ready())
		return FALSE
	if(stage == EXPORT_DRAG)
		// Checked all the way: something put in it on the way means it is not ours to sell
		if(!amas_crate_empty(crate))
			return FALSE
		if(crate.pulledby == brain.body)
			return TRUE
		// The pull broke on the way, at a door or a shove. Go back for the crate rather than leave it in a corridor,
		// where it sat in maintenance until the next export run picked it up and lost it again.
		if(!isnull(crate.pulledby))
			return FALSE
		stage = EXPORT_FETCH
		target = crate
		brain.log_activity("Lost hold of [crate] on the way to the supply shuttle. Going back for it.")
	return needs_job(crate)

/datum/amas_task/export_empty_crate/describe()
	return stage == EXPORT_DRAG ? "taking [crate] onto the supply shuttle to be sold" : "fetching an empty [crate || "crate"] for export"

/datum/amas_task/export_empty_crate/do_job(mob/living/worker)
	if(stage == EXPORT_FETCH)
		if(crate.opened && !crate.close(worker))
			brain.skip_until[REF(crate)] = world.time + 1 MINUTES
			target = null
			return
		// Closing it swept something up after all: open it again so it falls back out, and leave the crate be
		if(!amas_crate_empty(crate))
			crate.open(worker)
			brain.skip_until[REF(crate)] = world.time + 5 MINUTES
			brain.log_activity("Left [crate] where it was: closing it took in something that is not ours to sell.")
			target = null
			return
		worker.start_pulling(crate)
		var/turf/spot = amas_supply_shuttle_spot(crate)
		if(worker.pulling != crate || isnull(spot))
			worker.stop_pulling()
			brain.skip_until[REF(crate)] = world.time + 1 MINUTES
			target = null
			return
		stage = EXPORT_DRAG
		target = spot
		brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")
		return
	worker.stop_pulling()
	// One last look before it goes aboard
	if(!amas_crate_empty(crate))
		brain.skip_until[REF(crate)] = world.time + 5 MINUTES
		brain.log_activity("Kept [crate] off the supply shuttle: something is in it now.")
		crate = null
		target = null
		return
	if(get_dist(crate, target) <= 2)
		crate.forceMove(target)
	if(istype(get_area(crate), /area/shuttle/supply))
		GLOB.amas.export_crates[crate] = TRUE
		GLOB.amas.shipped_crates -= WEAKREF(crate)
		GLOB.amas.cargo_counts["exported"]++
		brain.log_activity("Put an empty [crate] on the supply shuttle to be sold.")
	crate = null
	target = null

/datum/amas_task/export_empty_crate/on_end(mob/living/worker)
	if(!QDELETED(crate) && worker?.pulling == crate)
		worker.stop_pulling()
	crate = null
	stage = EXPORT_FETCH

/// A clear floor tile aboard the docked supply shuttle, closest to a spot
/proc/amas_supply_shuttle_spot(atom/near)
	var/obj/docking_port/mobile/supply/shuttle = SSshuttle.supply
	if(isnull(shuttle))
		return null
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/open/spot in shuttle.return_turfs())
		// The shuttle's bounding box takes in the space around its hull, which is open but no place to set a crate
		if(isspaceturf(spot) || !istype(spot.loc, /area/shuttle/supply))
			continue
		var/dist = get_dist(near, spot)
		if(dist >= best_dist || spot.is_blocked_turf(exclude_mobs = TRUE) || (locate(/obj/structure/closet) in spot) || (locate(/obj/machinery) in spot))
			continue
		best = spot
		best_dist = dist
	return best

// A crate sold or otherwise gone leaves every list
/obj/structure/closet/crate/Destroy()
	if(SSamas?.receiving && weak_reference)
		SSamas.receiving -= weak_reference
	GLOB.amas.export_crates -= src
	return ..()

#undef EXPORT_FETCH
#undef EXPORT_DRAG

/**
 * Switches on a MULEbot that is sitting off, when a crate is waiting for one and no MULE is free. MULEbots start
 * some shifts switched off, and a cargo tech would flip one on before loading it.
 */
/datum/amas_task/switch_on_mule
	name = "Switching on a MULEbot"
	work_time = 1 SECONDS

/datum/amas_task/switch_on_mule/get_candidates()
	if(amas_find_free_mule(brain.body, brain))
		return list()
	var/waiting = FALSE
	for(var/obj/structure/closet/crate/crate as anything in amas_cargo_bay_crates(brain.body.z))
		if(amas_crate_needs_delivery(crate))
			waiting = TRUE
			break
	if(!waiting)
		return list()
	. = list()
	for(var/mob/living/basic/bot/mulebot/custom/mule in GLOB.bots_list)
		if(mule.z == brain.body.z)
			. += mule

/datum/amas_task/switch_on_mule/needs_job(mob/living/basic/bot/mulebot/custom/mule)
	if(QDELETED(mule) || mule.stat == DEAD || mule.client || mule.mind || mule.paicard || mule.load)
		return FALSE
	if(mule.bot_mode_flags & BOT_MODE_ON || (mule.bot_access_flags & BOT_COVER_EMAGGED) || !mule.has_power())
		return FALSE
	return amas_in_cargo_bay(mule)

/datum/amas_task/switch_on_mule/describe()
	return "switching on [target]"

/datum/amas_task/switch_on_mule/do_job(mob/living/worker)
	var/mob/living/basic/bot/mulebot/custom/mule = target
	if(!needs_job(mule) || !mule.turn_on(worker))
		return
	worker.visible_message(span_notice("[worker] flips [mule]'s power switch on."))
	brain.log_activity("Switched on [mule] in [get_area_name(mule, TRUE)] to carry a crate.")

#undef AMAS_DELIVERY_SENDS
#undef AMAS_DELIVERY_TIMEOUT
#undef AMAS_DELIVERY_LAST_LEG
#undef AMAS_EMPTY_CRATE_WAIT
#undef AMAS_DELIVERY_CHECK_TIME
