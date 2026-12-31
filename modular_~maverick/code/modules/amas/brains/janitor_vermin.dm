/**
 * Leadership's note (Dec 31): AMAS crew left rat nests standing and dead spiders lying about. Both are the janitor's.
 *
 * A rat nest is vermin, not a security matter: crew who come across one tell the janitors on the service channel, and a
 * janitor who sees one or hears of it goes and breaks it up, stamping on the rats that come out. Spider and other nests
 * stay security's to shoot.
 *
 * A dead creature that is not anyone's pet goes in the nearest disposal bin, dragged there the way a janitor would. One
 * too big for a bin is left where it lies.
 */

/// Whether a nest is vermin for the janitors, not a fight for security
/proc/amas_is_vermin_nest(obj/structure/mob_spawner/nest)
	return istype(nest, /obj/structure/mob_spawner/rats)

/// Whether a dead creature is a carcass for the janitors to bin
/proc/amas_is_binnable_carcass(mob/living/creature)
	if(!isbasicmob(creature) || creature.stat != DEAD || !isturf(creature.loc) || creature.client)
		return FALSE
	if(creature.mob_size > MOB_SIZE_HUMAN || creature.buckled || creature.pulledby)
		return FALSE
	if(HAS_TRAIT(creature, TRAIT_TAMED) || creature.has_faction(list(FACTION_NEUTRAL, FACTION_STATION)) || SSamas.brain_of(creature))
		return FALSE
	return amas_on_station_floor(creature)

/// Whether something is indoors, not out in space. Janitors only go after what they see or hear of on their own level.
/proc/amas_on_station_floor(atom/thing)
	return !istype(get_area(thing), /area/space)

/**
 * Breaking up a rat nest: walk up to it and hit it until it falls apart. The rats it lets out are stamped on by the
 * extermination job.
 */
/datum/amas_task/clear_rat_nest
	name = "Breaking up a rat nest"
	continuous = TRUE
	hazard_exempt = TRUE

/datum/amas_task/clear_rat_nest/get_candidates()
	var/list/found = list()
	for(var/obj/structure/mob_spawner/rats/nest in view(AMAS_JANITOR_SIGHT, brain.body))
		found += nest
	for(var/obj/structure/mob_spawner/nest as anything in SSamas.open_nests())
		if(amas_is_vermin_nest(nest) && nest.z == brain.body.z)
			found |= nest
	return found

/datum/amas_task/clear_rat_nest/needs_job(obj/structure/mob_spawner/nest)
	return !QDELETED(nest) && amas_is_vermin_nest(nest) && amas_on_station_floor(nest)

/datum/amas_task/clear_rat_nest/still_needed()
	return !QDELETED(target)

/datum/amas_task/clear_rat_nest/describe()
	return "breaking up [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/clear_rat_nest/brief()
	return "Pest control ([get_area_name(target, TRUE)])"

/datum/amas_task/clear_rat_nest/do_job(mob/living/worker)
	var/obj/structure/mob_spawner/nest = target
	if(QDELETED(nest) || world.time < worker.next_move)
		return
	// A rat on us gets stamped on first
	for(var/mob/living/basic/mouse/rat in range(1, worker))
		if(rat.stat != DEAD)
			return
	worker.face_atom(nest)
	worker.do_attack_animation(nest, ATTACK_EFFECT_KICK)
	playsound(nest, 'sound/effects/shovel_dig.ogg', 40, TRUE)
	nest.take_damage(AMAS_RAT_NEST_DAMAGE, BRUTE, MELEE, TRUE, get_dir(worker, nest))
	worker.changeNext_move(CLICK_CD_MELEE)
	if(QDELETED(nest))
		worker.visible_message(span_notice("[worker] stamps out what is left of the rat nest."))
		brain.log_activity("Broke up a rat nest in [get_area_name(worker, TRUE)].")

/**
 * Taking a dead creature to the disposal bin: drag it to the nearest bin and put it in.
 */
/datum/amas_task/bin_carcass
	name = "Binning a carcass"
	continuous = TRUE
	/// The dead creature
	var/mob/living/carcass
	/// The bin we take it to, once we have hold of it
	var/obj/machinery/disposal/bin/bin
	/// Whether we are putting it in the bin right now
	var/stuffing = FALSE

/datum/amas_task/bin_carcass/Destroy()
	carcass = null
	bin = null
	return ..()

/datum/amas_task/bin_carcass/get_candidates()
	var/list/found = list()
	for(var/mob/living/basic/creature in view(AMAS_JANITOR_SIGHT, brain.body))
		found += creature
	return found

/datum/amas_task/bin_carcass/needs_job(mob/living/creature)
	return amas_is_binnable_carcass(creature)

/datum/amas_task/bin_carcass/still_needed()
	if(QDELETED(carcass))
		carcass = target
	return !QDELETED(carcass) && carcass.stat == DEAD && isturf(carcass.loc) && !QDELETED(target)

/datum/amas_task/bin_carcass/describe()
	return "binning [carcass || target] in [get_area_name(carcass || target, TRUE)]"

/datum/amas_task/bin_carcass/on_end(mob/living/worker)
	if(!QDELETED(worker) && !QDELETED(carcass) && worker.pulling == carcass)
		worker.stop_pulling()

/datum/amas_task/bin_carcass/do_job(mob/living/worker)
	if(stuffing)
		return
	if(isnull(bin))
		pick_up(worker)
		return
	if(worker.pulling != carcass)
		// Lost our grip on the way: go back for it
		bin = null
		target = carcass
		return
	worker.stop_pulling()
	INVOKE_ASYNC(src, PROC_REF(stuff_in), worker)

/// Next to the carcass: get hold of it and set off for the nearest bin
/datum/amas_task/bin_carcass/proc/pick_up(mob/living/worker)
	carcass ||= target
	var/obj/machinery/disposal/bin/nearest
	for(var/obj/machinery/disposal/bin/candidate as anything in SSmachines.get_machines_by_type(/obj/machinery/disposal/bin))
		if(candidate.z != worker.z || candidate.machine_stat & (BROKEN|NOPOWER) || !brain.is_reachable(candidate))
			continue
		if(isnull(nearest) || get_dist(worker, candidate) < get_dist(worker, nearest))
			nearest = candidate
	if(isnull(nearest))
		brain.log_activity("No disposal bin to take [carcass] to.")
		brain.skip_until[REF(carcass)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	worker.start_pulling(carcass)
	if(worker.pulling != carcass)
		brain.skip_until[REF(carcass)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	bin = nearest
	target = bin
	brain.log_activity("Dragging [carcass] to the disposal bin in [get_area_name(bin, TRUE)].")
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/datum/amas_task/bin_carcass/proc/stuff_in(mob/living/worker)
	stuffing = TRUE
	var/done = !QDELETED(bin) && !QDELETED(carcass) && bin.stuff_mob_in(carcass, worker)
	stuffing = FALSE
	if(done)
		brain.log_activity("Put [carcass] in the disposal bin.")
