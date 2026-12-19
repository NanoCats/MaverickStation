// What the macro recorder picks up from outside the recorded mob: what the game tells them in chat and balloons,
// progress bars and how they ended, and admins stepping in. Every hook here checks GLOB.amas.macros first, so they
// cost nothing while nobody records.

/// Which recording, if any, is watching this mob
/proc/amas_macro_for(atom/movable/thing)
	if(!length(GLOB.amas.macros) || isnull(thing))
		return null
	for(var/datum/amas_macro/macro as anything in GLOB.amas.macros)
		if(macro.watched == thing)
			return macro
	return null

/// The build the game is running, so a recording can be read against the right code.
/// build is the same text as the Status tab's Build line: the Maverick version and the short commit.
/proc/amas_game_version()
	return list(
		"build" = maverick_build_text(),
		"commit" = GLOB.revdata?.commit,
		"origin_commit" = GLOB.revdata?.originmastercommit,
		"test_merges" = length(GLOB.revdata?.testmerge) || null,
		"byond" = "[world.byond_version].[world.byond_build]",
	)

/// Whether a UI belongs to an admin tool, like the spawn panel, so what it does is not taken for part of the method
/proc/amas_is_admin_tool(datum/source)
	if(isnull(source))
		return FALSE
	return istype(source, /datum/spawnpanel) || istype(source, /datum/admins) || findtext("[source.type]", "admin")

/// Air, gravity or light that is out of the ordinary where the recorded mob stands, or null when it is all normal
/datum/amas_macro/proc/unusual_surroundings()
	var/turf/here = get_turf(watched)
	if(isnull(here))
		return null
	var/list/env = list()
	var/datum/gas_mixture/air = here.return_air()
	if(air)
		var/pressure = air.return_pressure()
		var/temperature = air.return_temperature()
		if(pressure < 80 || pressure > 130)
			env["kpa"] = round(pressure, 0.1)
		if(temperature < 270 || temperature > 320)
			env["kelvin"] = round(temperature, 0.1)
	if(!here.has_gravity())
		env["no_gravity"] = TRUE
	if(here.get_lumcount() < 0.15)
		env["dark"] = TRUE
	return length(env) ? env : null

/// Something the game told the recorded person in chat: examine text, feedback, errors, what someone nearby said
/datum/amas_macro/proc/note_message(text, type)
	if(stopped || !text)
		return
	if(text == last_message)
		last_message_repeats++
		return
	flush_repeats()
	last_message = text
	write(list("ev" = "msg", "text" = text, "type" = type))

/// Writes how many times the last message came again
/datum/amas_macro/proc/flush_repeats()
	if(!last_message_repeats)
		return
	var/times = last_message_repeats
	last_message_repeats = 0
	write(list("ev" = "msg_repeat", "times" = times))

/datum/amas_macro/proc/note_balloon(atom/source, text)
	if(stopped || !text)
		return
	write(list("ev" = "balloon", "text" = text, "from" = list("type" = "[source.type]", "name" = source.name, "ref" = REF(source))))

/// A progress bar ended: what it was on, how long it ran against how long it needed, and what changed
/datum/amas_macro/proc/note_timed(atom/target, target_ref, target_type, list/before, needed, took, success)
	if(stopped)
		return
	var/outcome = success ? "completed" : (took < needed - 1 ? "interrupted" : "failed")
	var/list/event = list(
		"ev" = "timed",
		"target" = list("type" = target_type, "name" = target?.name, "ref" = target_ref),
		"needed" = round(needed / 10, 0.1),
		"took" = round(took / 10, 0.1),
		"outcome" = outcome,
		"held" = describe_item(watched?.get_active_held_item()),
	)
	if(before)
		if(QDELETED(target))
			event["target_gone"] = TRUE
		else
			var/list/changed = diff(before, state_of(target))
			if(length(changed))
				event["changed"] = changed
	write(event)

/datum/amas_macro/proc/note_admin(verb_name, client/admin)
	if(stopped)
		return
	flush_path()
	write(list(
		"ev" = "admin",
		"verb" = verb_name,
		"by" = admin == owner ? "me" : "the recording admin",
		"me_pos" = watched ? list(watched.x, watched.y, watched.z) : null,
	))

/datum/controller/subsystem/chat/queue(queue_target, list/message_data)
	if(!length(GLOB.amas.macros))
		return ..()
	var/static/list/skipped_types = list(MESSAGE_TYPE_OOC, MESSAGE_TYPE_ADMINPM, MESSAGE_TYPE_ADMINCHAT, MESSAGE_TYPE_PRAYER, MESSAGE_TYPE_MODCHAT, MESSAGE_TYPE_EVENTCHAT, MESSAGE_TYPE_ADMINLOG, MESSAGE_TYPE_ATTACKLOG, MESSAGE_TYPE_DEBUG, MESSAGE_TYPE_DEADCHAT)
	var/type = message_data?["type"]
	if(!(type in skipped_types))
		var/text = message_data["html"] || message_data["text"]
		if(text)
			text = trim(html_decode(STRIP_HTML_FULL(text, AMAS_MACRO_MESSAGE_CAP * 4)))
			text = copytext(text, 1, AMAS_MACRO_MESSAGE_CAP)
			var/list/targets = islist(queue_target) ? queue_target : list(queue_target)
			for(var/target in targets)
				var/client/client = CLIENT_FROM_VAR(target)
				client?.amas_macro?.note_message(text, type)
	return ..()

/atom/balloon_alert(mob/viewer, text)
	. = ..()
	if(length(GLOB.amas.macros))
		viewer?.client?.amas_macro?.note_balloon(src, text)

/datum/timed_action/await(delay = world.tick_lag)
	var/datum/amas_macro/macro = amas_macro_for(user)
	if(isnull(macro))
		return ..()
	var/atom/target = length(targets) ? targets[1] : null
	var/target_ref = target ? REF(target) : null
	var/target_type = target ? "[target.type]" : null
	var/list/before = isatom(target) && target != user ? macro.state_of(target) : null
	var/needed = end_time - start_time
	var/began = world.time
	. = ..()
	if(!QDELETED(macro))
		macro.note_timed(target, target_ref, target_type, before, needed, world.time - began, .)

/datum/controller/subsystem/admin_verbs/dynamic_invoke_verb(client/admin, datum/admin_verb/verb_type, ...)
	if(length(GLOB.amas.macros))
		var/invoker = admin // Typed as a client, but callers pass usr
		var/client/user = CLIENT_FROM_VAR(invoker)
		if(user)
			for(var/datum/amas_macro/macro as anything in GLOB.amas.macros)
				if(macro.owner == user || macro.requester == user)
					macro.note_admin(ispath(verb_type, /datum/admin_verb) ? initial(verb_type.name) : "[verb_type]", user)
	return ..()
