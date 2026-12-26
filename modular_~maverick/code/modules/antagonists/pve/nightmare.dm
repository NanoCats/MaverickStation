/**
 * The PVE nightmare: when nobody takes the nightmare role, the game runs one.
 *
 * It wakes in dark maintenance with its light eater, and does what a nightmare player does: it puts out the lights around
 * it, one fixture at a time, and lets the dark spread. In the dark it heals and dodges bullets, so it fights there: anyone
 * who comes into its shadows gets the blade. In the light it burns, so a hurt nightmare caught in the light falls back into
 * the dark to knit before it comes out again. Light is how the crew beats it.
 */
/datum/amas_brain/pve/nightmare
	name = "Nightmare"
	pve_faction = "nightmare"
	task_types = list(
		/datum/amas_task/nightmare_retreat,
		/datum/amas_task/nightmare_snuff_light,
		/datum/amas_task/patrol,
	)

/// It walks maintenance and the halls, where the lights are
/datum/amas_brain/pve/nightmare/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/maintenance) || ispath(area_type, /area/station/hallway))
			patrol_area_types += area_type
	return patrol_area_types

/// Whether a spot is dark enough for a nightmare to heal and dodge there
/proc/amas_is_dark(atom/spot)
	var/turf/here = get_turf(spot)
	return here && here.get_lumcount() < SHADOW_SPECIES_LIGHT_THRESHOLD

/// Whoever hurt it is a foe anywhere. Anyone else is a foe once they step into the dark near it.
/datum/amas_brain/pve/nightmare/is_foe(mob/living/person)
	. = ..()
	if(. || QDELETED(person) || person == body || person.stat == DEAD || is_ally(person))
		return
	if(!ishuman(person) && !iscyborg(person))
		return FALSE
	return amas_is_dark(person) && get_dist(body, person) <= AMAS_PVE_NIGHTMARE_AMBUSH_RANGE

/// The light eater, which never leaves its hand
/datum/amas_brain/pve/nightmare/melee_weapon()
	var/obj/item/light_eater/blade = locate() in body.held_items
	return blade || ..()

/// Hurt and standing in the light: get back into the dark before anything else
/datum/amas_brain/pve/nightmare/check_urgent()
	if(!istype(current_task, /datum/amas_task/nightmare_retreat) && needs_dark())
		var/datum/amas_task/nightmare_retreat/retreat = new(src)
		if(retreat.pick_target())
			log_activity("Hurt in the light. Falling back into the dark.")
			give_task(retreat)
			return
		qdel(retreat)
	return ..()

/datum/amas_brain/pve/nightmare/proc/needs_dark()
	return body.health < body.maxHealth * AMAS_PVE_NIGHTMARE_RETREAT_HEALTH && !amas_is_dark(body)

/// The closest dark, open spot we can walk to, or null
/datum/amas_brain/pve/nightmare/proc/nearest_dark_spot()
	var/turf/best
	var/best_distance = INFINITY
	for(var/turf/open/spot in view(AMAS_WITNESS_RANGE, body))
		if(spot.is_blocked_turf(exclude_mobs = TRUE) || !amas_is_dark(spot))
			continue
		var/distance = get_dist(body, spot)
		if(distance < best_distance)
			best_distance = distance
			best = spot
	return best

/**
 * Falling back into the dark to heal. It stays there until it is mostly whole again.
 */
/datum/amas_task/nightmare_retreat
	name = "Falling back into the dark"
	continuous = TRUE

/datum/amas_task/nightmare_retreat/pick_target()
	var/datum/amas_brain/pve/nightmare/nightmare = brain
	if(!nightmare.needs_dark())
		return FALSE
	target = nightmare.nearest_dark_spot()
	return !isnull(target)

/datum/amas_task/nightmare_retreat/still_needed()
	return brain.body.health < brain.body.maxHealth * AMAS_PVE_NIGHTMARE_HEALED_HEALTH

/// Once in the dark, it waits there and lets the shadows knit it back together
/datum/amas_task/nightmare_retreat/act_from_range(mob/living/worker)
	if(!amas_is_dark(worker))
		return FALSE
	brain.stop_moving()
	return TRUE

/datum/amas_task/nightmare_retreat/do_job(mob/living/worker)
	return

/datum/amas_task/nightmare_retreat/describe()
	return "falling back into the dark in [get_area_name(brain.body, TRUE)]"

/datum/amas_task/nightmare_retreat/brief()
	return "Healing in the dark"

/**
 * Putting out a light: walk up to a lit fixture and take a bite out of it with the light eater.
 */
/datum/amas_task/nightmare_snuff_light
	name = "Putting out the lights"

/datum/amas_task/nightmare_snuff_light/get_candidates()
	. = list()
	for(var/obj/machinery/light/fixture in view(AMAS_PVE_NIGHTMARE_LIGHT_RANGE, brain.body))
		. += fixture

/datum/amas_task/nightmare_snuff_light/needs_job(obj/machinery/light/fixture)
	return fixture.on && fixture.status == LIGHT_OK

/datum/amas_task/nightmare_snuff_light/still_needed()
	var/obj/machinery/light/fixture = target
	return !QDELETED(fixture) && needs_job(fixture)

/datum/amas_task/nightmare_snuff_light/do_job(mob/living/worker)
	var/datum/amas_brain/pve/nightmare/nightmare = brain
	var/obj/item/light_eater/blade = nightmare.melee_weapon()
	if(!istype(blade) || !nightmare.take_in_hand(blade))
		return
	worker.face_atom(target)
	blade.melee_attack_chain(worker, target)

/datum/amas_task/nightmare_snuff_light/describe()
	return "putting out a light in [get_area_name(target, TRUE)]"

/datum/amas_task/nightmare_snuff_light/brief()
	return "Putting out the lights"

/// Builds a PVE nightmare body. Admins can spawn one by hand; the event wakes one in dark maintenance.
/mob/living/carbon/human/pve_nightmare

/mob/living/carbon/human/pve_nightmare/Initialize(mapload)
	. = ..()
	INVOKE_ASYNC(src, PROC_REF(wake_up_nightmare))

/// Becomes a nightmare and takes over the body. Taking over can wait on timers, which Initialize must not.
/mob/living/carbon/human/pve_nightmare/proc/wake_up_nightmare()
	mind_initialize()
	mind.set_assigned_role(SSjob.get_job_type(/datum/job/nightmare))
	mind.add_antag_datum(/datum/antagonist/nightmare)
	set_species(/datum/species/shadow/nightmare)
	new /datum/amas_brain/pve/nightmare(src, get_turf(src))

/datum/round_event/ghost_role/nightmare
	wild_type = /mob/living/carbon/human/pve_nightmare

/// No ghost took it: the game runs one, waking in dark maintenance
/datum/round_event/ghost_role/nightmare/spawn_role()
	. = ..()
	if(. != NOT_ENOUGH_PLAYERS)
		return .
	var/turf/spawn_location = find_maintenance_spawn(atmos_sensitive = TRUE, require_darkness = TRUE)
	. = spawn_wild_instead(spawn_location)
	if(. == SUCCESSFUL_SPAWN)
		playsound(spawn_location, 'sound/effects/magic/ethereal_exit.ogg', 50, TRUE, -1)
