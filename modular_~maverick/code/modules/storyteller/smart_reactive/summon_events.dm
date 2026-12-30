/**
 * Summon Events under Smart Reactive.
 *
 * TG's Summon Events switches the old event subsystem into wizard mode and lets it roll wizard events every few minutes.
 * Maverick runs its events through the storyteller instead, so the old subsystem rolls nothing, and wizard mode used to
 * shut every normal event off (see the MAVERICK EDIT in _event.dm). Now Smart Reactive is the one scheduler: while
 * Summon Events is active, wizard events join its picks and its intensity goes up, so the chaos it aims for rises and
 * its picks come faster. Each further cast raises it again, the way each cast speeds up events under TG.
 */

/// How many times Summon Events has been cast this round. 0 while it is off.
/proc/smart_reactive_summon_events_casts()
	if(!SSevents.wizardmode)
		return 0
	// The first cast sets the upper bound to 5 minutes, and every cast after it takes a minute off, down to the lower bound
	var/extra_casts = round((SMART_REACTIVE_SUMMON_EVENTS_FIRST_UPPER - SSevents.frequency_upper) / (1 MINUTES))
	return clamp(1 + extra_casts, 1, SMART_REACTIVE_SUMMON_EVENTS_MAX_CASTS)

/// How much Summon Events multiplies the intensity by. 1 while it is off.
/datum/storyteller/smart_reactive/proc/summon_events_factor()
	var/casts = smart_reactive_summon_events_casts()
	if(!casts)
		return 1
	return SMART_REACTIVE_SUMMON_EVENTS_FIRST + SMART_REACTIVE_SUMMON_EVENTS_PER_CAST * (casts - 1)

/// Every event we may pick from: the track pools, plus the wizard events while Summon Events is active
/datum/storyteller/smart_reactive/proc/candidate_events()
	. = list()
	for(var/track in SSgamemode.event_tracks)
		. += SSgamemode.event_pools[track]
	if(!SSevents.wizardmode)
		return
	for(var/datum/round_event_control/event as anything in SSgamemode.uncategorized)
		if(event.wizardevent)
			. += event

/// Notes a change in Summon Events in the decision log, once per change
/datum/storyteller/smart_reactive/proc/check_summon_events()
	var/casts = smart_reactive_summon_events_casts()
	if(casts == summon_events_seen)
		return
	summon_events_seen = casts
	if(casts)
		note("Summon Events is active (cast [casts] time\s). Wizard events are in the picks and intensity is multiplied by [summon_events_factor()].")
	else
		note("Summon Events ended. Wizard events are out of the picks and intensity is back to normal.")
