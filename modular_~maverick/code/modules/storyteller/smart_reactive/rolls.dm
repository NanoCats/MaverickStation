/**
 * Rolls: events that need someone to take them, like a ghost role monster or a crew antagonist.
 *
 * The old storytellers dropped a roll nobody took, and its budget with it. These hooks tell Smart Reactive straight away
 * whether a roll was taken, so it can refund the share of the target and buy a replacement of the same size.
 * An AI-run stand-in (the ghost role wild fallback, like the voidwalker's) counts as taken.
 */

/datum/round_event_control
	/// Smart Reactive's chaos size for this event. Null means work it out from the track and tags.
	var/smart_reactive_size
	/// world.time this event last got a taker, or an AI-run stand-in
	var/smart_reactive_filled_at = 0

/// The running Smart Reactive director, or null when another storyteller runs
/proc/smart_reactive_director()
	var/datum/storyteller/smart_reactive/director = SSgamemode.storyteller
	return istype(director) ? director : null

/// Tells the director how a roll went
/datum/round_event_control/proc/smart_reactive_roll_result(taken)
	if(taken)
		smart_reactive_filled_at = world.time
	var/datum/storyteller/smart_reactive/director = smart_reactive_director()
	if(isnull(director))
		return
	if(taken)
		director.roll_taken(src)
	else
		director.roll_not_taken(src)

/datum/round_event/ghost_role/try_spawning()
	. = ..()
	if(isnull(control) || status == WAITING_FOR_SOMETHING)
		return
	control.smart_reactive_roll_result(status == SUCCESSFUL_SPAWN)

/datum/round_event/antagonist/candidate_setup(datum/round_event_control/antagonist/cast_control)
	. = ..()
	cast_control?.smart_reactive_roll_result(length(setup_minds) > 0)
