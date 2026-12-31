/**
 * A new crystal after the supermatter is lost (Aeri, Dec 31: "order a new shard, worth trying out"). Once the bombed
 * chamber is whole again (hull, pipe, cable and machines, see blast_rebuild.dm), an engineer orders a supermatter shard
 * on Engineering's budget, cargo brings the crate in, and an engineer hauls the crate into the chamber, opens it where the
 * old crystal stood and bolts the shard down. The shard is then the station's engine, and the startup job runs it like
 * the first one. Only while engineering has no players, and only with no Chief Engineer to decide what engineering buys.
 */

#define SHARD_STEP_FETCH "fetch"
#define SHARD_STEP_HAUL "haul"

/datum/controller/subsystem/amas
	/// Where the station's main supermatter stood, for its replacement
	var/turf/engine_spot
	/// The shard order the core placed, while it waits on the shuttle
	var/datum/weakref/shard_order
	/// Why the last shard order could not go out, or null
	var/shard_order_blocker
	/// When AMAS first saw the crystal gone, so the order waits for the blast's damage to land and be noted
	var/engine_lost_at = 0
	/// How many shards the core bought this round, and how many were set in place
	var/shards_ordered = 0
	var/shards_placed = 0

/// The replacement shard on the station, loose or still in its crate, that is not the engine yet. With z_level, on that level.
/proc/amas_replacement_shard(z_level)
	for(var/obj/machinery/power/supermatter_crystal/shard/shard as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/power/supermatter_crystal/shard))
		// Inside its crate a shard has no level of its own, so go by the tile it is on
		var/turf/where = get_turf(shard)
		if(!shard.is_main_engine && !QDELETED(shard) && where && (z_level ? where.z == z_level : is_station_level(where.z)))
			return shard
	return null

/// Whether the station has lost its crystal: an engine stood once, nothing stands there now and no beacon waits
/proc/amas_engine_lost()
	if(isnull(SSamas.engine_spot) || GLOB.main_supermatter_engine)
		SSamas.engine_lost_at = 0
		return FALSE
	for(var/obj/machinery/engine_choice/beacon as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/engine_choice))
		if(is_station_level(beacon.z))
			return FALSE
	if(!SSamas.engine_lost_at)
		SSamas.engine_lost_at = world.time
	return TRUE

/// How long after the crystal is lost the chamber has to stay whole before a shard is ordered: the blast's damage lands
/// over the next moments, and only then do the engineers know what to put back
#define AMAS_SHARD_SETTLE (2 MINUTES)

/// Whether a shard is on its way: an order on the shuttle, or a shard already on the station
/datum/controller/subsystem/amas/proc/shard_coming()
	var/datum/supply_order/order = shard_order?.resolve()
	if(order && (order in SSshuttle.shopping_list))
		return TRUE
	return !isnull(amas_replacement_shard())

/// Buys a supermatter shard on Engineering's budget, delivered to engineering. Returns TRUE if the order went out.
/datum/controller/subsystem/amas/proc/order_shard(mob/living/worker)
	if(job_has_players(list(/datum/job/chief_engineer)))
		shard_order_blocker = "the Chief Engineer is on duty and decides what engineering buys"
		return FALSE
	var/datum/supply_pack/pack = SSshuttle.supply_packs[/datum/supply_pack/engine/supermatter_shard]
	var/datum/bank_account/department/budget = SSeconomy.get_dep_account(ACCOUNT_ENG)
	if(!pack || !budget)
		shard_order_blocker = "cargo does not stock shards"
		return FALSE
	if(!budget.has_money(pack.get_cost()))
		shard_order_blocker = "the Engineering budget cannot cover a shard"
		return FALSE
	var/datum/job_department/engineering = SSjob.get_department_type(/datum/job_department/engineering)
	var/destination
	for(var/delivery_area_type in engineering?.department_delivery_areas)
		if(GLOB.areas_by_type[delivery_area_type])
			destination = delivery_area_type
			break
	var/datum/supply_order/order = new(
		pack = pack,
		orderer = ai_core?.name || "AMAS Core",
		orderer_rank = "AMAS Core",
		orderer_ckey = null,
		reason = "Replacing the lost supermatter, with no Chief Engineer on duty",
		paying_account = budget,
		department_destination = destination,
		coupon = null,
		manifest_can_fail = FALSE,
	)
	// The crate locks to the Chief Engineer. With none on duty the core keys it to engineering, which it bought it for.
	order.amas_crate_access = list(ACCESS_ENGINEERING)
	SSshuttle.shopping_list += order
	shard_order = WEAKREF(order)
	shard_order_blocker = null
	shards_ordered++
	log_game("AMAS: [worker ? worker.real_name : "the AMAS core"] bought [pack.name] for [pack.get_cost()] credits from the Engineering budget to replace the lost supermatter.")
	return TRUE

/**
 * Orders the new shard once the bombed chamber is whole again: walls, windows, pipe, cable and every machine back.
 * Ordering sooner would only leave a crystal waiting beside a chamber it cannot run in.
 */
/datum/amas_task/order_shard
	name = "Ordering a new supermatter shard"
	work_time = 4 SECONDS

/datum/amas_task/order_shard/get_candidates()
	return SSamas.engine_spot ? list(SSamas.engine_spot) : list()

/datum/amas_task/order_shard/needs_job(turf/spot)
	if(!amas_may_run_engine() || !amas_engine_lost() || SSamas.shard_coming())
		return FALSE
	if(world.time < SSamas.engine_lost_at + AMAS_SHARD_SETTLE)
		return FALSE
	return !length(amas_engine_rebuild_blockers())

/datum/amas_task/order_shard/describe()
	return "checking over the supermatter chamber and ordering a new shard"

/datum/amas_task/order_shard/callout_line()
	return "Chamber's whole again. Ordering a new shard."

/datum/amas_task/order_shard/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] looks over the rebuilt chamber and keys in an order."))

/datum/amas_task/order_shard/do_job(mob/living/worker)
	if(!needs_job(target))
		return
	if(!SSamas.order_shard(worker))
		brain.log_activity("The supermatter chamber is whole again, but I could not order a shard: [SSamas.shard_order_blocker].")
		brain.skip_until[REF(target)] = world.time + 5 MINUTES
		return
	brain.log_activity("The supermatter chamber is whole again. Ordered a new shard on the Engineering budget.")
	SSamas.dispatch_radio(worker, "Shard's on order for the supermatter chamber.", RADIO_CHANNEL_ENGINEERING)

/**
 * Hauls the shard's crate into the chamber, opens it where the old crystal stood and bolts the shard down. The crate,
 * not the shard, gets dragged: a shard bumped on the way would turn its hauler to dust. A shard already out of its
 * crate is left for a player to move.
 */
/datum/amas_task/set_shard
	name = "Setting the new shard in place"
	continuous = TRUE
	work_time = 3 SECONDS
	tool_type = /obj/item/wrench
	/// FETCH or HAUL
	var/step
	/// The shard we are setting, and the crate it came in
	var/obj/machinery/power/supermatter_crystal/shard/shard
	var/obj/structure/closet/crate/crate

/datum/amas_task/set_shard/Destroy()
	shard = null
	crate = null
	return ..()

/// The shard's crate: a shard in a crate has no level of its own to path to, the crate does
/datum/amas_task/set_shard/get_candidates()
	var/obj/machinery/power/supermatter_crystal/shard/found = amas_replacement_shard()
	return (found && istype(found.loc, /obj/structure/closet/crate)) ? list(found.loc) : list()

/datum/amas_task/set_shard/needs_job(obj/structure/closet/crate/candidate)
	var/obj/machinery/power/supermatter_crystal/shard/inside = locate() in candidate
	if(isnull(inside) || inside.is_main_engine || !amas_may_run_engine() || !amas_engine_lost())
		return FALSE
	// The crystal's tile has to be clear for it, and the chamber whole
	if(length(amas_engine_rebuild_blockers()))
		return FALSE
	for(var/atom/movable/thing as anything in SSamas.engine_spot)
		if(thing.density && !ismob(thing) && thing != candidate)
			return FALSE
	return TRUE

/datum/amas_task/set_shard/pick_target()
	. = ..()
	if(.)
		crate = target
		shard = locate() in crate
		return !isnull(plan())

/datum/amas_task/set_shard/claim_key()
	return crate

/datum/amas_task/set_shard/still_needed()
	if(QDELETED(shard) || QDELETED(crate) || shard.loc != crate || !needs_job(crate))
		return FALSE
	return !isnull(plan())

/datum/amas_task/set_shard/can_keep_working()
	return !QDELETED(shard) && !QDELETED(crate)

/datum/amas_task/set_shard/action_key()
	return "[step]|[REF(target)]"

/// Points the task at the crate to fetch, or at the crystal's tile once we drag it. Returns the step.
/datum/amas_task/set_shard/proc/plan()
	if(QDELETED(crate) || QDELETED(shard) || shard.loc != crate)
		return null
	if(brain.body.pulling == crate)
		step = SHARD_STEP_HAUL
		target = SSamas.engine_spot
		return step
	if(crate.anchored || (crate.pulledby && crate.pulledby != brain.body))
		return null
	step = SHARD_STEP_FETCH
	target = crate
	return step

/// While hauling, stand beside the crystal's tile, not on it: the shard comes out of its crate there
/datum/amas_task/set_shard/interaction_spot(atom/thing)
	if(step != SHARD_STEP_HAUL)
		return null
	var/turf/best
	for(var/turf/open/beside in get_adjacent_open_turfs(SSamas.engine_spot))
		if(beside.is_blocked_turf(exclude_mobs = TRUE) || !amas_in_engine(beside))
			continue
		if(isnull(best) || get_dist(brain.body, beside) < get_dist(brain.body, best))
			best = beside
	return best

/datum/amas_task/set_shard/describe()
	if(step == SHARD_STEP_HAUL)
		return "hauling a supermatter shard into [get_area_name(SSamas.engine_spot, TRUE)]"
	return "collecting the new supermatter shard"

/datum/amas_task/set_shard/callout_line()
	return "Got the new shard. Setting it in the chamber."

/datum/amas_task/set_shard/on_end(mob/living/worker)
	if(worker && crate && worker.pulling == crate)
		worker.stop_pulling()

/datum/amas_task/set_shard/do_job(mob/living/worker)
	switch(step)
		if(SHARD_STEP_FETCH)
			if(crate.locked)
				if(!crate.allowed(worker))
					brain.log_activity("Could not open the shard's crate: no access to [crate].")
					brain.skip_until[REF(shard)] = world.time + 5 MINUTES
					return
				crate.togglelock(worker, silent = TRUE)
			worker.start_pulling(crate)
			if(worker.pulling == crate)
				worker.visible_message(span_notice("[worker] takes hold of [crate]."))
		if(SHARD_STEP_HAUL)
			var/turf/heart = SSamas.engine_spot
			if(get_dist(worker, heart) > 1)
				return
			worker.stop_pulling()
			crate.forceMove(heart)
			// Forced past cargo's delivery lock: engineering signs for it here, in the chamber it was bought for
			if(!crate.open(worker, force = TRUE))
				return
			if(shard.loc != heart)
				return
			shard.set_anchored(TRUE)
			shard.moveable = FALSE
			// The empty crate comes back out with us, clear of the crystal
			crate.forceMove(get_turf(worker))
			crate.close(worker)
			amas_make_main_engine(shard)
			SSamas.shards_placed++
			playsound(shard, 'sound/items/tools/ratchet.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] opens [crate] over the chamber's heart and bolts [shard] down."))
			brain.log_activity("Set a new supermatter shard where the old crystal stood in [get_area_name(heart, TRUE)].")
			log_game("AMAS: [worker.real_name] set a replacement supermatter shard at [AREACOORD(heart)].")
			shard.investigate_log("was set in place as the station's engine by AMAS ([worker.real_name]).", INVESTIGATE_ENGINE)
			step = null

/// Makes a crystal the station's engine, so the startup job and the engine watch take it on, with a clean slate
/proc/amas_make_main_engine(obj/machinery/power/supermatter_crystal/crystal)
	crystal.is_main_engine = TRUE
	GLOB.main_supermatter_engine = crystal
	SSamas.engine_spot = get_turf(crystal)
	SSamas.engine_trips = 0
	SSamas.engine_tripped_at = 0
	SSamas.engine_plan = null
	SSamas.engine_plan_skipped = FALSE
	SSamas.note_engine_room()

#undef AMAS_SHARD_SETTLE
#undef SHARD_STEP_FETCH
#undef SHARD_STEP_HAUL
