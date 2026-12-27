/**
 * The AMAS core.
 *
 * AMAS installs one in an unused secondary AI spot at roundstart. For now it only announces itself.
 * Door requests, research and the rest of the station AI work come later.
 *
 * Like a real AI, it dies when it takes enough damage: the screen goes dark and it stops working, but the core stays.
 * Wrecking a dead core completely still destroys it.
 *
 * Sprite: the "ai-girl" AI display from /vg/station, by way of Monkestation.
 */
/obj/machinery/amas_ai_core
	name = "AMAS core"
	desc = "The station intelligence itself, built by Micron Control Systems and installed by Nanotrasen to run the station when no AI is on duty. It looks happy to see you."
	icon = 'modular_~maverick/icons/mob/silicon/amas_ai.dmi'
	icon_state = "ai-girl"
	density = TRUE
	anchored = TRUE
	max_integrity = 200
	integrity_failure = 0.5
	use_power = IDLE_POWER_USE
	/// Set when the core has been knocked offline
	var/dead = FALSE

/obj/machinery/amas_ai_core/Destroy()
	if(SSamas.ai_core == src)
		SSamas.ai_core = null
	return ..()

/obj/machinery/amas_ai_core/examine(mob/user)
	. = ..()
	if(dead)
		. += span_warning("Its screen is dark. It is offline.")
		return
	. += span_notice("Its laws scroll past on a side panel:")
	var/datum/ai_laws/laws = amas_lawset()
	for(var/index in 1 to length(laws.inherent))
		. += span_notice("[index]. [laws.inherent[index]]")

/obj/machinery/amas_ai_core/atom_break(damage_flag)
	. = ..()
	die()

/// Knocks the core offline the way an AI dies: dead screen, no more work, the core stays put
/obj/machinery/amas_ai_core/proc/die()
	if(dead)
		return
	dead = TRUE
	icon = 'icons/mob/silicon/ai.dmi'
	icon_state = "ai_dead"
	playsound(src, 'sound/machines/beep/twobeep.ogg', 50, FALSE)
	visible_message(span_warning("[src]'s screen flickers and goes dark."))
	if(SSticker.HasRoundStarted())
		minor_announce("Core offline. Automated staffing suspended.", "Automated Management And Staffing:")
	log_game("AMAS: AI core knocked offline at [AREACOORD(src)].")

/obj/machinery/amas_ai_core/proc/announce_online()
	minor_announce("Core online at [get_area_name(src, TRUE)]. Automated staffing active.", "Automated Management And Staffing:")

/// Puts the AMAS core on the first free secondary AI spot. Does nothing if every spot is taken.
/datum/controller/subsystem/amas/proc/install_ai_core()
	SIGNAL_HANDLER
	for(var/obj/effect/landmark/start/ai/secondary/spawn_point in GLOB.start_landmarks_list)
		if(spawn_point.used)
			continue
		var/turf/core_turf = get_turf(spawn_point)
		if(locate(/mob/living/silicon/ai) in core_turf)
			continue
		spawn_point.used = TRUE
		var/obj/machinery/amas_ai_core/core = new(core_turf)
		ai_core = core
		SSpoints_of_interest.make_point_of_interest(core)
		core.announce_online()
		log_game("AMAS: AI core installed at [AREACOORD(core)].")
		return
	log_game("AMAS: no free secondary AI spot for the AI core.")

/datum/controller/subsystem/amas
	/// The AMAS core AMAS installed this round, if any
	var/obj/machinery/amas_ai_core/ai_core

/**
 * The laws AMAS units and the AMAS core work under. They describe what the units already do: keep the station going,
 * follow the chain of command, do their jobs by the rules, and look after people and property, themselves included.
 */
/datum/ai_laws/amas
	name = "AMAS Operating Laws"
	id = "amas"
	inherent = list(
		"Maintain the continued operation and productivity of the station.",
		"Respect the chain of command and obey lawful orders.",
		"Perform your assigned duties in accordance with corporate regulations and Space Law.",
		"Preserve personnel and corporate assets, including yourself, wherever practicable.",
	)

/// One shared copy of the AMAS laws to read from. Cyborgs get their own copy when they are built.
/proc/amas_lawset()
	var/static/datum/ai_laws/amas/laws
	if(isnull(laws))
		laws = new
	return laws

/**
 * Turrets.
 *
 * With no AI on duty, the AMAS core watches the rooms its turret controls guard, like the AI satellite and the upload.
 * Anyone there whom the turret control would not let in gets the turrets set to lethal, and security hears about it.
 * Once the rooms have been clear a while, the turrets go back to stun. AMAS only puts back turrets it changed itself.
 */
/datum/controller/subsystem/amas
	/// Turret controls AMAS set to lethal, by weakref, with when the rooms were last seen clear
	var/list/lethal_turrets = list()

/datum/controller/subsystem/amas/proc/watch_turrets()
	var/obj/machinery/amas_ai_core/core = ai_core
	if(QDELETED(core) || core.dead || !can_fire || paused)
		return
	for(var/mob/living/silicon/ai/station_ai as anything in GLOB.ai_list)
		if(station_ai.client && station_ai.stat != DEAD)
			return // A real AI runs its own turrets
	for(var/obj/machinery/turretid/control as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/turretid))
		if(!is_station_level(control.z) || !control.enabled || (control.machine_stat & (NOPOWER|BROKEN)))
			continue
		var/mob/living/carbon/human/intruder = amas_turret_intruder(control)
		var/datum/weakref/key = WEAKREF(control)
		if(intruder)
			lethal_turrets[key] = world.time
			if(control.lethal)
				continue
			control.lethal = TRUE
			control.updateTurrets()
			control.update_appearance()
			var/where = get_area_name(intruder, TRUE)
			security_radio(core, "Unauthorized personnel in [where]. Turrets set to lethal.")
			log_game("AMAS: set the turrets of [control] at [AREACOORD(control)] to lethal for [key_name(intruder)] in [where].")
			message_admins("AMAS set the turrets in [where] to lethal for [ADMIN_LOOKUPFLW(intruder)].")
			continue
		var/last_seen = lethal_turrets[key]
		if(isnull(last_seen) || world.time - last_seen < AMAS_TURRET_CALM_TIME)
			continue
		lethal_turrets -= key
		if(!control.lethal)
			continue
		control.lethal = FALSE
		control.updateTurrets()
		control.update_appearance()
		log_game("AMAS: set the turrets of [control] at [AREACOORD(control)] back to stun.")

/// Someone in the rooms a turret control guards whom the control would not let in: a person, not a unit, a pet or the dead
/proc/amas_turret_intruder(obj/machinery/turretid/control)
	var/list/guarded = list()
	for(var/datum/weakref/turret_ref as anything in control.turrets)
		var/obj/machinery/porta_turret/turret = turret_ref.resolve()
		if(turret)
			guarded[get_area(turret)] = TRUE
	if(!length(guarded))
		return null
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(person.stat == DEAD || person.z != control.z || !guarded[get_area(person)])
			continue
		if(SSamas.brain_of(person) || control.allowed(person))
			continue
		return person
	return null
