/**
 * The captain automaton: a caretaker for the nuclear authentication disk while the station has no captain.
 *
 * It does very little. It takes the disk and keeps it on it, walking the bridge and the captain's rooms so the disk keeps
 * moving. Now and then it sits down for a while, and the disk goes still, so the lone operative still has a chance most
 * shifts but not every one. The moment a real captain is aboard it puts its belongings on a table in the captain's
 * quarters, walks to arrivals and leaves on the shuttle.
 */
/datum/amas_brain/captain
	name = "Captain automaton"
	department = DEPARTMENT_COMMAND
	can_doze = FALSE
	task_types = list(
		/datum/amas_task/take_nuke_disk,
		/datum/amas_task/captain_rest,
		/datum/amas_task/patrol,
	)
	/// Set once a real captain is aboard: we put our things away and leave
	var/retiring = FALSE
	/// The table in the captain's quarters our belongings go on
	var/obj/structure/table/stow_table
	/// world.time we may next sit down for a while
	var/next_rest_at = 0
	/// world.time we next look for a real captain
	var/next_captain_check = 0

/datum/amas_brain/captain/New()
	. = ..()
	next_rest_at = world.time + rand(AMAS_CAPTAIN_REST_GAP_MIN, AMAS_CAPTAIN_REST_GAP_MAX)

/datum/amas_brain/captain/Destroy()
	stow_table = null
	return ..()

/// The bridge, the captain's office and quarters, and the meeting rooms
/datum/amas_brain/captain/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/command/bridge) || ispath(area_type, /area/station/command/heads_quarters/captain) || ispath(area_type, /area/station/command/meeting_room))
			patrol_area_types += area_type
	return length(patrol_area_types) ? patrol_area_types : ..()

/// No ordinary recall: it stays all shift, until a real captain comes aboard
/datum/amas_brain/captain/check_recall()
	if(leaving)
		leave_station()
		return TRUE
	if(retiring)
		stow_belongings()
		return TRUE
	if(world.time < next_captain_check)
		return FALSE
	next_captain_check = world.time + AMAS_CAPTAIN_CHECK_INTERVAL
	if(!amas_player_captain_aboard())
		return FALSE
	start_retiring()
	return TRUE

/// A real captain is aboard: put our things away and go
/datum/amas_brain/captain/proc/start_retiring()
	retiring = TRUE
	end_task()
	body.say(amas_line("captain_handover"))
	log_activity("A captain came aboard. Stowing belongings and leaving.")
	log_game("AMAS: [body.real_name] is handing over to the new captain.")
	stow_belongings()

/// Walks to a table in the captain's quarters, leaves everything there but the clothes on its back, then heads off
/datum/amas_brain/captain/proc/stow_belongings()
	if(QDELETED(stow_table))
		stow_table = find_stow_table()
	if(isnull(stow_table))
		finish_retiring("no table in the captain's quarters, so it kept its things")
		return
	if(!body.Adjacent(stow_table))
		set_doing("Taking its belongings to [get_area_name(stow_table, TRUE)] for the new captain")
		if(!is_reachable(stow_table))
			finish_retiring("could not reach the captain's quarters, so it kept its things")
			return
		head_to(stow_table)
		return
	stop_moving()
	var/turf/table_turf = get_turf(stow_table)
	var/stowed = 0
	for(var/obj/item/belonging as anything in belongings_to_stow())
		if(put_down(belonging, table_turf))
			stowed++
	log_activity("Left [stowed] belongings on the table in [get_area_name(stow_table, TRUE)].")
	finish_retiring("a captain came aboard")

/datum/amas_brain/captain/proc/finish_retiring(reason)
	retiring = FALSE
	var/turf/arrivals = amas_arrivals_turf()
	if(arrivals)
		home = arrivals
	recall(reason)

/**
 * What goes on the table: the disk and everything carried or worn, but not the jumpsuit, shoes or ID. The ID gets it to
 * the shuttle through the doors, and leaves with it; the new captain has their own.
 */
/datum/amas_brain/captain/proc/belongings_to_stow()
	var/list/belongings = list()
	var/mob/living/carbon/human/captain = body
	if(!istype(captain))
		return belongings
	var/obj/item/card/id/our_id = captain.get_idcard(hand_first = FALSE)
	var/list/keep = list(captain.w_uniform, captain.shoes, captain.wear_id, our_id)
	for(var/obj/item/disk/nuclear/disk in captain.get_all_contents())
		belongings += disk
	for(var/obj/item/item as anything in captain.held_items + captain.get_equipped_items(INCLUDE_POCKETS))
		if(isnull(item) || (item in keep) || (item in belongings))
			continue
		belongings += item
	return belongings

/// Takes an item off us, from a hand, a slot or a bag, and puts it down here
/datum/amas_brain/captain/proc/put_down(obj/item/item, turf/destination)
	if(item.loc == body)
		return body.transferItemToLoc(item, destination)
	if(item.loc?.atom_storage)
		return item.loc.atom_storage.attempt_remove(item, destination)
	item.forceMove(destination)
	return TRUE

/// A free table in the captain's private quarters, else the captain's office
/datum/amas_brain/captain/proc/find_stow_table()
	for(var/area_type in list(/area/station/command/heads_quarters/captain/private, /area/station/command/heads_quarters/captain))
		var/obj/structure/table/best
		var/best_distance = INFINITY
		for(var/area/place as anything in GLOB.areas)
			if(!istype(place, area_type) || (area_type == /area/station/command/heads_quarters/captain && istype(place, /area/station/command/heads_quarters/captain/private)))
				continue
			for(var/turf/spot as anything in place.get_turfs_from_all_zlevels())
				var/obj/structure/table/table = locate() in spot
				if(isnull(table) || spot.z != body.z)
					continue
				var/distance = get_dist(body, table)
				if(distance < best_distance)
					best = table
					best_distance = distance
		if(best)
			return best
	return null

/// Whether a player is captain and on the station, alive and in their body
/proc/amas_player_captain_aboard()
	for(var/mob/living/carbon/human/person in GLOB.player_list)
		if(!person.client || person.stat == DEAD || !is_station_level(person.z))
			continue
		if(istype(person.mind?.assigned_role, /datum/job/captain))
			return TRUE
	return FALSE

/// The real nuclear disk on the station, if any
/proc/amas_station_nuke_disk()
	for(var/obj/item/disk/nuclear/disk as anything in SSpoints_of_interest.real_nuclear_disks)
		var/turf/where = get_turf(disk)
		if(where && is_station_level(where.z))
			return disk
	return null

/**
 * Picks up the nuclear disk when nobody has it: off a table, out of an open or unlocked locker. A disk someone carries
 * is theirs to look after.
 */
/datum/amas_task/take_nuke_disk
	name = "Taking the nuclear disk"

/datum/amas_task/take_nuke_disk/get_candidates()
	var/datum/amas_brain/captain/captain = brain
	if(captain.retiring)
		return list()
	var/obj/item/disk/nuclear/disk = amas_station_nuke_disk()
	return disk ? list(disk) : list()

/datum/amas_task/take_nuke_disk/needs_job(obj/item/disk/nuclear/disk)
	if(get(disk, /mob))
		return FALSE
	var/atom/holder = disk.loc
	if(isturf(holder))
		return TRUE
	// In a locker we can open
	if(istype(holder, /obj/structure/closet))
		var/obj/structure/closet/locker = holder
		return locker.opened || !locker.locked || locker.allowed(brain.body)
	return FALSE

/datum/amas_task/take_nuke_disk/still_needed()
	return !QDELETED(target) && needs_job(target)

/datum/amas_task/take_nuke_disk/do_job(mob/living/worker)
	var/obj/item/disk/nuclear/disk = target
	var/obj/structure/closet/locker = disk.loc
	if(istype(locker))
		if(locker.locked && locker.allowed(worker))
			locker.locked = FALSE
		if(!locker.opened && !locker.open(worker))
			return
		disk.forceMove(locker.drop_location())
	if(worker.equip_to_storage(disk, ITEM_SLOT_BACK, indirect_action = TRUE) || worker.put_in_hands(disk))
		worker.visible_message(span_notice("[worker] picks up [disk]."))
		brain.log_activity("Took the nuclear disk into its care.")

/datum/amas_task/take_nuke_disk/describe()
	return "taking the nuclear disk into its care"

/datum/amas_task/take_nuke_disk/brief()
	return "Taking the nuclear disk"

/**
 * Sits down for a while. The disk goes still while it does, so the station is not perfectly safe from a lone operative.
 */
/datum/amas_task/captain_rest
	name = "Sitting down for a while"

/datum/amas_task/captain_rest/pick_target()
	var/datum/amas_brain/captain/captain = brain
	if(captain.retiring || world.time < captain.next_rest_at)
		return FALSE
	var/list/seats = list()
	for(var/area_type in captain.get_patrol_area_types())
		var/area/place = GLOB.areas_by_type[area_type]
		if(isnull(place))
			continue
		for(var/turf/spot as anything in place.get_turfs_from_all_zlevels())
			var/obj/structure/chair/seat = locate() in spot
			if(seat && spot.z == brain.body.z && !seat.has_buckled_mobs())
				seats += seat
	if(!length(seats))
		captain.next_rest_at = world.time + AMAS_CAPTAIN_REST_GAP_MIN
		return FALSE
	target = pick(seats)
	work_time = rand(AMAS_CAPTAIN_REST_MIN, AMAS_CAPTAIN_REST_MAX)
	return TRUE

/datum/amas_task/captain_rest/still_needed()
	return !QDELETED(target)

/// Takes the seat
/datum/amas_task/captain_rest/start_job(mob/living/worker)
	var/obj/structure/chair/seat = target
	if(seat.has_buckled_mobs())
		return
	if(get_turf(worker) != get_turf(seat))
		worker.Move(get_turf(seat), get_dir(worker, seat))
	if(get_turf(worker) == get_turf(seat))
		seat.buckle_mob(worker)

/// Gets back up
/datum/amas_task/captain_rest/on_end(mob/living/worker)
	var/obj/structure/chair/seat = target
	if(!QDELETED(seat) && worker?.buckled == seat)
		seat.unbuckle_mob(worker)

/datum/amas_task/captain_rest/do_job(mob/living/worker)
	var/datum/amas_brain/captain/captain = brain
	captain.next_rest_at = world.time + rand(AMAS_CAPTAIN_REST_GAP_MIN, AMAS_CAPTAIN_REST_GAP_MAX)

/datum/amas_task/captain_rest/describe()
	return "sitting down for a while in [get_area_name(target, TRUE)]"

/datum/amas_task/captain_rest/brief()
	return "Resting ([get_area_name(target, TRUE)])"

/// Keeps a captain automaton on the station while no player is captain, to look after the nuclear disk
/datum/amas_watchdog/disk_custody
	name = "Nuclear disk custody"
	dispatch_job = /datum/job/captain
	dispatch_automaton_brain = /datum/amas_brain/captain
	grace_period = 1 MINUTES

/datum/amas_watchdog/disk_custody/measure()
	if(amas_player_captain_aboard())
		status_text = "A captain is aboard"
		return 1
	if(isnull(amas_station_nuke_disk()))
		status_text = "No nuclear disk on the station"
		return 1
	status_text = "No captain aboard to keep the nuclear disk"
	return 0

/**
 * Maverick: who counts as keeping the nuclear disk secure.
 *
 * AMAS units carry things like people do, so a disk an AMAS body carries counts as held. AMAS units also count toward
 * the population the check needs, and the disk's own floor is lower, so a solo player on a station of automatons still
 * has a disk to look after and a lone operative can come, if rarely.
 */
/datum/component/keep_me_secure/is_secured()
	var/population = living_player_count() + amas_living_unit_count()
	var/needed = istype(parent, /obj/item/disk/nuclear) ? MAVERICK_NUKE_DISK_MIN_POP : min_pop_limit
	if(population < needed)
		return TRUE
	var/obj/item/item_parent = parent
	if(last_secured_location == get_turf(item_parent))
		return FALSE
	var/mob/living/holder = item_parent.pulledby || get(parent, /mob)
	if(isnull(holder))
		return FALSE
	if(holder.client)
		return TRUE
	return isliving(holder) && holder.stat != DEAD && !isnull(SSamas.brain_of(holder))

/// How many AMAS units and automatons are alive
/proc/amas_living_unit_count()
	. = 0
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(!QDELETED(brain.body) && brain.body.stat != DEAD)
			.++
