/// The janitor automaton: works the station one room at a time, mopping and picking up litter, then moves on to the nearest room due a visit
/datum/amas_brain/janitor
	name = "Janitor automaton"
	department = DEPARTMENT_SERVICE
	task_types = list(
		/datum/amas_task/exterminate,
		/datum/amas_task/empty_trash,
		/datum/amas_task/start_recycling,
		/datum/amas_task/clear_debris,
		/datum/amas_task/pick_up_trash,
		/datum/amas_task/clean_mess,
		/datum/amas_task/clear_cobweb,
		/datum/amas_task/patrol/sweep,
	)
	/// The room we are cleaning now. We finish it before we go anywhere else.
	var/area/work_room

/// The mop and the trash bag go back in hand after a tool switch, so they are never dropped to free one
/datum/amas_brain/janitor/keeps_in_hand(obj/item/held)
	return istype(held, /obj/item/mop) || istype(held, /obj/item/storage/bag/trash)

/// The janitor automaton brings its own advanced mop, which wets itself, so it needs no bucket on its rounds
/datum/amas_brain/janitor/setup_body()
	if(!ishuman(body) || (locate(/obj/item/mop) in body.get_all_contents()))
		return
	var/obj/item/mop/advanced/mop = new(body)
	mop.reagents.add_reagent(/datum/reagent/water, mop.max_reagent_volume)
	if(!body.put_in_hands(mop))
		mop.forceMove(body.drop_location())
	if(!(locate(/obj/item/storage/bag/trash) in body.get_all_contents()))
		stow_gear(new /obj/item/storage/bag/trash(body))

/// The janitor cyborg: the same mopping and rounds, with trips to a charger
/datum/amas_brain/janitor/unit
	name = "Janitor unit"
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/exterminate,
		/datum/amas_task/empty_trash,
		/datum/amas_task/start_recycling,
		/datum/amas_task/clear_debris,
		/datum/amas_task/pick_up_trash,
		/datum/amas_task/clean_mess,
		/datum/amas_task/clear_cobweb,
		/datum/amas_task/patrol/sweep,
	)

/// When each station room last had a janitor walk through it, keyed by area. Shared by every janitor, so two of them split the rounds.
/datum/controller/subsystem/amas/var/list/swept_rooms = list()

/// A spot to walk to in each station room, keyed by area, so the rounds do not pick a new random tile every time
/datum/controller/subsystem/amas/var/list/room_spots = list()

/// A free, safe floor tile in the room for a janitor to walk to, kept between visits
/proc/amas_room_spot(area/room)
	var/turf/spot = SSamas.room_spots[room]
	if(isnull(spot) || spot.is_blocked_turf(exclude_mobs = TRUE) || !amas_turf_is_safe(spot))
		spot = get_safe_random_station_turf(list(room.type))
		SSamas.room_spots[room] = spot
	return spot

/**
 * A janitor's rounds: once the room it is in is clean, it moves on to the nearest room nobody has cleaned for a while.
 * Going to the nearest room keeps it working one part of the station at a time, rather than crossing the station
 * for every mess. When every room had a visit lately, it goes to the one that waited longest.
 */
/datum/amas_task/patrol/sweep
	name = "Doing the rounds"

/datum/amas_task/patrol/sweep/pick_target()
	var/turf/here = get_turf(brain.body)
	var/list/scored = list()
	for(var/area_type in GLOB.the_station_areas)
		var/area/room = GLOB.areas_by_type[area_type]
		if(isnull(room) || !amas_is_kept_area(room) || room == get_area(here))
			continue
		var/turf/spot = amas_room_spot(room)
		if(isnull(spot) || spot.z != here.z)
			continue
		var/swept_at = SSamas.swept_rooms[room]
		// A room due a visit scores by distance. One visited lately scores after all of those, oldest visit first.
		if(isnull(swept_at) || world.time - swept_at >= AMAS_JANITOR_ROOM_REST)
			scored[room] = get_dist(here, spot) + rand(0, 3)
		else
			scored[room] = 10000 + swept_at
	sortTim(scored, GLOBAL_PROC_REF(cmp_numeric_asc), associative = TRUE)
	var/tries = 0
	for(var/area/room as anything in scored)
		if(++tries > 10)
			break
		var/turf/spot = SSamas.room_spots[room]
		if(!brain.is_reachable(spot))
			continue
		// Mark it now so another janitor takes a different room
		SSamas.swept_rooms[room] = world.time
		target = spot
		var/datum/amas_brain/janitor/janitor = brain
		if(istype(janitor))
			janitor.work_room = room
		return TRUE
	return FALSE

/datum/amas_task/patrol/sweep/describe()
	return "doing the rounds in [get_area_name(target, TRUE)]"

/datum/amas_task/patrol/sweep/brief()
	return "Cleaning rounds ([get_area_name(target, TRUE)])"

/**
 * Mops up a messy tile.
 *
 * The janitor only notices messes it is close to, like a person would. Patrolling the halls brings it to the rest.
 */
/datum/amas_task/clean_mess
	name = "Mopping a mess"
	work_time = 4 SECONDS
	tool_type = /obj/item/mop

/datum/amas_task/clean_mess/get_candidates()
	var/list/in_room = list()
	var/area/room = amas_janitor_room(brain)
	if(room)
		for(var/turf/messy as anything in amas_messy_turfs())
			if(messy.loc == room)
				in_room += messy
	if(length(in_room))
		return in_room
	// The room is done: only messes in plain sight on the way to the next one
	var/list/seen = list()
	var/datum/amas_brain/janitor/janitor = brain
	for(var/obj/effect/decal/cleanable/mess in view(AMAS_JANITOR_SIGHT, brain.body))
		if(mess.is_mopped && isturf(mess.loc) && amas_is_kept_area(get_area(mess)) && !(istype(janitor) && janitor.on_break_from(get_area(mess))))
			seen |= mess.loc
	return seen

/datum/amas_task/clean_mess/needs_job(turf/messy)
	for(var/obj/effect/decal/cleanable/mess in messy)
		if(mess.is_mopped)
			return TRUE
	return FALSE

/// A mess it cannot get to ends the visit to that room, rather than pinning the janitor there trying for it. Bomb soak:
/// a janitor stood in the Theater for 18 minutes, failing over and over to reach a spot behind the stage.
/datum/amas_task/clean_mess/on_unreachable(mob/living/worker)
	var/datum/amas_brain/janitor/janitor = brain
	if(!istype(janitor))
		return
	var/area/room = get_area(target)
	janitor.room_breaks[room] = world.time + AMAS_JANITOR_ROOM_BREAK
	SSamas.swept_rooms[room] = world.time
	if(janitor.work_room == room)
		janitor.work_room = null

/datum/amas_brain/janitor
	/// Rooms this janitor leaves alone for a while after it could not reach a mess there, to when
	var/list/room_breaks = list()

/// Whether a janitor is leaving a room alone for now
/datum/amas_brain/janitor/proc/on_break_from(area/room)
	return room_breaks[room] && world.time < room_breaks[room]

/datum/amas_task/clean_mess/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] starts mopping up the mess on [target]."))

/datum/amas_task/clean_mess/do_job(mob/living/worker)
	var/turf/messy = target
	messy.wash(CLEAN_SCRUB)
	playsound(messy, 'sound/effects/slosh.ogg', 25, TRUE)
	worker.visible_message(span_notice("[worker] mops [messy] clean."))
	// The mop leaves the floor wet, like anyone's mop. A cyborg tops its mop up from its own water tank.
	var/obj/item/mop/mop = locate() in worker.held_items
	if(isnull(mop))
		return
	if(iscyborg(worker) && mop.reagents.total_volume < 5)
		mop.reagents.add_reagent(/datum/reagent/water, mop.reagents.maximum_volume - mop.reagents.total_volume)
	if(mop.reagents.total_volume >= 1)
		mop.reagents.expose(messy, TOUCH, 10)
		mop.reagents.remove_all(1)

/**
 * Brushes down cobwebs the janitor sees on its rounds. A mop does not lift them off the wall, so the janitor reaches
 * up and wipes each one away by hand, mapped ones included: nobody leaves a cobweb up on purpose.
 */
/datum/amas_task/clear_cobweb
	name = "Clearing a cobweb"
	work_time = 2 SECONDS

/datum/amas_task/clear_cobweb/get_candidates()
	var/list/found = list()
	for(var/obj/effect/decal/cleanable/cobweb/web in view(AMAS_JANITOR_SIGHT, brain.body))
		if(isturf(web.loc) && amas_is_kept_area(get_area(web)))
			found += web
	return found

/datum/amas_task/clear_cobweb/needs_job(obj/effect/decal/cleanable/cobweb/web)
	return !QDELETED(web) && isturf(web.loc)

/datum/amas_task/clear_cobweb/describe()
	return "clearing a cobweb in [get_area_name(target, TRUE)]"

/datum/amas_task/clear_cobweb/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] reaches up to brush away [target]."))

/datum/amas_task/clear_cobweb/do_job(mob/living/worker)
	var/obj/effect/decal/cleanable/cobweb/web = target
	if(QDELETED(web))
		return
	worker.visible_message(span_notice("[worker] wipes [web] away."))
	playsound(web, 'sound/effects/shovel_dig.ogg', 15, TRUE)
	qdel(web)

/**
 * Deals with mice and other vermin the janitor sees on its rounds, the way a janitor would: a stomp, and the remains go in the bin.
 * Tame vermin, like a mouse someone fed cheese, are somebody's pet and are left alone.
 */
/datum/amas_task/exterminate
	name = "Exterminating vermin"
	continuous = TRUE

/datum/amas_task/exterminate/get_candidates()
	var/list/found = list()
	for(var/mob/living/creature in view(AMAS_JANITOR_NOTICE_RANGE, brain.body))
		found += creature
	return found

/datum/amas_task/exterminate/needs_job(mob/living/creature)
	if(creature.stat == DEAD || !amas_is_vermin(creature) || HAS_TRAIT(creature, TRAIT_TAMED) || creature.has_faction(list(FACTION_NEUTRAL, FACTION_STATION)))
		return FALSE
	return isturf(creature.loc) && amas_is_kept_area(get_area(creature))

/datum/amas_task/exterminate/still_needed()
	if(QDELETED(target) || !needs_job(target))
		return FALSE
	return target in view(AMAS_JANITOR_NOTICE_RANGE, brain.body)

/datum/amas_task/exterminate/describe()
	return "exterminating \a [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/exterminate/brief()
	return "Pest control ([get_area_name(target, TRUE)])"

/datum/amas_task/exterminate/do_job(mob/living/worker)
	var/mob/living/creature = target
	if(iscyborg(worker))
		worker.visible_message(span_warning("[worker] swats [creature] flat!"), span_notice("You swat [creature] flat."))
	else
		worker.visible_message(span_warning("[worker] stomps on [creature]!"), span_notice("You stomp on [creature]."))
	playsound(creature, 'sound/effects/blob/attackblob.ogg', 40, TRUE)
	if(istype(creature, /mob/living/basic/mouse))
		var/mob/living/basic/mouse/mouse = creature
		mouse.splat()
	else
		creature.death()
	brain.log_activity("Killed \a [creature] in [get_area_name(creature, TRUE)].")
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(amas_bin_remains), worker, creature), 1 SECONDS)

/// Remains that stay a mob, like a dead cockroach, are scooped away. A dead mouse turns into an item, and the trash pickup bags that.
/proc/amas_bin_remains(mob/living/worker, mob/living/creature)
	if(QDELETED(creature) || creature.stat != DEAD || QDELETED(worker) || get_dist(worker, creature) > 1)
		return
	worker.visible_message(span_notice("[worker] scoops up what is left of [creature] and bins it."))
	qdel(creature)

/// The room a janitor is working, if it is one
/proc/amas_janitor_room(datum/amas_brain/brain)
	var/datum/amas_brain/janitor/janitor = brain
	if(!istype(janitor))
		return get_area(brain.body)
	if(isnull(janitor.work_room))
		var/area/here = get_area(brain.body)
		if(amas_is_kept_area(here) && !janitor.on_break_from(here))
			janitor.work_room = here
	return janitor.work_room

/// Whether an item lying around is litter a janitor should bag: wrappers, butts, dead mice, broken glass and drained bottles and cans on the floor.
/// Anything on a table or in a container is somebody's, so it stays. Trash already in the waste system stays too:
/// anything on a conveyor belt, and anything in the delivery office or the waste disposal room.
/proc/amas_is_litter(obj/item/thing)
	if(!isturf(thing.loc) || thing.anchored || HAS_TRAIT(thing, TRAIT_NODROP))
		return FALSE
	if(locate(/obj/structure/table) in thing.loc)
		return FALSE
	if(locate(/obj/machinery/conveyor) in thing.loc)
		return FALSE
	var/area/place = get_area(thing)
	if(istype(place, /area/station/cargo/sorting) || istype(place, /area/station/maintenance/disposal))
		return FALSE
	if(istype(thing, /obj/item/trash) || istype(thing, /obj/item/cigbutt) || istype(thing, /obj/item/food/deadmouse) || istype(thing, /obj/item/broken_bottle) || istype(thing, /obj/item/paper/crumpled) || istype(thing, /obj/item/shard))
		return TRUE
	if(istype(thing, /obj/item/reagent_containers/cup/glass/bottle) || istype(thing, /obj/item/reagent_containers/cup/soda_cans))
		return thing.reagents?.total_volume <= AMAS_LITTER_DREGS
	return FALSE

/// The trash bag a janitor carries, or null
/proc/amas_trash_bag(mob/living/worker)
	if(iscyborg(worker))
		var/mob/living/silicon/robot/unit = worker
		return locate(/obj/item/storage/bag/trash) in unit.model?.modules
	return locate(/obj/item/storage/bag/trash) in worker.get_all_contents()

/**
 * Picks up litter into the trash bag: in the room being cleaned, and anything in plain sight on the way.
 */
/datum/amas_task/pick_up_trash
	name = "Picking up trash"
	tool_type = /obj/item/storage/bag/trash

/datum/amas_task/pick_up_trash/get_candidates()
	var/list/found = list()
	var/area/room = amas_janitor_room(brain)
	for(var/obj/item/thing in view(AMAS_JANITOR_SIGHT, brain.body))
		if(get_area(thing) == room || amas_is_kept_area(get_area(thing)))
			found += thing
	return found

/datum/amas_task/pick_up_trash/needs_job(obj/item/thing)
	if(!amas_is_litter(thing))
		return FALSE
	var/obj/item/storage/bag/trash/bag = amas_trash_bag(brain.body)
	return !isnull(bag) && bag.atom_storage.can_insert(thing, brain.body, messages = FALSE)

/datum/amas_task/pick_up_trash/describe()
	return "picking up trash in [get_area_name(target, TRUE)]"

/datum/amas_task/pick_up_trash/brief()
	return "Trash ([get_area_name(target, TRUE)])"

/datum/amas_task/pick_up_trash/do_job(mob/living/worker)
	var/obj/item/storage/bag/trash/bag = amas_trash_bag(worker)
	var/obj/item/thing = target
	if(isnull(bag) || QDELETED(thing) || !isturf(thing.loc))
		return
	bag.atom_storage.attempt_insert(thing, worker, messages = FALSE)
	// Sweep up whatever else lies on the same tile in one go, the way a bag scoops
	for(var/obj/item/more in thing.loc)
		if(amas_is_litter(more) && bag.atom_storage.can_insert(more, worker, messages = FALSE))
			bag.atom_storage.attempt_insert(more, worker, messages = FALSE)

/**
 * Takes a full trash bag to the nearest disposal bin and empties it in, the way a janitor would.
 * The bins in the delivery office and the waste disposal room are left alone: one feeds the mail, the other the recycler.
 */
/datum/amas_task/empty_trash
	name = "Taking out the trash"
	tool_type = /obj/item/storage/bag/trash

/datum/amas_task/empty_trash/pick_target()
	var/obj/item/storage/bag/trash/bag = amas_trash_bag(brain.body)
	if(isnull(bag) || !length(bag.contents))
		return FALSE
	// Full, or the room is done and the bag is getting heavy
	var/datum/storage/bag_storage = bag.atom_storage
	var/full = length(bag.contents) >= bag_storage.max_slots - 2
	if(!full && length(bag.contents) < bag_storage.max_slots / 2)
		return FALSE
	return ..()

/datum/amas_task/empty_trash/get_candidates()
	return SSmachines.get_machines_by_type(/obj/machinery/disposal/bin)

/datum/amas_task/empty_trash/needs_job(obj/machinery/disposal/bin/bin)
	if(!istype(bin) || !bin.anchored || bin.machine_stat & (BROKEN|NOPOWER))
		return FALSE
	var/area/place = get_area(bin)
	return !istype(place, /area/station/cargo/sorting) && !istype(place, /area/station/maintenance/disposal)

/datum/amas_task/empty_trash/describe()
	return "taking out the trash at [get_area_name(target, TRUE)]"

/datum/amas_task/empty_trash/brief()
	return "Taking out the trash ([get_area_name(target, TRUE)])"

/datum/amas_task/empty_trash/do_job(mob/living/worker)
	var/obj/item/storage/bag/trash/bag = amas_trash_bag(worker)
	var/obj/machinery/disposal/bin/bin = target
	if(isnull(bag))
		return
	worker.visible_message(span_notice("[worker] empties [bag] into [bin]."))
	bin.item_interaction(worker, bag)
	brain.log_activity("Emptied the trash bag into the bin in [get_area_name(bin, TRUE)].")

/// Bound the shared list to recent sightings. Refresh it from actual crew vision.
/datum/controller/subsystem/amas
	var/list/vine_reports = list()
	var/list/vine_tools = list()
	var/next_vine_alert = 0

	var/active_vines = 0

/obj/structure/spacevine/Initialize(mapload)
	. = ..()
	if(SSamas)
		SSamas.active_vines++

/obj/structure/spacevine/Destroy()
	if(SSamas)
		SSamas.active_vines--
	SSamas?.vine_reports?.Remove(src)
	return ..()

/obj/item/scythe/Initialize(mapload)
	. = ..()
	if(SSamas)
		SSamas.vine_tools |= src

/obj/item/scythe/Destroy()
	SSamas?.vine_tools?.Remove(src)
	return ..()

/datum/controller/subsystem/amas/proc/loose_scythe()
	for(var/obj/item/scythe/tool as anything in vine_tools)
		if(isturf(tool.loc) && is_station_level(tool.z) && istype(get_area(tool), /area/station/service) && !tool.anchored && !tool.pulledby)
			return tool
	return null

/datum/amas_brain
	var/next_vine_survey = 0
	var/next_vine_response = 0

/datum/amas_brain/proc/survey_vines()
	if(!isturf(body.loc) || !is_station_level(body.z))
		return
	for(var/obj/structure/spacevine/vine in view(6, body))
		if(!length(SSamas.vine_reports) && world.time >= SSamas.next_vine_alert)
			SSamas.next_vine_alert = world.time + 1 MINUTES
			SSamas.dispatch_radio(body, "Space vines in [get_area_name(vine, TRUE)]. Requesting vine control.", null)
		if(length(SSamas.vine_reports) < 64)
			SSamas.vine_reports |= vine
		else
			break

/datum/amas_brain/proc/vine_response()
	if(body.health < body.maxHealth * 0.6 || (iscyborg(body) && get_charge_percent() < AMAS_RECHARGE_URGENT))
		return null
	var/specialist = istype(src, /datum/amas_brain/janitor) || istype(src, /datum/amas_brain/botany)
	var/officer = type == /datum/amas_brain/security || type == /datum/amas_brain/security/unit
	// Engineers and atmospheric technicians burn vines back with their welders, the quickest way there is.
	// Snapshot 81: vines kept spreading while only the janitor, the botanist and officers with lasers went after them.
	var/welder_crew = (istype(src, /datum/amas_brain/engineering) || istype(src, /datum/amas_brain/atmospherics)) && vine_welder()
	if(!specialist && !officer && !welder_crew && (!ishuman(body) || !prob(20)))
		return null
	if(specialist && ishuman(body) && !(locate(/obj/item/scythe) in body.get_all_contents()))
		var/datum/amas_task/fetch_scythe/fetch = new(src)
		if(fetch.pick_target())
			return fetch
		qdel(fetch)
		if(istype(src, /datum/amas_brain/janitor) && world.time >= next_order_check)
			var/datum/amas_task/order = supply_work()
			if(order)
				return order
	if(!vine_weapon())
		return null
	var/datum/amas_task/cut_vines/cut = new(src)
	if(cut.pick_target())
		return cut
	qdel(cut)
	return null

/datum/amas_brain/proc/vine_weapon()
	if(istype(src, /datum/amas_brain/security))
		var/mob/living/silicon/robot/unit = body
		var/list/kit = iscyborg(body) ? unit.model?.modules : body.get_all_contents()
		for(var/obj/item/gun/energy/laser in kit)
			if(amas_gun_has_mode(laser, TRUE) && laser.can_shoot())
				return laser
	for(var/obj/item/tool in body.get_all_contents())
		if(istype(tool, /obj/item/scythe))
			return tool
	// A lit welder burns a vine away in one pass
	var/obj/item/weldingtool/welder = vine_welder()
	if(welder)
		return welder
	for(var/obj/item/tool in body.held_items)
		if(tool.force >= 8 && tool.get_sharpness() && !istype(tool, /obj/item/gun))
			return tool
	return null

/// A welding tool we carry with fuel enough to burn some vines, or null
/datum/amas_brain/proc/vine_welder()
	var/mob/living/silicon/robot/unit = body
	var/list/kit = iscyborg(body) ? unit.model?.modules : body.get_all_contents()
	for(var/obj/item/weldingtool/welder in kit)
		if(welder.get_fuel() >= 5)
			return welder
	return null

/datum/amas_task/fetch_scythe
	name = "Collecting a scythe"

/datum/amas_task/fetch_scythe/get_candidates()
	return SSamas.vine_tools

/datum/amas_task/fetch_scythe/needs_job(obj/item/scythe/tool)
	return length(SSamas.vine_reports) && isturf(tool.loc) && !tool.anchored && !tool.pulledby && (istype(get_area(tool), /area/station/service) || (tool in view(6, brain.body)))

/datum/amas_task/fetch_scythe/do_job(mob/living/worker)
	if(!brain.take_supply(target))
		brain.skip_until[REF(target)] = world.time + 30 SECONDS

/datum/amas_task/cut_vines
	name = "Clearing space vines"
	continuous = TRUE
	var/attempts = 0
	var/obj/item/equipment
	work_time = 1 SECONDS

/datum/amas_task/cut_vines/get_candidates()
	equipment = brain.vine_weapon()
	return SSamas.vine_reports

/datum/amas_task/cut_vines/still_needed()
	equipment = brain.vine_weapon()
	return equipment && ..()

/datum/amas_task/cut_vines/Destroy()
	equipment = null
	return ..()

/datum/amas_task/cut_vines/needs_job(obj/structure/spacevine/vine)
	if(!isturf(vine.loc) || (locate(/datum/spacevine_mutation/explosive) in vine.mutations) || (locate(/datum/spacevine_mutation/radioactive) in vine.mutations))
		return FALSE
	var/obj/item/tool = equipment || brain.vine_weapon()
	if(!tool)
		return FALSE
	if(istype(tool, /obj/item/gun/energy))
		return TRUE
	if(locate(/datum/spacevine_mutation/thorns) in vine.mutations)
		return FALSE
	if(istype(tool, /obj/item/scythe))
		var/obj/item/scythe/blade = tool
		for(var/obj/structure/spacevine/nearby in range(max(1, blade.hit_range), vine))
			if((locate(/datum/spacevine_mutation/explosive) in nearby.mutations) || (locate(/datum/spacevine_mutation/radioactive) in nearby.mutations))
				return FALSE
	return TRUE

/datum/amas_task/cut_vines/proc/ready_weapon()
	var/obj/item/tool = brain.vine_weapon()
	if(!tool)
		return null
	if(!(tool in brain.body.held_items))
		if(iscyborg(brain.body))
			if(!amas_hold_module(brain.body, tool))
				return null
		else if(!brain.free_a_hand() || !brain.body.put_in_hands(tool))
			return null
	var/obj/item/weldingtool/welder = tool
	if(istype(welder) && !welder.isOn())
		welder.switched_on(brain.body)
		if(!welder.isOn())
			return null
	return tool

/datum/amas_task/cut_vines/act_from_range(mob/living/worker)
	if(get_dist(worker, target) > 6 || !(target in view(6, worker)) || !istype(brain.vine_weapon(), /obj/item/gun/energy))
		return FALSE
	for(var/turf/spot as anything in get_line(worker, target))
		if(spot.density)
			return FALSE
		for(var/mob/living/bystander in spot)
			if(bystander != worker)
				return FALSE
		for(var/obj/obstacle in spot)
			if(obstacle.density && obstacle != target)
				return FALSE
	var/obj/item/gun/energy/laser = ready_weapon()
	if(!istype(laser))
		return FALSE
	amas_set_gun_mode(laser, TRUE)
	var/obj/item/ammo_casing/energy/shot = laser.ammo_type[laser.select]
	if(!shot?.harmful || !laser.try_fire_gun(target, worker))
		return FALSE
	brain.stop_moving()
	note_attempt()
	return TRUE

/// Some growths need more than one hit. Leave resistant ones for another crew member.
/datum/amas_task/cut_vines/proc/note_attempt()
	if(!QDELETED(target) && ++attempts >= 8)
		brain.skip_until[REF(target)] = world.time + 30 SECONDS
		target = null

/datum/amas_task/cut_vines/do_job(mob/living/worker)
	var/obj/item/tool = ready_weapon()
	if(!tool || istype(tool, /obj/item/gun))
		brain.skip_until[REF(target)] = world.time + 10 SECONDS
		target = null
		return
	worker.face_atom(target)
	tool.melee_attack_chain(worker, target)
	note_attempt()

/datum/amas_task/cut_vines/on_end(mob/living/worker)
	// A welder left burning eats its fuel and can set things alight
	var/mob/living/silicon/robot/unit = worker
	var/list/kit = iscyborg(worker) ? unit.model?.modules : worker?.get_all_contents()
	for(var/obj/item/weldingtool/welder in kit)
		if(welder.isOn())
			welder.switched_off()
	return ..()

/**
 * The waste line: what goes down a disposal bin lands at the outlet in the waste disposal room, and the belt there
 * carries it through the recycler. The belt starts the shift switched off. A janitor switches it on once the recycler
 * has been fitted with better parts than it came with, since a stock recycler wastes most of what it takes in.
 * (Aeri's playtest notes, Dec 30: blast debris goes through disposals, and the recycler is upgraded before it runs.)
 *
 * A janitor switches the belt on once a shift. If somebody switches it off again, it stays off.
 */
/datum/amas_task/start_recycling
	name = "Starting the recycler"
	work_time = 1 SECONDS

/datum/controller/subsystem/amas
	/// Waste line levers an AMAS unit switched on this shift, so one somebody turned off again is left alone
	var/list/obj/machinery/conveyor_switch/recycling_started = list()

/// Whether a recycler runs on better parts than it came with
/proc/amas_recycler_upgraded(obj/machinery/recycler/recycler)
	for(var/datum/stock_part/part in recycler.component_parts)
		if(part.tier > 1)
			return TRUE
	for(var/obj/item/stock_parts/item in recycler.component_parts)
		if(item.rating > 1)
			return TRUE
	return FALSE

/// The ids of the belts that run through a recycler
/proc/amas_recycler_belt_ids(obj/machinery/recycler/recycler)
	. = list()
	for(var/turf/spot as anything in RANGE_TURFS(1, recycler))
		for(var/obj/machinery/conveyor/belt in spot)
			if(belt.id)
				. |= belt.id

/datum/amas_task/start_recycling/get_candidates()
	var/list/levers = list()
	for(var/obj/machinery/recycler/recycler as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/recycler))
		if(!is_station_level(recycler.z) || !istype(get_area(recycler), /area/station) || !recycler.anchored)
			continue
		if((recycler.machine_stat & (BROKEN|NOPOWER)) || recycler.panel_open || !amas_recycler_upgraded(recycler))
			continue
		for(var/id in amas_recycler_belt_ids(recycler))
			for(var/obj/machinery/conveyor_switch/lever in GLOB.conveyors_by_id[id])
				levers |= lever
	return levers

/datum/amas_task/start_recycling/needs_job(obj/machinery/conveyor_switch/lever)
	// A position of 0 is off
	if(QDELETED(lever) || lever.position || SSamas.recycling_started[lever])
		return FALSE
	// One lever per line: another lever on the same line that we already pulled means somebody stopped it since
	for(var/obj/machinery/conveyor_switch/other in GLOB.conveyors_by_id[lever.id])
		if(SSamas.recycling_started[other])
			return FALSE
	return TRUE

/datum/amas_task/start_recycling/describe()
	return "starting the recycler belt at [get_area_name(target, TRUE)]"

/datum/amas_task/start_recycling/brief()
	return "Starting the recycler ([get_area_name(target, TRUE)])"

/datum/amas_task/start_recycling/do_job(mob/living/worker)
	var/obj/machinery/conveyor_switch/lever = target
	if(!needs_job(lever))
		return
	if(iscyborg(worker))
		lever.attack_robot(worker)
	else
		lever.attack_hand(worker)
	if(!lever.position)
		return
	SSamas.recycling_started[lever] = TRUE
	worker.visible_message(span_notice("[worker] pulls [lever]."))
	brain.log_activity("Switched on the recycler belt at [get_area_name(lever, TRUE)].")
	log_game("AMAS: [worker.real_name] switched on the recycler belt at [AREACOORD(lever)].")
