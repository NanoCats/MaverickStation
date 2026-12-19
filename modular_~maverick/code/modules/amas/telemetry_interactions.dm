/**
 * Interaction telemetry: a plain record of a test round, for working out what AMAS did and why.
 *
 * Off by default. Turn it on with MAVERICK_AMAS_INTERACTION_TELEMETRY or the "AMAS Interaction Telemetry" admin verb.
 * It writes amas_interactions.log in the round's log folder, one line per event:
 * - UNIT: every decision a unit logs, the same lines its panel shows, with where it stood
 * - HIT, SHOT, STRIPPED, EXAMINED: a player doing something to a unit
 * - CRIME and STARS: charges as AMAS sees them, and every change to a wanted level
 * - SNAPSHOT: every 30 seconds, each player's spot and stars, and every unit near them with its health and job.
 *   LOOPING lists units that gave up on something three times or more in the last 30 seconds.
 * - SQUAD: outside help for a wanted person: sent, wiped, sent again, or the target lost, with the reason
 * Nothing is sent anywhere. The host reads or shares the file.
 */

/datum/controller/subsystem/amas
	/// Where interaction telemetry writes, or null while it is off
	var/interaction_log_path

/datum/controller/subsystem/amas/Initialize()
	if(CONFIG_GET(flag/maverick_amas_interaction_telemetry))
		start_interaction_log()
	return ..()

/datum/controller/subsystem/amas/proc/start_interaction_log()
	if(interaction_log_path)
		return
	interaction_log_path = "[GLOB.log_directory]/amas_interactions.log"
	amas_note("Interaction telemetry started.")

/datum/controller/subsystem/amas/proc/stop_interaction_log()
	if(!interaction_log_path)
		return
	amas_note("Interaction telemetry stopped.")
	interaction_log_path = null

/// Writes one line to the interaction log, if it is on
/proc/amas_note(text)
	if(!SSamas.interaction_log_path)
		return
	WRITE_LOG(SSamas.interaction_log_path, "[round_timestamp()] [text]")

/// A short name for someone in the log: players marked as such, units with their job
/proc/amas_note_who(mob/living/someone)
	if(isnull(someone))
		return "nobody"
	var/datum/amas_brain/brain = SSamas.brain_of(someone)
	if(brain)
		return "[someone.real_name] \[[brain.job?.title || brain.name]\]"
	return "[someone.real_name][someone.client ? " (player)" : ""]"

/// Where something is, for the log
/proc/amas_note_where(atom/thing)
	var/turf/spot = get_turf(thing)
	if(isnull(spot))
		return "nowhere"
	return "[get_area_name(spot, TRUE)] ([spot.x],[spot.y],[spot.z])"

/datum/amas_brain/log_activity(text)
	. = ..()
	if(!. || !SSamas.interaction_log_path)
		return
	// A repeated line is written once, then again at 10, 100 and 1000 repeats with its count
	var/count_note = . == TRUE ? "" : " (repeated [.] times)"
	amas_note("UNIT [amas_note_who(body)] at [amas_note_where(body)], [round(body.health / max(body.maxHealth, 1) * 100)]% health: [text][count_note]")

/datum/amas_brain/on_body_attacked(datum/source, atom/attacker, attack_flags)
	. = ..()
	var/mob/living/hitter = attacker
	if(SSamas.interaction_log_path && istype(hitter) && hitter.client)
		amas_note("HIT [amas_note_who(body)] by [amas_note_who(hitter)] holding [hitter.get_active_held_item() || "nothing"], [round(body.health / max(body.maxHealth, 1) * 100)]% health left")

/datum/amas_brain/on_body_shot(datum/source, obj/projectile/hitting_projectile, def_zone, piercing_hit, blocked)
	. = ..()
	var/mob/living/shooter = hitting_projectile.firer
	if(SSamas.interaction_log_path && istype(shooter) && shooter.client)
		amas_note("SHOT [amas_note_who(body)] by [amas_note_who(shooter)] with [hitting_projectile], [round(body.health / max(body.maxHealth, 1) * 100)]% health left")

/datum/amas_brain/on_body_stripped(datum/source, mob/living/stripper, obj/item/item)
	. = ..()
	if(SSamas.interaction_log_path && stripper?.client)
		amas_note("STRIPPED [item] off [amas_note_who(body)] by [amas_note_who(stripper)]")

/datum/amas_brain/on_body_examined(datum/source, mob/user, list/examine_list)
	. = ..()
	if(SSamas.interaction_log_path && user?.client)
		amas_note("EXAMINED [amas_note_who(body)] by [user.real_name], doing: [doing_now()]")

/datum/controller/subsystem/amas/crime_seen(mob/living/offender, crime, crime_stars, atom/victim, callout)
	. = ..()
	if(interaction_log_path && !QDELETED(offender))
		amas_note("CRIME [amas_note_who(offender)] at [amas_note_where(offender)]: [crime] ([crime_stars] stars)[victim ? " against [victim]" : ""], [. ? "on record" : "not seen or not charged"]")

/datum/controller/subsystem/amas/on_stars_changed(datum/amas_wanted/entry, old_stars, from_crime = FALSE)
	if(interaction_log_path && !QDELETED(entry))
		amas_note("STARS [entry.name]: [old_stars] to [entry.stars][entry.locked_on ? ", locked on" : ""]")
	return ..()

/// Outside help for a wanted person: always in the game log, and in the interaction log while it is on
/datum/controller/subsystem/amas/proc/note_squad(datum/amas_wanted/entry, text)
	if(QDELETED(entry))
		return
	log_game("AMAS squad for [entry.name]: [text]")
	amas_note("SQUAD [entry.name] ([entry.stars] stars[entry.locked_on ? ", locked on" : ""]): [text]")

/// Every fire: where each player is, and the units around them
/datum/controller/subsystem/amas/proc/note_snapshot()
	if(!interaction_log_path)
		return
	amas_note("SNAPSHOT [length(all_brains())] units, [dozing_count] on standby, brains cost [round(think_ms_per_second, 0.01)] ms/s")
	amas_note("  [path_report]")
	var/list/looping = list()
	for(var/datum/amas_brain/brain as anything in all_brains())
		var/recent = brain.recent_give_ups()
		if(recent >= 3)
			looping += "[brain.body?.real_name] ([recent])"
	if(length(looping))
		amas_note("  LOOPING (give-ups in the last 30s): [jointext(looping, ", ")]")
	for(var/mob/living/player in GLOB.player_list)
		if(!player.client || isnull(get_turf(player)))
			continue
		amas_note("  [amas_note_who(player)] at [amas_note_where(player)], [player.stat == DEAD ? "dead" : "[round(player.health)] health"], [stars_on(player)] stars")
		for(var/datum/amas_brain/brain as anything in all_brains())
			if(QDELETED(brain.body) || brain.body.z != player.z || get_dist(brain.body, player) > AMAS_DOZE_RANGE)
				continue
			amas_note("    [amas_note_who(brain.body)] [get_dist(brain.body, player)] tiles away, [round(brain.body.health / max(brain.body.maxHealth, 1) * 100)]%: [brain.doing_now()]")

ADMIN_VERB(amas_interaction_telemetry, R_ADMIN, "AMAS Interaction Telemetry", "Record what players do to AMAS units and what the units decide, to amas_interactions.log in the round's log folder.", ADMIN_CATEGORY_DEBUG)
	var/on = !!SSamas.interaction_log_path
	var/picked = tgui_alert(user, "Interaction telemetry is [on ? "on" : "off"]. It writes amas_interactions.log in the round's log folder.", "AMAS Interaction Telemetry", list(on ? "Switch it off" : "Switch it on", "Cancel"))
	switch(picked)
		if("Switch it on")
			SSamas.start_interaction_log()
		if("Switch it off")
			SSamas.stop_interaction_log()
		else
			return
	log_admin("[key_name(user)] switched AMAS interaction telemetry [SSamas.interaction_log_path ? "on" : "off"].")
	message_admins("[key_name_admin(user)] switched AMAS interaction telemetry [SSamas.interaction_log_path ? "on" : "off"].")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Interaction Telemetry")
