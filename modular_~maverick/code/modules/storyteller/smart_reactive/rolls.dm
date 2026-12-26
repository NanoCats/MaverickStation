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
	/// The most of this event's weight Smart Reactive counts. Null counts it all.
	var/smart_reactive_weight_cap
	/// Smart Reactive scales this event's weight by this, to keep a rare event rare
	var/smart_reactive_weight_factor = 1
	/// world.time this event last got a taker, or an AI-run stand-in
	var/smart_reactive_filled_at = 0

/// The running Smart Reactive director, or null when another storyteller runs
/proc/smart_reactive_director() as /datum/storyteller/smart_reactive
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

/datum/scheduled_event
	/// The director's record for this roll, when Smart Reactive bought it
	var/list/smart_reactive_entry
	/// Set while the event tries to fire, so a refund from a failed run is told apart from an admin's refund
	var/smart_reactive_firing = FALSE
	/// Set when the director standby held this event past its start time
	var/smart_reactive_held = FALSE

/datum/scheduled_event/try_fire()
	if(maverick_director_on_standby())
		smart_reactive_held = TRUE
		return
	// Held past its warning by the standby: warn again and give admins a fresh window to cancel
	if(smart_reactive_held)
		smart_reactive_held = FALSE
		start_time = world.time + SMART_REACTIVE_FIRE_DELAY
		message_admins("Event: [event] was held by the director standby and now runs in [SMART_REACTIVE_FIRE_DELAY / (1 SECONDS)] seconds. [smart_reactive_admin_links(src)]")
		return
	smart_reactive_firing = TRUE
	. = ..()
	smart_reactive_firing = FALSE

/// The usual cancel and refund links for a scheduled event
/proc/smart_reactive_admin_links(datum/scheduled_event/scheduled)
	return "(<a href='byond://?src=[REF(scheduled)];action=cancel'>CANCEL</a>) (<a href='byond://?src=[REF(scheduled)];action=refund'>REFUND</a>)"

/**
 * A scheduled event checks again whether it can run when it fires. If it can't (too few crew, a map without the
 * right spot), it is refunded. For one of our picks, treat that like a roll nobody took: free its share of the target
 * and pick a replacement of the same size, so the station does not end up with nothing. An admin's own refund is left alone.
 */
/datum/controller/subsystem/gamemode/refund_scheduled_event(datum/scheduled_event/refunded)
	var/datum/round_event_control/event = refunded?.event
	var/list/entry = refunded?.smart_reactive_entry
	var/failed_to_fire = refunded?.smart_reactive_firing
	. = ..()
	if(!failed_to_fire || isnull(entry))
		return
	smart_reactive_director()?.roll_not_taken(event, entry, why = "Could not run")
