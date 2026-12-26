/// Admin view of Smart Reactive: what it measured, what it aims for, and what it plans to do next
GLOBAL_DATUM_INIT(smart_reactive_panel, /datum/smart_reactive_panel, new)

/datum/smart_reactive_panel

/// The director, whether or not it is the storyteller running this round
/datum/smart_reactive_panel/proc/director()
	return SSgamemode.storytellers?[/datum/storyteller/smart_reactive]

/datum/smart_reactive_panel/ui_state(mob/user)
	return ADMIN_STATE(R_ADMIN)

/datum/smart_reactive_panel/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SmartReactivePanel")
		ui.set_autoupdate(TRUE)
		ui.open()

/datum/smart_reactive_panel/ui_data(mob/user)
	var/datum/storyteller/smart_reactive/director = director()
	var/list/data = list()
	data["running"] = !isnull(director) && SSgamemode.storyteller == director
	data["storyteller"] = SSgamemode.storyteller?.name || "None yet"
	data["standby"] = maverick_director_on_standby()
	data["halted"] = SSgamemode.storyteller_halted
	data["round_started"] = SSticker.HasRoundStarted()
	if(isnull(director))
		return data
	data["intensity"] = round(director.intensity(), 0.01)
	data["admin_intensity"] = director.admin_intensity
	data["intensity_max"] = SMART_REACTIVE_INTENSITY_MAX
	data["intensity_preset"] = director.intensity_preset()
	var/list/presets = list()
	var/list/preset_values = SMART_REACTIVE_INTENSITY_PRESETS
	for(var/preset in preset_values)
		presets += list(list("name" = preset, "value" = preset_values[preset]))
	data["intensity_presets"] = presets
	data["queued_threats"] = director.queued_threats()
	data["advisory"] = director.advisory
	data["target"] = director.target
	data["gap"] = director.reading ? director.gap() : 0
	data["reading"] = director.reading?.panel_data()
	data["plan_note"] = director.plan_note
	data["planned"] = director.planned?.name
	data["planned_size"] = director.planned ? director.event_size(director.planned) : 0
	data["planned_for"] = director.planned_for
	data["next_assessment"] = max(round((director.next_assessment - world.time) / (1 SECONDS)), 0)
	data["pressure_ready"] = max(round((director.pressure_ready_at - world.time) / (1 SECONDS)), 0)
	data["ambient_ready"] = max(round((director.ambient_ready_at - world.time) / (1 SECONDS)), 0)
	data["residual"] = director.current_residual()
	data["bought"] = director.bought_count
	var/list/scheduled = list()
	for(var/datum/scheduled_event/event as anything in SSgamemode.scheduled_events)
		scheduled += list(list(
			"name" = event.event.name,
			"size" = director.event_size(event.event),
			"in" = max(round((event.start_time - world.time) / (1 SECONDS)), 0),
		))
	data["scheduled"] = scheduled
	var/list/declined = list()
	for(var/datum/round_event_control/event as anything in director.declined_until)
		var/left = director.declined_until[event] - world.time
		if(left > 0)
			declined += list(list("name" = event.name, "in" = round(left / (1 SECONDS))))
	data["declined"] = declined
	var/list/log = director.decisions.Copy()
	reverse_range(log)
	data["decisions"] = log
	return data

/datum/smart_reactive_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/datum/storyteller/smart_reactive/director = director()
	if(isnull(director))
		return
	var/mob/user = ui.user
	switch(action)
		if("assess")
			if(maverick_director_on_standby())
				to_chat(user, span_warning("Smart Reactive is on standby. Untick the box in Debug Cheats first."))
				return TRUE
			if(SSgamemode.storyteller != director || !SSticker.HasRoundStarted())
				// A look is harmless, but it should not buy anything for a storyteller that is not running
				director.reading = new
				director.reading.take(director)
				director.target = director.reading.target_for(director.intensity())
				return TRUE
			var/datum/round_event_control/bought = director.assess()
			log_admin("[key_name(user)] made Smart Reactive assess the station now[bought ? ", and it picked [bought.name]" : ""].")
			message_admins("[key_name_admin(user)] made Smart Reactive assess the station now[bought ? ", and it picked [bought.name]" : ""].")
			return TRUE
		if("set_intensity")
			var/old_intensity = director.admin_intensity
			if(isnull(director.set_admin_intensity(params["value"])))
				return
			if(director.admin_intensity == old_intensity)
				return TRUE
			var/preset = director.intensity_preset()
			var/setting = "[director.admin_intensity][preset ? " ([preset])" : ""]"
			director.note("[user.ckey] set the admin intensity to [setting]. New target [director.target].")
			log_admin("[key_name(user)] set the Smart Reactive admin intensity to [setting].")
			message_admins("[key_name_admin(user)] set the Smart Reactive admin intensity to [setting].")
			var/queued = director.queued_threats()
			if(!director.admin_intensity && queued)
				// Zero stops new threats. What is already scheduled still fires unless an admin cancels it.
				message_admins("Smart Reactive will pick no new threats, but [queued] already scheduled [queued == 1 ? "pick still fires" : "picks still fire"]. Cancel them from their schedule messages or the event panel if you want a quiet shift.")
			return TRUE

ADMIN_VERB(smart_reactive_panel, R_ADMIN, "Smart Reactive Panel", "Shows what the Smart Reactive event director measured and what it plans next.", ADMIN_CATEGORY_EVENTS)
	GLOB.smart_reactive_panel.ui_interact(user.mob)
