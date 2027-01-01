/**
 * The station alarms the AMAS core hears, like the AI does: explosions, cameras knocked out, motion in watched rooms
 * such as the vault, and display cases broken into.
 *
 * Each one goes out on the security channel and the closest free officers are sent to look. Explosions also push the
 * alert up: one is worth blue, a second soon after, or one in a secure room, is worth amber. Heads keep their grace
 * period over the alert, see request_alert().
 */
/datum/controller/subsystem/amas
	/// Places we answered an alarm in lately, keyed by "area|kind", with the world.time we answer there again
	var/list/alarm_cooldowns = list()
	/// world.time of the last explosion on the station, so a second one soon after counts for more
	var/last_station_explosion = 0

/datum/controller/subsystem/amas/proc/watch_station_alarms()
	RegisterSignal(SSdcs, COMSIG_GLOB_EXPLOSION, PROC_REF(on_explosion))
	RegisterSignal(SSdcs, COMSIG_GLOB_ALARM_FIRE(ALARM_CAMERA), PROC_REF(on_station_alarm))
	RegisterSignal(SSdcs, COMSIG_GLOB_ALARM_FIRE(ALARM_MOTION), PROC_REF(on_station_alarm))
	RegisterSignal(SSdcs, COMSIG_GLOB_ALARM_FIRE(ALARM_BURGLAR), PROC_REF(on_station_alarm))

/datum/controller/subsystem/amas/proc/on_explosion(datum/source, turf/epicenter, devastation_range, heavy_impact_range, light_impact_range, took, orig_dev_range, orig_heavy_range, orig_light_range, atom/explosion_cause)
	SIGNAL_HANDLER
	if(isnull(epicenter) || !is_station_level(epicenter.z))
		return
	// The first blast also takes the blueprints, which can take a while, so it runs on its own
	INVOKE_ASYNC(src, PROC_REF(note_blast_zone), epicenter, devastation_range, heavy_impact_range, light_impact_range)
	// A meteor or the engine blowing is engineering's problem, not a crime: nobody to arrest, no officers sent (Aeri)
	if(amas_explosion_is_accident(epicenter, explosion_cause))
		log_game("AMAS: did not send security to an accidental explosion at [AREACOORD(epicenter)] ([explosion_cause || "no cause"]).")
		return
	// Still record all damage for Engineering. Ignore minor blasts and unattributed chain reactions.
	if(!amas_security_blast(explosion_cause, devastation_range, heavy_impact_range))
		return
	INVOKE_ASYNC(src, PROC_REF(answer_explosion), epicenter)

/// After excluding known accidents, require a source and a destructive blast.
/proc/amas_security_blast(atom/cause, devastation, heavy)
	return cause && !isturf(cause) && (devastation >= 1 || heavy >= 2)

/datum/controller/subsystem/amas/proc/on_station_alarm(datum/source, datum/alarm_handler/handler, alarm_type, area/where, z_level, obj/machinery/camera/camera)
	SIGNAL_HANDLER
	if(!is_station_level(z_level))
		return
	if(alarm_type == ALARM_CAMERA)
		// A camera that only lost power is not news. One that was smashed, shorted or cut is.
		if(!istype(camera) || !((camera.machine_stat & (BROKEN|EMPED)) || !camera.camera_enabled))
			return
	var/turf/spot = camera ? get_turf(camera) : amas_spot_in_area(where, z_level)
	if(isnull(spot))
		return
	INVOKE_ASYNC(src, PROC_REF(answer_alarm), spot, alarm_type, camera)

/// Things that blow up with nobody behind them: meteors and space dust, the supermatter, anomalies
/datum/amas_globals/var/list/accidental_blast_causes

/// Whether an explosion is an accident security has nothing to do with: set off by a meteor or the like, or out in space
/proc/amas_explosion_is_accident(turf/epicenter, atom/explosion_cause)
	if(isspaceturf(epicenter) || istype(get_area(epicenter), /area/space))
		return TRUE
	return is_type_in_typecache(explosion_cause, GLOB.amas.accidental_blast_causes)

/// Whether to answer this kind of alarm in this place now. Each place and kind gets one answer per cooldown.
/datum/controller/subsystem/amas/proc/alarm_off_cooldown(turf/spot, kind)
	var/key = "[REF(get_area(spot))]|[kind]"
	if(world.time < alarm_cooldowns[key])
		return FALSE
	alarm_cooldowns[key] = world.time + AMAS_ALARM_COOLDOWN
	return TRUE

/datum/controller/subsystem/amas/proc/answer_explosion(turf/epicenter)
	if(!core_online())
		return
	var/second_blast = last_station_explosion && world.time - last_station_explosion < AMAS_EXPLOSION_WINDOW
	last_station_explosion = world.time
	var/area/place = get_area(epicenter)
	var/secure = amas_is_secure_area(place)
	if(secure || second_blast)
		request_alert(SEC_LEVEL_AMBER, "explosions on the station, the last in [place.name]")
	else
		request_alert(SEC_LEVEL_BLUE, "an explosion in [place.name]")
	if(!alarm_off_cooldown(epicenter, "explosion"))
		return
	var/sent = send_officers(epicenter, secure ? 2 : 1)
	security_radio(ai_core, "Explosion detected in [get_area_name(epicenter, TRUE)].[sent ? " [sent] sent to investigate." : " All units, respond."]")
	log_game("AMAS: answered an explosion at [AREACOORD(epicenter)], sent [sent].")

/datum/controller/subsystem/amas/proc/answer_alarm(turf/spot, alarm_type, obj/machinery/camera/camera)
	if(!core_online() || !alarm_off_cooldown(spot, alarm_type))
		return
	var/place = get_area_name(spot, TRUE)
	var/what
	switch(alarm_type)
		if(ALARM_CAMERA)
			what = "Camera [camera?.c_tag || "feed"] went dark in [place]"
		if(ALARM_MOTION)
			what = "Motion detected in [place]"
		if(ALARM_BURGLAR)
			what = "Break-in alarm in [place]"
	var/sent = send_officers(spot, amas_is_secure_area(get_area(spot)) ? 2 : 1)
	security_radio(ai_core, "[what].[sent ? " [sent] sent to check it out." : " Someone check it out."]")
	log_game("AMAS: answered a [LOWER_TEXT(alarm_type)] alarm at [AREACOORD(spot)], sent [sent].")

/// Sends up to this many free officers to look around a spot. Returns their names, or null if nobody was free.
/datum/controller/subsystem/amas/proc/send_officers(turf/spot, how_many)
	var/list/names = list()
	for(var/i in 1 to how_many)
		var/datum/amas_incident/incident = new(AMAS_INCIDENT_VIOLENCE, spot, null)
		var/datum/amas_brain/officer = amas_find_responder(incident)
		if(officer)
			officer.give_task(incident.make_task(officer))
			officer.log_activity("Sent by the AMAS core to an alarm in [get_area_name(spot, TRUE)].")
			names += officer.body.real_name
		qdel(incident)
		if(isnull(officer))
			break
	return length(names) ? english_list(names) : null

/// Rooms worth a heavier response: command rooms like the vault and bridge, the armory, the AI rooms, and anywhere with motion cameras
/proc/amas_is_secure_area(area/place)
	if(isnull(place))
		return FALSE
	if(place.motion_monitored)
		return TRUE
	return istype(place, /area/station/command) || istype(place, /area/station/security/armory) || istype(place, /area/station/ai)

/datum/amas_globals/New()
	. = ..()
	accidental_blast_causes = typecacheof(list(
	/obj/effect/meteor,
	/obj/machinery/power/supermatter_crystal,
	/obj/effect/anomaly,
))

/// CentCom names a room. The response starts there, without knowing a landing tile.
/datum/round_event/stray_cargo/syndie_bombsquad/announce(fake)
	. = ..()
	if(!fake && impact_area)
		SSamas.bomb_warning(impact_area)

/datum/controller/subsystem/amas
	var/area/bomb_room
	var/bomb_warning_until = 0

/datum/controller/subsystem/amas/proc/bomb_warning(area/room)
	if(!core_online() || !ai_core.is_operational || !istype(room, /area/station))
		return
	bomb_room = room
	bomb_warning_until = world.time + 9 MINUTES
	log_game("AMAS: received a Syndicate Bomb Squad warning for [room.name].")
	if(!can_dispatch_for(DEPARTMENT_SECURITY))
		return
	var/turf/spot = amas_spot_in_area(room, ai_core.z)
	if(!spot)
		return
	var/sent = send_officers(spot, 2)
	security_radio(ai_core, "Bomb squad inbound at [room.name]. [sent || "Available officers"], secure the room for Engineering.")
