/**
 * The medical automaton: treats crew who are down anywhere on the station, and hurt crew who come to medbay.
 *
 * It patches people up on the spot with its own supplies. It does not do surgery. Dead crew are the paramedic's job.
 */
/datum/amas_brain/medical
	name = "Medical automaton"
	department = DEPARTMENT_MEDICAL
	task_types = list(
		/datum/amas_task/treat_patient,
		/datum/amas_task/patrol,
	)

/**
 * The paramedic automaton: fetches the dead. Crew who can still be saved go to a bed in medbay and get shocked
 * back to life with its defibrillator. Crew past saving go to the morgue. Synths and automatons go to Robotics.
 * Between bodies it treats crew who are down.
 */
/datum/amas_brain/paramedic
	name = "Paramedic automaton"
	department = DEPARTMENT_MEDICAL
	task_types = list(
		/datum/amas_task/recover_body,
		/datum/amas_task/treat_patient,
		/datum/amas_task/patrol,
	)

/datum/amas_brain/paramedic/setup_body()
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton) || locate(/obj/item/defibrillator) in automaton.get_all_contents())
		return
	var/obj/item/defibrillator/compact/loaded/defib = new(automaton)
	if(!automaton.equip_to_slot_if_possible(defib, ITEM_SLOT_BELT, disable_warning = TRUE) && !automaton.equip_to_storage(defib, ITEM_SLOT_BACK, indirect_action = TRUE) && !automaton.put_in_hands(defib))
		defib.forceMove(automaton.drop_location())


/// Whether this body is a machine: synths, androids and automatons. Machines go to Robotics, not medbay.
/proc/amas_is_robotic(mob/living/body)
	return !!(body.mob_biotypes & MOB_ROBOTIC)

/**
 * Whether this person needs a medical automaton: crew in critical condition anywhere,
 * or hurt crew who walked into medbay for help. Synths and automatons are left to Robotics.
 */
/proc/amas_needs_treatment(mob/living/carbon/human/patient)
	if(!istype(patient) || patient.stat == DEAD || isnull(patient.mind) || amas_is_robotic(patient))
		return FALSE
	if(patient.stat >= SOFT_CRIT)
		return TRUE
	if(!istype(get_area(patient), /area/station/medical))
		return FALSE
	return patient.get_brute_loss() + patient.get_fire_loss() + patient.get_tox_loss() >= AMAS_MEDBAY_TREATMENT_DAMAGE || patient.is_bleeding()

/// Every crew member on the station who needs treatment right now
/proc/amas_patients()
	var/list/patients = list()
	for(var/mob/living/carbon/human/patient as anything in GLOB.human_list)
		if(is_station_level(patient.z) && amas_needs_treatment(patient))
			patients += patient
	return patients

/**
 * Patches up one patient: a few seconds of work heals a chunk of damage and slows bleeding.
 * The patient is treated again until they no longer need it.
 */
/datum/amas_task/treat_patient
	name = "Treating a patient"
	work_time = 5 SECONDS

/datum/amas_task/treat_patient/get_candidates()
	return amas_patients()

/datum/amas_task/treat_patient/needs_job(mob/living/carbon/human/patient)
	return amas_needs_treatment(patient)

/datum/amas_task/treat_patient/describe()
	return "treating [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/treat_patient/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] kneels by [target] and starts patching [target.p_them()] up."))

/datum/amas_task/treat_patient/do_job(mob/living/worker)
	var/mob/living/carbon/human/patient = target
	if(patient.stat >= SOFT_CRIT)
		patient.adjust_oxy_loss(-AMAS_TREATMENT_OXY_HEAL)
	patient.heal_overall_damage(brute = AMAS_TREATMENT_HEAL, burn = AMAS_TREATMENT_HEAL)
	patient.adjust_tox_loss(-AMAS_TREATMENT_HEAL / 2)
	for(var/datum/wound/wound as anything in patient.all_wounds)
		if(wound.blood_flow)
			wound.adjust_blood_flow(-AMAS_TREATMENT_BLEED_REDUCTION)
	playsound(patient, 'sound/items/gauze/bandage_end1.ogg', 30, TRUE)
	worker.visible_message(span_notice("[worker] patches up [patient]'s injuries."))
	log_game("AMAS: [worker.real_name] treated [key_name(patient)] at [AREACOORD(patient)].")

/**
 * Whether a dead body needs fetching: lying out somewhere, not already in a morgue tray or a bag.
 * Dead crew count, and so do dead automatons, which go to Robotics for repair.
 */
/proc/amas_needs_recovery(mob/living/carbon/human/body)
	if(!istype(body) || body.stat != DEAD || !isturf(body.loc))
		return FALSE
	var/automaton = (body in SSamas.automatons)
	if(isnull(body.mind) && !automaton)
		return FALSE
	if(amas_is_robotic(body))
		return !amas_in_robotics(body)
	// Already on a bed in medbay and past saving: leave it for the crew
	if(amas_in_medbay(body) && !amas_can_revive(body) && amas_on_treatment_spot(body))
		return FALSE
	return TRUE

/// Every dead crew member on the station whose body is lying out
/proc/amas_dead_crew()
	var/list/bodies = list()
	for(var/mob/living/carbon/human/body as anything in GLOB.human_list)
		if(is_station_level(body.z) && amas_needs_recovery(body))
			bodies += body
	return bodies

/// Whether a medical automaton could bring this body back with a defibrillator, after patching it up if needed
/proc/amas_can_revive(mob/living/carbon/human/body)
	if(amas_is_robotic(body))
		return FALSE // Machines need the reboot surgery in Robotics
	var/result = body.can_defib()
	return result == DEFIB_POSSIBLE || result == DEFIB_FAIL_TISSUE_DAMAGE

/proc/amas_in_robotics(atom/thing)
	return istype(get_area(thing), /area/station/science/robotics)

/proc/amas_in_medbay(atom/thing)
	var/area/place = get_area(thing)
	return istype(place, /area/station/medical) && !istype(place, /area/station/medical/morgue)

/// Whether a body lies on a bed, stasis bed or operating table
/proc/amas_on_treatment_spot(mob/living/body)
	var/turf/spot = get_turf(body)
	return !isnull(locate(/obj/structure/bed) in spot) || !isnull(locate(/obj/machinery/stasis) in spot) || !isnull(locate(/obj/structure/table/optable) in spot)

/// Whether something is in the way of putting a body on this spot
/proc/amas_spot_taken(atom/spot, mob/living/worker, mob/living/body)
	for(var/mob/living/occupant in get_turf(spot))
		if(occupant != worker && occupant != body)
			return TRUE
	return FALSE

#define RECOVERY_FETCH 1
#define RECOVERY_CARRY 2
#define RECOVERY_REVIVE 3
#define RECOVERY_MORGUE 4

/**
 * Fetches a dead body. Revivable crew are carried to a bed in medbay, patched up and shocked back to life.
 * Crew past saving go to a free morgue tray. Synths and automatons are carried to Robotics and left for repair.
 * Done in stages: walk to the body, drag it, then work on it.
 */
/datum/amas_task/recover_body
	name = "Recovering a body"
	continuous = TRUE
	/// The dead crew member
	var/mob/living/carbon/human/patient
	/// Which stage we are at
	var/stage = RECOVERY_FETCH
	/// Where we are taking the body: a bed in medbay, a morgue, or a spot in Robotics
	var/atom/destination

/datum/amas_task/recover_body/Destroy()
	patient = null
	destination = null
	return ..()

/datum/amas_task/recover_body/get_candidates()
	return amas_dead_crew()

/datum/amas_task/recover_body/needs_job(mob/living/carbon/human/body)
	if(!amas_needs_recovery(body))
		return FALSE
	// Someone else is already dragging this one
	return isnull(body.pulledby) || body.pulledby == brain.body

/datum/amas_task/recover_body/pick_target()
	. = ..()
	if(.)
		patient = target

/datum/amas_task/recover_body/still_needed()
	if(QDELETED(patient) || patient.stat != DEAD)
		return FALSE
	if(stage == RECOVERY_MORGUE)
		return !QDELETED(destination) && isturf(patient.loc)
	return isturf(patient.loc) && !QDELETED(target)

/datum/amas_task/recover_body/describe()
	switch(stage)
		if(RECOVERY_CARRY)
			return "carrying [patient] to [destination ? get_area_name(destination, TRUE) : "medbay"]"
		if(RECOVERY_REVIVE)
			return "reviving [patient] in [get_area_name(patient, TRUE)]"
		if(RECOVERY_MORGUE)
			return "putting [patient] in the morgue"
	return "fetching [patient]'s body from [get_area_name(patient, TRUE)]"

/datum/amas_task/recover_body/start_job(mob/living/worker)
	switch(stage)
		if(RECOVERY_REVIVE)
			if(patient.can_defib() == DEFIB_FAIL_TISSUE_DAMAGE)
				worker.visible_message(span_notice("[worker] starts patching up [patient]'s body."))
			else
				worker.visible_message(span_notice("[worker] places defibrillator paddles on [patient]'s chest."))
				playsound(worker, 'sound/machines/defib/defib_charge.ogg', 50, FALSE)
		if(RECOVERY_MORGUE)
			var/obj/structure/bodycontainer/morgue/morgue = destination
			morgue.open()

/datum/amas_task/recover_body/do_job(mob/living/worker)
	switch(stage)
		if(RECOVERY_FETCH)
			pick_up(worker)
		if(RECOVERY_CARRY)
			put_down(worker)
		if(RECOVERY_REVIVE)
			revive(worker)
		if(RECOVERY_MORGUE)
			store(worker)

/// We are next to the body: start dragging it, or work on it here if it is already on a bed in medbay
/datum/amas_task/recover_body/proc/pick_up(mob/living/worker)
	var/robotic = amas_is_robotic(patient)
	var/revivable = amas_can_revive(patient)
	if(revivable && amas_in_medbay(patient) && amas_on_treatment_spot(patient))
		start_revive()
		return
	if(robotic)
		destination = find_robotics_spot(worker)
	else
		destination = revivable ? find_bed(worker) : find_morgue(worker)
	if(isnull(destination))
		brain.log_activity("Nowhere to take [patient]: no [robotic ? "free spot in Robotics" : (revivable ? "free bed in medbay" : "free morgue tray")].")
		brain.skip_until[REF(patient)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	worker.start_pulling(patient)
	if(worker.pulling != patient)
		brain.log_activity("Could not get a grip on [patient].")
		target = null
		return
	stage = RECOVERY_CARRY
	target = destination
	brain.log_activity("Picked up [patient], taking [patient.p_them()] to [get_area_name(destination, TRUE)].")
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/// We arrived: lay the body down, then revive it or put it in the morgue
/datum/amas_task/recover_body/proc/put_down(mob/living/worker)
	if(worker.pulling != patient)
		// Someone took the body off us, go and get it back
		stage = RECOVERY_FETCH
		target = patient
		return
	if(istype(destination, /obj/structure/bodycontainer/morgue))
		stage = RECOVERY_MORGUE
		work_time = 2 SECONDS
		return
	if(amas_spot_taken(destination, worker, patient))
		var/atom/other_bed = amas_is_robotic(patient) ? find_robotics_spot(worker) : find_bed(worker)
		if(isnull(other_bed))
			worker.stop_pulling()
			brain.log_activity("Every bed in medbay is taken, left [patient] on the floor.")
			target = null
			return
		destination = other_bed
		target = other_bed
		return
	worker.stop_pulling()
	patient.forceMove(get_turf(destination))
	if(istype(destination, /obj/structure/bed) || istype(destination, /obj/machinery/stasis))
		var/atom/movable/bed = destination
		bed.buckle_mob(patient, force = TRUE)
	if(amas_is_robotic(patient))
		brain.log_activity("Left [patient] in Robotics for repair.")
		log_game("AMAS: [worker.real_name] brought the body of [key_name(patient)] to Robotics at [AREACOORD(patient)].")
		target = null
		return
	start_revive()

/datum/amas_task/recover_body/proc/start_revive()
	stage = RECOVERY_REVIVE
	target = patient
	work_time = 5 SECONDS
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/// One round of work on the body: patch it up until a defibrillator can work, then shock it
/datum/amas_task/recover_body/proc/revive(mob/living/worker)
	var/result = patient.can_defib()
	if(result == DEFIB_FAIL_TISSUE_DAMAGE)
		patient.heal_overall_damage(brute = AMAS_TREATMENT_HEAL * 2, burn = AMAS_TREATMENT_HEAL * 2)
		playsound(patient, 'sound/items/gauze/bandage_end1.ogg', 30, TRUE)
		return
	if(result != DEFIB_POSSIBLE)
		brain.log_activity("[patient] can no longer be revived.")
		target = null
		return
	var/obj/item/defibrillator/defib = locate() in worker.get_all_contents()
	if(isnull(defib))
		brain.log_activity("No defibrillator, left [patient] in [get_area_name(patient, TRUE)] for a doctor.")
		brain.skip_until[REF(patient)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	if(!defib.cell?.use(defib.cell.maxcharge / 10))
		brain.log_activity("Defibrillator is flat, left [patient] in [get_area_name(patient, TRUE)] for a doctor.")
		brain.skip_until[REF(patient)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	// The same as a defibrillator: damage is spread back to just short of death, then a shock
	if(patient.health > AMAS_REVIVE_HEALTH)
		patient.adjust_oxy_loss(patient.health - AMAS_REVIVE_HEALTH, updating_health = FALSE)
	else
		var/total_brute = patient.get_brute_loss()
		var/total_burn = patient.get_fire_loss()
		var/overall_damage = total_brute + total_burn + patient.get_tox_loss() + patient.get_oxy_loss()
		var/missing = patient.health - AMAS_REVIVE_HEALTH
		patient.adjust_oxy_loss(missing * (patient.get_oxy_loss() / overall_damage), updating_health = FALSE)
		patient.adjust_tox_loss(missing * (patient.get_tox_loss() / overall_damage), updating_health = FALSE, forced = TRUE)
		patient.adjust_fire_loss(missing * (total_burn / overall_damage), updating_health = FALSE)
		patient.adjust_brute_loss(missing * (total_brute / overall_damage), updating_health = FALSE)
	patient.updatehealth()
	patient.set_heartattack(FALSE)
	patient.grab_ghost()
	patient.revive()
	patient.emote("gasp")
	patient.set_jitter_if_lower(200 SECONDS)
	playsound(patient, 'sound/machines/defib/defib_zap.ogg', 50, TRUE)
	playsound(patient, 'sound/machines/defib/defib_success.ogg', 50, FALSE)
	worker.visible_message(span_notice("[worker] shocks [patient] back to life."))
	log_combat(worker, patient, "revived (AMAS)")
	brain.log_activity("Revived [patient].")

/// Puts the body in the morgue tray we opened when we started
/datum/amas_task/recover_body/proc/store(mob/living/worker)
	var/obj/structure/bodycontainer/morgue/morgue = destination
	worker.stop_pulling()
	if(!(locate(/mob/living) in morgue.contents))
		patient.forceMove(get_step(morgue, morgue.dir))
		morgue.close()
	if(patient.loc == morgue)
		brain.log_activity("Put [patient] in the morgue.")
		log_game("AMAS: [worker.real_name] put the body of [key_name(patient)] in the morgue at [AREACOORD(morgue)].")
	else
		brain.log_activity("Could not fit [patient] in the morgue.")
	target = null

/// The closest free bed, stasis bed or operating table in medbay we can reach
/datum/amas_task/recover_body/proc/find_bed(mob/living/worker)
	var/atom/best
	var/best_distance = INFINITY
	for(var/obj/candidate in world)
		if(!istype(candidate, /obj/machinery/stasis) && !istype(candidate, /obj/structure/bed) && !istype(candidate, /obj/structure/table/optable))
			continue
		if(candidate.z != worker.z || !amas_in_medbay(candidate) || !brain.is_reachable(candidate) || amas_spot_taken(candidate, worker, patient))
			continue
		var/distance = get_dist(worker, candidate)
		// Stasis beds first: they stop the body rotting while we work
		if(istype(candidate, /obj/machinery/stasis))
			distance -= 50
		if(distance < best_distance)
			best_distance = distance
			best = candidate
	return best

/// A free operating table or bed in Robotics, or failing that any open floor there
/datum/amas_task/recover_body/proc/find_robotics_spot(mob/living/worker)
	var/atom/best
	var/best_distance = INFINITY
	for(var/obj/candidate in world)
		if(!istype(candidate, /obj/structure/table/optable) && !istype(candidate, /obj/structure/bed))
			continue
		if(candidate.z != worker.z || !amas_in_robotics(candidate) || !brain.is_reachable(candidate) || amas_spot_taken(candidate, worker, patient))
			continue
		var/distance = get_dist(worker, candidate)
		if(distance < best_distance)
			best_distance = distance
			best = candidate
	if(best)
		return best
	for(var/area/station/science/robotics/robotics in GLOB.areas)
		for(var/turf/open/floor/spot in robotics.get_turfs_from_all_zlevels())
			if(spot.z != worker.z || spot.is_blocked_turf() || amas_spot_taken(spot, worker, patient) || !brain.is_reachable(spot))
				continue
			var/distance = get_dist(worker, spot)
			if(distance < best_distance)
				best_distance = distance
				best = spot
	return best

/// The closest empty, unlocked morgue we can reach
/datum/amas_task/recover_body/proc/find_morgue(mob/living/worker)
	var/obj/structure/bodycontainer/morgue/best
	var/best_distance = INFINITY
	for(var/obj/structure/bodycontainer/morgue/morgue in GLOB.bodycontainers)
		if(morgue.z != worker.z || morgue.locked || (locate(/mob/living) in morgue.contents) || !brain.is_reachable(morgue))
			continue
		var/turf/tray_spot = get_step(morgue, morgue.dir)
		if(isnull(tray_spot) || tray_spot.is_blocked_turf(exclude_mobs = TRUE, source_atom = morgue.connected))
			continue
		var/distance = get_dist(worker, morgue)
		if(distance < best_distance)
			best_distance = distance
			best = morgue
	return best

/datum/amas_task/recover_body/on_end(mob/living/worker)
	if(worker?.pulling == patient)
		worker.stop_pulling()

#undef RECOVERY_FETCH
#undef RECOVERY_CARRY
#undef RECOVERY_REVIVE
#undef RECOVERY_MORGUE
