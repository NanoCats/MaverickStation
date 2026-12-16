/**
 * The engineers' Canary: AMAS reads the station alarm system the way a player reads the Canary app on a PDA.
 *
 * - A power alarm sends the engineers to trace that dark APC back to the break in its cable.
 * - An air alarm sends them looking for the leak in that room: a hole to space, a missing wall or window.
 * - When a lot goes wrong at once (alarms in many rooms, or one heavy blast) the AMAS core asks for an Orange alert,
 *   which opens doors in eligible areas to engineers, and drops back to the old level once the station has been calm
 *   for a while. It never lowers an alert that someone raised or changed by hand.
 */
/datum/controller/subsystem/amas
	/// Listens to the station's air, fire and power alarms, like the Canary app
	var/datum/alarm_listener/canary
	/// world.time of the last blast heavy enough to count as severe damage on its own
	var/big_blast_at = 0
	/// Whether AMAS is answering severe damage right now
	var/damage_alert_active = FALSE
	/// The alert level when the damage started, to go back to once it is under control
	var/damage_alert_from
	/// world.time the damage started
	var/damage_alert_since
	/// world.time the station went calm again, or null while it is not
	var/damage_calm_since
	/// Why AMAS asked for the Orange alert, to tell its own held request apart from others
	var/damage_alert_reason
	/// Whether AMAS turned on the engineering override itself, above Orange, and so should turn it off again
	var/damage_override_ours = FALSE
	/// Door access in the areas the engineering override opens, built when first needed
	var/list/engineering_override_access

/datum/controller/subsystem/amas/proc/start_canary()
	if(isnull(canary))
		canary = new(list(ALARM_ATMOS, ALARM_FIRE, ALARM_POWER))

/// The station rooms the Canary shows an alarm of this type in
/datum/controller/subsystem/amas/proc/canary_rooms(alarm_type)
	. = list()
	if(isnull(canary))
		return
	var/list/of_type = canary.alarms[alarm_type]
	for(var/area_name in of_type)
		var/list/entry = of_type[area_name]
		var/area/room = entry[1]
		if(istype(room, /area/station))
			. += room

/// Whether the Canary shows an alarm of this type in a room
/datum/controller/subsystem/amas/proc/canary_shows(alarm_type, area/room)
	if(isnull(canary) || isnull(room))
		return FALSE
	var/list/of_type = canary.alarms[alarm_type]
	if(!length(of_type))
		return FALSE
	var/list/entry = of_type[room.name]
	return length(entry) && entry[1] == room

/// Rooms the Canary shows an air alarm in. The engineers look these over for a breach.
/datum/controller/subsystem/amas/proc/leaking_rooms()
	return canary_rooms(ALARM_ATMOS)

/// Runs on every AMAS check: asks for an Orange alert on severe damage, and drops it once things are calm
/datum/controller/subsystem/amas/proc/check_station_damage()
	if(isnull(canary))
		return
	var/hurt = length(canary_rooms(ALARM_ATMOS) | canary_rooms(ALARM_FIRE))
	var/big_blast = big_blast_at && world.time - big_blast_at < AMAS_DAMAGE_CALM_TIME
	if(!damage_alert_active)
		if(hurt >= AMAS_DAMAGE_ALARM_AREAS || big_blast)
			start_damage_alert(big_blast ? "a heavy blast on the station" : "damage alarms in [hurt] rooms")
		return
	// Above Orange the doors keep the higher level's rules, so the engineers get the override on its own
	if(SSsecurity_level.get_current_level_as_number() > SEC_LEVEL_ORANGE && !GLOB.force_eng_override && core_online())
		damage_override_ours = TRUE
		toggle_eng_override()
		log_game("AMAS: the AMAS core turned on the engineering override for [damage_alert_reason].")
	if(hurt > AMAS_DAMAGE_CALM_AREAS || big_blast || length(hull_faults()))
		damage_calm_since = null
		return
	if(isnull(damage_calm_since))
		damage_calm_since = world.time
		return
	if(world.time - damage_calm_since >= AMAS_DAMAGE_CALM_TIME)
		end_damage_alert()

/datum/controller/subsystem/amas/proc/start_damage_alert(reason)
	damage_alert_active = TRUE
	damage_alert_since = world.time
	damage_calm_since = null
	damage_alert_reason = reason
	damage_alert_from = SSsecurity_level.get_current_level_as_number()
	log_game("AMAS: severe station damage ([reason]).")
	if(damage_alert_from < SEC_LEVEL_ORANGE)
		request_alert(SEC_LEVEL_ORANGE, reason)

/// The damage is under control: the override AMAS turned on goes off, and an Orange alert AMAS raised goes back down
/datum/controller/subsystem/amas/proc/end_damage_alert()
	if(damage_override_ours && GLOB.force_eng_override)
		toggle_eng_override()
	if(pending_alert_level == SEC_LEVEL_ORANGE && pending_alert_reason == damage_alert_reason)
		clear_pending_alert()
	var/changed_by_hand = !isnull(manual_alert_at) && manual_alert_at >= damage_alert_since
	if(SSsecurity_level.get_current_level_as_number() == SEC_LEVEL_ORANGE && !changed_by_hand && damage_alert_from < SEC_LEVEL_ORANGE && core_online())
		lower_alert(damage_alert_from, "the station damage is under control")
	damage_alert_active = FALSE
	damage_alert_from = null
	damage_alert_since = null
	damage_calm_since = null
	damage_alert_reason = null
	damage_override_ours = FALSE

/// The AMAS core puts the alert back down after raising it itself
/datum/controller/subsystem/amas/proc/lower_alert(level, reason)
	setting_alert = TRUE
	SSsecurity_level.set_level(level)
	setting_alert = FALSE
	log_game("AMAS: the AMAS core lowered the alert: [reason].")

/// Door access in the areas the engineering override opens. Automaton engineers path with it on Orange.
/datum/controller/subsystem/amas/proc/get_engineering_override_access()
	if(!isnull(engineering_override_access))
		return engineering_override_access
	engineering_override_access = list()
	for(var/obj/machinery/door/airlock/door as anything in SSmachines.get_machines_by_type_and_subtypes(/obj/machinery/door/airlock))
		if(!is_station_level(door.z) || !door.door_area?.engineering_override_eligible)
			continue
		if(length(door.req_access))
			engineering_override_access |= door.req_access
		if(length(door.req_one_access))
			engineering_override_access |= door.req_one_access
	return engineering_override_access

/// On Orange, or with the override on, engineer automatons go wherever the override lets an engineer in
/datum/amas_brain/engineering/automaton/get_path_access()
	. = ..()
	if(SSsecurity_level.get_current_level_as_number() == SEC_LEVEL_ORANGE || GLOB.force_eng_override)
		. = . | SSamas.get_engineering_override_access()
