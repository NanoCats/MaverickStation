// AMAS macro recorder. Someone does a job by hand (setting up solars as an engineering
// cyborg, setting up the engine) and this writes down exactly what they did and said, one JSON
// object per line, as a reference for teaching AMAS units the method. It is not replayed.
// An admin can record themselves or another player; the admin gets the log either way.

/// Most entries kept from one level of a UI data list when diffing before and after.
#define AMAS_MACRO_UI_LIST_CAP 60
/// Most flattened UI values kept per snapshot.
#define AMAS_MACRO_UI_VALUE_CAP 600
/// How deep UI data lists are followed.
#define AMAS_MACRO_UI_DEPTH 4
/// A walk is written out once it has this many steps.
#define AMAS_MACRO_PATH_CAP 80
/// How long after a click its result is read back.
#define AMAS_MACRO_RESULT_DELAY (0.3 SECONDS)


/// Every recording running right now, so hooks elsewhere cost nothing while nobody records
/datum/amas_globals/var/list/macros = list()

/client/var/datum/amas_macro/amas_macro
/// The recording an admin started of another player, which they can stop
/client/var/datum/amas_macro/amas_macro_watching

/datum/amas_macro
	/// Who is being recorded. Null in unit tests.
	var/client/owner
	/// The admin who started the recording and gets the log. Same as owner when recording themselves.
	var/client/requester
	/// The mob being watched, usually owner.mob.
	var/mob/watched
	/// What they said they are about to do.
	var/title = ""
	var/started_at = 0
	/// Where the log is written.
	var/file_path
	/// Every event as a JSON line, kept so a test or the stop summary can read them back.
	var/list/events = list()
	/// Steps of the walk in progress, as list(x, y).
	var/list/path
	var/path_started = 0
	var/path_z = 0
	var/list/path_areas
	var/atom/movable/screen/amas_rec/rec
	var/stopped = FALSE
	/// The last incoming message, so a repeated line is counted instead of written again
	var/last_message
	var/last_message_repeats = 0
	/// Unique within one recording, including clicks on the same tick.
	var/click_sequence = 0

/datum/amas_macro/New(client/owner, title, mob/watched, client/requester)
	src.owner = owner
	src.requester = requester || owner
	src.title = title || "untitled"
	src.watched = watched || owner?.mob
	started_at = world.time
	GLOB.amas.macro_count++
	file_path = "[GLOB.log_directory]/amas_macros/[GLOB.amas.macro_count]_[suggested_name()].jsonl"
	if(owner)
		owner.amas_macro = src
		rec = new
		rec.macro = src
		owner.screen += rec
	if(requester && requester != owner)
		requester.amas_macro_watching = src
	GLOB.amas.macros += src
	watch(src.watched)
	write(list(
		"ev" = "start",
		"title" = src.title,
		"version" = amas_game_version(),
		"map" = SSmapping.current_map?.map_name,
		"round" = GLOB.round_id,
		"real_time" = time2text(world.realtime, "YYYY-MM-DD hh:mm:ss"),
		"round_minutes" = round(world.time / (1 MINUTES), 0.1),
		"me" = describe_me(),
		"recorded_by" = (requester && requester != owner) ? requester.key : null,
		"notes" = "Clicks are written before they happen. say and emote events carry what the person said in character. A result event follows when the target, what I hold or where I stand changed, with action_id matching its click and for_t giving the original timestamp. ui events carry the tgui action, its params and the UI data that changed. msg and balloon events are what the game told me: examine text, feedback, errors and what people nearby said. timed events are progress bars and how they ended, with the target's state before and after. admin events and admin = true mark an admin stepping in, like spawning something, so they are not part of the method.",
	))

/datum/amas_macro/Destroy(force)
	finish()
	owner = null
	requester = null
	watched = null
	return ..()

/// Starts watching a mob's moves and keys.
/datum/amas_macro/proc/watch(mob/target)
	if(watched && watched != target)
		UnregisterSignal(watched, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_KEYDOWN, COMSIG_MOB_LOGOUT, COMSIG_MOB_SAY, COMSIG_MOB_EMOTE))
	watched = target
	if(!target)
		return
	RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))
	RegisterSignal(target, COMSIG_MOB_KEYDOWN, PROC_REF(on_key))
	RegisterSignal(target, COMSIG_MOB_LOGOUT, PROC_REF(on_logout))
	RegisterSignal(target, COMSIG_MOB_SAY, PROC_REF(on_say))
	RegisterSignal(target, COMSIG_MOB_EMOTE, PROC_REF(on_emote))

/datum/amas_macro/proc/stamp()
	return round((world.time - started_at) / 10, 0.1)

/datum/amas_macro/proc/write(list/event)
	if(stopped)
		return
	event.Insert(1, "t")
	event["t"] = stamp()
	var/line = json_encode(event)
	events += line
	rustg_file_append("[line]\n", file_path)

/// Who is recording, where they stand and what they hold.
/datum/amas_macro/proc/describe_me()
	if(!watched)
		return null
	var/turf/here = get_turf(watched)
	var/list/me = list(
		"type" = "[watched.type]",
		"name" = watched.name,
		"pos" = here ? list(here.x, here.y, here.z) : null,
		"area" = get_area_name(watched, TRUE),
		"dir" = dir2text(watched.dir),
		"held" = describe_item(watched.get_active_held_item()),
	)
	if(iscyborg(watched))
		var/mob/living/silicon/robot/borg = watched
		me["model"] = borg.model?.name
		var/list/slots = list()
		for(var/obj/item/module as anything in borg.held_items)
			slots += list(describe_item(module))
		me["module_slots"] = slots
	else if(isliving(watched))
		var/mob/living/living = watched
		var/list/hands = list()
		for(var/obj/item/thing as anything in living.held_items)
			hands += list(describe_item(thing))
		me["hands"] = hands
	return me

/datum/amas_macro/proc/describe_item(obj/item/thing)
	if(!istype(thing))
		return null
	return list("type" = "[thing.type]", "name" = thing.name)

/// Everything about an atom that helps read the method back.
/datum/amas_macro/proc/describe(datum/thing)
	if(isnull(thing))
		return null
	if(!isatom(thing))
		return list("type" = "[thing.type]", "ref" = REF(thing))
	var/atom/target = thing
	var/list/info = list(
		"type" = "[target.type]",
		"name" = target.name,
		"ref" = REF(target),
	)
	if(istype(target, /atom/movable/screen))
		info["where"] = "hud"
		var/atom/movable/screen/button = target
		info["screen_loc"] = button.screen_loc
		return info
	var/turf/spot = get_turf(target)
	if(spot)
		info["pos"] = list(spot.x, spot.y, spot.z)
		info["area"] = get_area_name(spot, TRUE)
		if(watched)
			info["dist"] = get_dist(watched, spot)
	if(watched && (target in watched.get_all_contents()))
		info["where"] = target.loc == watched ? "on me" : "inside [target.loc]"
	else if(!isturf(target) && !isturf(target.loc) && target.loc)
		info["where"] = "inside [target.loc.name] ([target.loc.type])"
	info["dir"] = dir2text(target.dir)
	info["state"] = state_of(target)
	return info

/// A cheap look at an atom's state, to see what a click changed.
/datum/amas_macro/proc/state_of(atom/target)
	var/list/state = list("icon_state" = target.icon_state, "density" = target.density)
	if(ismovable(target))
		var/atom/movable/movable = target
		state["anchored"] = movable.anchored
	for(var/var_name in list("on", "panel_open", "machine_stat", "state", "welded", "locked", "opened", "active", "target_pressure", "transfer_rate", "mode", "charging", "outputting", "input_level", "output_level", "id", "obj_integrity"))
		if(var_name in target.vars)
			var/value = target.vars[var_name]
			if(isnull(value) || isnum(value) || istext(value))
				state[var_name] = value
	if(isliving(target))
		var/mob/living/living = target
		state["stat"] = living.stat
		state["health"] = round(living.health)
		state["buckled"] = living.buckled?.name
		state["pulled_by"] = living.pulledby?.name
		state["pulling"] = living.pulling?.name
		if(iscarbon(living))
			var/mob/living/carbon/carbon = living
			state["cuffed"] = carbon.handcuffed ? TRUE : null
		if(iscyborg(living))
			var/mob/living/silicon/robot/borg = living
			state["cell"] = borg.cell ? round(borg.cell.percent()) : "none"
			state["cover_open"] = borg.opened
			state["wires_exposed"] = borg.wiresexposed
			state["locked_down"] = borg.lockcharge
	else if(istype(target, /obj/machinery) || istype(target, /obj/structure))
		var/obj/thing = target
		state["buckled"] = length(thing.buckled_mobs) ? thing.buckled_mobs[1].name : null
		var/list/inside = list()
		for(var/atom/movable/content as anything in thing.contents)
			if(ismob(content) || length(inside) < 5 && istype(content, /obj/item))
				inside += content.name
		if(length(inside))
			state["contents"] = inside.Join(", ")
	if(isturf(target))
		var/turf/turf = target
		var/datum/gas_mixture/air = turf.return_air()
		if(air)
			state["kpa"] = round(air.return_pressure(), 0.1)
			state["kelvin"] = round(air.return_temperature(), 0.1)
	return state

/datum/amas_macro/proc/note_click(atom/object, params)
	if(stopped || object == rec)
		return
	flush_path()
	var/list/modifiers = params2list(params)
	var/list/mods = list()
	for(var/mod in list(SHIFT_CLICK, CTRL_CLICK, ALT_CLICK))
		if(LAZYACCESS(modifiers, mod))
			mods += mod
	var/button = LAZYACCESS(modifiers, RIGHT_CLICK) ? "right" : (LAZYACCESS(modifiers, MIDDLE_CLICK) ? "middle" : "left")
	var/obj/item/held = watched?.get_active_held_item()
	var/list/event = list(
		"ev" = "click",
		"action_id" = ++click_sequence,
		"button" = button,
		"mods" = mods,
		"target" = describe(object),
		"held" = describe_item(held),
		"me_pos" = watched ? list(watched.x, watched.y, watched.z) : null,
		"me_dir" = watched ? dir2text(watched.dir) : null,
	)
	if(LAZYACCESS(modifiers, "icon-x"))
		event["icon_xy"] = list(text2num(modifiers["icon-x"]), text2num(modifiers["icon-y"]))
	var/list/env = unusual_surroundings()
	if(env)
		event["env"] = env
	write(event)
	var/list/before = isatom(object) && !istype(object, /atom/movable/screen) ? state_of(object) : null
	addtimer(CALLBACK(src, PROC_REF(note_result), event["action_id"], event["t"], WEAKREF(object), before, WEAKREF(held), get_turf(watched)), AMAS_MACRO_RESULT_DELAY)

/// Writes what a click changed, if anything did.
/datum/amas_macro/proc/note_result(action_id, clicked_at, datum/weakref/object_ref, list/before, datum/weakref/held_ref, turf/stood)
	if(stopped)
		return
	var/list/event = list("ev" = "result", "for_t" = clicked_at, "action_id" = action_id)
	var/atom/object = object_ref?.resolve()
	if(before)
		if(QDELETED(object))
			event["target_gone"] = TRUE
		else
			var/list/after = state_of(object)
			var/list/changed = diff(before, after)
			if(length(changed))
				event["target"] = list("type" = "[object.type]", "ref" = REF(object))
				event["changed"] = changed
	var/obj/item/now_held = watched?.get_active_held_item()
	if(now_held != held_ref?.resolve())
		event["now_holding"] = describe_item(now_held)
	if(watched && get_turf(watched) != stood)
		event["moved_to"] = list(watched.x, watched.y, watched.z)
	if(length(event) > 3)
		write(event)

/// Called from /datum/tgui/on_act_message with the UI data from before and after.
/datum/amas_macro/proc/note_ui(datum/source, action, list/params, list/before, list/after)
	if(stopped)
		return
	flush_path()
	var/list/event = list(
		"ev" = "ui",
		"object" = describe(source),
		"action" = action,
		"params" = params,
		"held" = describe_item(watched?.get_active_held_item()),
		"admin" = amas_is_admin_tool(source) ? TRUE : null,
	)
	if(before && after)
		event["changed"] = diff(before, after)
	write(event)

/// Flattens UI data into path = value pairs so two snapshots can be compared.
/datum/amas_macro/proc/flatten(list/data, prefix = "", list/out = list(), depth = 1)
	if(!islist(data))
		return out
	var/kept = 0
	for(var/i in 1 to length(data))
		if(length(out) >= AMAS_MACRO_UI_VALUE_CAP)
			break
		if(++kept > AMAS_MACRO_UI_LIST_CAP)
			out["[prefix]..."] = "[length(data) - AMAS_MACRO_UI_LIST_CAP] more"
			break
		var/key = data[i]
		var/label = "[i]"
		var/value = key
		if(istext(key) && !isnull(data[key]))
			label = key
			value = data[key]
		if(islist(value))
			if(depth < AMAS_MACRO_UI_DEPTH)
				flatten(value, "[prefix][label].", out, depth + 1)
			else
				out["[prefix][label]"] = "list([length(value)])"
			continue
		if(isdatum(value))
			value = "[value:type]"
		else if(istext(value) && length(value) > AMAS_MACRO_TEXT_CAP)
			value = "[copytext(value, 1, AMAS_MACRO_TEXT_CAP)]... ([length(value)] characters)"
		out["[prefix][label]"] = value
	return out

/// What differs between two flat snapshots, as key = list(old, new).
/datum/amas_macro/proc/diff(list/before, list/after)
	var/list/changed = list()
	for(var/key in after)
		if(before[key] != after[key])
			changed[key] = list(before[key], after[key])
	for(var/key in before)
		if(!(key in after))
			changed[key] = list(before[key], null)
	return changed

/datum/amas_macro/proc/on_moved(atom/movable/mover, atom/old_loc, direction, forced, list/old_locs)
	SIGNAL_HANDLER
	var/turf/now = get_turf(mover)
	if(!now)
		return
	if(path && path_z != now.z)
		flush_path()
	if(!path)
		var/turf/from = get_turf(old_loc)
		path = from && from.z == now.z ? list(list(from.x, from.y)) : list()
		path_started = stamp()
		path_z = now.z
		path_areas = list()
	path += list(list(now.x, now.y))
	var/area_name = get_area_name(now, TRUE)
	if(!length(path_areas) || path_areas[length(path_areas)] != area_name)
		path_areas += area_name
	if(forced)
		path += list("forced")
	if(length(path) >= AMAS_MACRO_PATH_CAP)
		flush_path()

/// Writes the walk in progress as one event.
/datum/amas_macro/proc/flush_path()
	if(!length(path))
		path = null
		return
	var/list/walked = path
	path = null
	var/steps = 0
	for(var/step in walked)
		if(islist(step))
			steps++
	write(list(
		"ev" = "move",
		"from_t" = path_started,
		"steps" = max(steps - 1, 0),
		"z" = path_z,
		"areas" = path_areas,
		"path" = walked,
	))

/datum/amas_macro/proc/on_key(mob/source, key, client/user, full_key)
	SIGNAL_HANDLER
	var/list/names = list()
	var/list/bound = user?.prefs?.key_bindings_by_key[full_key]
	for(var/kb_name in bound)
		var/datum/keybinding/binding = GLOB.keybindings_by_name[kb_name]
		if(istype(binding, /datum/keybinding/movement))
			continue
		names += kb_name
	if(!length(names))
		return
	flush_path()
	write(list(
		"ev" = "key",
		"key" = full_key,
		"bindings" = names,
		"held" = describe_item(watched?.get_active_held_item()),
	))

/datum/amas_macro/proc/on_logout(mob/source)
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, PROC_REF(follow_owner)), 1)

/// The owner switched bodies (became a cyborg, got admin-swapped). Follow them.
/datum/amas_macro/proc/follow_owner()
	if(stopped || !owner?.mob || owner.mob == watched)
		return
	flush_path()
	watch(owner.mob)
	write(list("ev" = "mob", "me" = describe_me()))

/// Writes down what the person says in character, so AMAS can learn the callouts that go with the job
/datum/amas_macro/proc/on_say(mob/source, list/speech_args)
	SIGNAL_HANDLER
	var/message = speech_args[SPEECH_MESSAGE]
	if(!message)
		return
	flush_path()
	var/list/mods = speech_args[SPEECH_MODS]
	write(list("ev" = "say", "text" = message, "radio" = mods?[RADIO_EXTENSION], "whisper" = mods?[WHISPER_MODE] ? TRUE : null, "language" = "[speech_args[SPEECH_LANGUAGE]]"))

/datum/amas_macro/proc/on_emote(mob/source, datum/emote/emote, act, type_override, message, intentional)
	SIGNAL_HANDLER
	if(!intentional)
		return
	flush_path()
	write(list("ev" = "emote", "key" = emote?.key, "text" = message))

/datum/amas_macro/proc/add_note(text)
	flush_path()
	write(list("ev" = "note", "text" = text, "me" = describe_me()))

/// Stops recording and offers whoever started it a copy of the log.
/datum/amas_macro/proc/stop(offer_download = TRUE)
	if(stopped)
		return
	finish()
	if(offer_download && requester)
		INVOKE_ASYNC(src, PROC_REF(offer_export), requester)

/// Writes the closing line and takes the REC light down. Never sleeps, so Destroy can call it.
/datum/amas_macro/proc/finish()
	if(stopped)
		return
	flush_path()
	flush_repeats()
	var/list/counts = list()
	for(var/line in events)
		var/list/event = json_decode(line)
		counts[event["ev"]] = (counts[event["ev"]] || 0) + 1
	write(list("ev" = "stop", "events" = counts, "me" = describe_me()))
	stopped = TRUE
	GLOB.amas.macros -= src
	if(watched)
		UnregisterSignal(watched, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_KEYDOWN, COMSIG_MOB_LOGOUT, COMSIG_MOB_SAY, COMSIG_MOB_EMOTE))
	for(var/client/viewer as anything in list(owner, requester))
		if(isnull(viewer))
			continue
		viewer.screen -= rec
		if(viewer.amas_macro == src)
			viewer.amas_macro = null
		if(viewer.amas_macro_watching == src)
			viewer.amas_macro_watching = null
	if(owner && requester && owner != requester)
		to_chat(owner, span_notice("[requester.key] stopped recording you for AMAS."))
	QDEL_NULL(rec)

/// Asks the admin who started the recording whether to save it to their computer
/datum/amas_macro/proc/offer_export(client/user)
	var/picked = tgui_alert(user, "Recording stopped. Export it to your computer? You pick the folder and the file name.", "AMAS Record Macro", list("Export to...", "Not now"))
	if(!user)
		return
	if(picked == "Export to...")
		user << ftp(file(file_path), "[suggested_name()].jsonl")
	to_chat(user, span_notice("AMAS macro stopped. A copy also stays in the round's log folder as [file_path]."))

/datum/amas_macro/proc/suggested_name()
	var/name = LOWER_TEXT(replacetext(replacetext(title, regex(@"[^A-Za-z0-9 _-]", "g"), ""), " ", "_"))
	return copytext(name, 1, 40) || "amas_macro"

/**
 * The blinking REC light while a macro records. It sits in the top right corner, clear of the action buttons that fill
 * the top left, and drops below the wanted stars and the security banner while those are on the recorder's screen.
 */
/atom/movable/screen/amas_rec
	name = "Stop recording"
	desc = "Click to stop the AMAS macro recording."
	screen_loc = AMAS_REC_SCREEN_LOC
	plane = ABOVE_HUD_PLANE
	maptext_width = 64
	maptext_height = 16
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	var/datum/amas_macro/macro
	/// Checks every second whether the stars or the banner are up, to stay out from under them
	var/move_timer

/atom/movable/screen/amas_rec/Initialize(mapload, datum/hud/hud_owner)
	. = ..()
	maptext = MAPTEXT("<div align='right'><span style='color:#ff3030;font-weight:bold'>&#9679; REC</span></div>")
	animate(src, alpha = 90, time = 0.8 SECONDS, loop = -1)
	animate(alpha = 255, time = 0.8 SECONDS)
	move_timer = addtimer(CALLBACK(src, PROC_REF(make_room)), 1 SECONDS, TIMER_STOPPABLE | TIMER_LOOP | TIMER_DELETE_ME)

/**
 * Moves the light down a row while the recorder's screen shows wanted stars or the security banner, and back up after.
 * Also puts it back when the HUD was rebuilt, as on a change of body, a HUD style change or a hidden HUD, which clears
 * the whole screen and would take the light, and with it the stop button, away.
 */
/atom/movable/screen/amas_rec/proc/make_room()
	var/client/viewer = macro?.owner
	if(isnull(viewer) || macro.stopped)
		return
	if(!(src in viewer.screen))
		viewer.screen += src
	var/crowded = (locate(/atom/movable/screen/amas_wanted_star) in viewer.screen) || (SSamas.banner && (SSamas.banner in viewer.screen))
	var/wanted_loc = crowded ? AMAS_REC_SCREEN_LOC_LOW : AMAS_REC_SCREEN_LOC
	if(screen_loc != wanted_loc)
		screen_loc = wanted_loc

/atom/movable/screen/amas_rec/Destroy()
	deltimer(move_timer)
	macro = null
	return ..()

/atom/movable/screen/amas_rec/Click(location, control, params)
	if(macro)
		INVOKE_ASYNC(macro, TYPE_PROC_REF(/datum/amas_macro, stop))

/client/Click(atom/object, atom/location, control, params)
	amas_macro?.note_click(object, params)
	return ..()

/datum/tgui/on_act_message(act_type, payload, state)
	var/datum/amas_macro/macro = user?.client?.amas_macro
	if(!macro || QDELETED(src) || QDELETED(src_object))
		return ..()
	var/list/before
	try
		before = macro.flatten(src_object.ui_data(user))
	catch
		before = null
	var/datum/source = src_object
	. = ..()
	if(QDELETED(source))
		macro.note_ui(source, act_type, payload, null, null)
		return
	var/list/after
	try
		after = macro.flatten(source.ui_data(user))
	catch
		after = null
	macro.note_ui(source, act_type, payload, before, after)

ADMIN_VERB(amas_record_macro, R_ADMIN, "AMAS Record Macro", "Record what you do by hand, to show AMAS how a job is done. Click REC or use this again to stop.", ADMIN_CATEGORY_DEBUG)
	var/datum/amas_macro/running = user.amas_macro || user.amas_macro_watching
	if(running)
		var/picked = tgui_alert(user, "Recording \"[running.title]\".", "AMAS Record Macro", list("Stop and save", "Add a note", "Keep recording"))
		switch(picked)
			if("Stop and save")
				running.stop()
			if("Add a note")
				var/text = tgui_input_text(user, "Note for the log", "AMAS Record Macro", max_length = MAX_MESSAGE_LEN)
				if(text && !QDELETED(running) && !running.stopped)
					running.add_note(text)
		return
	var/client/subject = user
	if(tgui_alert(user, "Who do you want to record?", "AMAS Record Macro", list("Me", "Someone else")) == "Someone else")
		var/list/choices = list()
		for(var/client/player as anything in GLOB.clients)
			if(player != user && player.mob && !player.amas_macro)
				choices["[player.key] ([player.mob.real_name || player.mob.name])"] = player
		if(!length(choices))
			to_chat(user, span_warning("There is nobody else to record."))
			return
		var/picked = tgui_input_list(user, "Who should AMAS learn from?", "AMAS Record Macro", sort_list(choices))
		subject = choices[picked]
		if(!subject)
			return
	var/title = tgui_input_text(user, "What are they about to do? This goes at the top of the log.", "AMAS Record Macro", "Set up solars as an engineering cyborg", max_length = MAX_NAME_LEN * 2)
	if(!title || user.amas_macro || user.amas_macro_watching || !subject || subject.amas_macro)
		return
	new /datum/amas_macro(subject, title, null, user)
	if(subject == user)
		to_chat(user, span_notice("AMAS is recording. Do the job, then click REC at the top right, or use AMAS Record Macro again, to stop and export it."))
	else
		to_chat(subject, span_notice("[user.key] is recording what you do for AMAS to learn from: [title]. Do the job as you normally would, then click REC at the top right when you're done."))
		to_chat(user, span_notice("AMAS is recording [subject.key]. Use AMAS Record Macro again to stop and export it."))
	log_admin("[key_name(user)] started an AMAS macro recording of [key_name(subject)]: [title]")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Record Macro")

ADMIN_VERB(amas_macro_note, R_ADMIN, "AMAS Macro Note", "Add a note to the AMAS macro you are recording.", ADMIN_CATEGORY_DEBUG)
	var/datum/amas_macro/running = user.amas_macro || user.amas_macro_watching
	if(!running)
		to_chat(user, span_warning("You are not recording an AMAS macro."))
		return
	var/text = tgui_input_text(user, "Note for the log", "AMAS Macro Note", max_length = MAX_MESSAGE_LEN)
	if(text && !QDELETED(running) && !running.stopped)
		running.add_note(text)

#undef AMAS_MACRO_UI_LIST_CAP
#undef AMAS_MACRO_UI_VALUE_CAP
#undef AMAS_MACRO_UI_DEPTH
#undef AMAS_MACRO_PATH_CAP
#undef AMAS_MACRO_RESULT_DELAY

/// How many macros have been recorded this round, for their file names
/datum/amas_globals/var/macro_count = 0
