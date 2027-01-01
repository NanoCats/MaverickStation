/**
 * The medical automaton: treats crew who are down anywhere on the station, and hurt crew who come to medbay.
 *
 * It patches people up on the spot with its own supplies. It does not do surgery. Dead crew are the paramedic's job.
 */
/datum/amas_brain/medical
	name = "Medical automaton"
	department = DEPARTMENT_MEDICAL
	work_site_roots = list(/area/station/medical/medbay, /area/station/medical/treatment_center, /area/station/medical/exam_room, /area/station/medical/surgery)
	task_types = list(
		/datum/amas_task/treat_patient,
		/datum/amas_task/treat_patient/sensors,
		/datum/amas_task/secure_blood_bank,
		/datum/amas_task/patrol,
	)

/// The medical cyborg: treats crew who are down, with trips to a charger. Fetching the dead stays the paramedic's job.
/datum/amas_brain/medical/unit
	name = "Medical unit"
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/treat_patient,
		/datum/amas_task/treat_patient/sensors,
		/datum/amas_task/secure_blood_bank,
		/datum/amas_task/patrol,
	)

/**
 * The paramedic automaton: fetches the dead. Crew who can still be saved go to a bed in medbay and get shocked
 * back to life with its defibrillator. Crew past saving go to the morgue. Synths and automatons go to Robotics.
 * Between bodies it treats crew who are down.
 *
 * It finds people with its handheld crew monitor, which shows anyone whose suit sensors report their location,
 * or by seeing them. Its patrols sometimes take it anywhere on the station, to find the people the monitor misses.
 */
/datum/amas_brain/paramedic
	name = "Paramedic automaton"
	department = DEPARTMENT_MEDICAL
	// Paramedic Dispatch is where a paramedic waits between calls (Aeri, snapshot 74), watching the crew monitor
	work_site_roots = list(/area/station/medical/paramedic)
	task_types = list(
		/datum/amas_task/recover_body/rescue,
		/datum/amas_task/recover_body,
		/datum/amas_task/recore_protean,
		/datum/amas_task/treat_patient,
		/datum/amas_task/recover_body/rescue/sensors,
		/datum/amas_task/recover_body/sensors,
		/datum/amas_task/treat_patient/sensors,
		/datum/amas_task/patrol,
	)

/datum/amas_brain/paramedic/setup_body()
	var/mob/living/carbon/human/automaton = body
	if(!istype(automaton))
		return
	// Body recovery is the paramedic's job, machines included (Aeri). Without Robotics access it left downed automatons
	// for a roboticist who could not reach them (round 70).
	var/obj/item/card/id/card = automaton.get_idcard(hand_first = FALSE)
	if(card && !(ACCESS_ROBOTICS in card.access))
		card.access += ACCESS_ROBOTICS
	if(!(locate(/obj/item/defibrillator) in automaton.get_all_contents()))
		var/obj/item/defibrillator/compact/loaded/defib = new(automaton)
		if(!automaton.equip_to_slot_if_possible(defib, ITEM_SLOT_BELT, disable_warning = TRUE) && !automaton.equip_to_storage(defib, ITEM_SLOT_BACK, indirect_action = TRUE) && !automaton.put_in_hands(defib))
			defib.forceMove(automaton.drop_location())
	if(!(locate(/obj/item/sensor_device) in automaton.get_all_contents()))
		var/obj/item/sensor_device/monitor = new(automaton)
		if(!automaton.equip_to_storage(monitor, ITEM_SLOT_BACK, indirect_action = TRUE) && !automaton.equip_to_slot_if_possible(monitor, ITEM_SLOT_LPOCKET, disable_warning = TRUE) && !automaton.equip_to_slot_if_possible(monitor, ITEM_SLOT_RPOCKET, disable_warning = TRUE))
			monitor.forceMove(automaton.drop_location())

/// The paramedic finds people on its crew monitor, if it still has one, or by seeing them.
/datum/amas_brain/paramedic/can_locate(mob/living/person)
	if(person.z == body.z && get_dist(body, person) <= AMAS_PARAMEDIC_SIGHT_RANGE && can_see(body, person, AMAS_PARAMEDIC_SIGHT_RANGE))
		return TRUE
	return has_crew_monitor() && amas_sensors_show_location(person, body)

/// Whether the paramedic is carrying a handheld crew monitor
/datum/amas_brain/paramedic/proc/has_crew_monitor()
	return !!(locate(/obj/item/sensor_device) in body.get_all_contents())

/// Sometimes the paramedic walks anywhere on the station, so it comes across people its monitor cannot see.
/datum/amas_brain/paramedic/get_patrol_area_types()
	if(!prob(AMAS_PARAMEDIC_WIDE_PATROL_CHANCE))
		return ..()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(amas_is_kept_area(GLOB.areas_by_type[area_type]))
			patrol_area_types += area_type
	return patrol_area_types

/**
 * Whether a crew monitor held by the viewer would show where this person is: suit sensors on full tracking that are
 * not broken, or monitoring nanites, on the viewer's level or anywhere on the station when both are aboard it.
 */
/proc/amas_sensors_show_location(mob/living/carbon/human/person, atom/viewer)
	if(!istype(person) || isnull(viewer))
		return FALSE
	if(person.z != viewer.z && !(is_station_level(person.z) && is_station_level(viewer.z)))
		return FALSE
	if(person in GLOB.nanite_sensors_list)
		return TRUE
	if(!(person in GLOB.suit_sensors_list))
		return FALSE
	var/obj/item/clothing/under/uniform = person.w_uniform
	return istype(uniform) && uniform.has_sensor > NO_SENSORS && uniform.sensor_mode >= SENSOR_COORDS


/// The name a crew monitor shows for someone: the name on the ID they wear, or Unknown. A stolen ID fools it.
/proc/amas_sensor_name(mob/living/carbon/human/person)
	var/obj/item/card/id/card = person.wear_id?.GetID()
	return card?.registered_name || "Unknown"

/// Whether this body is a machine: synths, androids and automatons. Machines go to Robotics, not medbay.
/proc/amas_is_robotic(mob/living/body)
	return !!(body.mob_biotypes & MOB_ROBOTIC)

/**
 * Whether this person needs a medical automaton: crew in critical condition anywhere,
 * or hurt crew who walked into medbay for help. Synths and automatons are left to Robotics.
 */
/proc/amas_needs_treatment(mob/living/carbon/human/patient)
	if(!istype(patient) || patient.stat == DEAD || (isnull(patient.mind) && amas_sensor_mode(patient) < SENSOR_LIVING) || amas_is_robotic(patient))
		return FALSE
	if(patient.stat >= SOFT_CRIT)
		return TRUE
	// In medbay, or aboard the emergency shuttle where its medics stand by, a lesser injury is worth patching up too
	var/area/where = get_area(patient)
	if(!istype(where, /area/station/medical) && !istype(where, /area/shuttle/escape))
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
	care_task = TRUE
	var/sensor_only = FALSE
	name = "Treating a patient"
	work_time = 5 SECONDS

/datum/amas_task/treat_patient/get_candidates()
	return brain.medical_candidates(amas_patients(), sensor_only)

/datum/amas_task/treat_patient/needs_job(mob/living/carbon/human/patient)
	// Checked again on every tick of care, not only when picking: round two of snapshot 128 had a medic recognise the
	// nightmare and go back to treating it two seconds later
	return amas_needs_treatment(patient) && !brain.care_withheld_from(patient)

/datum/amas_task/treat_patient/describe()
	return "treating [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/treat_patient/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] [iscyborg(worker) ? "rolls up to" : "kneels by"] [target] and starts patching [target.p_them()] up."))

/datum/amas_task/treat_patient/do_job(mob/living/worker)
	amas_patch_up(worker, target)

/// One round of patching someone up: a chunk of damage healed and bleeding slowed
/proc/amas_patch_up(mob/living/worker, mob/living/carbon/human/patient)
	if(patient.stat >= SOFT_CRIT)
		patient.adjust_oxy_loss(-AMAS_TREATMENT_OXY_HEAL)
	patient.heal_overall_damage(brute = AMAS_TREATMENT_HEAL, burn = AMAS_TREATMENT_HEAL)
	patient.adjust_tox_loss(-AMAS_TREATMENT_HEAL / 2)
	var/bleed_before = amas_bleed_rate(patient)
	// A patch also makes progress on the tissue injury behind recurring burns.
	for(var/datum/wound/wound as anything in patient.all_wounds)
		if(istype(wound, /datum/wound/burn/flesh))
			wound.on_synthflesh(AMAS_TREATMENT_HEAL)
		if(wound.blood_flow)
			wound.adjust_blood_flow(-AMAS_TREATMENT_BLEED_REDUCTION)
	// Bleeding that comes from no wound, like a cut or thinned blood, stops under the dressing too. Before this a patient
	// bleeding that way was patched up round after round, healed in full, and still bleeding.
	for(var/obj/item/bodypart/part as anything in patient.get_bodyparts())
		if(part.generic_bleedstacks > 0)
			part.adjustBleedStacks(-AMAS_TREATMENT_BLEED_REDUCTION * 5, minimum = 0)
			part.refresh_bleed_rate()
	playsound(patient, 'sound/items/gauze/bandage_end1.ogg', 30, TRUE)
	worker.visible_message(span_notice("[worker] patches up [patient]'s injuries."))
	var/bleed_note = bleed_before ? ", bleeding [round(bleed_before, 0.1)] to [round(amas_bleed_rate(patient), 0.1)]" : ""
	log_game("AMAS: [worker.real_name] treated [key_name(patient)] at [AREACOORD(patient)][bleed_note].")

/// How fast someone is bleeding, from every wound and cut together
/proc/amas_bleed_rate(mob/living/carbon/patient)
	. = 0
	for(var/obj/item/bodypart/part as anything in patient.get_bodyparts())
		. += part.cached_bleed_rate

/**
 * Whether a dead body needs fetching: lying out somewhere, not already in a morgue tray or a bag.
 * Dead crew count, and so do dead or broken down automatons and synths, which go to Robotics for repair.
 */
/proc/amas_needs_recovery(mob/living/carbon/human/body)
	if(!istype(body) || !isturf(body.loc))
		return FALSE
	// A synthetic body knocked out of action is carried to Robotics too. It will not get up on its own.
	// Soft crit counts: a machine has no breath to lose, so it sits there disabled forever. Round 70 and the soak
	// both had downed automatons lying out all round while the paramedic stood by.
	if(body.stat != DEAD && !(body.stat >= SOFT_CRIT && amas_is_robotic(body)))
		return FALSE
	var/automaton = (body in SSamas.automatons)
	if(isnull(body.mind) && !automaton && amas_sensor_mode(body) < SENSOR_LIVING)
		return FALSE
	if(amas_is_robotic(body))
		return !amas_in_robotics(body)
	// Already on a bed in medbay or the brig infirmary and past saving, or not to be saved: leave it for the crew
	if((amas_in_medbay(body) || amas_in_brig_infirmary(body)) && amas_on_treatment_spot(body) && (amas_leave_dead(body) || !amas_can_revive(body)))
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

/// Whether something is in the Robotics workshop. The mech bay only counts on maps with no other Robotics room.
/proc/amas_in_robotics(atom/thing)
	// A field repair bench is Robotics wherever it stands, for when the real one is gone (ert_roboticist)
	if(length(GLOB.amas_field_repair_benches) && amas_on_field_bench(thing))
		return TRUE
	var/area/place = get_area(thing)
	if(!istype(place, /area/station/science/robotics))
		return FALSE
	return !istype(place, /area/station/science/robotics/mechbay) || !amas_station_has_robotics_workshop()

/// Whether the station has a Robotics room besides the mech bay, once worked out
/datum/amas_globals/var/has_robotics_workshop

/// Whether the station has a Robotics room besides the mech bay. Worked out once.
/proc/amas_station_has_robotics_workshop()
	if(isnull(GLOB.amas.has_robotics_workshop))
		GLOB.amas.has_robotics_workshop = FALSE
		for(var/area_type in GLOB.the_station_areas)
			if(ispath(area_type, /area/station/science/robotics) && !ispath(area_type, /area/station/science/robotics/mechbay))
				GLOB.amas.has_robotics_workshop = TRUE
				break
	return GLOB.amas.has_robotics_workshop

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
#define RECOVERY_STAUNCH 5

/**
 * Fetches a dead body. Revivable crew are carried to a bed in medbay, patched up and shocked back to life.
 * Crew past saving go to a free morgue tray. Synths and automatons are carried to Robotics and left for repair.
 * Done in stages: walk to the body, drag it, then work on it.
 */
/datum/amas_task/recover_body
	care_task = TRUE
	var/sensor_only = FALSE
	name = "Recovering a body"
	continuous = TRUE
	/// The dead crew member
	var/mob/living/carbon/human/patient
	/// Which stage we are at
	var/stage = RECOVERY_FETCH
	/// Where we are taking the body: a bed in medbay, a morgue, or a spot in Robotics
	var/atom/destination
	/// The roller bed the patient rides on, when we brought one
	var/obj/structure/bed/medical/emergency/roller
	/// How many times we worked on the bleeding before moving them, so a wound that will not close does not hold us forever
	var/staunch_tries = 0

/datum/amas_task/recover_body/Destroy()
	patient = null
	destination = null
	roller = null
	return ..()

/datum/amas_task/recover_body/get_candidates()
	return brain.medical_candidates(amas_dead_crew(), sensor_only)

/datum/amas_task/recover_body/needs_job(mob/living/carbon/human/body)
	if(!amas_needs_recovery(body))
		return FALSE
	// A known changeling is security's to burn, not ours to revive
	if(SSamas.is_known_changeling(body))
		return FALSE
	// A prisoner laid out in the brig infirmary is the brig physician's to revive
	if(leaves_for_brig_physician(body))
		return FALSE
	// A machine goes to Robotics. Without the access to get in, leave it for the roboticist instead of grabbing it,
	// walking into a locked door and letting go again.
	if(amas_is_robotic(body) && !can_enter_robotics())
		return FALSE
	// A body adrift in space is for someone who can fly out to it. Round 176: six roboticists with no jetpacks tried the
	// same two bodies out in space about 110 times between them while the station burned.
	if(amas_out_in_space(get_turf(body)) && !brain.could_fly())
		return FALSE
	// Someone else is already dragging this one, or wheeling them on a roller bed
	if(amas_wheeled_by_other(body, brain.body))
		return FALSE
	return isnull(body.pulledby) || body.pulledby == brain.body

/**
 * Whether someone else is carrying or wheeling our patient. They have them, so we let them go instead of taking them
 * back. Snapshot 191: a paramedic and a brig physician pulled the warden off each other all the way to Robotics.
 */
/datum/amas_task/recover_body/proc/someone_else_has(mob/living/worker)
	var/mob/living/holder = patient.pulledby
	if(isnull(holder) && amas_wheeled_by_other(patient, worker))
		var/obj/structure/bed/medical/emergency/roller = patient.buckled
		holder = roller.pulledby
	if(isnull(holder) || holder == worker)
		return FALSE
	brain.log_activity("[holder] has [patient] now, leaving [patient.p_them()] to [holder.p_them()].")
	brain.skip_until[REF(patient)] = world.time + AMAS_CANCEL_SKIP_TIME
	target = null
	return TRUE

/// Whether our body can get into Robotics to drop off a machine
/datum/amas_task/recover_body/proc/can_enter_robotics()
	if(iscyborg(brain.body))
		return TRUE
	var/obj/item/card/id/id_card = brain.body.get_idcard()
	return !isnull(id_card) && (ACCESS_ROBOTICS in id_card.GetAccess())

/datum/amas_task/recover_body/patient_key()
	return patient || target

/datum/amas_task/recover_body/pick_target()
	. = ..()
	if(.)
		patient = target

/datum/amas_task/recover_body/still_needed()
	if(QDELETED(patient))
		return FALSE
	// Dead, or a machine knocked out of action on its way to Robotics
	if(patient.stat != DEAD && !(patient.stat >= SOFT_CRIT && amas_is_robotic(patient)))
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
		if(RECOVERY_STAUNCH)
			return "stopping [patient]'s bleeding in [get_area_name(patient, TRUE)]"
	return "fetching [patient]'s body from [get_area_name(patient, TRUE)]"

/datum/amas_task/recover_body/start_job(mob/living/worker)
	if(stage == RECOVERY_STAUNCH)
		start_staunch(worker)
		return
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
		if(RECOVERY_STAUNCH)
			staunch(worker)

/// Whether a revived body goes to the brig infirmary instead of medbay: anyone security wants
/datum/amas_task/recover_body/proc/takes_to_brig(mob/living/carbon/human/body)
	return amas_is_criminal(body)

/// Whether we leave this body for the brig physician: laid out on a bed in the brig infirmary, with a brig physician on duty
/datum/amas_task/recover_body/proc/leaves_for_brig_physician(mob/living/carbon/human/body)
	return amas_in_brig_infirmary(body) && amas_on_treatment_spot(body) && amas_brig_physician_on_duty(brain.body)

/// We are next to the body: start dragging it, or work on it here if it is already on a bed in medbay
/datum/amas_task/recover_body/proc/pick_up(mob/living/worker)
	if(someone_else_has(worker))
		return
	var/robotic = amas_is_robotic(patient)
	var/leave_dead = amas_leave_dead(patient)
	var/revivable = !leave_dead && amas_can_revive(patient)
	var/to_brig = revivable && takes_to_brig(patient)
	if(revivable && amas_on_treatment_spot(patient) && (to_brig ? amas_in_brig_infirmary(patient) : amas_in_medbay(patient)))
		start_revive()
		return
	if(robotic)
		destination = find_robotics_spot(worker)
	else if(revivable)
		destination = to_brig ? (find_bed(worker, in_brig = TRUE) || find_bed(worker)) : find_bed(worker)
	else
		destination = find_morgue(worker)
	if(leave_dead && !robotic)
		brain.log_activity("Not reviving [patient]: [amas_leave_dead_reason(patient)].")
	if(isnull(destination))
		brain.log_activity("Nowhere to take [patient]: no [robotic ? "free spot in Robotics" : (revivable ? "free bed in medbay" : "free morgue tray")].")
		brain.skip_until[REF(patient)] = world.time + AMAS_CANCEL_SKIP_TIME
		target = null
		return
	if(staunch_first(worker))
		return
	if(!begin_carry(worker))
		brain.log_activity("Could not get a grip on [patient].")
		target = null
		return
	stage = RECOVERY_CARRY
	target = destination
	brain.log_activity("Picked up [patient], taking [patient.p_them()] to [get_area_name(destination, TRUE)].")
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/// We arrived: lay the body down, then revive it or put it in the morgue
/datum/amas_task/recover_body/proc/put_down(mob/living/worker)
	if(!carrying(worker))
		// Dropped on the way: go and get it back. Taken by someone else: they have it now.
		stage = RECOVERY_FETCH
		target = patient
		someone_else_has(worker)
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
	set_down(worker)
	patient.forceMove(get_turf(destination))
	if(istype(destination, /obj/structure/bed) || istype(destination, /obj/machinery/stasis))
		var/atom/movable/bed = destination
		bed.buckle_mob(patient, force = TRUE)
	if(amas_is_robotic(patient))
		if(!amas_in_robotics(patient))
			brain.log_activity("Could not set [patient] down in Robotics.")
			brain.skip_until[REF(patient)] = world.time + AMAS_CANCEL_SKIP_TIME
			target = null
			return
		brain.log_activity("Left [patient] in Robotics for repair.")
		log_game("AMAS: [worker.real_name] brought the body of [key_name(patient)] to Robotics at [AREACOORD(patient)].")
		target = null
		return
	if(leaves_for_brig_physician(patient))
		brain.log_activity("Left [patient] in the brig infirmary for the brig physician.")
		log_game("AMAS: [worker.real_name] brought the body of [key_name(patient)] to the brig infirmary at [AREACOORD(patient)].")
		target = null
		return
	start_revive()

/**
 * Stops the bleeding where the patient lies before moving them, the way Aeri does it: you never drag someone who is
 * bleeding. Returns TRUE when we stay to work on the bleeding first.
 */
/datum/amas_task/recover_body/proc/staunch_first(mob/living/worker)
	if(!patient.is_bleeding() || staunch_tries >= AMAS_STAUNCH_TRIES)
		return FALSE
	stage = RECOVERY_STAUNCH
	target = patient
	work_time = AMAS_STAUNCH_TIME
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")
	return TRUE

/datum/amas_task/recover_body/proc/start_staunch(mob/living/worker)
	var/obj/item/cautery/cautery = locate() in worker.get_all_contents()
	if(cautery)
		worker.visible_message(span_notice("[worker] starts cauterizing [patient]'s bleeding with [cautery]."))
	else
		worker.visible_message(span_notice("[worker] presses down on [patient]'s bleeding."))

/// One go at the bleeding. Once it stops, or we tried long enough, the patient is moved.
/datum/amas_task/recover_body/proc/staunch(mob/living/worker)
	staunch_tries++
	for(var/obj/item/bodypart/part as anything in patient.get_bodyparts())
		if(!part.cached_bleed_rate)
			continue
		for(var/datum/wound/wound as anything in part.wounds)
			if(wound.blood_flow)
				wound.adjust_blood_flow(-AMAS_STAUNCH_AMOUNT)
		part.adjustBleedStacks(-AMAS_STAUNCH_AMOUNT * 5, minimum = 0)
		part.refresh_bleed_rate()
	playsound(patient, 'sound/items/handling/surgery/cautery1.ogg', 30, TRUE)
	worker.visible_message(span_notice("[worker] stops some of the bleeding on [patient]."))
	if(patient.is_bleeding() && staunch_tries < AMAS_STAUNCH_TRIES)
		return
	if(!patient.is_bleeding())
		brain.log_activity("Stopped [patient]'s bleeding before moving [patient.p_them()].")
	stage = RECOVERY_FETCH
	work_time = 0
	target = patient

/// The roller bed we carry: the folded one in an automaton's kit, or the dock a medical cyborg has, loaded
/proc/amas_roller_bed(mob/living/worker)
	for(var/obj/item/emergency_bed/bed in worker.get_all_contents())
		var/obj/item/emergency_bed/silicon/dock = bed
		if(istype(dock) && isnull(dock.loaded))
			continue
		return bed
	return null

/**
 * Starts taking the patient away: on our roller bed if we carry one, pulled along with them strapped in, otherwise
 * dragged. Returns TRUE once the patient is on the move with us.
 */
/datum/amas_task/recover_body/proc/begin_carry(mob/living/worker)
	var/obj/item/emergency_bed/folded = amas_roller_bed(worker)
	var/turf/spot = get_turf(patient)
	if(folded && isopenturf(spot) && !(locate(/obj/structure/bed) in spot))
		var/obj/item/emergency_bed/silicon/dock = folded
		var/obj/structure/bed/medical/emergency/deployed = istype(dock) ? dock.loaded : null
		folded.deploy_bed(worker, spot)
		if(isnull(deployed))
			deployed = locate(/obj/structure/bed/medical/emergency) in spot
		if(deployed)
			deployed.buckle_mob(patient, force = TRUE)
			worker.start_pulling(deployed)
			if(worker.pulling == deployed && (patient in deployed.buckled_mobs))
				roller = deployed
				worker.visible_message(span_notice("[worker] straps [patient] onto [deployed]."))
				return TRUE
			deployed.unbuckle_all_mobs(force = TRUE)
			roller = deployed
			fold_roller(worker)
	worker.start_pulling(patient)
	return worker.pulling == patient

/// Whether the patient is with us: dragged, or strapped to the roller bed we pull
/datum/amas_task/recover_body/proc/carrying(mob/living/worker)
	if(worker.pulling == patient)
		return TRUE
	return !QDELETED(roller) && worker.pulling == roller && (patient in roller.buckled_mobs)

/// Lets go of the patient where we stand, unstrapping them from the roller bed and folding it up again
/datum/amas_task/recover_body/proc/set_down(mob/living/worker)
	worker.stop_pulling()
	if(QDELETED(roller))
		roller = null
		return
	if(patient in roller.buckled_mobs)
		roller.unbuckle_mob(patient, force = TRUE)
	fold_roller(worker)

/// Folds the roller bed and puts it back in our kit, or back in a cyborg's dock
/datum/amas_task/recover_body/proc/fold_roller(mob/living/worker)
	if(QDELETED(roller) || roller.has_buckled_mobs())
		return
	var/obj/item/emergency_bed/silicon/dock = locate() in worker.get_all_contents()
	if(dock && isnull(dock.loaded))
		dock.loaded = roller
		roller.forceMove(dock)
		roller = null
		return
	var/obj/item/emergency_bed/folded = new roller.foldable_type(get_turf(roller))
	qdel(roller)
	roller = null
	if(!worker.equip_to_storage(folded, ITEM_SLOT_BACK, indirect_action = TRUE))
		worker.put_in_hands(folded)

/// Whether a patient rides a roller bed someone else is pulling
/proc/amas_wheeled_by_other(mob/living/person, mob/living/asking)
	var/obj/structure/bed/medical/emergency/roller = person.buckled
	return istype(roller) && roller.pulledby && roller.pulledby != asking

/// Whether doctors are on duty to heal a patient the paramedic brings in: medical units or player doctors aboard
/proc/amas_doctors_on_duty(datum/amas_brain/asking)
	for(var/datum/amas_brain/medical/doctor in SSamas.all_brains())
		if(doctor != asking && !QDELETED(doctor.body) && doctor.body.stat == STABLE && !doctor.leaving && (is_station_level(doctor.body.z) || doctor.body.z == asking?.body?.z))
			return TRUE
	return SSamas.job_has_players(list(/datum/job/doctor, /datum/job/chief_medical_officer))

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
	if(amas_leave_dead(patient))
		brain.log_activity("Not reviving [patient]: [amas_leave_dead_reason(patient)].")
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
	if(amas_is_criminal(patient) && amas_in_brig_infirmary(patient))
		worker.say(brain.amas_line("prisoner_revived"))

/// Puts the body in the morgue tray we opened when we started
/datum/amas_task/recover_body/proc/store(mob/living/worker)
	var/obj/structure/bodycontainer/morgue/morgue = destination
	set_down(worker)
	// Someone may have taken the body off us while we set it down
	if(QDELETED(patient) || !isturf(patient.loc) || get_dist(worker, patient) > 1 || patient.buckled || (patient.pulledby && patient.pulledby != worker))
		brain.log_activity("Lost hold of [patient] at the morgue.")
		target = null
		return
	var/turf/tray_spot = get_step(morgue, morgue.dir)
	// Closing the tray takes everyone on it. Snapshot 128: a paramedic shut itself in with the body.
	if(get_turf(worker) == tray_spot)
		for(var/turf/open/aside in get_adjacent_open_turfs(tray_spot))
			if(aside != get_turf(morgue) && !aside.is_blocked_turf(exclude_mobs = FALSE) && worker.Move(aside, get_dir(tray_spot, aside)))
				break
	if(!(locate(/mob/living) in morgue.contents) && amas_tray_clear(tray_spot, patient))
		patient.forceMove(tray_spot)
		morgue.close()
	if(patient.loc == morgue)
		brain.log_activity("Put [patient] in the morgue.")
		log_game("AMAS: [worker.real_name] put the body of [key_name(patient)] in the morgue at [AREACOORD(morgue)].")
	else
		brain.log_activity("Could not fit [patient] in the morgue.")
	target = null

/// The closest free bed, stasis bed or operating table in medbay, or in the brig infirmary, that we can reach
/datum/amas_task/recover_body/proc/find_bed(mob/living/worker, in_brig = FALSE)
	var/atom/best
	var/best_distance = INFINITY
	// Look through medbay or the brig infirmary only. Searching every object in the world stalls the server.
	for(var/area/station/place in GLOB.areas)
		if(!(in_brig ? amas_in_brig_infirmary(place) : amas_in_medbay(place)))
			continue
		for(var/turf/open/spot in place.get_turfs_by_zlevel(worker.z))
			for(var/obj/candidate in spot)
				if(!istype(candidate, /obj/machinery/stasis) && !istype(candidate, /obj/structure/bed) && !istype(candidate, /obj/structure/table/optable))
					continue
				if(!brain.is_reachable(candidate) || amas_spot_taken(candidate, worker, patient))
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
	// Look through the Robotics rooms only. Searching every object in the world stalls the server.
	for(var/area/station/science/robotics/robotics in GLOB.areas)
		if(!amas_in_robotics(robotics))
			continue
		for(var/turf/open/floor/spot in robotics.get_turfs_by_zlevel(worker.z))
			for(var/obj/candidate in spot)
				if(!istype(candidate, /obj/structure/table/optable) && !istype(candidate, /obj/structure/bed))
					continue
				if(!brain.is_reachable(candidate) || amas_spot_taken(candidate, worker, patient))
					continue
				var/distance = get_dist(worker, candidate)
				if(distance < best_distance)
					best_distance = distance
					best = candidate
	if(best)
		return best
	for(var/area/station/science/robotics/robotics in GLOB.areas)
		if(!amas_in_robotics(robotics))
			continue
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
		// Medbay's morgue first. Snapshot 128: a paramedic took a body to the Detective's Office twice and got shut in there.
		if(!istype(get_area(morgue), /area/station/medical))
			distance += AMAS_MORGUE_NOT_MEDICAL
		if(distance < best_distance)
			best_distance = distance
			best = morgue
	return best

/// Whether nobody but the body stands on a morgue tray's tile, so closing the tray shuts in only the body
/proc/amas_tray_clear(turf/tray_spot, mob/living/body)
	for(var/mob/living/someone in tray_spot)
		if(someone != body)
			return FALSE
	return TRUE

/datum/amas_task/recover_body/on_end(mob/living/worker)
	if(worker && carrying(worker))
		worker.stop_pulling()
	// An empty roller bed is folded up again and kept for the next patient
	if(worker && !QDELETED(roller) && !roller.has_buckled_mobs() && get_dist(worker, roller) <= 1)
		fold_roller(worker)
	roller = null

/**
 * Whether someone down in critical condition needs carrying to a bed: alive, in crit, and not already laid out
 * on a bed in medbay or the brig infirmary.
 */
/proc/amas_needs_rescue(mob/living/carbon/human/person)
	if(!istype(person) || person.stat == DEAD || person.stat < SOFT_CRIT || (isnull(person.mind) && amas_sensor_mode(person) < SENSOR_LIVING) || amas_is_robotic(person) || !isturf(person.loc))
		return FALSE
	if(amas_on_treatment_spot(person) && (amas_in_medbay(person) || amas_in_brig_infirmary(person)))
		return FALSE
	return TRUE

/// Every crew member on the station down in crit and waiting for someone to carry them to a bed
/proc/amas_crit_crew()
	var/list/people = list()
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(is_station_level(person.z) && amas_needs_rescue(person))
			people += person
	return people

/**
 * Carries someone down in crit to a bed in medbay, or the brig infirmary for anyone security wants,
 * and keeps patching them up there until they are out of crit. With no free bed, it patches them up where they lie.
 */
/datum/amas_task/recover_body/rescue
	name = "Rescuing a patient"

/**
 * The most pressing patient first, as Aeri triages on the crew monitor: someone near death or bleeding out comes before
 * someone merely knocked down, and the closer one wins among equals, since getting there fast is half the job.
 */
/datum/amas_task/recover_body/rescue/candidate_cost(mob/living/carbon/human/person)
	. = get_dist(brain.body, person)
	if(person.health <= HEALTH_THRESHOLD_FULLCRIT)
		. -= AMAS_TRIAGE_GRAVE_BONUS
	if(person.is_bleeding())
		. -= AMAS_TRIAGE_BLEEDING_BONUS

/datum/amas_task/recover_body/rescue/get_candidates()
	return brain.medical_candidates(amas_crit_crew(), sensor_only)

/datum/amas_task/recover_body/rescue/needs_job(mob/living/carbon/human/person)
	if(!amas_needs_rescue(person) || leaves_for_brig_physician(person) || amas_wheeled_by_other(person, brain.body) || brain.care_withheld_from(person))
		return FALSE
	return isnull(person.pulledby) || person.pulledby == brain.body

/datum/amas_task/recover_body/rescue/still_needed()
	if(QDELETED(patient) || patient.stat == DEAD || !isturf(patient.loc))
		return FALSE
	switch(stage)
		if(RECOVERY_FETCH)
			return amas_needs_rescue(patient) && !brain.care_withheld_from(patient)
		if(RECOVERY_CARRY, RECOVERY_STAUNCH)
			return !QDELETED(target)
	return patient.stat >= SOFT_CRIT || amas_needs_treatment(patient)

/datum/amas_task/recover_body/rescue/describe()
	switch(stage)
		if(RECOVERY_CARRY)
			return "carrying [patient] to [destination ? get_area_name(destination, TRUE) : "medbay"]"
		if(RECOVERY_REVIVE)
			return "treating [patient] in [get_area_name(patient, TRUE)]"
		if(RECOVERY_STAUNCH)
			return "stopping [patient]'s bleeding in [get_area_name(patient, TRUE)]"
	return "rescuing [patient] from [get_area_name(patient, TRUE)]"

/datum/amas_task/recover_body/rescue/start_job(mob/living/worker)
	if(stage == RECOVERY_STAUNCH)
		start_staunch(worker)
		return
	if(stage == RECOVERY_REVIVE)
		worker.visible_message(span_notice("[worker] [iscyborg(worker) ? "rolls up to" : "kneels by"] [patient] and starts patching [patient.p_them()] up."))

/datum/amas_task/recover_body/rescue/pick_up(mob/living/worker)
	if(someone_else_has(worker))
		return
	var/to_brig = takes_to_brig(patient)
	if(amas_on_treatment_spot(patient) && (to_brig ? amas_in_brig_infirmary(patient) : amas_in_medbay(patient)))
		start_revive()
		return
	destination = to_brig ? (find_bed(worker, in_brig = TRUE) || find_bed(worker)) : find_bed(worker)
	if(isnull(destination))
		brain.log_activity("No free bed for [patient], treating [patient.p_them()] where [patient.p_they()] [patient.p_are()].")
		start_revive()
		return
	if(staunch_first(worker))
		return
	if(!begin_carry(worker))
		brain.log_activity("Could not get a grip on [patient], treating [patient.p_them()] here.")
		start_revive()
		return
	stage = RECOVERY_CARRY
	target = destination
	brain.log_activity("Picked up [patient], taking [patient.p_them()] to [get_area_name(destination, TRUE)].")
	brain.set_doing("[capitalize(describe())] ([brain.get_reason()])")

/// On the bed, or where they lie: patch them up until they are out of crit and need no more treatment
/datum/amas_task/recover_body/rescue/revive(mob/living/worker)
	// Laid out on a bed in medbay with doctors on duty, the patient is theirs to heal, as Aeri showed: the paramedic
	// brings them in and goes back out for the next one
	if(amas_on_treatment_spot(patient) && amas_in_medbay(patient) && amas_doctors_on_duty(brain))
		brain.log_activity("Left [patient] on a bed in [get_area_name(patient, TRUE)] for the doctors.")
		target = null
		return
	amas_patch_up(worker, patient)
	if(patient.stat < SOFT_CRIT && !amas_needs_treatment(patient))
		brain.log_activity("[patient] is stable.")
		target = null

#undef RECOVERY_FETCH
#undef RECOVERY_CARRY
#undef RECOVERY_REVIVE
#undef RECOVERY_MORGUE
#undef RECOVERY_STAUNCH

// Separate passes keep a nearby animal from outranking a crew member in another room.
/datum/amas_task/recover_body/sensors
	sensor_only = TRUE

/datum/amas_task/recover_body/rescue/sensors
	sensor_only = TRUE

/datum/amas_task/treat_patient/sensors
	sensor_only = TRUE

/datum/amas_brain/proc/medical_candidates(list/people, sensor_only)
	var/list/result = list()
	for(var/mob/living/carbon/human/person as anything in people)
		var/secondary = isnull(person.mind) && !(person in SSamas.automatons)
		if(secondary != sensor_only)
			continue
		// The dead too: a medic who revives an attacker still loose puts them straight back in the fight. Boss Rush 145:
		// medics brought the same wizard back nine times. Once security has them cuffed or in the brig, they are revived.
		if(care_withheld_from(person))
			continue
		if(!secondary)
			if(can_locate(person))
				result += person
			continue
		// Vitals alone don't give away a patient's position.
		if(person.z == body.z && get_dist(body, person) <= AMAS_PARAMEDIC_SIGHT_RANGE && can_see(body, person, AMAS_PARAMEDIC_SIGHT_RANGE))
			result += person
		else if(amas_has_crew_monitor(src) && amas_sensors_show_location(person, body))
			result += person
	return result

/**
 * Whether we keep our care from someone we know to be an active attacker: someone we turned hostile to, someone who
 * visibly is a threat (wizard robes, an operative's suit), or someone wanted for violence. Once they are secured, cuffed
 * or in the brig, they get treated like anyone. Snapshot 128: a medic reported the wizard and walked up to treat it the
 * next second, and was beaten to death.
 */
/datum/amas_brain/proc/care_withheld_from(mob/living/carbon/human/patient)
	if(amas_in_custody(patient))
		return FALSE
	return is_hostile_to(patient) || !isnull(amas_threat_on(patient)) || SSamas.stars_on(patient) >= AMAS_CARE_WITHHELD_STARS

/// Whether someone is secured: cuffed, or held in the permanent brig, a holding cell, interrogation or execution
/proc/amas_in_custody(mob/living/person)
	var/mob/living/carbon/held = person
	if(istype(held) && held.handcuffed)
		return TRUE
	return is_type_in_list(get_area(person), list(/area/station/security/prison, /area/station/security/holding_cell, /area/station/security/interrogation, /area/station/security/execution))

/// Do this once, after patients. Do not undo a player's later decision to move a chest.
/datum/controller/subsystem/amas
	var/list/unsecured_blood_banks = list()

/obj/structure/closet/crate/freezer/blood/Initialize(mapload)
	. = ..()
	if(mapload && !anchored && istype(get_area(src), /area/station/medical) && !istype(get_area(src), /area/station/medical/virology))
		SSamas.unsecured_blood_banks[src] = loc

/obj/structure/closet/crate/freezer/blood/Destroy()
	SSamas?.unsecured_blood_banks?.Remove(src)
	return ..()

/datum/amas_task/secure_blood_bank
	name = "Securing the blood freezer"
	work_time = 3 SECONDS

/datum/amas_task/secure_blood_bank/get_candidates()
	return SSamas.unsecured_blood_banks

/datum/amas_task/secure_blood_bank/needs_job(obj/structure/closet/crate/freezer/blood/chest)
	return !chest.anchored && !chest.pulledby && !chest.opened && chest.loc == SSamas.unsecured_blood_banks[chest] && !(locate(/mob/living) in chest)

/datum/amas_task/secure_blood_bank/do_job(mob/living/worker)
	var/obj/structure/closet/crate/freezer/blood/chest = target
	if(still_needed() && worker.Adjacent(chest))
		chest.set_anchored(TRUE)
		SSamas.unsecured_blood_banks -= chest
		brain.log_activity("Anchored the blood freezer in [get_area_name(chest, TRUE)].")
