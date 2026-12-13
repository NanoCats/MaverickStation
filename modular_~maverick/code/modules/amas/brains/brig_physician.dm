/**
 * The brig physician automaton: security's own medic.
 *
 * Criminals and officers who die are brought to the brig infirmary and revived there, so a prisoner wakes up in custody
 * instead of in medbay. It patches up anyone in a bad way inside security, and treats hurt officers who come to the
 * brig infirmary, welding up the frames of security automatons and cyborgs.
 *
 * Someone irredeemable is left dead: see security/irredeemable.dm.
 */
/datum/amas_brain/paramedic/brig_physician
	name = "Brig physician automaton"
	department = DEPARTMENT_SECURITY
	task_types = list(
		/datum/amas_task/recover_body/brig,
		/datum/amas_task/treat_brig_patient,
		/datum/amas_task/patrol,
	)

/// The brig physician carries a disabler as a sidearm, holstered until it needs it
/datum/amas_brain/paramedic/brig_physician/setup_body()
	. = ..()
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton) || (locate(/obj/item/gun/energy) in automaton.get_all_contents()))
		return
	var/obj/item/gun/energy/disabler/sidearm = new(automaton)
	if(!automaton.equip_to_slot_if_possible(sidearm, ITEM_SLOT_SUITSTORE, disable_warning = TRUE) && !automaton.equip_to_storage(sidearm, ITEM_SLOT_BACK, indirect_action = TRUE) && !automaton.put_in_hands(sidearm))
		sidearm.forceMove(automaton.drop_location())

/**
 * Security's medic does not run from a fight. Someone who attacked it gets the disabler until they are down. Officers make the arrest. With no charge left it backs off like anyone else.
 */
/datum/amas_brain/paramedic/brig_physician/check_danger()
	if(emag_master_ref || istype(current_task, /datum/amas_task/defend_self) || current_task?.ordered)
		return ..()
	var/mob/living/threat = closest_hostile()
	if(isnull(threat) || amas_is_subdued(threat) || isnull(sidearm()))
		return ..()
	var/datum/amas_task/defend_self/defend = new(src)
	defend.target = threat
	give_task(defend)
	body.say(pick("Stand down!", "Drop it! Now!", "Not in my infirmary!", "Hands where I can see them!"), forced = "AMAS brig physician")
	log_activity("Drawing on [threat].")

/// The disabler, with charge in it, or null
/datum/amas_brain/paramedic/brig_physician/proc/sidearm()
	var/obj/item/gun/energy/gun = locate() in body.get_all_contents()
	if(isnull(gun) || istype(gun.loc, /obj/machinery/recharger) || !gun.can_shoot())
		return null
	return gun

/// Puts the disabler away once the fight is over
/datum/amas_brain/paramedic/brig_physician/check_urgent()
	. = ..()
	if(istype(current_task, /datum/amas_task/defend_self) || world.time - last_hit_at < AMAS_HOLSTER_CALM_TIME)
		return
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton))
		return
	for(var/obj/item/gun/gun in automaton.held_items)
		if(!automaton.equip_to_slot_if_possible(gun, ITEM_SLOT_SUITSTORE, disable_warning = TRUE))
			automaton.equip_to_storage(gun, ITEM_SLOT_BACK, indirect_action = TRUE)

/// Shoots someone with the sidearm until they go down or out of sight. Does not chase.
/datum/amas_task/defend_self
	name = "Defending itself"
	continuous = TRUE

/datum/amas_task/defend_self/still_needed()
	var/mob/living/threat = target
	if(QDELETED(threat) || amas_is_neutralized(threat) || amas_is_subdued(threat))
		return FALSE
	var/datum/amas_brain/paramedic/brig_physician/physician = brain
	return istype(physician) && physician.is_hostile_to(threat) && !isnull(physician.sidearm()) && (threat in view(AMAS_WITNESS_RANGE, brain.body))

/datum/amas_task/defend_self/describe()
	return "holding [target] off with a disabler"

/datum/amas_task/defend_self/act_from_range(mob/living/worker)
	var/datum/amas_brain/paramedic/brig_physician/physician = brain
	var/obj/item/gun/energy/gun = physician.sidearm()
	if(isnull(gun))
		return TRUE
	if(!(gun in worker.held_items))
		if(!physician.free_a_hand() || !worker.put_in_hands(gun))
			return TRUE
	physician.shoot_with(gun, target, "(AMAS brig physician, self-defence)")
	return TRUE

/// The brig physician keeps to the brig infirmary, or the brig on maps without one
/datum/amas_brain/paramedic/brig_physician/get_patrol_area_types()
	var/list/patrol_area_types = amas_station_areas_under(list(/area/station/security/medical))
	if(!length(patrol_area_types))
		patrol_area_types = amas_station_areas_under(list(/area/station/security/brig))
	return length(patrol_area_types) ? patrol_area_types : amas_station_areas_under(list(/area/station/security))

/// Whether something is in the brig infirmary. Maps without one use the brig itself.
/proc/amas_in_brig_infirmary(atom/thing)
	var/area/place = get_area(thing)
	if(istype(place, /area/station/security/medical))
		return TRUE
	return !GLOB.areas_by_type[/area/station/security/medical] && istype(place, /area/station/security/brig)

/// Whether security wants this person: two stars or more
/proc/amas_is_criminal(mob/living/person)
	return SSamas.stars_on(person) >= 2

/// How many people AMAS has charged this person with killing
/proc/amas_murder_count(mob/living/person)
	return amas_count_murders(SSamas.find_wanted(person))

/// Whether this person is left dead: they are irredeemable. See security/irredeemable.dm.
/proc/amas_leave_dead(mob/living/person)
	SSamas.check_irredeemable(SSamas.find_wanted(person))
	return amas_is_irredeemable(person)

/// Why someone is left dead, for the activity log
/proc/amas_leave_dead_reason(mob/living/person)
	return "irredeemable, [amas_irredeemable_reason(person) || "for reasons unknown"]"

/// Whether a brig physician is on duty aboard the station: a player, or one of our automatons. The asker does not count.
/proc/amas_brig_physician_on_duty(mob/living/asker)
	for(var/mob/living/body as anything in SSamas.automatons)
		if(body == asker || body.stat == DEAD || !is_station_level(body.z))
			continue
		if(istype(SSamas.brain_of(body), /datum/amas_brain/paramedic/brig_physician))
			return TRUE
	for(var/mob/living/player in GLOB.player_list)
		if(player == asker || player.stat == DEAD || !is_station_level(player.z) || (player in SSamas.automatons))
			continue
		if(istype(player.mind?.assigned_role, /datum/job/security_medic))
			return TRUE
	return FALSE

/**
 * The brig physician's body recovery: criminals and officers, brought to the brig infirmary and revived there.
 * Anyone else lying dead inside security counts too, since it is right there.
 */
/datum/amas_task/recover_body/brig

/datum/amas_task/recover_body/brig/needs_job(mob/living/carbon/human/body)
	if(!..())
		return FALSE
	return amas_is_criminal(body) || amas_is_officer(body) || istype(get_area(body), /area/station/security)

/datum/amas_task/recover_body/brig/takes_to_brig(mob/living/carbon/human/body)
	return TRUE

/datum/amas_task/recover_body/brig/leaves_for_brig_physician(mob/living/carbon/human/body)
	return FALSE

/// Whether someone in security needs the brig physician: anyone in critical condition, or hurt people who came to the brig infirmary
/proc/amas_needs_brig_treatment(mob/living/patient)
	if(!istype(patient) || patient.stat == DEAD || !is_station_level(patient.z) || !istype(get_area(patient), /area/station/security))
		return FALSE
	if(isnull(patient.mind) && !SSamas.brain_of(patient))
		return FALSE
	if(iscyborg(patient))
		return amas_in_brig_infirmary(patient) && amas_frame_damage(patient) >= AMAS_REPAIR_DAMAGE
	if(!ishuman(patient))
		return FALSE
	if(patient.stat >= SOFT_CRIT)
		return TRUE
	if(!amas_in_brig_infirmary(patient))
		return FALSE
	if(amas_is_robotic(patient))
		return amas_frame_damage(patient) >= AMAS_REPAIR_DAMAGE
	var/mob/living/carbon/human/person = patient
	return person.get_brute_loss() + person.get_fire_loss() + person.get_tox_loss() >= AMAS_MEDBAY_TREATMENT_DAMAGE || person.is_bleeding()

/// Everyone in security who needs the brig physician right now
/proc/amas_brig_patients()
	var/list/patients = list()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(amas_needs_brig_treatment(person))
			patients += person
	for(var/mob/living/silicon/robot/unit in GLOB.silicon_mobs)
		if(amas_needs_brig_treatment(unit))
			patients += unit
	return patients

/**
 * Patches up prisoners and officers in security. People get bandaged, machines get their frames welded.
 */
/datum/amas_task/treat_brig_patient
	name = "Treating a patient in the brig"
	work_time = 5 SECONDS

/datum/amas_task/treat_brig_patient/get_candidates()
	return brain.filter_locatable(amas_brig_patients())

/datum/amas_task/treat_brig_patient/needs_job(mob/living/patient)
	return patient != brain.body && amas_needs_brig_treatment(patient)

/datum/amas_task/treat_brig_patient/describe()
	return "treating [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/treat_brig_patient/brief()
	return "Treating a patient ([get_area_name(target, TRUE)])"

/datum/amas_task/treat_brig_patient/start_job(mob/living/worker)
	var/mob/living/patient = target
	if(amas_is_robotic(patient))
		worker.visible_message(span_notice("[worker] starts welding the dents out of [patient]'s plating."))
		playsound(patient, 'sound/items/tools/welder.ogg', 50, TRUE)
		return
	worker.visible_message(span_notice("[worker] kneels by [patient] and starts patching [patient.p_them()] up."))

/datum/amas_task/treat_brig_patient/do_job(mob/living/worker)
	var/mob/living/patient = target
	if(!amas_is_robotic(patient))
		amas_patch_up(worker, patient)
		return
	if(iscyborg(patient))
		patient.heal_overall_damage(AMAS_REPAIR_HEAL, AMAS_REPAIR_HEAL)
	else
		patient.heal_overall_damage(AMAS_REPAIR_HEAL, AMAS_REPAIR_HEAL, required_bodytype = BODYTYPE_ROBOTIC)
	playsound(patient, 'sound/items/tools/welder2.ogg', 50, TRUE)
	worker.visible_message(span_notice("[worker] finishes welding up [patient]'s frame."))
	log_game("AMAS: [worker.real_name] repaired [key_name(patient)] at [AREACOORD(patient)].")

/**
 * A hurt security body walks to the brig infirmary to get patched up, while a brig physician is on duty.
 * It waits there until it is nearly whole. A fight still comes first: the brain's danger check runs before any task.
 */
/datum/amas_task/report_for_repairs
	name = "Reporting for repairs"
	continuous = TRUE

/datum/amas_task/report_for_repairs/pick_target()
	var/mob/living/body = brain.body
	if(body.health >= body.maxHealth * AMAS_SEC_REPORT_HEALTH || !is_station_level(body.z) || !amas_brig_physician_on_duty(body))
		return FALSE
	target = find_spot()
	return !isnull(target)

/datum/amas_task/report_for_repairs/still_needed()
	var/mob/living/body = brain.body
	return !QDELETED(target) && body.health < body.maxHealth * AMAS_SEC_REPAIRED_HEALTH && amas_brig_physician_on_duty(body)

/// A free floor tile in the brig infirmary, beds first
/datum/amas_task/report_for_repairs/proc/find_spot()
	var/mob/living/body = brain.body
	var/turf/best
	var/best_score = INFINITY
	for(var/area/station/security/infirmary in GLOB.areas)
		if(!amas_in_brig_infirmary(infirmary))
			continue
		for(var/turf/open/floor/spot in infirmary.get_turfs_from_all_zlevels())
			if(spot.z != body.z || amas_spot_taken(spot, body, null) || !brain.is_reachable(spot))
				continue
			var/on_bed = !isnull(locate(/obj/structure/bed) in spot) || !isnull(locate(/obj/machinery/stasis) in spot)
			if(!on_bed && spot.is_blocked_turf())
				continue
			var/score = get_dist(body, spot) - (on_bed ? 20 : 0)
			if(score < best_score)
				best_score = score
				best = spot
	return best

/datum/amas_task/report_for_repairs/do_job(mob/living/worker)
	if(get_turf(worker) != target)
		worker.Move(target, get_dir(worker, target))
	brain.set_doing("Waiting for the brig physician in [get_area_name(target, TRUE)] ([brain.get_reason()])")

/datum/amas_task/report_for_repairs/describe()
	return "getting patched up in [get_area_name(target, TRUE)]"

/datum/amas_task/report_for_repairs/brief()
	return "Getting repaired ([get_area_name(target, TRUE)])"
