/**
 * A watchdog measures one vital station function.
 *
 * When the function stays below its threshold for longer than the grace period, the watchdog reports a shortfall to AMAS.
 * It does not care who holds which job. A slot filled by someone who is not doing the work counts the same as an empty slot.
 */
/datum/amas_watchdog
	/// Shown in the AMAS status readout
	var/name = "Unnamed function"
	/// The job AMAS staffs to fix a shortfall here
	var/datum/job/dispatch_job
	/// The cyborg model AMAS builds to fix a shortfall here. Null means this function has no cyborg yet.
	var/mob/living/silicon/robot/dispatch_unit_model
	/// The brain that runs that cyborg
	var/datum/amas_brain/dispatch_brain
	/// The brain that runs an automaton sent for this function. Used when there is no cyborg. Null means no automaton either.
	var/datum/amas_brain/dispatch_automaton_brain
	/// When the function has both a cyborg and an automaton, the percent chance a shortfall gets the cyborg. The other one comes if the first cannot.
	var/unit_chance = 100
	/// Health below this counts as a shortfall. 1 means the target is fully met.
	var/shortfall_threshold = 0.5
	/// How long a shortfall must last before it is reported
	var/grace_period = 10 MINUTES
	/// No measuring until this much of the round has passed. AMAS works from roundstart, so this is 0 unless an admin sets it.
	var/warmup = 0
	/// If set, AMAS staffs this function right at roundstart when no player works in its department
	var/roundstart_staffing = TRUE
	/// How many bodies AMAS sends at roundstart when no player works in the department
	var/roundstart_bodies = 1
	/// The most bodies AMAS keeps on this function. While it stays short, one more comes every grace period, up to this.
	var/max_bodies = 1
	/// world.time AMAS may send another body while the function is still short
	var/next_extra_dispatch = 0
	/// Health from the last evaluation, from 0 to 1
	var/health = 1
	/// world.time when the current shortfall started, or null if there is none
	var/shortfall_started
	/// Set once the current shortfall has been answered, so it is answered only once
	var/shortfall_reported = FALSE
	/// Human readable result of the last measurement
	var/status_text = "Not measured yet"
	/// world.time we may next log that nothing could be sent, so a long shortfall does not flood the log
	var/next_dispatch_failure_log = 0

/datum/amas_watchdog/proc/evaluate()
	if(STATION_TIME_PASSED() < warmup)
		status_text = "Warming up"
		return

	health = clamp(measure(), 0, 1)
	if(health >= shortfall_threshold)
		shortfall_started = null
		shortfall_reported = FALSE
		return

	if(isnull(shortfall_started))
		shortfall_started = world.time
		return

	if(world.time - shortfall_started >= grace_period)
		SSamas.report_shortfall(src)

/// Returns how well this function is doing, from 0 (dead) to 1 (target met), and updates status_text. Override this.
/datum/amas_watchdog/proc/measure()
	SHOULD_CALL_PARENT(FALSE)
	CRASH("[type] does not override measure()")

/// The department this function belongs to, by name
/datum/amas_watchdog/proc/get_department()
	return amas_job_department(SSjob.get_job_type(dispatch_job))

/// Whether a living AMAS body sent for this function is still on station and not leaving
/datum/amas_watchdog/proc/has_active_body()
	return active_body_count() > 0

/// How many living AMAS bodies sent for this function are on station and not leaving
/datum/amas_watchdog/proc/active_body_count()
	. = 0
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.assignment == src && brain.body.stat != DEAD && !brain.leaving)
			.++

/// Whether AMAS may send one more body for this function
/datum/amas_watchdog/proc/has_room()
	return active_body_count() + SSamas.queued_for(src) < max_bodies

/// The state of this function in a few words, for the readout and the control panel
/datum/amas_watchdog/proc/get_state()
	if(STATION_TIME_PASSED() < warmup)
		return "Warming up"
	if(shortfall_reported)
		return "Staffed"
	if(shortfall_started)
		return "Short for [DisplayTimeText(world.time - shortfall_started)]"
	return "OK"

/// One line for the AMAS status readout
/datum/amas_watchdog/proc/get_status_line()
	if(STATION_TIME_PASSED() < warmup)
		return "[name]: warming up, starts measuring in [DisplayTimeText(warmup - STATION_TIME_PASSED())]"
	return "[name]: [round(health * 100)]% ([get_state()]) - [status_text]"
