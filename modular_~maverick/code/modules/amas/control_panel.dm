ADMIN_VERB(amas_control_panel, R_DEBUG, "AMAS Control Panel", "See every AMAS body and what it is doing, give orders, change staffing and pause AMAS.", ADMIN_CATEGORY_DEBUG)
	if(!SSamas.initialized || !SSamas.can_fire)
		to_chat(user, span_warning("AMAS is not running."))
		return
	var/datum/amas_panel/panel = new(user.mob)
	panel.ui_interact(user.mob)
	BLACKBOX_LOG_ADMIN_VERB("AMAS Control Panel")

/**
 * The AMAS control panel: an admin and developer tool.
 *
 * Shows the roster with what each body is doing and why, lets admins give orders, hire and fire, set headcounts,
 * pause one body, a department or all of AMAS, reset stuck bodies, and read a body's task list and activity log.
 * Each admin gets their own panel, so each keeps their own selection.
 */
/datum/amas_panel
	/// REF() of the body picked for the detail view, or null
	var/selected_ref

/datum/amas_panel/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AmasPanel")
		ui.open()

/datum/amas_panel/ui_state(mob/user)
	return ADMIN_STATE(R_DEBUG)

/datum/amas_panel/ui_close(mob/user)
	qdel(src)

/datum/amas_panel/ui_data(mob/user)
	var/list/data = list()
	data["paused"] = SSamas.paused
	data["round_time"] = round_timestamp()
	data["pathing"] = SSamas.path_report
	data["ladder"] = "Second wave: [SSamas.second_wave_choice]. Deathsquads: [SSamas.deathsquads_sent] sent, limit [SSamas.deathsquad_limit < 0 ? "none" : SSamas.deathsquad_limit]. Response timing: [SSamas.instant_response ? "instant, for combat tests" : "human, units take a moment to notice and outside help musters first"]."

	var/list/departments = list()
	var/list/units = list()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		units += list(brain_summary(brain))
		departments |= brain.department
	data["units"] = units

	var/list/watchdogs = list()
	for(var/watchdog_type in SSamas.watchdogs)
		var/datum/amas_watchdog/watchdog = SSamas.watchdogs[watchdog_type]
		departments |= watchdog.get_department()
		watchdogs += list(list(
			"type" = "[watchdog.type]",
			"name" = watchdog.name,
			"department" = watchdog.get_department(),
			"health" = round(watchdog.health * 100),
			"state" = watchdog.get_state(),
			"status" = watchdog.status_text,
			"can_build" = !isnull(watchdog.dispatch_unit_model),
			"can_send" = !isnull(watchdog.dispatch_automaton_brain),
			"staffed" = watchdog.has_active_body(),
		))
	data["watchdogs"] = watchdogs

	var/list/jobs = list()
	for(var/datum/job/job as anything in SSjob.joinable_occupations)
		var/brain_type = amas_brain_for_job(job)
		var/datum/amas_brain/brain_prototype = brain_type
		departments |= amas_job_department(job)
		jobs += list(list(
			"type" = "[job.type]",
			"title" = job.title,
			"department" = amas_job_department(job),
			"brain" = initial(brain_prototype.name),
			"has_work" = brain_type != /datum/amas_brain/generic,
			"staff" = length(SSamas.get_staff(job.type)),
			"headcount" = SSamas.headcount_targets[job.type] || 0,
		))
	data["jobs"] = jobs

	var/list/unit_models = list()
	for(var/model_type in amas_unit_models())
		var/datum/amas_watchdog/watchdog = SSamas.watchdog_for_model(model_type)
		unit_models += list(list(
			"type" = "[model_type]",
			"name" = capitalize(amas_unit_model_name(model_type)),
			"work" = watchdog ? watchdog.name : "Patrol",
			"staff" = length(SSamas.get_units_of_model(model_type)),
			"headcount" = SSamas.unit_headcount_targets[model_type] || 0,
		))
	data["unit_models"] = unit_models

	var/list/department_data = list()
	for(var/department in sort_list(departments))
		department_data += list(list(
			"name" = department,
			"paused" = !!SSamas.paused_departments[department],
		))
	data["departments"] = department_data

	data["tools"] = tool_data(user)

	var/datum/amas_brain/selected = get_selected_brain()
	data["selected"] = selected ? brain_details(selected) : null
	data["status_words"] = SSamas.status_hud_expanded
	return data

/**
 * Every other AMAS admin verb, grouped for the Tools tab. A button runs the verb itself, prompts, rights check and logging included,
 * so the verbs keep working on their own and the panel never drifts from them. The state line shows what the verb would change.
 */
/datum/amas_panel/proc/tool_data(mob/user)
	var/datum/amas_macro/recording = user?.client?.amas_macro || user?.client?.amas_macro_watching
	var/wanted_count = 0
	for(var/datum/amas_wanted/entry as anything in SSamas.wanted)
		if(entry.stars > 0)
			wanted_count++
	var/list/groups = list(
		list("name" = "Wanted system", "tools" = list(
			tool_entry(/datum/admin_verb/amas_set_wanted, "[wanted_count] wanted now"),
			tool_entry(/datum/admin_verb/amas_freeze_wanted, SSamas.wanted_frozen ? "Frozen: no charges, no chases" : "Running"),
			tool_entry(/datum/admin_verb/amas_security_banner, SSamas.banner_override ? "Forced by an admin" : "Automatic"),
			tool_entry(/datum/admin_verb/amas_track_down_time, "[DisplayTimeText(SSamas.track_down_time)]"),
			tool_entry(/datum/admin_verb/amas_lift_irredeemable),
		)),
		list("name" = "Combat tuning", "tools" = list(
			tool_entry(/datum/admin_verb/amas_combat_skill),
			tool_entry(/datum/admin_verb/amas_combat_telemetry, GLOB.amas.telemetry ? "On" : "Off"),
			tool_entry(/datum/admin_verb/amas_interaction_telemetry, SSamas.interaction_log_path ? "On" : "Off"),
		)),
		list("name" = "Teaching AMAS", "tools" = list(
			tool_entry(/datum/admin_verb/amas_record_macro, recording ? "Recording: [recording.title]" : "Not recording"),
			tool_entry(/datum/admin_verb/amas_macro_note, recording ? null : "Start a recording first", disabled = isnull(recording)),
		)),
		list("name" = "Spawning", "tools" = list(
			tool_entry(/datum/admin_verb/amas_spawn_automaton, "Where you stand, with no brain"),
			tool_entry(/datum/admin_verb/amas_build_unit, "Watchdog cyborgs, or a patrol unit of any station model"),
			tool_entry(/datum/admin_verb/amas_dispatch_automaton),
		)),
		list("name" = "Readouts", "tools" = list(
			tool_entry(/datum/admin_verb/amas_status, "Prints to chat"),
		)),
	)
	return groups

/// One button on the Tools tab
/datum/amas_panel/proc/tool_entry(datum/admin_verb/verb_type, state, disabled = FALSE)
	return list(
		"verb" = "[verb_type]",
		"name" = initial(verb_type.name),
		"desc" = initial(verb_type.description),
		"state" = state,
		"disabled" = disabled,
	)

/// One roster row
/datum/amas_panel/proc/brain_summary(datum/amas_brain/brain)
	var/mob/living/body = brain.body
	var/turf/body_turf = get_turf(body)
	return list(
		"ref" = REF(body),
		"name" = body.real_name,
		"kind" = iscyborg(body) ? "Cyborg" : "Automaton",
		"job" = iscyborg(body) ? brain.name : body.job,
		"department" = brain.department,
		"area" = body_turf ? get_area_name(body_turf, TRUE) : "Nowhere",
		"coords" = body_turf ? "[body_turf.x], [body_turf.y], [body_turf.z]" : "",
		"health" = round(body.health / max(body.maxHealth, 1) * 100),
		"dead" = body.stat == DEAD,
		"doing" = brain.doing_now(),
		"reason" = brain.get_reason(),
		"paused" = brain.is_paused(),
		"self_paused" = brain.paused,
		"leaving" = brain.leaving,
		"ordered" = !!brain.current_task?.ordered,
		"charge" = brain.get_charge_percent(),
		"status" = brain.status_words(),
		"status_reason" = brain.status_reason,
		"status_color" = amas_status_color(brain.status_state),
	)

/// The detail view for one body: its task list, path and recent decisions
/datum/amas_panel/proc/brain_details(datum/amas_brain/brain)
	var/list/tasks = list()
	for(var/datum/amas_task/task_type as anything in brain.task_types)
		tasks += list(list(
			"type" = "[task_type]",
			"name" = initial(task_type.name),
			"current" = istype(brain.current_task, task_type),
		))
	var/atom/path_target = brain.move_loop?.target
	var/turf/path_turf = get_turf(path_target)
	var/list/details = brain_summary(brain)
	details += list(
		"brain" = brain.name,
		"tasks" = tasks,
		"current_task" = brain.current_task ? brain.current_task.describe() : null,
		"path_target" = path_target ? "[path_target] at [get_area_name(path_turf, TRUE)] ([path_turf.x], [path_turf.y], [path_turf.z])" : null,
		"path_length" = length(brain.move_loop?.movement_path),
		"unreachable" = length(brain.unreachable),
		"skipped" = length(brain.skip_until),
		"home" = brain.home ? get_area_name(brain.home, TRUE) : "None",
		"assignment" = brain.assignment?.name,
		"skill" = brain.describe_skill(),
		"log" = brain.activity_log.Copy(),
		"status_report" = brain.status_report(),
		"debug" = brain.debug_lines(),
	)
	return details

/datum/amas_panel/proc/get_selected_brain()
	if(isnull(selected_ref))
		return null
	return brain_from_ref(selected_ref)

/// The brain running the body with this REF(), or null
/datum/amas_panel/proc/brain_from_ref(body_ref)
	var/mob/living/body = locate(body_ref)
	if(!istype(body) || QDELETED(body))
		return null
	return SSamas.units[body] || SSamas.automatons[body]

/// A watchdog from its type as text, or null
/datum/amas_panel/proc/watchdog_from_text(type_text)
	return SSamas.watchdogs[text2path(type_text)]

/// A joinable job from its type as text, or null
/datum/amas_panel/proc/job_from_text(type_text)
	var/datum/job/job = SSjob.get_job_type(text2path(type_text))
	if(!(job in SSjob.joinable_occupations))
		return null
	return job

/datum/amas_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	switch(action)
		if("select")
			selected_ref = params["ref"]
			return TRUE
		if("status_words")
			SSamas.set_status_hud_expanded(!SSamas.status_hud_expanded)
			admin_log(user, "[SSamas.status_hud_expanded ? "showed" : "hid"] the status words over every AMAS unit")
			return TRUE
		if("export_report")
			var/list/brains = list()
			if(params["all"])
				brains = SSamas.all_brains()
			else
				var/datum/amas_brain/brain = brain_from_ref(params["ref"])
				if(brain)
					brains += brain
			if(!length(brains))
				return FALSE
			INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(amas_export_behaviour_report), user.client, brains.Copy())
			return TRUE
		if("verb")
			var/verb_type = text2path(params["verb"])
			if(!ispath(verb_type, /datum/admin_verb) || !(verb_type in panel_verbs()))
				return FALSE
			INVOKE_ASYNC(SSadmin_verbs, TYPE_PROC_REF(/datum/controller/subsystem/admin_verbs, dynamic_invoke_verb), user.client, verb_type)
			return TRUE
		if("ladder")
			if(!check_rights_for(user.client, R_SPAWN))
				to_chat(user, span_warning("The escalation ladder needs spawn rights."))
				return FALSE
			var/choice = tgui_input_list(user, "Who comes once the five star officers are down?", "AMAS Escalation Ladder", list(AMAS_SECOND_WAVE_RANDOM, AMAS_SECOND_WAVE_ERT, AMAS_SECOND_WAVE_SOLGOV), SSamas.second_wave_choice)
			if(choice)
				SSamas.second_wave_choice = choice
			var/limit = tgui_input_number(user, "How many Deathsquads may this round see? -1 for no limit, 0 for never. [SSamas.deathsquads_sent] sent so far.", "AMAS Escalation Ladder", SSamas.deathsquad_limit, max_value = 20, min_value = -1)
			if(!isnull(limit))
				SSamas.deathsquad_limit = limit
			var/timing = tgui_alert(user, "Response timing. Human: units take a moment to notice a threat, and outside help takes a minute or two to gear up. Instant: sightings land at once and help sets off right away, for combat tests.", "AMAS Escalation Ladder", list("Human", "Instant"))
			if(timing)
				SSamas.instant_response = (timing == "Instant")
			admin_log(user, "set the AMAS escalation ladder: second wave [SSamas.second_wave_choice], Deathsquad limit [SSamas.deathsquad_limit], [SSamas.instant_response ? "instant" : "human"] response timing")
			return TRUE
		if("pause_all")
			SSamas.paused = !SSamas.paused
			admin_log(user, "[SSamas.paused ? "paused" : "unpaused"] all of AMAS")
			return TRUE
		if("pause_department")
			var/department = params["department"]
			if(SSamas.paused_departments[department])
				SSamas.paused_departments -= department
			else
				SSamas.paused_departments[department] = TRUE
			admin_log(user, "[SSamas.paused_departments[department] ? "paused" : "unpaused"] AMAS in [department]")
			return TRUE
		if("set_headcount")
			var/datum/job/job = job_from_text(params["job"])
			if(isnull(job))
				return FALSE
			var/count = clamp(round(text2num(params["count"])), 0, AMAS_MAX_HEADCOUNT)
			SSamas.set_headcount(job.type, count)
			admin_log(user, "set the AMAS headcount for [job.title] to [count || "none (staff by need)"]")
			return TRUE
		if("set_unit_headcount")
			if(!check_rights_for(user.client, R_SPAWN))
				to_chat(user, span_warning("Cyborg headcounts need spawn rights."))
				return FALSE
			var/model_type = text2path(params["model"])
			if(!(model_type in amas_unit_models()))
				return FALSE
			var/count = clamp(round(text2num(params["count"])), 0, AMAS_MAX_UNIT_HEADCOUNT)
			SSamas.set_unit_headcount(model_type, count)
			admin_log(user, "set the AMAS headcount for [amas_unit_model_name(model_type)] cyborgs to [count || "none (build by need)"]")
			return TRUE
		if("hire")
			if(!check_rights_for(user.client, R_SPAWN))
				to_chat(user, span_warning("Hiring needs spawn rights."))
				return FALSE
			var/datum/job/job = job_from_text(params["job"])
			if(isnull(job))
				return FALSE
			var/turf/spot = params["here"] ? get_turf(user) : null
			var/mob/living/carbon/human/automaton = SSamas.hire_automaton(job, spot)
			if(isnull(automaton))
				to_chat(user, span_warning("AMAS could not bring anyone in. Every arrivals spot may be in view of a player."))
				return FALSE
			admin_log(user, "hired AMAS automaton [automaton.real_name] ([job.title]) at [AREACOORD(automaton)]")
			selected_ref = REF(automaton)
			return TRUE
		if("build_unit", "send_automaton")
			if(!check_rights_for(user.client, R_SPAWN))
				to_chat(user, span_warning("Dispatching needs spawn rights."))
				return FALSE
			var/datum/amas_watchdog/watchdog = watchdog_from_text(params["watchdog"])
			if(isnull(watchdog))
				return FALSE
			var/mob/living/sent = action == "build_unit" ? SSamas.dispatch_unit(watchdog) : SSamas.dispatch_automaton(watchdog)
			if(isnull(sent))
				to_chat(user, span_warning("AMAS sent nobody for [watchdog.name]. One may already be on it, there may be no powered factory, or every arrivals spot is in view."))
				return FALSE
			watchdog.shortfall_reported = TRUE
			admin_log(user, "had AMAS send [sent.real_name] for [watchdog.name]")
			selected_ref = REF(sent)
			return TRUE

	var/datum/amas_brain/brain = brain_from_ref(params["ref"])
	if(isnull(brain))
		return FALSE
	var/mob/living/body = brain.body
	switch(action)
		if("follow")
			if(!isobserver(user))
				to_chat(user, span_warning("Ghost first to follow [body]."))
				return FALSE
			var/mob/dead/observer/ghost = user
			ghost.ManualFollow(body)
			return FALSE
		if("jump")
			if(!isobserver(user))
				to_chat(user, span_warning("Ghost first to jump to [body]."))
				return FALSE
			user.forceMove(get_turf(body))
			return FALSE
		if("pause")
			brain.paused = !brain.paused
			brain.log_activity("[brain.paused ? "Paused" : "Unpaused"] by [key_name(user)].")
			admin_log(user, "[brain.paused ? "paused" : "unpaused"] [body.real_name]")
			return TRUE
		if("recall")
			brain.recall("sent home by an admin")
			admin_log(user, "sent [body.real_name] home")
			return TRUE
		if("reset")
			brain.reset(send_home = !!params["home"])
			admin_log(user, "reset [body.real_name][params["home"] ? " and moved it home" : ""]")
			return TRUE
		if("cancel_task")
			brain.cancel_task()
			admin_log(user, "cancelled [body.real_name]'s task")
			return TRUE
		if("send_here")
			var/turf/spot = get_turf(user)
			if(isnull(spot) || spot.z != body.z)
				to_chat(user, span_warning("[body] can only walk to spots on its own level."))
				return FALSE
			var/datum/amas_task/move_to/order = new(brain)
			order.target = spot
			brain.give_task(order, ordered = TRUE)
			admin_log(user, "ordered [body.real_name] to walk to [AREACOORD(spot)]")
			return TRUE
		if("teleport_here")
			var/turf/spot = get_turf(user)
			if(isnull(spot))
				return FALSE
			brain.end_task()
			body.forceMove(spot)
			brain.log_activity("Moved to [get_area_name(spot, TRUE)] by an admin.")
			admin_log(user, "teleported [body.real_name] to [AREACOORD(spot)]")
			return TRUE
		if("assign_task")
			var/task_type = text2path(params["task"])
			if(!(task_type in brain.task_types))
				return FALSE
			var/datum/amas_task/task = new task_type(brain)
			if(!task.pick_target())
				to_chat(user, span_warning("[body] found nothing that needs [LOWER_TEXT(task.name)] right now."))
				qdel(task)
				return FALSE
			brain.give_task(task, ordered = TRUE)
			admin_log(user, "ordered [body.real_name] to start [LOWER_TEXT(task.name)]")
			return TRUE
	return FALSE

/// The verbs the Tools tab may run, so a forged button can only reach these
/datum/amas_panel/proc/panel_verbs()
	var/static/list/verbs = list(
		/datum/admin_verb/amas_set_wanted,
		/datum/admin_verb/amas_freeze_wanted,
		/datum/admin_verb/amas_security_banner,
		/datum/admin_verb/amas_track_down_time,
		/datum/admin_verb/amas_lift_irredeemable,
		/datum/admin_verb/amas_combat_skill,
		/datum/admin_verb/amas_combat_telemetry,
		/datum/admin_verb/amas_interaction_telemetry,
		/datum/admin_verb/amas_record_macro,
		/datum/admin_verb/amas_macro_note,
		/datum/admin_verb/amas_spawn_automaton,
		/datum/admin_verb/amas_build_unit,
		/datum/admin_verb/amas_dispatch_automaton,
		/datum/admin_verb/amas_status,
	)
	return verbs

/// Logs an admin's panel action to the admin log and the admins
/datum/amas_panel/proc/admin_log(mob/user, text)
	log_admin("[key_name(user)] [text] from the AMAS control panel.")
	message_admins("[key_name_admin(user)] [text] from the AMAS control panel.")
