/**
 * The ERT roboticist's AMAS brain (Aeri, Dec 31).
 *
 * It comes with a relief squad or a five-star Emergency Response Team, and works down this list:
 * 1. Gets incapacitated members of its own response team back on their feet.
 * 2. Recovers and repairs downed AMAS security and engineering units.
 * 3. Restores damaged cyborgs and synthetic crew.
 * 4. Carries the ones too broken to fix where they lie to Robotics, or to its field repair bench when Robotics is gone.
 * 5. Helps the station's roboticist with repairs and upgrades in Robotics when nothing else needs it.
 *
 * It knows a body from its controller. Welding a frame shut and rebooting it brings back the machine; an AMAS unit
 * whose controller was lost (Reece Smail, snapshot 145) still has nobody driving it. Once the frame works, the roboticist
 * checks the controller, and reflashes it only when the unit is verified free of whatever took it.
 *
 * Every repair is real work: it takes time, uses up the welder's charge, cable, repair supplies and spare cells, and
 * stops when someone shoves the roboticist, stuns it or drags the patient off. A roboticist out of supplies says so and
 * carries its patients to Robotics instead. It carries a sidearm and uses it only on someone who attacked it.
 */
/datum/amas_brain/robotics/ert
	name = "ERT roboticist"
	// It goes where the casualties are, creatures or not
	hazard_tolerance = AMAS_HAZARD_CREATURES
	task_types = list(
		/datum/amas_task/field_repair/team,
		/datum/amas_task/field_repair/self,
		/datum/amas_task/field_repair/amas_unit,
		/datum/amas_task/field_repair/synthetic,
		/datum/amas_task/set_up_field_bench,
		/datum/amas_task/recover_body/machine/ert,
		/datum/amas_task/repair_machine,
		/datum/amas_task/fit_carried_upgrade,
		/datum/amas_task/patrol,
	)
	/// The response team we came with, as weakrefs. A relief squad's roboticist reads SSamas.relief_team instead.
	var/list/datum/weakref/team = list()
	/// For a five-star ERT's roboticist, the wanted entry the team was sent for
	var/datum/weakref/wave_entry_ref
	/// The field repair bench we set up, if any
	var/obj/structure/table/optable/field_repair/field_bench
	/// When we may next say on the radio that we ran out of a supply, by supply name
	var/list/supply_nag_at = list()
	/// Machines we could not fix where they lie, by REF(), to be carried in instead
	var/list/carry_in = list()
	/// world.time until which our own kit is spent, so our own damage goes to Robotics instead
	var/self_supplies_out_until = 0

/datum/amas_brain/robotics/ert/Destroy()
	team = null
	wave_entry_ref = null
	field_bench = null
	return ..()

/// Everyone on our response team, still in the round
/datum/amas_brain/robotics/ert/proc/team_members()
	var/list/members = list()
	if(relief_role)
		for(var/datum/weakref/member_ref as anything in SSamas.relief_team)
			var/mob/living/member = member_ref.resolve()
			if(!QDELETED(member) && member != body)
				members += member
	var/datum/amas_wanted/entry = wave_entry_ref?.resolve()
	if(entry && entry.wave == AMAS_WAVE_RESPONSE)
		for(var/datum/weakref/member_ref as anything in entry.wave_team)
			if(!(member_ref in team))
				team += member_ref
	for(var/datum/weakref/member_ref as anything in team.Copy())
		var/mob/living/member = member_ref.resolve()
		if(QDELETED(member))
			team -= member_ref
			continue
		members |= member
	return members

/// The five-star ERT's roboticist goes home once the job its team came for is over, and nobody of ours is left to fix
/datum/amas_brain/robotics/ert/think()
	if(!leaving && wave_entry_ref && wave_job_over())
		recall("the response team's job is over")
	return ..()

/datum/amas_brain/robotics/ert/proc/wave_job_over()
	var/datum/amas_wanted/entry = wave_entry_ref.resolve()
	if(!QDELETED(entry) && entry.active && !entry.jailed && entry.wave == AMAS_WAVE_RESPONSE)
		return FALSE
	for(var/mob/living/member as anything in team_members())
		if(amas_ert_field_repairable(member) || amas_controller_restorable(member))
			return FALSE
	return TRUE

/// Says on the science channel that we ran out of something, now and then
/datum/amas_brain/robotics/ert/proc/report_out_of(supply)
	if(world.time < supply_nag_at[supply])
		return
	supply_nag_at[supply] = world.time + AMAS_ERT_SUPPLY_NAG
	SSamas.dispatch_radio(body, amas_line("ert_robo_out_of", list("%SUPPLY%" = supply)), RADIO_CHANNEL_SCIENCE)
	log_activity("Out of [supply].")

/// A field bench of ours that still stands, on our level
/datum/amas_brain/robotics/ert/proc/our_bench()
	if(QDELETED(field_bench) || field_bench.z != body.z)
		field_bench = null
		for(var/obj/structure/table/optable/field_repair/bench as anything in GLOB.amas_field_repair_benches)
			if(bench.z == body.z && is_station_level(bench.z))
				field_bench = bench
				break
	return field_bench

/**
 * Whether the station's Robotics can still take a casualty: a Robotics room on this level with power for its
 * equipment and air a person could work in. A room that is blown open or dark counts as destroyed.
 */
/proc/amas_robotics_usable(z_level)
	for(var/area/station/science/robotics/robotics in GLOB.areas)
		if(!amas_in_robotics(robotics) || !robotics.powered(AREA_USAGE_EQUIP))
			continue
		for(var/turf/open/floor/spot in robotics.get_turfs_by_zlevel(z_level))
			if(!spot.is_blocked_turf() && amas_turf_is_safe(spot))
				return TRUE
	return FALSE

/**
 * The sidearm. Snapshot 177: roboticists ran from trouble like crew, gun and all (Aeri: "If anyone's going to fight hard
 * it should be specially deployed ERTs"). Now anyone who attacked us, a monster, someone wearing a known threat, or a
 * * dangerous creature loose on the station gets shot at while we are in fighting shape. Only nearly broken, or with nothing left to shoot, do
 * we get out of the way like crew do.
 */
/datum/amas_brain/robotics/ert/check_danger()
	AMAS_CREW_ONLY
	if(emag_master_ref || current_task?.ordered)
		return ..()
	if(istype(current_task, /datum/amas_task/sidearm_defense))
		return
	if(body.health / max(body.maxHealth, 1) >= AMAS_RETREAT_HEALTH && carried_sidearm())
		var/mob/living/threat = sidearm_threat()
		if(isnull(threat))
			return ..()
		if(amas_clear_shot(body, threat))
			var/datum/amas_task/sidearm_defense/defense = new(src)
			defense.target = threat
			log_activity("Drawing my sidearm on [threat].")
			give_task(defense)
		// No clear shot yet: we hold our ground and keep working rather than run
		return
	return ..()

/// The closest thing in sight worth shooting at
/datum/amas_brain/robotics/ert/proc/sidearm_threat()
	return closest_hostile() || closest_monster() || closest_visible_threat(AMAS_WITNESS_RANGE) || closest_dangerous_wildlife(AMAS_WITNESS_RANGE, ignore_weak = TRUE, loose_counts = TRUE)

/// Whether something is still worth shooting at
/datum/amas_brain/robotics/ert/proc/is_sidearm_threat(mob/living/threat)
	if(hostile_until[WEAKREF(threat)] > world.time || !isnull(amas_monster_on_show(threat)))
		return TRUE
	if(ishuman(threat) && !isnull(amas_threat_on(threat)) && isnull(SSamas.brain_of(threat)))
		return TRUE
	return amas_is_dangerous_wildlife(threat, loose_counts = TRUE) && !shrugs_off(threat)

/// A gun we carry that can fire, or could after a fresh magazine
/datum/amas_brain/robotics/ert/proc/carried_sidearm()
	for(var/obj/item/gun/ballistic/gun in body.get_all_contents())
		if(gun.can_shoot() || spare_magazine_for(gun))
			return gun
	return null

/datum/amas_brain/robotics/ert/proc/spare_magazine_for(obj/item/gun/ballistic/gun)
	if(gun.internal_magazine || isnull(gun.accepted_magazine_type))
		return null
	for(var/obj/item/ammo_box/magazine/mag in body.get_all_contents())
		if(mag != gun.magazine && istype(mag, gun.accepted_magazine_type) && mag.ammo_count())
			return mag
	return null

/// Swaps in a fresh magazine when the sidearm runs dry. Returns TRUE if it can fire.
/datum/amas_brain/robotics/ert/proc/reload_sidearm(obj/item/gun/ballistic/gun)
	if(gun.can_shoot())
		return TRUE
	if(gun.magazine?.ammo_count())
		gun.rack(body)
		return gun.can_shoot()
	var/obj/item/ammo_box/magazine/fresh = spare_magazine_for(gun)
	if(isnull(fresh))
		return FALSE
	if(gun.magazine)
		var/obj/item/ammo_box/magazine/spent = gun.magazine
		gun.magazine = null
		spent.forceMove(body.drop_location())
	gun.magazine = fresh
	fresh.forceMove(gun)
	playsound(gun, gun.load_sound, gun.load_sound_volume, gun.load_sound_vary)
	gun.chamber_round()
	if(!gun.chambered)
		gun.rack(body)
	gun.update_appearance()
	body.visible_message(span_warning("[body] slaps a fresh magazine into [gun]."))
	return gun.can_shoot()

/**
 * Shooting at a threat while it stays in sight and we are in fighting shape. Then the gun goes back in the bag and we
 * get back to work.
 */
/datum/amas_task/sidearm_defense
	name = "Defending with a sidearm"
	continuous = TRUE
	hazard_exempt = TRUE

/datum/amas_task/sidearm_defense/pick_target()
	return FALSE

/datum/amas_task/sidearm_defense/still_needed()
	var/mob/living/threat = target
	var/datum/amas_brain/robotics/ert/roboticist = brain
	if(QDELETED(threat) || threat.stat != STABLE || threat.z != brain.body.z || !(threat in view(AMAS_WITNESS_RANGE, brain.body)))
		return FALSE
	if(!roboticist.is_sidearm_threat(threat))
		return FALSE
	if(brain.body.health / max(brain.body.maxHealth, 1) < AMAS_RETREAT_HEALTH)
		return FALSE
	return !isnull(roboticist.carried_sidearm())

/datum/amas_task/sidearm_defense/describe()
	return "shooting at [target]"

/datum/amas_task/sidearm_defense/act_from_range(mob/living/worker)
	var/datum/amas_brain/robotics/ert/roboticist = brain
	var/obj/item/gun/ballistic/gun = roboticist.carried_sidearm()
	if(isnull(gun))
		return TRUE
	if(!(gun in worker.held_items) && (!brain.free_a_hand() || !worker.put_in_hands(gun)))
		return TRUE
	if(!roboticist.reload_sidearm(gun))
		return TRUE
	brain.shoot_with(gun, target, "(AMAS ERT roboticist self-defence)")
	return TRUE

/datum/amas_task/sidearm_defense/on_end(mob/living/worker)
	var/mob/living/carbon/human/person = worker
	if(!istype(person))
		return
	for(var/obj/item/gun/gun in person.held_items)
		if(!person.back?.atom_storage?.attempt_insert(gun, person, messages = FALSE))
			person.equip_to_slot_if_possible(gun, ITEM_SLOT_SUITSTORE, disable_warning = TRUE)

/**
 * Whether a machine can be fixed where it lies: an incapacitated synthetic or AMAS automaton that is not too broken,
 * or a cyborg that is dead, out of charge or badly dented. A dead humanoid machine needs a defibrillator or the reboot
 * surgery, and one missing limbs or wrecked below AMAS_ERT_SEVERE_HEALTH needs a bench: those are carried in instead.
 */
/proc/amas_ert_field_repairable(mob/living/machine)
	if(!istype(machine) || QDELETED(machine) || !isturf(machine.loc) || isnull(machine.loc))
		return FALSE
	if(iscyborg(machine))
		var/mob/living/silicon/robot/unit = machine
		if(machine.stat == DEAD)
			return amas_can_reboot(machine)
		// A cyborg that can still roll walks itself in to Robotics. One with a flat cell cannot.
		return isnull(unit.cell) || unit.cell.charge <= 0
	if(!ishuman(machine) || !amas_is_robotic(machine) || machine.stat == DEAD)
		return FALSE
	if(isnull(machine.mind) && !(machine in SSamas.automatons))
		return FALSE
	if(amas_ert_too_broken(machine))
		return FALSE
	return machine.stat >= SOFT_CRIT || (!isnull(amas_robotic_wound(machine)) && machine.body_position == LYING_DOWN)

/// A machine wrecked past fixing where it lies
/proc/amas_ert_too_broken(mob/living/carbon/machine)
	if(!istype(machine))
		return FALSE
	return length(machine.bodyparts) < 6 || machine.health <= AMAS_ERT_SEVERE_HEALTH

#define FIELD_DIAGNOSE "diagnose"
#define FIELD_WOUND "wound"
#define FIELD_WELD "weld"
#define FIELD_WIRE "wire"
#define FIELD_CELL "cell"
#define FIELD_REBOOT "reboot"
#define FIELD_REFLASH "reflash"
#define FIELD_DONE "done"

/**
 * A repair done where the machine lies, a pass at a time: a diagnostic, then patching robotic wounds with the repair
 * kit, welding dents and splicing scorched wiring with the arc welder and cable, a fresh cell for a flat cyborg, a
 * reboot with the emergency reboot board for a dead one, and last the AMAS controller for a unit that lost it.
 * Each pass takes its time and uses something up.
 */
/datum/amas_task/field_repair
	name = "Field repairs"
	continuous = TRUE
	work_time = AMAS_ERT_REPAIR_TIME
	steps_count_as_progress = TRUE
	/// The machine we are fixing
	var/mob/living/machine
	/// The step we are on, one of the FIELD_ defines
	var/step = FIELD_DIAGNOSE
	var/diagnosed = FALSE
	/// The limb a weld or wiring pass is on
	var/obj/item/bodypart/working_on
	/// Passes in a row that fixed nothing
	var/wasted = 0
	/// Frame damage under this is left alone, unless the machine is broken down
	var/damage_floor = AMAS_ERT_REPAIR_DAMAGE

/datum/amas_task/field_repair/Destroy()
	machine = null
	working_on = null
	return ..()

/datum/amas_task/field_repair/needs_job(mob/living/candidate)
	if(candidate == brain.body)
		return FALSE
	var/datum/amas_brain/robotics/ert/roboticist = brain
	if(roboticist.carry_in[REF(candidate)])
		return FALSE
	// Someone is already carrying or dragging it somewhere
	if(candidate.pulledby && candidate.pulledby != brain.body)
		return FALSE
	return amas_ert_field_repairable(candidate) || amas_controller_restorable(candidate)

/datum/amas_task/field_repair/pick_target()
	. = ..()
	if(.)
		machine = target
		plan_step()

/datum/amas_task/field_repair/still_needed()
	if(isnull(machine))
		machine = target
	if(QDELETED(machine) || wasted >= AMAS_ERT_MAX_WASTED || step == FIELD_DONE)
		return FALSE
	return amas_ert_field_repairable(machine) || amas_controller_restorable(machine)

/datum/amas_task/field_repair/action_key()
	return "[REF(machine)]:[step]"

/datum/amas_task/field_repair/hazard_patient()
	return machine

/datum/amas_task/field_repair/describe()
	switch(step)
		if(FIELD_REBOOT)
			return "rebooting [machine] in [get_area_name(machine, TRUE)]"
		if(FIELD_REFLASH)
			return "restoring [machine]'s AMAS controller in [get_area_name(machine, TRUE)]"
	return "field repairing [machine] in [get_area_name(machine, TRUE)]"

/datum/amas_task/field_repair/callout_line()
	return "Field repairs on [machine], [get_area_name(machine, TRUE)]."

/// Works out the next step from the state the machine is in
/datum/amas_task/field_repair/proc/plan_step()
	working_on = null
	target = machine
	work_time = AMAS_ERT_REPAIR_TIME
	if(!diagnosed)
		step = FIELD_DIAGNOSE
		work_time = AMAS_ERT_DIAGNOSE_TIME
		return
	if(iscyborg(machine))
		var/mob/living/silicon/robot/unit = machine
		// The reboot board only takes once the frame is back above zero
		if(machine.get_brute_loss() > 0 && (machine.health < 0 || amas_frame_damage(machine) >= damage_floor))
			step = FIELD_WELD
			return
		if(machine.get_fire_loss() > 0 && (machine.health < 0 || amas_frame_damage(machine) >= damage_floor))
			step = FIELD_WIRE
			return
		if(isnull(unit.cell) || unit.cell.charge <= unit.cell.maxcharge * 0.1)
			step = FIELD_CELL
			work_time = AMAS_ERT_DIAGNOSE_TIME
			return
		if(machine.stat == DEAD)
			step = FIELD_REBOOT
			work_time = AMAS_ERT_REBOOT_TIME
			return
	else
		var/datum/wound/fault = amas_robotic_wound(machine)
		if(fault)
			step = FIELD_WOUND
			working_on = fault.limb
			work_time = AMAS_ERT_WOUND_TIME
			return
		var/broken = machine.stat >= SOFT_CRIT
		// Only damage on robotic parts takes a weld or cable: burns on anything else would eat cable and fix nothing
		var/obj/item/bodypart/dented = worst_limb(BRUTE)
		if(dented && (broken || amas_frame_damage(machine) >= damage_floor))
			step = FIELD_WELD
			working_on = dented
			return
		var/obj/item/bodypart/scorched = worst_limb(BURN)
		if(scorched && (broken || amas_frame_damage(machine) >= damage_floor))
			step = FIELD_WIRE
			working_on = scorched
			return
	if(amas_controller_restorable(machine))
		step = FIELD_REFLASH
		work_time = AMAS_ERT_REFLASH_TIME
		return
	step = FIELD_DONE
	work_time = 0

/datum/amas_task/field_repair/proc/worst_limb(damage_type)
	var/mob/living/carbon/body = machine
	if(!istype(body))
		return null
	var/obj/item/bodypart/worst
	for(var/obj/item/bodypart/limb as anything in body.bodyparts)
		var/damage = damage_type == BRUTE ? limb.brute_dam : limb.burn_dam
		if(damage <= 0 || !(limb.bodytype & BODYTYPE_ROBOTIC))
			continue
		if(isnull(worst) || damage > (damage_type == BRUTE ? worst.brute_dam : worst.burn_dam))
			worst = limb
	return worst

/datum/amas_task/field_repair/proc/part_name()
	return working_on ? "[machine]'s [working_on.plaintext_zone]" : "[machine]'s chassis"

/datum/amas_task/field_repair/start_job(mob/living/worker)
	switch(step)
		if(FIELD_DIAGNOSE)
			playsound(machine, 'sound/machines/ping.ogg', 40, TRUE)
			worker.visible_message(span_notice("[worker] kneels by [machine] and plugs a diagnostic cable into its maintenance port."))
		if(FIELD_WOUND)
			worker.visible_message(span_notice("[worker] opens [part_name()] and starts patching the damage with repair foam."))
		if(FIELD_WELD)
			brain.hold_tool(/obj/item/weldingtool)
			playsound(machine, 'sound/items/tools/welder.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] starts welding the dents out of [part_name()]."))
		if(FIELD_WIRE)
			brain.hold_tool(/obj/item/stack/cable_coil)
			playsound(machine, 'sound/items/tools/wirecutter.ogg', 50, TRUE)
			worker.visible_message(span_notice("[worker] starts splicing fresh cable into [part_name()]."))
		if(FIELD_CELL)
			worker.visible_message(span_notice("[worker] pops open [machine]'s cover to swap its power cell."))
		if(FIELD_REBOOT)
			worker.visible_message(span_notice("[worker] slots an emergency reboot board into [machine]."))
		if(FIELD_REFLASH)
			brain.hold_tool(/obj/item/multitool)
			playsound(machine, 'sound/machines/beep/twobeep.ogg', 40, TRUE)
			worker.visible_message(span_notice("[worker] jacks into [machine]'s control port and starts reflashing its AMAS controller."))
			machine.balloon_alert_to_viewers("reflashing controller...")

/datum/amas_task/field_repair/do_job(mob/living/worker)
	var/datum/amas_brain/robotics/ert/roboticist = brain
	var/before = amas_frame_damage(machine)
	switch(step)
		if(FIELD_DIAGNOSE)
			diagnosed = TRUE
			var/report = diagnosis()
			worker.visible_message(span_notice("[worker] reads the fault list off [machine]: [report]."))
			brain.log_activity("Diagnosed [machine] in the field: [report].")
		if(FIELD_WOUND)
			var/datum/wound/fault = amas_robotic_wound(machine)
			if(fault && fault.limb == working_on)
				if(!use_repair_supplies(worker))
					give_up_on_supplies(roboticist, "synthetic repair supplies")
					return
				brain.log_activity("Patched [fault.name] on [machine]'s [working_on.name].")
				fault.remove_wound()
				qdel(fault)
				machine.updatehealth()
		if(FIELD_WELD)
			if(!draw_welder_charge(worker))
				give_up_on_supplies(roboticist, "welder charge")
				return
			heal(AMAS_ERT_REPAIR_HEAL, 0)
			worker.visible_message(span_notice("[worker] finishes welding [part_name()]."))
		if(FIELD_WIRE)
			var/obj/item/stack/cable_coil/cable = amas_cable_for(worker, AMAS_ERT_CABLE_PER_PASS)
			if(isnull(cable))
				give_up_on_supplies(roboticist, "cable")
				return
			cable.use(AMAS_ERT_CABLE_PER_PASS)
			heal(0, AMAS_ERT_REPAIR_HEAL)
			worker.visible_message(span_notice("[worker] splices fresh cable into [part_name()]."))
		if(FIELD_CELL)
			if(!swap_cyborg_cell(worker))
				give_up_on_supplies(roboticist, "spare power cells")
				return
		if(FIELD_REBOOT)
			if(!reboot_cyborg(worker))
				return
		if(FIELD_REFLASH)
			if(!amas_restore_controller(machine, brain))
				var/problem = amas_controller_problem(machine)
				brain.log_activity("Could not restore [machine]'s controller: [problem || "it did not take"].")
				brain.skip_until[REF(machine)] = world.time + AMAS_ERT_RETRY_TIME
				step = FIELD_DONE
				return
			worker.visible_message(span_notice("[machine]'s status lights cycle green. Its AMAS controller is back online."))
	var/passed_step = step
	plan_step()
	if(step == FIELD_DONE)
		brain.log_activity("Field repairs on [machine] done.")
		return
	// A weld or cable pass that fixed nothing counts against the job, so a frame that won't mend can't drain the kit
	if((passed_step == FIELD_WELD || passed_step == FIELD_WIRE) && amas_frame_damage(machine) >= before)
		wasted++
		if(wasted >= AMAS_ERT_MAX_WASTED)
			leave_alone()

/// Stops coming back to a machine that passes keep failing on, for a while
/datum/amas_task/field_repair/proc/leave_alone()
	brain.log_activity("Field repairs on [machine] are not taking. Leaving it for now.")
	brain.skip_until[REF(machine)] = world.time + AMAS_ERT_RETRY_TIME

/datum/amas_task/field_repair/self/leave_alone()
	var/datum/amas_brain/robotics/ert/roboticist = brain
	brain.log_activity("Patching myself up is not taking. Leaving it for now.")
	roboticist.self_supplies_out_until = world.time + AMAS_ERT_RETRY_TIME

/// What the diagnostic finds, in a few words. The controller is read apart from the frame.
/datum/amas_task/field_repair/proc/diagnosis()
	var/list/faults = list()
	var/datum/wound/fault = amas_robotic_wound(machine)
	if(fault)
		faults += fault.name
	if(machine.get_brute_loss() > 0)
		faults += "dented plating"
	if(machine.get_fire_loss() > 0)
		faults += "scorched wiring"
	if(iscyborg(machine))
		var/mob/living/silicon/robot/unit = machine
		if(isnull(unit.cell) || unit.cell.charge <= 0)
			faults += "flat cell"
	if(machine.stat == DEAD)
		faults += "frame offline"
	if(amas_controller_lost(machine))
		var/problem = amas_controller_problem(machine)
		faults += problem ? "AMAS controller lost ([problem])" : "AMAS controller lost, frame clean"
	return length(faults) ? english_list(faults) : "no faults"

/// Heals one pass on the limb we are working on, or spread over a cyborg's chassis
/datum/amas_task/field_repair/proc/heal(brute, burn)
	if(working_on && working_on.owner == machine)
		working_on.heal_damage(brute, burn, required_bodytype = BODYTYPE_ROBOTIC)
		machine.updatehealth()
		return
	if(iscyborg(machine))
		machine.heal_overall_damage(brute, burn)
		return
	machine.heal_overall_damage(brute, burn, required_bodytype = BODYTYPE_ROBOTIC)

/// Uses one dose of repair foam or a robotic patch from the kit. Returns FALSE when there is none left.
/datum/amas_task/field_repair/proc/use_repair_supplies(mob/living/worker)
	for(var/obj/item/stack/medical/wound_recovery/foam in worker.get_all_contents())
		if(istype(foam, /obj/item/stack/medical/wound_recovery/robofoam) || istype(foam, /obj/item/stack/medical/wound_recovery/robofoam_super))
			playsound(machine, 'sound/effects/spray.ogg', 40, TRUE)
			foam.use(1)
			return TRUE
	for(var/obj/item/reagent_containers/applicator/pill/robotic_patch/patch in worker.get_all_contents())
		qdel(patch)
		return TRUE
	return FALSE

/// Draws one pass worth of power from the arc welder, putting a spare cell in it when it runs flat
/datum/amas_task/field_repair/proc/draw_welder_charge(mob/living/worker)
	var/obj/item/weldingtool/welder = locate() in worker.get_all_contents()
	if(isnull(welder))
		return FALSE
	var/datum/component/cell/power = welder.GetComponent(/datum/component/cell)
	if(isnull(power))
		// A fuel welder burns fuel instead
		return welder.use(2)
	var/obj/item/stock_parts/power_store/cell/cell = power.inserted_cell
	if(cell && cell.use(cell.maxcharge * AMAS_ERT_WELD_DRAW))
		cell.update_appearance()
		return TRUE
	var/obj/item/stock_parts/power_store/cell/spare = amas_spare_cell(worker, cell)
	if(isnull(spare))
		return FALSE
	if(cell)
		cell.forceMove(worker.drop_location())
		power.inserted_cell = null
	spare.forceMove(welder)
	power.inserted_cell = spare
	power.handle_cell_overlays(FALSE)
	playsound(welder, 'sound/items/weapons/magin.ogg', 40, TRUE)
	worker.visible_message(span_notice("[worker] swaps a fresh cell into [welder]."))
	return spare.use(spare.maxcharge * AMAS_ERT_WELD_DRAW)

/// Puts a spare cell in a flat or cell-less cyborg
/datum/amas_task/field_repair/proc/swap_cyborg_cell(mob/living/worker)
	var/mob/living/silicon/robot/unit = machine
	if(!istype(unit))
		return FALSE
	var/obj/item/stock_parts/power_store/cell/spare = amas_spare_cell(worker, unit.cell)
	if(isnull(spare))
		return FALSE
	var/obj/item/stock_parts/power_store/cell/old = unit.cell
	if(old)
		old.forceMove(worker.drop_location())
	spare.forceMove(unit)
	unit.cell = spare
	unit.diag_hud_set_borgcell()
	playsound(unit, 'sound/items/weapons/magin.ogg', 40, TRUE)
	worker.visible_message(span_notice("[worker] slots a fresh power cell into [unit]."))
	brain.log_activity("Gave [unit] a fresh cell.")
	return TRUE

/// Brings a repaired cyborg back with the reboot board, the way a crew roboticist would
/datum/amas_task/field_repair/proc/reboot_cyborg(mob/living/worker)
	var/mob/living/silicon/robot/unit = machine
	var/datum/amas_brain/robotics/ert/roboticist = brain
	if(!istype(unit))
		return FALSE
	if(!(locate(/obj/item/borg_restart_board) in worker.get_all_contents()))
		give_up_on_supplies(roboticist, "a reboot board")
		return FALSE
	if(unit.health < 0 || !amas_can_reboot(unit) || !unit.revive())
		wasted++
		worker.visible_message(span_warning("[unit] does not respond."))
		return FALSE
	playsound(unit, 'sound/machines/ping.ogg', 75, TRUE)
	unit.logevent("WARN -- System recovered from unexpected shutdown.")
	worker.visible_message(span_notice("[unit] whirs back to life!"))
	brain.log_activity("Rebooted [unit] in the field.")
	return TRUE

/// Out of something this step needs: say so, and leave the machine to be carried in
/datum/amas_task/field_repair/proc/give_up_on_supplies(datum/amas_brain/robotics/ert/roboticist, supply)
	roboticist.report_out_of(supply)
	roboticist.carry_in[REF(machine)] = TRUE
	step = FIELD_DONE

/**
 * Our own team first: they are the reason we came, so we go where they fell, creatures or not. Fire, heat and a
 * crystal coming apart still turn us back: snapshot 189, roboticists took severe risks to fetch the fallen.
 */
/datum/amas_task/field_repair/team
	name = "Field repairs on the team"

/datum/amas_task/field_repair/team/get_candidates()
	var/datum/amas_brain/robotics/ert/roboticist = brain
	return roboticist.team_members()

/datum/amas_task/field_repair/team/pick_target()
	// The base pick skips work in a danger zone. For the team that is exactly where we have to go.
	var/closest_distance = INFINITY
	var/list/claimed = SSamas.claimed_targets(type, brain)
	for(var/mob/living/candidate as anything in get_candidates())
		if(claimed[candidate] || candidate.z != brain.body.z || !brain.is_reachable(candidate) || !needs_job(candidate))
			continue
		var/distance = get_dist(brain.body, candidate)
		if(distance < closest_distance)
			closest_distance = distance
			target = candidate
	if(isnull(target))
		return FALSE
	machine = target
	plan_step()
	return TRUE

/// Downed AMAS security and engineering units
/**
 * We patch ourselves up with our own kit, where we stand. Snapshot 177: a roboticist hurt by a firelock walked to
 * Robotics, got called out to a job on arrival, took damage enough to walk back, and so on. Only a roboticist with its
 * kit spent, or one nearly broken, goes in to Robotics, and there it fixes itself on the bench before it goes back out.
 */
/datum/amas_brain/robotics/ert/check_repairs()
	if(world.time < next_repair_check || leaving)
		return
	if(body.health < body.maxHealth * AMAS_RETREAT_HEALTH)
		return ..()
	if(istype(current_task, /datum/amas_task/field_repair/self) || istype(current_task, /datum/amas_task/field_repair/team) || current_task?.ordered || amas_is_combat_task(current_task) || closest_hostile())
		next_repair_check = world.time + AMAS_REPAIR_CHECK_TIME
		return
	if(world.time >= self_supplies_out_until)
		var/datum/amas_task/field_repair/self/fix = new(src)
		if(fix.pick_target())
			next_repair_check = world.time + AMAS_REPAIR_CHECK_TIME
			log_activity("Damaged ([round(body.health / body.maxHealth * 100)]%). Patching myself up with the field kit.")
			give_task(fix)
			return
		qdel(fix)
		next_repair_check = world.time + AMAS_REPAIR_CHECK_TIME
		return
	// Kit spent and in Robotics: fix ourselves on the bench before taking the next job outside
	if(amas_in_robotics(body) && amas_needs_repair(body))
		next_repair_check = world.time + AMAS_REPAIR_CHECK_TIME
		if(istype(current_task, /datum/amas_task/repair_machine))
			return
		var/datum/amas_task/repair_machine/bench = new(src)
		if(bench.pick_target())
			give_task(bench)
		else
			qdel(bench)
		return
	return ..()

/// Our own damage, fixed with our own kit where we stand
/datum/amas_task/field_repair/self
	name = "Field repairs on myself"
	diagnosed = TRUE
	damage_floor = AMAS_REPAIR_DAMAGE

/datum/amas_task/field_repair/self/needs_job(mob/living/candidate)
	if(candidate != brain.body || !ishuman(candidate) || candidate.stat >= SOFT_CRIT)
		return FALSE
	return !isnull(amas_robotic_wound(candidate)) || amas_frame_damage(candidate) >= damage_floor

/datum/amas_task/field_repair/self/pick_target()
	var/datum/amas_brain/robotics/ert/roboticist = brain
	if(world.time < roboticist.self_supplies_out_until || !needs_job(brain.body))
		return FALSE
	machine = brain.body
	plan_step()
	return step != FIELD_DONE

/datum/amas_task/field_repair/self/still_needed()
	if(QDELETED(machine) || wasted >= AMAS_ERT_MAX_WASTED || step == FIELD_DONE)
		return FALSE
	return needs_job(machine)

/datum/amas_task/field_repair/self/part_name()
	return working_on ? "[machine.p_their()] [working_on.plaintext_zone]" : "[machine.p_their()] chassis"

/datum/amas_task/field_repair/self/describe()
	return "patching myself up in [get_area_name(machine, TRUE)]"

/datum/amas_task/field_repair/self/callout_line()
	return null

/datum/amas_task/field_repair/self/give_up_on_supplies(datum/amas_brain/robotics/ert/roboticist, supply)
	roboticist.report_out_of(supply)
	roboticist.self_supplies_out_until = world.time + AMAS_ERT_RETRY_TIME
	step = FIELD_DONE

/datum/amas_task/field_repair/amas_unit
	name = "Field repairs on an AMAS unit"

/datum/amas_task/field_repair/amas_unit/get_candidates()
	var/list/machines = list()
	for(var/datum/amas_brain/unit_brain as anything in SSamas.all_brains())
		if(unit_brain.department == DEPARTMENT_SECURITY || unit_brain.department == DEPARTMENT_ENGINEERING || istype(unit_brain, /datum/amas_brain/security))
			machines += unit_brain.body
	// Units whose controller is gone have no brain to read the department from, so their job says it
	for(var/mob/living/carbon/human/automaton as anything in SSamas.automatons)
		if(isnull(SSamas.automatons[automaton]) && amas_ert_job_in(automaton, DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_ENGINEERING))
			machines += automaton
	return machines

/// Cyborgs and synthetic crew
/datum/amas_task/field_repair/synthetic
	name = "Field repairs on a synthetic"

/datum/amas_task/field_repair/synthetic/get_candidates()
	var/list/machines = list()
	for(var/mob/living/silicon/robot/unit in GLOB.silicon_mobs)
		if(is_station_level(unit.z))
			machines += unit
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(is_station_level(person.z) && amas_is_robotic(person))
			machines += person
	return machines

/// Whether an automaton's job is in one of these departments
/proc/amas_ert_job_in(mob/living/carbon/human/automaton, department_flags)
	var/datum/job/job = SSjob.get_job(automaton.job)
	return !isnull(job) && (job.departments_bitflags & department_flags)

#undef FIELD_DIAGNOSE
#undef FIELD_WOUND
#undef FIELD_WELD
#undef FIELD_WIRE
#undef FIELD_CELL
#undef FIELD_REBOOT
#undef FIELD_REFLASH
#undef FIELD_DONE

/// Cable we carry with at least this many lengths on it
/proc/amas_cable_for(mob/living/worker, amount)
	for(var/obj/item/stack/cable_coil/cable in worker.get_all_contents())
		if(cable.amount >= amount)
			return cable
	return null

/// A charged power cell we carry loose, not the one already in use
/proc/amas_spare_cell(mob/living/worker, obj/item/stock_parts/power_store/cell/in_use)
	for(var/obj/item/stock_parts/power_store/cell/cell in worker.get_all_contents())
		if(cell == in_use || cell.charge < cell.maxcharge * 0.5)
			continue
		// Only cells sitting in a bag or pocket, not one powering a tool or a suit
		if(!ismob(cell.loc) && !cell.loc.atom_storage)
			continue
		return cell
	return null

/**
 * Carrying in the machines too broken to fix where they lie: dead synthetics, wrecks, and anything we ran out of
 * supplies for. They go to Robotics, or to our field repair bench when Robotics is gone.
 */
/datum/amas_task/recover_body/machine/ert

/datum/amas_task/recover_body/machine/ert/needs_job(mob/living/carbon/human/body)
	if(!..())
		return FALSE
	var/datum/amas_brain/robotics/ert/roboticist = brain
	return body.stat == DEAD || amas_ert_too_broken(body) || roboticist.carry_in[REF(body)]

/datum/amas_task/recover_body/machine/ert/find_robotics_spot(mob/living/worker)
	var/datum/amas_brain/robotics/ert/roboticist = brain
	if(!amas_robotics_usable(worker.z))
		var/obj/structure/table/optable/field_repair/bench = roboticist.our_bench()
		if(bench && !amas_spot_taken(bench, worker, patient) && brain.is_reachable(bench))
			return bench
	return ..()

/datum/amas_task/recover_body/machine/ert/put_down(mob/living/worker)
	. = ..()
	var/datum/amas_brain/robotics/ert/roboticist = brain
	if(patient && amas_in_robotics(patient))
		roboticist.carry_in -= REF(patient)

/**
 * Setting up the field repair bench, when Robotics is gone and a machine needs a bench. It goes on clear, safe floor
 * close to where we stand, and stays until someone breaks it or folds it up.
 */
/datum/amas_task/set_up_field_bench
	name = "Setting up a field repair bench"
	work_time = 4 SECONDS

/datum/amas_task/set_up_field_bench/pick_target()
	var/datum/amas_brain/robotics/ert/roboticist = brain
	if(roboticist.our_bench() || amas_robotics_usable(brain.body.z))
		return FALSE
	if(!(locate(/obj/item/flatpacked_machine/field_repair_bench) in brain.body.get_all_contents()))
		return FALSE
	if(!length(amas_ert_bench_cases(brain)))
		return FALSE
	for(var/turf/open/floor/spot in RANGE_TURFS(3, brain.body))
		if(spot.is_blocked_turf(exclude_mobs = FALSE) || !amas_turf_is_safe(spot) || isspaceturf(spot) || !brain.is_reachable(spot))
			continue
		target = spot
		return TRUE
	return FALSE

/datum/amas_task/set_up_field_bench/still_needed()
	var/datum/amas_brain/robotics/ert/roboticist = brain
	return !QDELETED(target) && !roboticist.our_bench() && !(locate(/obj/structure/table) in target)

/datum/amas_task/set_up_field_bench/start_job(mob/living/worker)
	worker.visible_message(span_notice("[worker] unfolds a field repair bench."))

/datum/amas_task/set_up_field_bench/do_job(mob/living/worker)
	var/obj/item/flatpacked_machine/field_repair_bench/packed = locate() in worker.get_all_contents()
	if(isnull(packed))
		return
	var/datum/amas_brain/robotics/ert/roboticist = brain
	var/obj/structure/table/optable/field_repair/bench = new(target)
	qdel(packed)
	roboticist.field_bench = bench
	playsound(bench, 'sound/items/tools/ratchet.ogg', 50, TRUE)
	SSamas.dispatch_radio(worker, brain.amas_line("ert_robo_bench", list("%place%" = get_area_name(bench, TRUE))), RADIO_CHANNEL_SCIENCE)
	brain.log_activity("Set up a field repair bench in [get_area_name(bench, TRUE)]: Robotics is out of action.")
	log_game("AMAS: [worker.real_name] set up a field repair bench at [AREACOORD(bench)].")

/// Machines that need a bench: the ones we carry in
/proc/amas_ert_bench_cases(datum/amas_brain/robotics/ert/roboticist)
	var/list/cases = list()
	for(var/mob/living/carbon/human/body as anything in amas_dead_crew())
		if(amas_is_robotic(body) && body.z == roboticist.body.z && (body.stat == DEAD || amas_ert_too_broken(body) || roboticist.carry_in[REF(body)]))
			cases += body
	return cases

/**
 * Downtime work in Robotics: fitting the cyborg upgrade modules we carry into AMAS cyborgs that lack them.
 * The module is used up.
 */
/datum/amas_task/fit_carried_upgrade
	name = "Fitting a cyborg upgrade"
	work_time = 4 SECONDS

/datum/amas_task/fit_carried_upgrade/get_candidates()
	return SSamas.units

/datum/amas_task/fit_carried_upgrade/needs_job(mob/living/silicon/robot/unit)
	if(!istype(unit) || unit.stat == DEAD || !amas_in_robotics(unit))
		return FALSE
	var/obj/item/borg/upgrade/module = locate() in brain.body.get_all_contents()
	if(isnull(module))
		return FALSE
	return !(locate(module.type) in unit.upgrades)

/datum/amas_task/fit_carried_upgrade/do_job(mob/living/worker)
	var/mob/living/silicon/robot/unit = target
	var/obj/item/borg/upgrade/module = locate() in worker.get_all_contents()
	if(isnull(module) || !needs_job(unit))
		return
	if(!module.action(unit, worker))
		return
	unit.add_to_upgrades(module)
	worker.visible_message(span_notice("[worker] installs [module] in [unit]."))
	brain.log_activity("Installed [module] in [unit].")

/**
 * The AMAS controller, apart from the frame it drives.
 *
 * A unit's controller is lost when AMAS still lists the body but no brain runs it, the way a Fleshmind conversion
 * leaves one. Repairing the frame does not bring the controller back. Restoring it is only safe on a frame verified free
 * of whatever took it: no corruption, no Fleshmind allegiance, nobody else in control, and the frame working again.
 */
/proc/amas_controller_lost(mob/living/unit)
	if(!istype(unit))
		return FALSE
	if(unit in SSamas.automatons)
		return isnull(SSamas.automatons[unit])
	if(unit in SSamas.units)
		return isnull(SSamas.units[unit])
	return FALSE

/// Whether a unit lost its controller and could have it restored right now
/proc/amas_controller_restorable(mob/living/unit)
	return amas_controller_lost(unit) && isnull(amas_controller_problem(unit))

/// What stands between a unit and its AMAS controller coming back, in a few words, or null if it can be restored now
/proc/amas_controller_problem(mob/living/unit)
	if(!amas_controller_lost(unit))
		return "controller running"
	if(unit.client || unit.key || unit.mind)
		return "someone else is in control"
	if(unit.stat != STABLE)
		return "frame offline"
	if(iscyborg(unit))
		return "cyborg controllers come from the AMAS factory"
	if(!is_amas_automaton(unit) || !amas_is_robotic(unit))
		return "frame converted"
	if(unit.GetComponent(/datum/component/human_corruption) || unit.has_faction(FACTION_FLESHMIND))
		return "Fleshmind corruption"
	if(isnull(SSjob.get_job(unit.job)))
		return "no job on record"
	return null

/**
 * Restores a lost AMAS controller: exactly one new brain for the unit's job, only once the frame is verified clean.
 * Returns TRUE if the unit is back under AMAS control.
 */
/proc/amas_restore_controller(mob/living/carbon/human/unit, datum/amas_brain/restorer)
	if(!istype(unit) || !isnull(amas_controller_problem(unit)))
		return FALSE
	// Checked again right before: two restorers must never give one body two brains
	if(SSamas.brain_of(unit))
		return FALSE
	var/datum/job/job = SSjob.get_job(unit.job)
	var/brain_type = amas_brain_for_job(job)
	var/datum/amas_brain/restored = new brain_type(unit, amas_arrivals_turf() || get_turf(unit), null, job)
	restored.log_activity("AMAS controller restored by [restorer?.body?.real_name || "a roboticist"].")
	log_game("AMAS: [restorer?.body?.real_name || "Someone"] restored the AMAS controller of [unit.real_name] at [AREACOORD(unit)].")
	return TRUE

/**
 * The five-star ERT's roboticist: one automaton by pod, close to the team if it is on the station, at arrivals if not.
 * It is not a fighter, so it does not count toward the wave: the ladder still climbs if only the roboticist is left.
 */
/datum/controller/subsystem/amas/proc/send_wave_roboticist(datum/amas_wanted/entry)
	if(QDELETED(entry) || entry.wave != AMAS_WAVE_RESPONSE || !entry.active || entry.jailed)
		return
	var/turf/near
	for(var/datum/weakref/member_ref as anything in entry.wave_team)
		var/mob/living/member = member_ref.resolve()
		if(!QDELETED(member) && isturf(member.loc) && is_station_level(member.z))
			near = get_turf(member)
			break
	near ||= amas_arrivals_turf()
	if(isnull(near))
		return
	var/list/spots = amas_landing_spots(near, 1)
	var/mob/living/carbon/human/roboticist = make_ert_roboticist(spots[1])
	var/datum/amas_brain/robotics/ert/brain = brain_of(roboticist)
	brain.wave_entry_ref = WEAKREF(entry)
	brain.team_members()
	podspawn(list(
		"target" = spots[1],
		"style" = /datum/pod_style/centcom,
		"spawn" = roboticist,
	))
	note_squad(entry, "ERT roboticist dropping by pod at [get_area_name(spots[1], TRUE)]")
	log_game("AMAS: an ERT roboticist is dropping in with the response team for [entry.name].")

/// One ERT roboticist automaton with its kit and brain, standing on the spot
/datum/controller/subsystem/amas/proc/make_ert_roboticist(turf/spot)
	var/datum/job/job = SSjob.get_job_type(/datum/job/roboticist)
	var/mob/living/carbon/human/member = create_amas_automaton(spot, job)
	member.fully_replace_character_name(member.real_name, "Roboticist [pick(GLOB.last_names)]")
	member.delete_equipment()
	member.equipOutfit(/datum/outfit/centcom/ert/roboticist)
	amas_name_id(member)
	new /datum/amas_brain/robotics/ert(member, spot, null, job)
	return member
