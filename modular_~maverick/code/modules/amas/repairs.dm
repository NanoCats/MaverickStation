/**
 * Units look after themselves. One that has taken a beating (below three quarters of its health for a humanoid, below
 * half for a cyborg, which can also weld its own dents), stops what it is doing once the
 * fight is over and walks to Robotics, where it waits on a table or bed for the roboticist. Robotics sees a damaged
 * machine waiting and calls a roboticist if nobody is there. Security goes to the brig infirmary instead while a brig
 * physician is on duty. A unit nobody repairs for a long while gives up waiting and goes back to work.
 */
/datum/amas_brain
	/// world.time we next look at our own damage
	var/next_repair_check = 0
	/// world.time we stop waiting for repairs that never came, so we do not walk straight back
	var/repairs_skipped_until = 0

/**
 * Sends us to Robotics when we are badly damaged and not in the middle of a fight.
 * Close to breaking, a fight does not hold us either: we pull back and get fixed, like a crewmember would.
 * Only strike teams and units under an emag's control fight on to the end.
 */
/datum/amas_brain/proc/check_repairs()
	AMAS_CREW_ONLY
	var/health_left = body.health / body.maxHealth
	var/retreating = health_left < AMAS_RETREAT_HEALTH && fights_to_the_end() == FALSE
	if(world.time < next_repair_check || leaving)
		return
	if(world.time < repairs_skipped_until && !retreating)
		return
	next_repair_check = world.time + AMAS_REPAIR_CHECK_TIME
	// A cyborg with a welding tool fixes its own dents where it stands, between jobs, the way its crew can
	if(!body.pulling && !current_task?.ordered && !istype(current_task, /datum/amas_task/self_weld) && !amas_is_combat_task(current_task))
		var/datum/amas_task/self_weld/weld = new(src)
		if(weld.pick_target())
			log_activity("Dented ([round(health_left * 100)]%). Welding my own plating.")
			give_task(weld)
			return
		qdel(weld)
	if(istype(src, /datum/amas_brain/robotics))
		if(amas_in_robotics(body) || amas_frame_damage(body) < AMAS_REPAIR_DAMAGE)
			return
	// A humanoid has no welder of its own, so it goes in for repairs sooner rather than living with the damage
	else
		var/threshold = ishuman(body) ? AMAS_SEEK_REPAIR_HEALTH_HUMANOID : AMAS_SEEK_REPAIR_HEALTH
		// A miner too damaged to depart must be able to ask for the repairs that clear the hold.
		if(istype(src, /datum/amas_brain/mining) && is_station_level(body.z))
			threshold = max(threshold, AMAS_MINER_RETURN_HEALTH)
		// Legs out of action count however healthy the rest is: Aeri, Dec 31, robots were crawling about at their jobs
		if(health_left > threshold && !amas_legs_out(body))
			return
	if(current_task?.ordered || istype(current_task, /datum/amas_task/seek_repair) || istype(current_task, /datum/amas_task/report_for_repairs) || istype(current_task, /datum/amas_task/recharge))
		return
	if(!retreating && (istype(current_task, /datum/amas_task/arrest) || istype(current_task, /datum/amas_task/cull_wildlife) || istype(current_task, /datum/amas_task/defend_self) || istype(current_task, /datum/amas_task/flee) || closest_hostile()))
		return
	var/datum/amas_task/repair
	// Security goes to the brig physician while one is on duty
	if(istype(src, /datum/amas_brain/security) && amas_brig_physician_on_duty(body))
		repair = new /datum/amas_task/report_for_repairs(src)
		if(!repair.pick_target())
			QDEL_NULL(repair)
	if(isnull(repair))
		repair = new /datum/amas_task/seek_repair(src)
		if(!repair.pick_target())
			QDEL_NULL(repair)
	if(isnull(repair))
		if(retreating)
			pull_back()
		return
	body.say(amas_line(retreating ? "retreat" : "repairs"), forced = "AMAS repairs")
	log_activity("[retreating ? "Nearly broken" : "Badly damaged"] ([round(health_left * 100)]%). [repair.describe()].")
	give_task(repair)

/// Strike teams and units an emag turned fight on however hurt they are
/datum/amas_brain/proc/fights_to_the_end()
	return !isnull(emag_master_ref)

/datum/amas_brain/security/enforcer/fights_to_the_end()
	return TRUE

/datum/amas_brain/security/reinforcement/fights_to_the_end()
	return TRUE

/// Nearly broken with nowhere to get fixed: at least get away from whoever is hurting us
/datum/amas_brain/proc/pull_back()
	if(istype(current_task, /datum/amas_task/flee))
		return
	// A creature counts as much as a person. Snapshot 128 soaks: officers nearly broken by giant spiders stood their ground.
	var/mob/living/threat = closest_hostile() || closest_dangerous_wildlife(loose_counts = TRUE)
	if(isnull(threat))
		return
	var/datum/amas_task/flee/flee = new(src)
	flee.threat_ref = WEAKREF(threat)
	if(!flee.pick_target())
		qdel(flee)
		return
	body.say(amas_line("retreat"), forced = "AMAS repairs")
	log_activity("Nearly broken, pulling back from [threat].")
	give_task(flee)

/// Walks to Robotics and waits on a table or bed for the roboticist
/datum/amas_task/seek_repair
	name = "Getting repaired"
	continuous = TRUE
	/// When we started waiting, to give up on repairs nobody comes to do
	var/waiting_since

/**
 * How good a floor tile is to wait on for repairs: a bed or operating table for a person, otherwise open floor out in
 * the room, near its middle, and never a doorway, a corner nook or a gap between machines. Lower is better, and null
 * means the tile will not do. Snapshot 74: a damaged cyborg waited wedged into a gap beside a window, where nobody
 * would think to look for it.
 */
/proc/amas_repair_spot_score(turf/open/spot, mob/living/body, turf/middle)
	var/on_bed = !iscyborg(body) && (!isnull(locate(/obj/structure/table/optable) in spot) || !isnull(locate(/obj/structure/bed) in spot) || !isnull(locate(/obj/machinery/stasis) in spot))
	if(!on_bed && (spot.is_blocked_turf() || amas_by_a_door(spot)))
		return null
	var/open_sides = 0
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(spot, direction)
		if(isopenturf(next) && !next.is_blocked_turf(exclude_mobs = TRUE))
			open_sides++
	if(!on_bed && open_sides < 2)
		return null
	. = get_dist(body, spot) / 2 + (4 - open_sides) * AMAS_REPAIR_NOOK_PENALTY
	if(middle)
		. += get_dist(spot, middle)
	if(on_bed)
		. -= 20

/datum/amas_task/seek_repair/pick_target()
	var/mob/living/body = brain.body
	var/atom/best
	var/best_score = INFINITY
	for(var/area_type in GLOB.the_station_areas)
		if(!ispath(area_type, /area/station/science/robotics))
			continue
		var/area/robotics = GLOB.areas_by_type[area_type]
		if(isnull(robotics) || !amas_in_robotics(robotics))
			continue
		var/turf/middle = amas_area_middle(robotics.type, body.z)
		for(var/turf/open/floor/spot in robotics.get_turfs_from_all_zlevels())
			if(spot.z != body.z || amas_spot_taken(spot, body, null) || !brain.is_reachable(spot))
				continue
			var/score = amas_repair_spot_score(spot, body, middle)
			if(!isnull(score) && score < best_score)
				best_score = score
				best = spot
	target = best
	return !isnull(target)

/datum/amas_task/seek_repair/still_needed()
	var/mob/living/body = brain.body
	if(istype(brain, /datum/amas_brain/robotics) && amas_in_robotics(body))
		return FALSE
	if(QDELETED(target) || (body.health >= body.maxHealth * AMAS_REPAIRED_HEALTH && !amas_legs_out(body)))
		return FALSE
	if(waiting_since && world.time - waiting_since > AMAS_REPAIR_WAIT_LIMIT)
		brain.log_activity("Nobody came to repair me. Back to work.")
		brain.repairs_skipped_until = world.time + AMAS_REPAIR_WAIT_LIMIT
		return FALSE
	return TRUE

/datum/amas_task/seek_repair/do_job(mob/living/worker)
	if(get_turf(worker) != target)
		worker.Move(target, get_dir(worker, target))
	if(isnull(waiting_since))
		waiting_since = world.time
		brain.set_doing("Waiting for repairs in [get_area_name(target, TRUE)] ([brain.get_reason()])")

/datum/amas_task/seek_repair/describe()
	return "getting repaired in [get_area_name(target, TRUE)]"

/datum/amas_task/seek_repair/brief()
	return "Getting repaired ([get_area_name(target, TRUE)])"

/**
 * A cyborg patches its own dents with the welding tool in its kit, a few seconds and a little fuel each time, the way
 * a player cyborg can. Only dents: burns and anything worse still go to Robotics.
 */
/datum/amas_task/self_weld
	name = "Welding its own plating"
	work_time = 5 SECONDS
	continuous = TRUE

/// The welding tool in a cyborg's kit with fuel in it, or null
/proc/amas_unit_welder(mob/living/silicon/robot/unit)
	if(!istype(unit))
		return null
	for(var/obj/item/weldingtool/welder in unit.model?.modules)
		if(welder.get_fuel() >= 1)
			return welder
	return null

/datum/amas_task/self_weld/pick_target()
	if(!iscyborg(brain.body) || brain.body.get_brute_loss() < AMAS_SELF_WELD_BRUTE || isnull(amas_unit_welder(brain.body)) || brain.closest_hostile())
		return FALSE
	target = brain.body
	return TRUE

/datum/amas_task/self_weld/still_needed()
	return !QDELETED(brain.body) && brain.body.get_brute_loss() >= 1 && !isnull(amas_unit_welder(brain.body)) && isnull(brain.closest_hostile())

/datum/amas_task/self_weld/describe()
	return "welding its own plating"

/datum/amas_task/self_weld/start_job(mob/living/worker)
	worker.balloon_alert_to_viewers("repairing self...")
	playsound(worker, 'sound/items/tools/welder.ogg', 50, TRUE)

/datum/amas_task/self_weld/do_job(mob/living/worker)
	var/obj/item/weldingtool/welder = amas_unit_welder(worker)
	if(isnull(welder))
		return
	// The tool lights for the job and burns a little fuel, whether or not it was switched on
	welder.reagents.remove_reagent(/datum/reagent/fuel, 1)
	worker.adjust_brute_loss(-30)
	worker.visible_message(span_notice("[worker] fixes some of the dents on its plating with [welder]."))

/**
 * Holding still while someone fixes us. Aeri, Dec 31: units in need of repair kept walking off mid-weld, and a damaged
 * paramedic left the operating table again and again to fetch bodies. Anyone working on us, with a tool out beside us
 * while we are damaged, partway through a timed action on us, or with our plating open for surgery, keeps us where we
 * are, and for a few seconds after, so the gap between two welds does not send us off.
 */
/datum/amas_brain
	/// world.time we may move again after someone last worked on us
	var/held_for_repair_until = 0

/// Stays put while someone works on us. Returns TRUE while holding still.
/datum/amas_brain/proc/hold_still_for_repairs()
	AMAS_CREW_ONLY
	if(fights_to_the_end() || !isturf(body.loc))
		return FALSE
	var/mob/living/helper = amas_someone_tending(body)
	if(helper)
		if(world.time >= held_for_repair_until)
			log_activity("[helper] is working on me. Holding still.")
		held_for_repair_until = world.time + AMAS_HOLD_STILL_TIME
	if(world.time >= held_for_repair_until)
		return FALSE
	stop_moving()
	set_doing("Holding still for repairs")
	return TRUE

/// Someone beside this body working on it: partway through a timed action on it, or with a repair tool out while it is damaged
/proc/amas_someone_tending(mob/living/patient)
	// A wound counts as damage: snapshot 189, an ERT engineer walked off mid-repair with two severe wounds and full health
	var/mob/living/carbon/wounded = patient
	var/damaged = patient.health < patient.maxHealth * AMAS_REPAIRED_HEALTH || amas_surgery_open(patient) || (istype(wounded) && length(wounded.all_wounds))
	for(var/mob/living/helper in range(1, patient))
		if(helper == patient || helper.stat != STABLE || helper.combat_mode)
			continue
		if(DOING_INTERACTION_WITH_TARGET(helper, patient))
			return helper
		if(damaged && amas_holding_repair_tool(helper))
			return helper
	return null

/// A player beside this body working on it, not an AMAS unit, or null
/proc/amas_player_tending(mob/living/patient)
	for(var/mob/living/helper in range(1, patient))
		if(helper == patient || !helper.client || helper.stat != STABLE || helper.combat_mode || SSamas.brain_of(helper))
			continue
		if(DOING_INTERACTION_WITH_TARGET(helper, patient) || amas_holding_repair_tool(helper) || amas_surgery_open(patient))
			return helper
	return null

/// Whether someone has a tool for fixing a body in their active hand
/proc/amas_holding_repair_tool(mob/living/helper)
	var/obj/item/held = helper.get_active_held_item()
	if(isnull(held))
		return FALSE
	if(held.tool_behaviour || istype(held, /obj/item/stack/cable_coil) || istype(held, /obj/item/stack/medical) || istype(held, /obj/item/shockpaddles))
		return TRUE
	return !isnull(held.reagents?.has_reagent(/datum/reagent/medicine/c2/synthflesh))

/// Whether any of this body's limbs is open for surgery
/proc/amas_surgery_open(mob/living/patient)
	var/mob/living/carbon/carbon_patient = patient
	if(!istype(carbon_patient))
		return FALSE
	for(var/obj/item/bodypart/limb as anything in carbon_patient.bodyparts)
		if(limb.surgery_state & ~SURGERY_PLASTIC_APPLIED)
			return TRUE
	return FALSE

/// Whether a humanoid body is down to crawling, with a leg missing or disabled
/proc/amas_legs_out(mob/living/body)
	var/mob/living/carbon/walker = body
	return istype(walker) && walker.usable_legs < 2
