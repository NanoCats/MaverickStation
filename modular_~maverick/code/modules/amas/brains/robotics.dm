/**
 * The roboticist automaton: repairs and reboots machines in Robotics, fixes cyborgs where they lie, and fetches broken
 * down synths and automatons from around the station.
 *
 * Synths, androids, automatons and cyborgs lying or standing in Robotics get their frames patched
 * a pass at a time, like a welder and cable coil would. A dead one gets rebooted once its frame is
 * sound enough, the way the reboot surgery does. Organic crew are not its job.
 */
/datum/amas_brain/robotics
	name = "Roboticist automaton"
	work_site_roots = list(/area/station/science/robotics)
	department = DEPARTMENT_SCIENCE
	task_types = list(
		/datum/amas_task/recore_protean,
		/datum/amas_task/repair_machine,
		/datum/amas_task/recover_body/machine,
		/datum/amas_task/fit_borg,
		/datum/amas_task/department_autolathe,
		/datum/amas_task/patrol,
	)

/// A roboticist fetches broken down synths and automatons to Robotics, since a paramedic often has no access there.
/datum/amas_task/recover_body/machine

/datum/amas_task/recover_body/machine/needs_job(mob/living/carbon/human/body)
	// Not off a shuttle, which can leave with the roboticist aboard
	return amas_is_robotic(body) && !istype(get_area(body), /area/shuttle) && ..()

/// Roboticists stay in the Robotics workshop so they are there when a machine is brought in
/datum/amas_brain/robotics/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/science/robotics) && amas_in_robotics(GLOB.areas_by_type[area_type]))
			patrol_area_types += area_type
	return length(patrol_area_types) ? patrol_area_types : ..()

/// Brute and burn on a machine's frame, the damage a roboticist can fix. On a body with limbs, only what is on its robotic limbs: a welder does nothing for flesh.
/proc/amas_frame_damage(mob/living/machine)
	if(!iscarbon(machine))
		return machine.get_brute_loss() + machine.get_fire_loss()
	var/mob/living/carbon/body = machine
	var/damage = 0
	for(var/obj/item/bodypart/limb as anything in body.bodyparts)
		if(limb.bodytype & BODYTYPE_ROBOTIC)
			damage += limb.brute_dam + limb.burn_dam
	return damage

/// Whether a dead machine could come back once its frame is fixed
/proc/amas_can_reboot(mob/living/machine)
	if(machine.stat != DEAD)
		return FALSE
	if(HAS_TRAIT(machine, TRAIT_SUICIDED) || HAS_TRAIT(machine, TRAIT_HUSK) || HAS_TRAIT(machine, TRAIT_DEFIB_BLACKLISTED) || HAS_TRAIT(machine, TRAIT_DNR))
		return FALSE
	if(iscyborg(machine))
		var/mob/living/silicon/robot/unit = machine
		return !isnull(unit.mmi)
	if(ishuman(machine))
		return !isnull(machine.get_organ_slot(ORGAN_SLOT_BRAIN))
	return FALSE

/// Whether this machine in Robotics needs the roboticist: a dented frame, or a dead machine it could reboot
/proc/amas_needs_repair(mob/living/machine)
	if(!istype(machine) || !isturf(machine.loc) || !is_station_level(machine.z))
		return FALSE
	if(iscyborg(machine))
		return amas_cyborg_needs_repair(machine)
	// A synthetic body is brought to Robotics for the reboot surgery and repairs.
	if(!ishuman(machine) || !amas_is_robotic(machine) || !amas_in_robotics(machine))
		return FALSE
	// Crew, and our own automatons. Not random NPC bodies.
	if(isnull(machine.mind) && !(machine in SSamas.automatons))
		return FALSE
	if(machine.stat == DEAD)
		return amas_can_reboot(machine)
	return amas_frame_damage(machine) >= AMAS_REPAIR_DAMAGE || !isnull(amas_robotic_wound(machine))

/**
 * Whether a cyborg needs the roboticist. In Robotics: a dented frame or a dead one to reboot. Out on the station a
 * working cyborg welds its own dents and walks in to Robotics when it needs more, so the roboticist waits for it there.
 * Only a dead one, which cannot walk in and is too heavy to haul, gets the roboticist going out to it, and never one on a
 * shuttle that can leave with them both. Snapshot 81: a roboticist chasing cyborgs got shut in the brig, and another
 * rode a shuttle down to lavaland.
 */
/proc/amas_cyborg_needs_repair(mob/living/silicon/robot/machine)
	if(amas_in_robotics(machine))
		if(machine.stat == DEAD)
			return amas_can_reboot(machine)
		return amas_frame_damage(machine) >= AMAS_REPAIR_DAMAGE
	if(machine.stat != DEAD || istype(get_area(machine), /area/shuttle))
		return FALSE
	return amas_can_reboot(machine)

/// Only mechanical wounds on attached robotic limbs. Never erase organic wounds.
/proc/amas_robotic_wound(mob/living/carbon/patient)
	if(!istype(patient))
		return null
	for(var/datum/wound/fault as anything in patient.all_wounds)
		if(QDELETED(fault) || !fault.limb || fault.limb.owner != patient || !(fault.limb.bodytype & BODYTYPE_ROBOTIC))
			continue
		if(istype(fault, /datum/wound/electrical_damage) || istype(fault, /datum/wound/burn/robotic) || istype(fault, /datum/wound/blunt/robotic) || istype(fault, /datum/wound/muscle/robotic))
			return fault
	return null

/// Every machine in Robotics that needs the roboticist
/proc/amas_machines_to_repair()
	var/list/machines = list()
	for(var/mob/living/silicon/robot/unit in GLOB.silicon_mobs)
		if(amas_needs_repair(unit))
			machines += unit
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(amas_needs_repair(person))
			machines += person
	return machines

#define REPAIR_WOUND "service limb"
#define REPAIR_DIAGNOSE "diagnose"
#define REPAIR_WELD "weld"
#define REPAIR_WIRE "wire"
#define REPAIR_FLUSH "flush"
#define REPAIR_GET_DEFIB "get defib"
#define REPAIR_REBOOT "reboot"

/**
 * Repairs a machine in Robotics the way a roboticist would, one visible step at a time: a diagnostic first, then
 * welding out the dents a limb at a time, then replacing scorched wiring, then flushing the coolant and reseating the
 * core of a dead one, and last a reboot. A synthetic body is shocked back with a real defibrillator, which the
 * roboticist fetches from a wall mount or wherever one lies if it has none. A cyborg gets its breaker reset.
 * Each step takes time with the usual progress gears, and says what is being done to whom.
 */
/datum/amas_task/repair_machine
	name = "Repairing a machine"
	work_time = AMAS_REPAIR_TIME
	continuous = TRUE
	/// The machine we are fixing. The target moves to a defibrillator while we fetch one.
	var/mob/living/machine
	/// The step we are on, one of the REPAIR_ defines
	var/step = REPAIR_DIAGNOSE
	/// Whether we ran the diagnostic yet
	var/diagnosed = FALSE
	/// The limb the current weld or wiring step is on, for humanoid machines
	var/obj/item/bodypart/working_on
	var/datum/weakref/fault_ref
	/// Reboots tried that did not take
	var/failed_reboots = 0
	/// Welds and rewires in a row that fixed nothing, so a scratch the tools cannot reach does not keep us at it forever
	var/wasted_passes = 0
	/// Compare damage between visits too. A persistent fault can undo every repair before the next pass.
	var/best_damage
	var/repeated_passes = 0

/datum/amas_task/repair_machine/Destroy()
	machine = null
	working_on = null
	return ..()

/datum/amas_task/repair_machine/candidate_cost(mob/living/candidate)
	// A patient waiting in the workshop takes precedence over a roaming borg.
	return ..() + (amas_in_robotics(candidate) ? 0 : world.maxx + world.maxy)

/datum/amas_task/repair_machine/get_candidates()
	return amas_machines_to_repair()

/datum/amas_task/repair_machine/needs_job(mob/living/candidate)
	if(!amas_needs_repair(candidate) || (candidate == brain.body && !istype(brain, /datum/amas_brain/robotics)))
		return FALSE
	// A player already working on this one keeps it (Aeri, Dec 31: a roboticist took over her revival demo)
	if(candidate != brain.body && amas_player_tending(candidate))
		return FALSE
	// A dead cyborg out on the station is only worth the walk if we could walk back out again with our own ID
	if(candidate != brain.body && !amas_in_robotics(candidate) && !isnull(amas_trapped_exits(brain.body, get_turf(candidate))))
		return FALSE
	return TRUE

/datum/amas_task/repair_machine/pick_target()
	if(istype(brain, /datum/amas_brain/robotics) && amas_needs_repair(brain.body) && brain.is_reachable(brain.body))
		machine = brain.body
		plan_step()
		return TRUE
	. = ..()
	if(.)
		machine = target
		plan_step()

/datum/amas_task/repair_machine/still_needed()
	if(isnull(machine))
		machine = target
	if(QDELETED(machine) || failed_reboots >= AMAS_REPAIR_MAX_REBOOTS || wasted_passes >= AMAS_REPAIR_MAX_WASTED)
		return FALSE
	var/mob/living/player = machine != brain.body && amas_player_tending(machine)
	if(player)
		brain.log_activity("[player] is working on [machine]. Leaving it to them.")
		return FALSE
	if(step == REPAIR_GET_DEFIB && (QDELETED(target) || !amas_defib_available(target)))
		plan_step()
	return amas_needs_repair(machine)

/datum/amas_task/repair_machine/describe()
	var/mob/living/fixing = machine || target
	if(fixing == brain.body)
		return "repairing my own frame in Robotics"
	switch(step)
		if(REPAIR_GET_DEFIB)
			return "fetching a defibrillator from [get_area_name(target, TRUE)] to reboot [fixing]"
		if(REPAIR_REBOOT)
			return "rebooting [fixing] in Robotics"
	if(istype(fixing) && fixing.stat == DEAD)
		return "repairing and rebooting [fixing] in Robotics"
	return "repairing [fixing || "a machine"] in Robotics"

/datum/amas_task/repair_machine/brief()
	if(step == REPAIR_GET_DEFIB)
		return "Fetching a defibrillator ([get_area_name(target, TRUE)])"
	return ..()

/// Works out the next step from the state the machine is in
/datum/amas_task/repair_machine/proc/plan_step()
	working_on = null
	fault_ref = null
	target = machine
	work_time = AMAS_REPAIR_TIME
	if(!diagnosed)
		step = REPAIR_DIAGNOSE
		work_time = AMAS_REPAIR_DIAGNOSE_TIME
		return
	var/datum/wound/fault = amas_robotic_wound(machine)
	if(fault)
		step = REPAIR_WOUND
		working_on = fault.limb
		fault_ref = WEAKREF(fault)
		work_time = AMAS_REPAIR_TIME * 2
		return
	var/dead = machine.stat == DEAD
	if(machine.get_brute_loss() > 0 && (dead || amas_frame_damage(machine) >= AMAS_REPAIR_DAMAGE))
		step = REPAIR_WELD
		working_on = worst_limb(BRUTE)
		return
	if(machine.get_fire_loss() > 0 && (dead || amas_frame_damage(machine) >= AMAS_REPAIR_DAMAGE))
		step = REPAIR_WIRE
		working_on = worst_limb(BURN)
		return
	if(!dead)
		step = REPAIR_WELD
		return
	if(ishuman(machine) && internal_damage(machine) > 0)
		step = REPAIR_FLUSH
		return
	step = REPAIR_REBOOT
	work_time = AMAS_REPAIR_REBOOT_TIME
	if(!ishuman(machine) || carried_defib())
		return
	var/atom/source = find_defib()
	if(source)
		step = REPAIR_GET_DEFIB
		target = source
		work_time = 0

/// The robotic limb with the most of this damage type, or null for a cyborg
/datum/amas_task/repair_machine/proc/worst_limb(damage_type)
	if(!iscarbon(machine))
		return null
	var/mob/living/carbon/body = machine
	var/obj/item/bodypart/worst
	for(var/obj/item/bodypart/limb as anything in body.bodyparts)
		var/damage = damage_type == BRUTE ? limb.brute_dam : limb.burn_dam
		if(damage <= 0 || !(limb.bodytype & BODYTYPE_ROBOTIC))
			continue
		if(isnull(worst) || damage > (damage_type == BRUTE ? worst.brute_dam : worst.burn_dam))
			worst = limb
	return worst

/// Damage inside the frame that has to be fixed before a reboot takes
/datum/amas_task/repair_machine/proc/internal_damage(mob/living/carbon/human/body)
	return body.get_oxy_loss() + body.get_tox_loss() + body.get_organ_loss(ORGAN_SLOT_BRAIN)

/// What we call the part we are working on
/datum/amas_task/repair_machine/proc/part_name()
	return working_on ? "[machine]'s [working_on.plaintext_zone]" : "[machine]'s chassis"

/datum/amas_task/repair_machine/start_job(mob/living/worker)
	switch(step)
		if(REPAIR_DIAGNOSE)
			playsound(machine, 'sound/machines/ping.ogg', 40, TRUE)
			worker.visible_message(span_notice("[worker] plugs a diagnostic cable into [machine]'s maintenance port."))
			machine.balloon_alert_to_viewers("running diagnostics...")
		if(REPAIR_WOUND)
			var/datum/wound/fault = amas_robotic_wound(machine)
			if(!fault)
				return
			var/wiring = istype(fault, /datum/wound/electrical_damage) || istype(fault, /datum/wound/burn/robotic)
			brain.hold_tool(wiring ? /obj/item/wirecutters : /obj/item/screwdriver)
			worker.visible_message(span_notice("[worker] opens [part_name()] to repair [fault.name]."))
		if(REPAIR_WELD)
			playsound(machine, 'sound/items/tools/welder.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] starts welding the dents out of [part_name()]."))
			machine.balloon_alert_to_viewers("welding...")
		if(REPAIR_WIRE)
			playsound(machine, 'sound/items/tools/wirecutter.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] starts stripping the scorched wiring out of [part_name()]."))
			machine.balloon_alert_to_viewers("rewiring...")
		if(REPAIR_FLUSH)
			playsound(machine, 'sound/items/tools/screwdriver.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] unscrews [machine]'s chest panel, flushes the coolant lines and reseats the core."))
			machine.balloon_alert_to_viewers("flushing coolant...")
		if(REPAIR_REBOOT)
			var/obj/item/defibrillator/defib = carried_defib()
			if(iscyborg(machine))
				playsound(machine, 'sound/items/tools/screwdriver.ogg', 50, TRUE)
				worker.visible_message(span_notice("[worker] opens [machine]'s cover and reaches for the breaker."))
			else if(defib)
				playsound(machine, 'sound/machines/defib/defib_charge.ogg', 50, FALSE)
				worker.visible_message(span_notice("[worker] places [defib]'s paddles on [machine]'s chassis and charges them."))
			else
				playsound(machine, 'sound/items/tools/screwdriver.ogg', 50, TRUE)
				worker.visible_message(span_notice("[worker] has no defibrillator, and starts rigging a reboot pulse into [machine]'s port with a multitool."))
			machine.balloon_alert_to_viewers("rebooting...")

/datum/amas_task/repair_machine/do_job(mob/living/worker)
	if(isnull(machine))
		machine = target
		plan_step()
	if(!istype(machine))
		return
	switch(step)
		if(REPAIR_DIAGNOSE)
			diagnosed = TRUE
			var/report = diagnosis()
			worker.visible_message(span_notice("[worker] reads the fault list off [machine]: [report]."))
			brain.log_activity("Diagnosed [machine]: [report].")
		if(REPAIR_WOUND)
			var/datum/wound/fault = amas_robotic_wound(machine)
			if(fault && fault == fault_ref?.resolve() && fault.limb == working_on)
				brain.log_activity("Serviced [fault.name] on [machine]'s [working_on.name].")
				fault.remove_wound()
				qdel(fault)
				machine.updatehealth()
		if(REPAIR_WELD, REPAIR_WIRE)
			var/before = amas_frame_damage(machine)
			if(repeating_damage(before))
				brain.log_activity("Recurring damage on [machine]. Pausing repairs for other patients.")
				brain.skip_until[REF(machine)] = world.time + AMAS_REPAIR_WAIT_LIMIT
				wasted_passes = AMAS_REPAIR_MAX_WASTED
				return
			if(step == REPAIR_WELD)
				heal(AMAS_REPAIR_HEAL, 0)
				worker.visible_message(span_notice("[worker] finishes welding [part_name()]."))
			else
				heal(0, AMAS_REPAIR_HEAL)
				worker.visible_message(span_notice("[worker] splices fresh wiring into [part_name()]."))
			if(amas_frame_damage(machine) < before)
				wasted_passes = 0
			else if(++wasted_passes >= AMAS_REPAIR_MAX_WASTED)
				brain.log_activity("Stopped working on [machine]: the tools are not fixing what is left.")
				brain.skip_until[REF(machine)] = world.time + AMAS_REPAIR_WAIT_LIMIT
				return
		if(REPAIR_FLUSH)
			machine.adjust_oxy_loss(-AMAS_REPAIR_HEAL, updating_health = FALSE)
			machine.adjust_tox_loss(-AMAS_REPAIR_HEAL, updating_health = FALSE, forced = TRUE)
			machine.adjust_organ_loss(ORGAN_SLOT_BRAIN, -AMAS_REPAIR_HEAL)
			machine.updatehealth()
			worker.visible_message(span_notice("[worker] closes [machine]'s chest panel."))
		if(REPAIR_GET_DEFIB)
			take_defib(worker)
		if(REPAIR_REBOOT)
			reboot(worker)
	if(machine.stat != DEAD && amas_frame_damage(machine) < AMAS_REPAIR_DAMAGE && !amas_robotic_wound(machine))
		brain.log_activity("Repaired [machine].")
		return
	plan_step()

/// A pass can heal immediately yet lose all its progress to a persistent wound by the next pass.
/datum/amas_task/repair_machine/proc/repeating_damage(before)
	if(isnull(best_damage) || before < best_damage)
		best_damage = before
		repeated_passes = 0
		return FALSE
	return ++repeated_passes >= 4

/// What the diagnostic finds, in a few words
/datum/amas_task/repair_machine/proc/diagnosis()
	var/list/faults = list()
	var/datum/wound/fault = amas_robotic_wound(machine)
	if(fault)
		faults += fault.name
	if(machine.get_brute_loss() > 0)
		faults += "dented plating"
	if(machine.get_fire_loss() > 0)
		faults += "scorched wiring"
	if(ishuman(machine) && internal_damage(machine) > 0)
		faults += "coolant contamination"
	if(machine.stat == DEAD)
		faults += "no core activity, reboot required"
	return length(faults) ? english_list(faults) : "no faults"

/// Heals one pass on the limb we are working on, or spread over the chassis for a cyborg
/datum/amas_task/repair_machine/proc/heal(brute, burn)
	if(working_on && working_on.owner == machine)
		// Wiring passes work the wounds the way a player's tools do: splicing eases an electrical fault, cooling an overheat.
		var/mob/living/carbon/patient = machine
		if(istype(patient) && length(patient.all_wounds))
			for(var/datum/wound/wound as anything in patient.all_wounds.Copy())
				if(QDELETED(wound) || wound.limb != working_on)
					continue
				if(burn && istype(wound, /datum/wound/electrical_damage))
					var/datum/wound/electrical_damage/fault = wound
					fault.adjust_intensity(-fault.processing_full_shock_threshold * fault.wire_repair_percent)
				else if(burn && istype(wound, /datum/wound/burn/robotic/overheat))
					var/datum/wound/burn/robotic/overheat/hot = wound
					hot.expose_temperature(BODYTEMP_NORMAL, 0.5)
		working_on.heal_damage(brute, burn, required_bodytype = BODYTYPE_ROBOTIC)
		machine.updatehealth()
		return
	if(iscyborg(machine))
		machine.heal_overall_damage(brute, burn)
		return
	machine.heal_overall_damage(brute, burn, required_bodytype = BODYTYPE_ROBOTIC)

/datum/amas_task/repair_machine/proc/carried_defib()
	return locate(/obj/item/defibrillator) in brain.body.get_all_contents()

/// Where to get a defibrillator: one lying around, or one on a wall mount whose clamps are open
/datum/amas_task/repair_machine/proc/find_defib()
	var/mob/living/body = brain.body
	var/atom/best
	var/best_distance = INFINITY
	for(var/obj/machinery/defibrillator_mount/mount as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/defibrillator_mount))
		if(mount.z != body.z || !amas_defib_available(mount) || !brain.is_reachable(mount))
			continue
		var/distance = get_dist(body, mount)
		if(distance < best_distance)
			best_distance = distance
			best = mount
	for(var/obj/item/defibrillator/defib in range(AMAS_REPAIR_DEFIB_SEARCH_RANGE, body))
		if(!amas_defib_available(defib) || !brain.is_reachable(defib))
			continue
		var/distance = get_dist(body, defib)
		if(distance < best_distance)
			best_distance = distance
			best = defib
	return best

/// Takes the defibrillator we came for and goes back to the machine
/datum/amas_task/repair_machine/proc/take_defib(mob/living/worker)
	if(istype(target, /obj/machinery/defibrillator_mount))
		var/obj/machinery/defibrillator_mount/mount = target
		if(amas_defib_available(mount))
			mount.click_alt(worker)
	else if(isitem(target) && amas_defib_available(target) && !worker.put_in_hands(target))
		var/mob/living/carbon/human/automaton = worker
		var/obj/item/pack = istype(automaton) ? automaton.back : null
		pack?.atom_storage?.attempt_insert(target, worker, messages = FALSE)
	var/obj/item/defibrillator/defib = carried_defib()
	if(defib)
		brain.log_activity("Took [defib] from [get_area_name(target, TRUE)] to reboot [machine].")
		return
	// Somebody beat us to it. Look again, or fall back to a multitool pulse.
	brain.skip_until[REF(target)] = world.time + AMAS_RECORE_RETRY_TIME

/// Brings the machine back, like the reboot surgery: a defibrillator shock, a cyborg's breaker, or a rigged pulse
/datum/amas_task/repair_machine/proc/reboot(mob/living/worker)
	if(!amas_can_reboot(machine) || !machine.can_be_revived())
		failed_reboots++
		worker.visible_message(span_warning("[machine] does not respond."))
		if(failed_reboots >= AMAS_REPAIR_MAX_REBOOTS)
			brain.log_activity("[machine] will not reboot. Leaving it for a crew roboticist.")
			brain.skip_until[REF(machine)] = world.time + AMAS_RECORE_RETRY_TIME
		return
	var/obj/item/defibrillator/defib = carried_defib()
	if(ishuman(machine) && defib)
		if(!defib.cell?.use(defib.cell.maxcharge / 10))
			playsound(machine, 'sound/machines/defib/defib_failed.ogg', 50, FALSE)
			worker.visible_message(span_warning("[defib] buzzes: the cell is too low. [worker] falls back on a multitool pulse."))
		else
			playsound(machine, 'sound/machines/defib/defib_zap.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] shocks [machine] with [defib]."))
	machine.notify_revival("Your frame is being rebooted by [worker].", source = machine)
	if(iscarbon(machine))
		var/mob/living/carbon/carbon_machine = machine
		carbon_machine.set_heartattack(FALSE)
		// A frame that bled out its oil gets topped up before the reboot, or it shuts down again at once
		if(CAN_HAVE_BLOOD(carbon_machine) && carbon_machine.blood_volume < BLOOD_VOLUME_SAFE)
			carbon_machine.blood_volume = BLOOD_VOLUME_SAFE
			worker.visible_message(span_notice("[worker] tops up [machine]'s oil."))
	if(!machine.revive())
		failed_reboots++
		return
	playsound(machine, 'sound/machines/chime.ogg', 50, TRUE)
	if(iscyborg(machine))
		worker.visible_message(span_notice("[worker] flips [machine]'s breaker. [machine] whirs back to life!"))
	else
		worker.visible_message(span_notice("[machine] whirs back to life!"))
	brain.log_activity("Rebooted [machine][defib ? " with [defib]" : ""].")

/// Whether a defibrillator, or a wall mount holding one, can be taken
/proc/amas_defib_available(atom/thing)
	if(istype(thing, /obj/machinery/defibrillator_mount))
		var/obj/machinery/defibrillator_mount/mount = thing
		return !isnull(mount.defib) && !mount.clamps_locked
	if(istype(thing, /obj/item/defibrillator))
		return isturf(thing.loc) && is_station_level(thing.z)
	return FALSE

#undef REPAIR_WOUND
#undef REPAIR_DIAGNOSE
#undef REPAIR_WELD
#undef REPAIR_WIRE
#undef REPAIR_FLUSH
#undef REPAIR_GET_DEFIB
#undef REPAIR_REBOOT
