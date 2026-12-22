/**
 * What every AMAS unit is doing, in one form that examine, the diagnostic HUD and the control panel all read.
 *
 * Each unit has a state (the colour of the light over it), a reason (why, in a few words), and around them the
 * assignment, the place, when it began and what comes next. The state is worked out from what the brain already
 * knows, after each think, and only pushes anything to the HUD or the log when it changes. Nothing here looks at the
 * world on its own.
 *
 * Green: working. Blue: on the way. White: on standby with nothing to do. Yellow: waiting on something that takes time.
 * Orange: blocked, with work it cannot do yet. Red: too dangerous, or it needs help. Grey: switched off or out of action.
 */
/datum/amas_brain
	/// One of the AMAS_STATUS_ states
	var/status_state = AMAS_STATUS_STANDBY
	/// One of the AMAS_REASON_ reasons, or null when the state says it all
	var/status_reason
	/// More on the reason in plain words, like what material it needs
	var/status_detail
	/// When this state and reason began
	var/status_since = 0
	/// What the unit will do next, or when it will look again, in plain words
	var/status_next
	/// What the unit last got done, in plain words, from its progress notes
	var/status_last_action
	/// The reason code behind hold_reason, for the HUD and the panel
	var/hold_code
	/// The image of the status light over the body
	var/image/status_image

/datum/amas_brain/process(seconds_per_tick)
	. = ..()
	refresh_status()

/**
 * Works out the unit's state from what the brain knows right now. Cheap: a few checks, no searches.
 */
/datum/amas_brain/proc/refresh_status()
	if(QDELETED(body))
		return
	var/state
	var/reason
	var/detail
	var/next
	var/datum/amas_task/task = current_task
	if(body.stat == DEAD)
		state = AMAS_STATUS_DISABLED
		reason = AMAS_REASON_DESTROYED
	else if(body.client)
		state = AMAS_STATUS_REMOTE
		reason = AMAS_REASON_PLAYER
	else if(!can_work())
		state = AMAS_STATUS_DISABLED
		reason = (iscyborg(body) && body.stat != DEAD && !body.incapacitated) ? AMAS_REASON_NO_CHARGE : AMAS_REASON_INCAPACITATED
	else if(is_paused())
		state = AMAS_STATUS_DISABLED
		reason = AMAS_REASON_PAUSED
	else if(istype(task, /datum/amas_task/flee))
		state = AMAS_STATUS_DANGER
		reason = AMAS_REASON_TOO_DANGEROUS
		detail = capitalize(task.describe())
	else if(world.time < danger_until && (isnull(task) || istype(task, /datum/amas_task/patrol)))
		state = AMAS_STATUS_DANGER
		reason = danger_reason
		detail = danger_text
		next = "Looking again in [DisplayTimeText(danger_until - world.time, 1)]"
	else if(world.time < stranded_until)
		state = AMAS_STATUS_BLOCKED
		reason = AMAS_REASON_NO_ROUTE
		detail = "Repeated route failures. Last target: [last_route_failure || "unknown"]"
		next = "Trying again in [DisplayTimeText(stranded_until - world.time, 1)]"
	else if(evac_problem && (isnull(task) || istype(task, /datum/amas_task/patrol)))
		state = AMAS_STATUS_BLOCKED
		reason = AMAS_REASON_NO_BOARDING
		detail = evac_problem
		next = "Looking again in [DisplayTimeText(max(next_evac_search - world.time, 0), 1)]"
	else if(task)
		var/wait = task.waiting_reason()
		if(wait)
			state = AMAS_STATUS_WAITING
			reason = wait
			detail = capitalize(task.describe())
		else if(!working && travelling())
			state = AMAS_STATUS_TRAVELLING
			detail = capitalize(task.describe())
		else
			state = AMAS_STATUS_WORKING
			detail = capitalize(task.describe())
		if(istype(task, /datum/amas_task/board_evac))
			reason = AMAS_REASON_EVACUATING
	else if(last_stall_at && world.time < last_stall_at + AMAS_STATUS_STALL_SHOW)
		state = AMAS_STATUS_BLOCKED
		reason = AMAS_REASON_NO_PROGRESS
		detail = last_stall_text
		next = "Looking for other work"
	else if(hold_reason)
		state = AMAS_STATUS_BLOCKED
		reason = hold_code || AMAS_REASON_ON_HOLD
		detail = hold_reason
		next = "Checking again in [DisplayTimeText(max(hold_checked_at + AMAS_HOLD_RECHECK_TIME - world.time, 0), 1)]"
	else
		state = AMAS_STATUS_STANDBY
	set_status(state, reason, detail, next)

/// Sets the unit's status. Only a new state or reason moves the clock, logs and redraws the light.
/datum/amas_brain/proc/set_status(state, reason, detail, next)
	status_detail = detail
	status_next = next
	status_last_action = last_progress_text
	if(state == status_state && reason == status_reason)
		return FALSE
	status_state = state
	status_reason = reason
	status_since = world.time
	if(reason)
		log_activity("Status: [status_words()] ([reason]).")
	update_status_hud()
	return TRUE

/// The state in a word or two, as a player would say it
/datum/amas_brain/proc/status_words()
	switch(status_state)
		if(AMAS_STATUS_WORKING)
			return "Working"
		if(AMAS_STATUS_TRAVELLING)
			return "On the way"
		if(AMAS_STATUS_WAITING)
			return "Waiting"
		if(AMAS_STATUS_BLOCKED)
			return "Blocked"
		if(AMAS_STATUS_DANGER)
			return status_reason == AMAS_REASON_TOO_DANGEROUS ? "Too dangerous" : "Needs help"
		if(AMAS_STATUS_DISABLED)
			return "Disabled"
		if(AMAS_STATUS_REMOTE)
			return "Remote control"
	return "Standby"

/// The colour of the status light for a state
/proc/amas_status_color(state)
	switch(state)
		if(AMAS_STATUS_WORKING)
			return "#33cc00"
		if(AMAS_STATUS_TRAVELLING)
			return "#3388ff"
		if(AMAS_STATUS_WAITING)
			return "#ffcc00"
		if(AMAS_STATUS_BLOCKED)
			return "#ff8800"
		if(AMAS_STATUS_DANGER)
			return "#ff2a2a"
		if(AMAS_STATUS_DISABLED)
			return "#8a8a8a"
		if(AMAS_STATUS_REMOTE)
			return "#1aa39a"
	return "#e8e8e8"

/**
 * The status in full, a line at a time, for examine, the panel and the behaviour report.
 * Each line is a list of label and text.
 */
/datum/amas_brain/proc/status_report()
	var/list/lines = list()
	lines += list(list("Assignment", assignment ? assignment.name : "Standing duty"))
	lines += list(list("Status", status_words()))
	if(status_reason)
		lines += list(list("Reason", status_reason))
	if(status_detail)
		lines += list(list("Detail", status_detail))
	var/atom/where = current_task?.target
	lines += list(list("Location", where ? "[get_area_name(where, TRUE)], now in [get_area_name(body, TRUE)]" : get_area_name(body, TRUE)))
	if(status_state != AMAS_STATUS_WORKING && status_state != AMAS_STATUS_TRAVELLING && status_state != AMAS_STATUS_STANDBY)
		lines += list(list("Since", "[DisplayTimeText(world.time - status_since, 1)] ago"))
	if(status_last_action)
		lines += list(list("Last done", status_last_action))
	if(status_next)
		lines += list(list("Next", status_next))
	var/charge = get_charge_percent()
	if(!isnull(charge))
		lines += list(list("Charge", "[charge]%"))
	lines += list(list("Condition", "[round(100 * body.health / max(body.maxHealth, 1))]%"))
	return lines

/// The status in full as one block of text
/datum/amas_brain/proc/status_report_text(separator = "\n")
	var/list/parts = list()
	for(var/list/line as anything in status_report())
		parts += "[line[1]]: [line[2]]"
	return jointext(parts, separator)

/// Why a task is waiting, as one of the AMAS_REASON_ reasons, or null when it is not waiting
/datum/amas_task/proc/waiting_reason()
	return is_waiting() ? AMAS_REASON_TRANSPORT : null

/datum/amas_task/mining_trip/waiting_reason()
	if(sheltering)
		return AMAS_REASON_STORM
	return ..()

/datum/amas_task/recharge/waiting_reason()
	return AMAS_REASON_NO_CHARGE

// The status light on the diagnostic HUD. Anyone with diagnostic sight sees a coloured light over each unit, and a few
// words under it when the unit is blocked or in danger. Admins can show the words over every unit from the panel.

/datum/atom_hud/data/diagnostic/New()
	hud_icons = hud_icons + AMAS_STATUS_HUD
	return ..()

/datum/controller/subsystem/amas
	/// Whether the status light shows its words over every unit, not only blocked or endangered ones
	var/status_hud_expanded = FALSE

/datum/amas_brain/register_body()
	. = ..()
	setup_status_hud()

/datum/amas_brain/Destroy()
	if(!QDELETED(body) && status_image)
		body.set_hud_image_inactive(AMAS_STATUS_HUD)
		LAZYREMOVE(body.hud_list, AMAS_STATUS_HUD)
	status_image = null
	return ..()

/**
 * Puts the status light on the body. It sits in the top right slot of the diagnostic HUD, the one mechs use for their
 * camera light, which cyborgs and automatons leave empty. Its health and charge bars run down the left, and the
 * status and tracking lights take the rest of the top row. The light is drawn in the same style as theirs: a seven
 * pixel square with a darker rim and a symbol, one icon state per status.
 */
/datum/amas_brain/proc/setup_status_hud()
	if(QDELETED(body) || status_image)
		return
	status_image = image(AMAS_STATUS_HUD_DMI, body, "amas_[status_state]")
	status_image.appearance_flags = RESET_COLOR|PIXEL_SCALE|KEEP_APART
	status_image.maptext_width = 160
	status_image.maptext_height = 16
	status_image.maptext_x = -64
	status_image.maptext_y = -12
	LAZYINITLIST(body.hud_list)
	body.hud_list[AMAS_STATUS_HUD] = status_image
	body.set_hud_image_active(AMAS_STATUS_HUD)
	update_status_hud()

/// Redraws the status light and rewrites its words. Called only when the status changes.
/datum/amas_brain/proc/update_status_hud()
	if(isnull(status_image) || QDELETED(body))
		return
	// Sets the icon state and lifts the light with the body on tall characters, the way the other HUD lights are
	body.set_hud_image_state(AMAS_STATUS_HUD, AMAS_STATUS_HUD_DMI, "amas_[status_state]")
	var/show_words = SSamas.status_hud_expanded || status_state == AMAS_STATUS_BLOCKED || status_state == AMAS_STATUS_DANGER
	var/words = status_reason || status_words()
	status_image.maptext = show_words ? MAPTEXT_TINY_UNICODE("<span style='text-align:center;color:[amas_status_color(status_state)]'>[words]</span>") : null

/// Shows or hides the words under every unit's status light
/datum/controller/subsystem/amas/proc/set_status_hud_expanded(expanded)
	status_hud_expanded = expanded
	for(var/datum/amas_brain/brain as anything in all_brains())
		brain.update_status_hud()
