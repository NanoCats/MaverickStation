/**
 * Proteans do not die like other crew. When their mass is spent, their core retreats into their suit and stays there,
 * stuck, until someone opens the suit and fits a new refactory. This file teaches AMAS that a downed protean is down,
 * and teaches its medics and roboticists to bring the suit in and fit that refactory, the same way crew do.
 */

/// The protean's core, if this is a protean
/proc/amas_protean_core(mob/living/person)
	if(!iscarbon(person))
		return null
	var/mob/living/carbon/carbon_person = person
	var/obj/item/organ/brain/protean/core = carbon_person.get_organ_slot(ORGAN_SLOT_BRAIN)
	return istype(core) ? core : null

/// The suit a protean lives in, or null
/proc/amas_protean_suit(mob/living/person)
	if(!ishuman(person))
		return null
	var/mob/living/carbon/human/protean = person
	var/datum/species/protean/species = protean.dna?.species
	return istype(species) ? species.species_modsuit : null

/// Whether this protean is down: their mass is spent and they are stuck in their suit
/proc/amas_protean_downed(mob/living/person)
	var/obj/item/organ/brain/protean/core = amas_protean_core(person)
	return core?.dead

/// Whether a downed protean still needs a new refactory. Once one is fitted, the core repairs itself.
/proc/amas_protean_needs_refactory(mob/living/carbon/person)
	if(!amas_protean_downed(person))
		return FALSE
	return !istype(person.get_organ_slot(ORGAN_SLOT_STOMACH), /obj/item/organ/stomach/protean)

/// The downed proteans whose suits lie on the station floor, as their suits. Bodies that nobody is meant to save are left out.
/proc/amas_downed_protean_suits()
	var/list/suits = list()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(!amas_protean_needs_refactory(person) || amas_leave_dead(person))
			continue
		if(isnull(person.mind) && !(person in SSamas.automatons))
			continue
		var/obj/item/mod/control/suit = amas_protean_suit(person)
		if(isnull(suit) || person.loc != suit || !isturf(suit.loc) || !is_station_level(suit.z))
			continue
		suits += suit
	return suits

/// The protean living in a suit
/proc/amas_suit_owner(obj/item/mod/control/suit)
	var/obj/item/mod/core/protean/core = suit?.core
	if(!istype(core))
		return null
	return core.linked_species?.owner

/// A protean going down counts as a death for AMAS: a killer gets charged with murder the same as for anyone else
/obj/item/organ/brain/protean/go_into_suit(forced = FALSE)
	// The core is marked dead just before it is forced into the suit
	if(forced && dead && owner)
		SSamas.on_protean_downed(owner)
	return ..()

/datum/controller/subsystem/amas/proc/on_protean_downed(mob/living/protean)
	INVOKE_ASYNC(src, PROC_REF(judge_death), protean)

#define RECORE_FETCH 1
#define RECORE_CARRY 2
#define RECORE_GET_PART 3
#define RECORE_FIT 4

/**
 * Brings a downed protean's suit to Robotics and fits it with a new refactory.
 *
 * Paramedics and roboticists both do it: carry the suit in, fetch a refactory and fit it. Refactories come from a loose one lying around, or from the RoboVend's stock, so the part
 * the station uses is really gone. With no part anywhere, it leaves a note and tries again later.
 */
/datum/amas_task/recore_protean
	name = "Re-coring a protean"
	continuous = TRUE
	/// The protean's suit we are working on
	var/obj/item/mod/control/suit
	/// Which stage we are at
	var/stage = RECORE_FETCH
	/// Whether this body fits parts, or only carries the suit to Robotics
	var/fits_parts = TRUE

/datum/amas_task/recore_protean/Destroy()
	suit = null
	return ..()

/datum/amas_task/recore_protean/get_candidates()
	return amas_downed_protean_suits()

/datum/amas_task/recore_protean/needs_job(obj/item/mod/control/candidate)
	if(!amas_protean_needs_refactory(amas_suit_owner(candidate)) || !isturf(candidate.loc))
		return FALSE
	if(!amas_in_robotics(candidate))
		return isnull(candidate.pulledby) || candidate.pulledby == brain.body
	// Already in Robotics: only someone who fits parts has work here
	return fits_parts

/datum/amas_task/recore_protean/pick_target()
	. = ..()
	if(!.)
		return
	suit = target
	stage = RECORE_FETCH
	if(amas_in_robotics(suit))
		start_fitting()

/datum/amas_task/recore_protean/still_needed()
	if(QDELETED(suit) || !amas_protean_needs_refactory(amas_suit_owner(suit)))
		return FALSE
	if(QDELETED(target))
		return FALSE
	return isturf(suit.loc) || brain.body.pulling == suit

/datum/amas_task/recore_protean/describe()
	var/mob/living/owner = amas_suit_owner(suit)
	switch(stage)
		if(RECORE_CARRY)
			return "carrying [owner]'s suit to Robotics"
		if(RECORE_GET_PART)
			return "fetching a refactory for [owner] from [get_area_name(target, TRUE)]"
		if(RECORE_FIT)
			return "fitting a new refactory into [owner]'s suit"
	return "fetching [owner]'s suit from [get_area_name(suit, TRUE)]"

/datum/amas_task/recore_protean/brief()
	switch(stage)
		if(RECORE_CARRY)
			return "Carrying a protean (Robotics)"
		if(RECORE_GET_PART)
			return "Fetching a refactory ([get_area_name(target, TRUE)])"
		if(RECORE_FIT)
			return "Re-coring a protean ([get_area_name(suit, TRUE)])"
	return "Fetching a protean ([get_area_name(suit, TRUE)])"

/datum/amas_task/recore_protean/start_job(mob/living/worker)
	if(stage != RECORE_FIT)
		return
	var/mob/living/owner = amas_suit_owner(suit)
	playsound(suit, 'sound/items/tools/screwdriver.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] unscrews [suit]'s access panel and starts fitting a new refactory into [owner]'s core."))
	suit.balloon_alert_to_viewers("fitting refactory...")

/datum/amas_task/recore_protean/do_job(mob/living/worker)
	switch(stage)
		if(RECORE_FETCH)
			pick_up(worker)
		if(RECORE_CARRY)
			put_down(worker)
		if(RECORE_GET_PART)
			take_part(worker)
		if(RECORE_FIT)
			fit(worker)

/// Next to the suit: start dragging it to Robotics, or get to work if it is already there
/datum/amas_task/recore_protean/proc/pick_up(mob/living/worker)
	if(amas_in_robotics(suit))
		start_fitting()
		return
	var/turf/spot = find_robotics_floor(worker)
	if(isnull(spot))
		brain.log_activity("Nowhere in Robotics to bring [amas_suit_owner(suit)].")
		brain.skip_until[REF(suit)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	worker.start_pulling(suit)
	if(worker.pulling != suit)
		brain.log_activity("Could not get a grip on [suit].")
		target = null
		return
	stage = RECORE_CARRY
	target = spot
	brain.log_activity("Picked up [amas_suit_owner(suit)]'s suit, taking it to Robotics.")
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/datum/amas_task/recore_protean/proc/put_down(mob/living/worker)
	if(worker.pulling != suit)
		stage = RECORE_FETCH
		target = suit
		return
	worker.stop_pulling()
	suit.forceMove(get_turf(target))
	log_game("AMAS: [worker.real_name] brought the suit of downed protean [key_name(amas_suit_owner(suit))] to Robotics at [AREACOORD(suit)].")
	if(!fits_parts)
		brain.log_activity("Left [amas_suit_owner(suit)] in Robotics for a new refactory.")
		target = null
		return
	start_fitting()

/// With the suit in Robotics: get a part if we have none, then fit it
/datum/amas_task/recore_protean/proc/start_fitting()
	if(!fits_parts)
		target = null
		return
	if(carried_part())
		stage = RECORE_FIT
		target = suit
		work_time = AMAS_RECORE_TIME
		brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")
		return
	var/atom/source = find_part_source()
	if(isnull(source))
		brain.log_activity("No spare refactory anywhere for [amas_suit_owner(suit)]. Cargo stocks them.")
		brain.skip_until[REF(suit)] = world.time + AMAS_RECORE_RETRY_TIME
		target = null
		return
	stage = RECORE_GET_PART
	target = source
	work_time = 0
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/// A refactory we carry, or null
/datum/amas_task/recore_protean/proc/carried_part()
	return locate(/obj/item/organ/stomach/protean) in brain.body.get_all_contents()

/// Where to get a refactory: a loose one lying around on the station, or a RoboVend with one in stock
/datum/amas_task/recore_protean/proc/find_part_source()
	var/mob/living/body = brain.body
	var/atom/best
	var/best_distance = INFINITY
	// Every refactory registers itself, so there is no need to search the whole world
	for(var/obj/item/organ/stomach/protean/part as anything in GLOB.amas.protean_refactories)
		if(QDELETED(part) || !isturf(part.loc) || part.z != body.z || !brain.is_reachable(part))
			continue
		var/distance = get_dist(body, part)
		if(distance < best_distance)
			best_distance = distance
			best = part
	if(best)
		return best
	for(var/obj/machinery/vending/wardrobe/robo_wardrobe/vendor as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/vending/wardrobe/robo_wardrobe))
		if(vendor.z != body.z || !vendor.is_operational || !amas_vendor_stock(vendor, /obj/item/organ/stomach/protean) || !brain.is_reachable(vendor))
			continue
		var/distance = get_dist(body, vendor)
		if(distance < best_distance)
			best_distance = distance
			best = vendor
	return best

/// Takes the part from where we found it: picks it up, or has the RoboVend give one up from its stock
/datum/amas_task/recore_protean/proc/take_part(mob/living/worker)
	var/obj/item/organ/stomach/protean/part
	if(istype(target, /obj/machinery/vending))
		var/obj/machinery/vending/vendor = target
		var/datum/data/vending_product/record = amas_vendor_stock(vendor, /obj/item/organ/stomach/protean)
		if(isnull(record))
			start_fitting()
			return
		record.amount--
		part = new /obj/item/organ/stomach/protean(get_turf(vendor))
		playsound(vendor, 'sound/machines/machine_vend.ogg', 50, TRUE)
		worker.visible_message(span_notice("[worker] gets a refactory out of [vendor]."))
		log_game("AMAS: [worker.real_name] took a protean refactory from [vendor] at [AREACOORD(vendor)].")
	else
		part = target
	if(QDELETED(part) || !isturf(part.loc))
		start_fitting()
		return
	if(!worker.put_in_hands(part))
		var/mob/living/carbon/human/automaton = worker
		var/obj/item/pack = istype(automaton) ? automaton.back : null
		if(!pack?.atom_storage?.attempt_insert(part, worker, messages = FALSE))
			brain.log_activity("No free hand to carry a refactory.")
			target = null
			return
	brain.log_activity("Got a refactory for [amas_suit_owner(suit)].")
	target = suit
	start_fitting()

/// Opens the suit, fits the refactory and closes it again. The core repairs itself from there, like when crew do it.
/datum/amas_task/recore_protean/proc/fit(mob/living/worker)
	var/obj/item/organ/stomach/protean/part = carried_part()
	if(isnull(part))
		start_fitting()
		return
	var/mob/living/carbon/owner = amas_suit_owner(suit)
	var/obj/item/organ/brain/protean/core = amas_protean_core(owner)
	if(isnull(core))
		target = null
		return
	suit.open = TRUE
	if(ismob(part.loc))
		var/mob/holder = part.loc
		holder.temporarilyRemoveItemFromInventory(part, force = TRUE)
	part.Insert(owner, TRUE, DELETE_IF_REPLACED)
	core.revive_timer()
	suit.open = FALSE
	playsound(suit, 'sound/machines/click.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] slots the refactory into place and screws [suit]'s panel shut. [suit] starts knitting itself back together."))
	brain.log_activity("Fitted [owner] with a new refactory.")
	log_game("AMAS: [worker.real_name] fitted downed protean [key_name(owner)] with a new refactory at [AREACOORD(suit)].")
	target = null

/// The closest free floor tile in Robotics, operating tables first
/datum/amas_task/recore_protean/proc/find_robotics_floor(mob/living/worker)
	var/turf/best
	var/best_score = INFINITY
	for(var/area/station/science/robotics/robotics in GLOB.areas)
		for(var/turf/open/floor/spot in robotics.get_turfs_from_all_zlevels())
			if(spot.z != worker.z || !brain.is_reachable(spot))
				continue
			var/on_table = !isnull(locate(/obj/structure/table/optable) in spot)
			if(!on_table && spot.is_blocked_turf())
				continue
			var/score = get_dist(worker, spot) - (on_table ? 20 : 0)
			if(score < best_score)
				best_score = score
				best = spot
	return best

/// A vending machine's stock record for an item, if it has any left, in any section
/proc/amas_vendor_stock(obj/machinery/vending/vendor, item_type)
	for(var/datum/data/vending_product/record as anything in vendor.product_records + vendor.coin_records + vendor.hidden_records)
		if(ispath(record.product_path, item_type) && record.amount > 0)
			return record
	return null

#undef RECORE_FETCH
#undef RECORE_CARRY
#undef RECORE_GET_PART
#undef RECORE_FIT

/// Every protean refactory in the round, so units looking for a spare do not search the whole world
/datum/amas_globals/var/list/protean_refactories = list()

/obj/item/organ/stomach/protean/Initialize(mapload)
	. = ..()
	GLOB.amas.protean_refactories += src

/obj/item/organ/stomach/protean/Destroy()
	GLOB.amas.protean_refactories -= src
	return ..()
