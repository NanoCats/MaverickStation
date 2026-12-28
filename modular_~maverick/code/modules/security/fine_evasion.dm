// Unpaid citations turn into a "Fine Evasion" crime and set arrest status once their deadline passes.
// The owner gets PDA reminders as the deadline gets close. Paying part of the fine buys time.

/// How long a citation can go unpaid before it elevates. MAVERICK_FINE_EVASION_MINUTES, 0 turns it off.
#define FINE_EVASION_WINDOW (CONFIG_GET(number/maverick_fine_evasion_minutes) MINUTES)
/// Minutes left at which the owner gets a PDA reminder
#define FINE_EVASION_WARNINGS list(10, 5, 1)

/datum/crime/citation
	/// world.time when this citation turns into Fine Evasion. 0 when no clock is running.
	var/evasion_deadline = 0
	/// Timer for the next reminder or the deadline itself
	var/evasion_timer
	/// The crew record this citation was written against
	var/datum/weakref/evasion_record_ref

/datum/crime/citation/Destroy(force)
	deltimer(evasion_timer)
	return ..()

/datum/crime/citation/proc/start_evasion_clock(datum/record/crew/target)
	if(!target || FINE_EVASION_WINDOW <= 0)
		return
	evasion_deadline = world.time + FINE_EVASION_WINDOW
	evasion_record_ref = WEAKREF(target)
	evasion_check()

/datum/crime/citation/proc/stop_evasion_clock()
	deltimer(evasion_timer)
	evasion_timer = null
	evasion_deadline = 0

/datum/crime/citation/proc/evasion_check()
	var/datum/record/crew/target = evasion_record_ref?.resolve()
	if(!target || !valid || fine <= 0 || !(src in target.citations))
		stop_evasion_clock()
		return

	var/time_left = evasion_deadline - world.time
	if(time_left <= 0)
		elevate_to_evasion(target)
		return

	var/minutes_left = CEILING(time_left / (1 MINUTES), 1)
	send_evasion_message(target.name, "You have [minutes_left] minute[minutes_left == 1 ? "" : "s"] left to pay your fine for '[name]'!")
	schedule_evasion_check()

/datum/crime/citation/proc/schedule_evasion_check()
	deltimer(evasion_timer)
	var/time_left = evasion_deadline - world.time
	var/delay = time_left
	for(var/threshold in FINE_EVASION_WARNINGS)
		var/threshold_time = threshold MINUTES
		if(threshold_time < time_left)
			delay = time_left - threshold_time
			break
	evasion_timer = addtimer(CALLBACK(src, PROC_REF(evasion_check)), max(delay, 1), TIMER_STOPPABLE)

/datum/crime/citation/proc/elevate_to_evasion(datum/record/crew/target)
	stop_evasion_clock()
	var/datum/crime/evasion = new(
		name = "Fine Evasion",
		details = "Did not pay the [fine + paid][MONEY_SYMBOL] citation for '[name]' within [FINE_EVASION_WINDOW / (1 MINUTES)] minutes.",
		author = "Citation Server"
	)
	target.crimes += evasion

	if(target.wanted_status != WANTED_ARREST && target.wanted_status != WANTED_PRISONER)
		target.wanted_status = WANTED_ARREST
		update_matching_security_huds(target.name)

	log_game("[target.name]'s citation '[name]' went unpaid ([fine][MONEY_SYMBOL] owed) and was elevated to fine evasion.")
	send_evasion_message(target.name, "Your fine for '[name]' has gone unpaid for too long and has elevated to arrest status, please surrender yourself to security at your convenience.")

// Replaces the base proc, which capped the running total paid at what was still owed. A second partial payment then
// shrank the recorded total. Here paid plus owed always equals the original fine.
// Payments buy time in proportion to the share of the original fine they cover.
/datum/crime/citation/pay_fine(amount)
	if(amount <= 0)
		return FALSE
	var/original_fine = fine + paid
	var/applied = min(amount, fine)
	paid += applied
	fine -= applied
	if(!evasion_deadline)
		return TRUE
	if(fine <= 0)
		stop_evasion_clock()
		return TRUE
	if(original_fine > 0)
		evasion_deadline += FINE_EVASION_WINDOW * applied / original_fine
	schedule_evasion_check()
	return TRUE

// alert_owner needs a sending mob, the server has none
/datum/crime/citation/proc/send_evasion_message(target_name, message)
	for(var/messenger_ref in GLOB.pda_messengers)
		var/datum/computer_file/program/messenger/messenger = GLOB.pda_messengers[messenger_ref]
		if(messenger.computer.saved_identification != target_name)
			continue

		var/datum/signal/subspace/messaging/tablet_message/signal = new(messenger.computer, list(
			"fakename" = "Security Citation",
			"fakejob" = "Citation Server",
			"message" = message,
			"targets" = list(messenger),
			"automated" = TRUE
		))
		signal.send_to_receivers()
		log_pda("(PDA: Citation Server) sent \"[message]\" to [signal.format_target()]")
		break

/// Minutes an unpaid citation has before it becomes a Fine Evasion crime with arrest status. 0 turns fine evasion off.
/datum/config_entry/number/maverick_fine_evasion_minutes
	default = 10
	min_val = 0
	integer = TRUE

#undef FINE_EVASION_WINDOW
#undef FINE_EVASION_WARNINGS
