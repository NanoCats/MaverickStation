/**
 * Smart Reactive: Maverick's event director. It replaces the Bubberstation storytellers.
 *
 * The old storytellers were five egg timers that ran at the same speed whatever was happening. This one steers:
 *
 * 1. Every assessment it takes a reading of the station (measure.dm): how much the players want to fight, how ready
 *    the crew is, and how much is already going wrong.
 * 2. The target is how much chaos this crew wants and can take: square root of the headcount, times appetite, times
 *    readiness, times the intensity setting. If at least one player wants fights, small threats keep coming even when
 *    the rest of the crew would rather hang out.
 * 3. It only spends the gap between the target and what is already happening. A delamination, a murderer or a carp
 *    swarm all count, so nothing gets piled on top of a station that is already on fire.
 * 4. Every event has a size. Randomness only picks between events of about the size of the gap, so a quiet gap never
 *    rolls a blob.
 *
 * Mundane background events (a broken light, a vending machine acting up) run on their own slow clock and do not
 * count against the target, so a peaceful station still has small things going on.
 *
 * The Debug Cheats standby box stops it, through the same storyteller halt the old storytellers used.
 */
/datum/storyteller/smart_reactive
	name = "Smart Reactive"
	desc = "Reads the station and the crew, and only adds trouble where the crew wants it and can take it."
	welcome_text = "Smart Reactive is watching the station."
	antag_divisor = 8
	guarantees_roundstart_crewset = FALSE
	storyteller_type = STORYTELLER_TYPE_ALWAYS_AVAILABLE
	votable = FALSE

	/// The last reading taken
	var/datum/smart_reactive_reading/reading
	/// The target from the last assessment
	var/target = 0
	/// What the last assessment planned to buy, or null
	var/datum/round_event_control/planned
	/// Size of the gap the plan was made for
	var/planned_for = 0
	/// Why nothing was planned, or why the plan waits
	var/plan_note = "No assessment yet."
	/// world.time of the next assessment
	var/next_assessment = 0
	/// No pressure events before this world.time
	var/pressure_ready_at = 0
	/// No background events before this world.time
	var/ambient_ready_at = 0
	/// list(list("size", "at")) for events we bought, used for the chaos they cause before it shows up
	var/list/residuals = list()
	/// Event control -> world.time it may be picked again, after nobody took it
	var/list/declined_until = list()
	/// Event family -> times we picked an event of that family, so big gaps get a mix instead of the same thing again
	var/list/family_picks = list()
	/// The decision log, newest last
	var/list/decisions = list()
	/// Events bought this round, roundstart included
	var/bought_count = 0
	/// Admin set multiplier on top of the config intensity
	var/admin_intensity = 1
	/// Size of a roll nobody took. The next pick tries to replace it with something of the same size.
	var/refill_size = 0
	/// Name of the roll being replaced, for the log
	var/refill_for
	/// Roundstart antagonist events we bought, for the advisory
	var/roundstart_antags = 0
	/// Advisory level given in this round's Central Command report, once sent
	var/advisory
	/// How many times Summon Events was cast, as of our last look, so the log notes each change once
	var/summon_events_seen = 0

/datum/storyteller/smart_reactive/New()
	. = ..()
	get_combat_record()

/// Config intensity times the admin's own multiplier, raised while Summon Events is active
/datum/storyteller/smart_reactive/proc/intensity()
	return max(CONFIG_GET(number/maverick_director_intensity), 0) * admin_intensity * summon_events_factor()

/**
 * Sets the admin intensity multiplier, 0 to SMART_REACTIVE_INTENSITY_MAX in steps of 0.01, and updates the target
 * straight away from the last reading. It buys nothing: the next assessment decides whether the new gap calls for an event.
 * Returns the value it was set to, or null for a value that is not a number.
 */
/datum/storyteller/smart_reactive/proc/set_admin_intensity(value)
	if(istext(value))
		value = text2num(value)
	if(!isnum(value))
		return null
	admin_intensity = clamp(round(value, 0.01), 0, SMART_REACTIVE_INTENSITY_MAX)
	if(reading)
		target = reading.target_for(intensity())
	return admin_intensity

/// The preset name for the current admin intensity, if it matches one
/datum/storyteller/smart_reactive/proc/intensity_preset()
	var/list/presets = SMART_REACTIVE_INTENSITY_PRESETS
	for(var/preset in presets)
		if(abs(presets[preset] - admin_intensity) < 0.005)
			return preset

/// How many of our threats are scheduled and still waiting to fire
/datum/storyteller/smart_reactive/proc/queued_threats()
	. = 0
	for(var/datum/scheduled_event/scheduled as anything in SSgamemode.scheduled_events)
		if(scheduled.smart_reactive_entry)
			.++

/datum/storyteller/smart_reactive/process(delta_time)
	if(maverick_director_on_standby())
		return
	if(world.time < next_assessment)
		return
	assess()

/// Takes a reading, sets the target and buys an event if the gap calls for one. Returns the event bought, if any.
/datum/storyteller/smart_reactive/proc/assess()
	next_assessment = world.time + CONFIG_GET(number/maverick_director_assessment_seconds) * (1 SECONDS)
	check_pending_antags()
	reading = new
	reading.take(src)
	target = reading.target_for(intensity())
	check_summon_events()
	get_combat_record().save()
	. = run_ambient()
	var/datum/round_event_control/bought = run_pressure()
	SSgamemode.update_static_data_for_all_viewers()
	return bought || .

/datum/storyteller/smart_reactive/proc/gap()
	return round(target - (reading ? reading.chaos : 0), 0.1)

/// Buys a threat if the crew has room for one. Returns what it bought.
/datum/storyteller/smart_reactive/proc/run_pressure()
	planned = null
	planned_for = 0
	var/gap = gap()
	if(gap < SMART_REACTIVE_MIN_GAP)
		plan_note = "Nothing to add: chaos [reading.chaos] against a target of [target]."
		return
	var/max_size = gap
	var/peaceful = reading.appetite < SMART_REACTIVE_PEACEFUL_APPETITE
	if(peaceful)
		max_size = min(max_size, SMART_REACTIVE_SMALL_THREAT_MAX)
	var/wanted = max_size * (rand(60, 90) / 100)
	var/refilling = refill_size > 0
	if(refilling)
		// Nobody took the last roll. Its share of the target is free again, so put something of the same size there,
		// and try events that need no taker first: the same people are still around to say no.
		wanted = min(refill_size, max_size)
		planned = pick_event(wanted, max_size, include_antags = FALSE)
		if(isnull(planned) && !peaceful)
			planned = pick_event(wanted, max_size, include_antags = TRUE)
	else
		planned = pick_event(wanted, max_size, include_antags = !peaceful)
	planned_for = round(wanted, 0.1)
	if(isnull(planned))
		plan_note = "Gap of [gap], but nothing fits around [planned_for]."
		return
	var/station_time = world.time - SSticker.round_start_time
	var/grace = CONFIG_GET(number/maverick_director_grace_minutes) * (1 MINUTES)
	if(station_time < grace)
		plan_note = "Shift grace period, first pick in [DisplayTimeText(grace - station_time)]."
		return
	if(world.time < pressure_ready_at)
		plan_note = "Waiting out the last event, [DisplayTimeText(pressure_ready_at - world.time)] left."
		return
	if(queued_threats() >= SMART_REACTIVE_MAX_QUEUED)
		plan_note = "[SMART_REACTIVE_MAX_QUEUED] picks are still waiting to fire."
		return
	var/datum/round_event_control/bought = planned
	if(refilling)
		buy(bought, "Replacing [refill_for], which nobody took (target [target], chaos [reading.chaos])")
	else
		buy(bought, "Gap of [gap] (target [target], chaos [reading.chaos]), wanted about [planned_for]")
	refill_size = 0
	refill_for = null
	var/size = event_size(bought)
	var/cooldown = CONFIG_GET(number/maverick_director_cooldown_minutes) * (1 MINUTES)
	// High intensity fills a big gap with several events in a row, not one huge one, so the waits get shorter. Never below a floor.
	var/speedup = clamp(sqrt(intensity()), 1, SMART_REACTIVE_MAX_SPEEDUP)
	pressure_ready_at = world.time + max(cooldown * clamp(size / 5, 0.6, 2) / speedup, SMART_REACTIVE_MIN_PRESSURE_COOLDOWN)
	plan_note = "Bought [bought.name]."
	planned = null
	return bought

/// Background events: small mundane things on a slow clock, whatever the target says
/datum/storyteller/smart_reactive/proc/run_ambient()
	if(world.time < ambient_ready_at)
		return
	var/low = CONFIG_GET(number/maverick_director_ambient_min_minutes)
	var/high = max(CONFIG_GET(number/maverick_director_ambient_max_minutes), low)
	ambient_ready_at = world.time + rand(low, high) * (1 MINUTES)
	if(!SSticker.HasRoundStarted() || world.time - SSticker.round_start_time < 5 MINUTES)
		return
	var/list/choices = list()
	var/pop = event_population()
	for(var/datum/round_event_control/event as anything in SSgamemode.event_pools[EVENT_TRACK_MUNDANE])
		if(!is_ambient(event) || !can_pick(event, pop))
			continue
		choices[event] = repetition_weight(event)
	if(!length(choices))
		return
	var/datum/round_event_control/bought = pick_weight(choices)
	if(bought)
		buy(bought, "Background event")
	return bought

/// A harmless mundane event: no fighting, no damage, no chaos
/datum/storyteller/smart_reactive/proc/is_ambient(datum/round_event_control/event)
	if(event.track != EVENT_TRACK_MUNDANE)
		return FALSE
	var/static/list/rough_tags = list(TAG_COMBAT, TAG_DESTRUCTIVE, TAG_CHAOTIC, TAG_NPC_ANTAG, TAG_CREW_ANTAG, TAG_TEAM_ANTAG, TAG_OUTSIDER_ANTAG)
	for(var/tag in rough_tags)
		if(tag in event.tags)
			return FALSE
	return TRUE

/**
 * How much chaos an event adds. By track, adjusted by its tags and Bubber's cost multiplier.
 * Admins can set an event's size by hand with smart_reactive_size, for events the formula gets wrong.
 */
/datum/storyteller/smart_reactive/proc/event_size(datum/round_event_control/event)
	if(!isnull(event.smart_reactive_size))
		return event.smart_reactive_size
	var/size
	switch(event.track)
		if(EVENT_TRACK_MUNDANE)
			size = SMART_REACTIVE_SIZE_MUNDANE
		if(EVENT_TRACK_MODERATE)
			size = SMART_REACTIVE_SIZE_MODERATE
		if(EVENT_TRACK_MAJOR)
			size = SMART_REACTIVE_SIZE_MAJOR
		if(EVENT_TRACK_CREWSET)
			size = SMART_REACTIVE_SIZE_CREWSET
		if(EVENT_TRACK_GHOSTSET)
			size = SMART_REACTIVE_SIZE_GHOSTSET
		else
			size = SMART_REACTIVE_SIZE_MODERATE
	var/static/list/tag_sizes = list(
		TAG_COMBAT = 1.25,
		TAG_DESTRUCTIVE = 1.2,
		TAG_CHAOTIC = 1.3,
		TAG_TEAM_ANTAG = 1.4,
		TAG_NPC_ANTAG = 1.1,
		TAG_POSITIVE = 0.3,
	)
	for(var/tag in tag_sizes)
		if(tag in event.tags)
			size *= tag_sizes[tag]
	size *= event.cost || 1
	return round(size, 0.1)

/// Event weight with the usual repeat penalty, so the same thing does not come up over and over
/datum/storyteller/smart_reactive/proc/repetition_weight(datum/round_event_control/event)
	var/weight = event.weight
	var/occurences = event.get_occurences()
	if(occurences)
		weight -= event.reoccurence_penalty_multiplier * weight * (1 - (event_repetition_multiplier ** occurences))
	if(!isnull(event.smart_reactive_weight_cap))
		weight = min(weight, event.smart_reactive_weight_cap)
	weight *= event.smart_reactive_weight_factor
	return max(weight, 0)

/// The family an event belongs to: every meteor wave is one family, every anomaly another, and so on
/datum/storyteller/smart_reactive/proc/event_family(datum/round_event_control/event)
	if(istype(event, /datum/round_event_control/immovable_rod))
		return "meteor_wave"
	var/list/parts = splittext("[event.type]", "/")
	// "", "datum", "round_event_control", family, variant...
	// Wizard events all share the wizard path, but each is its own thing, so each is its own family
	if(event.wizardevent && length(parts) >= 5)
		return "[parts[4]]/[parts[5]]"
	return length(parts) >= 4 ? parts[4] : REF(event) // A bare control (made up by a test or an admin) is its own family

/datum/storyteller/smart_reactive/proc/is_meteor_event(datum/round_event_control/event)
	return istype(event, /datum/round_event_control/meteor_wave) || istype(event, /datum/round_event_control/immovable_rod)

/// FALSE while the event's family is still cooling down from our last pick of it
/datum/storyteller/smart_reactive/proc/family_ready(datum/round_event_control/event)
	var/list/picks = family_picks[event_family(event)]
	if(!length(picks))
		return TRUE
	var/cooldown = is_meteor_event(event) ? SMART_REACTIVE_METEOR_COOLDOWN : SMART_REACTIVE_FAMILY_COOLDOWN
	return world.time - picks[length(picks)] >= cooldown

/// Weight multiplier for the event's family: halved for each recent pick of it, and lower still for meteors
/datum/storyteller/smart_reactive/proc/family_weight(datum/round_event_control/event)
	. = is_meteor_event(event) ? SMART_REACTIVE_METEOR_WEIGHT : 1
	for(var/picked_at in family_picks[event_family(event)])
		if(world.time - picked_at < SMART_REACTIVE_FAMILY_MEMORY)
			. *= 0.5

/datum/storyteller/smart_reactive/proc/is_antag_event(datum/round_event_control/event)
	return event.track == EVENT_TRACK_CREWSET || event.track == EVENT_TRACK_GHOSTSET || (TAG_CREW_ANTAG in event.tags) || (TAG_TEAM_ANTAG in event.tags)

/**
 * The population events are checked against. Midround this is the active crew count, the same number a scheduled event
 * checks again when it fires, so nothing is picked that will be refunded half a minute later for being under its player
 * minimum. Before the round it is the ready players.
 */
/datum/storyteller/smart_reactive/proc/event_population()
	if(!SSticker.HasRoundStarted())
		return SSgamemode.get_correct_popcount()
	if(!SSgamemode.pop_data_cached)
		SSgamemode.update_crew_infos()
	return SSgamemode.active_crew

/datum/storyteller/smart_reactive/proc/can_pick(datum/round_event_control/event, pop)
	if(isnull(event) || repetition_weight(event) <= 0)
		return FALSE
	if(declined_until[event] && world.time < declined_until[event])
		return FALSE
	if(!ghost_role_takeable(event))
		return FALSE
	if(!family_ready(event))
		return FALSE
	return event.can_spawn_event(threat_population(event, pop))

/**
 * Whether the crowd's appetite lets a threat skip its player minimum. Event minimums were written for crews of people,
 * so a solo player with a station of AMAS units never reached most of them and only got meteors and rods. When someone
 * wants fights, Smart Reactive's own sizing decides how big a threat the crew gets, and fighting threats skip the minimum.
 */
/datum/storyteller/smart_reactive/proc/waives_minimum(datum/round_event_control/event)
	if(!reading?.fighter_present)
		return FALSE
	return is_threat(event)

/// A threat that hurts people and can be fought: combat events, NPC attackers and antagonists
/datum/storyteller/smart_reactive/proc/is_threat(datum/round_event_control/event)
	return (TAG_COMBAT in event.tags) || (TAG_NPC_ANTAG in event.tags)

/// The population an event is checked against, after the threat waiver
/datum/storyteller/smart_reactive/proc/threat_population(datum/round_event_control/event, pop)
	return waives_minimum(event) ? max(pop, event.min_players) : pop

/**
 * Whether a ghost role event could find a taker. Ghost roles are only offered to observers, so with nobody watching
 * the poll finds no one and the event fizzles. Events with an AI-run version (like the voidwalker) still work then.
 */
/datum/storyteller/smart_reactive/proc/ghost_role_takeable(datum/round_event_control/event)
	if(!ispath(event.typepath, /datum/round_event/ghost_role))
		return TRUE
	var/datum/round_event/ghost_role/role_path = event.typepath
	if(initial(role_path.wild_type))
		return TRUE
	return smart_reactive_ghost_count(initial(role_path.role_name)) > 0

/**
 * Picks an event of about the wanted size. Only events between SMART_REACTIVE_WINDOW_LOW and _HIGH of the wanted size
 * are in the running, so the dice choose between similar sized events. If none fit, the biggest one under the window
 * is taken. Nothing over max_size is ever picked. Combat events weigh more for a crowd that wants fights.
 * When the wanted size is bigger than every event we could pick, the biggest events are the window instead.
 */
/datum/storyteller/smart_reactive/proc/pick_event(wanted, max_size, include_antags = TRUE, roundstart = FALSE)
	var/pop = event_population()
	var/high = min(wanted * SMART_REACTIVE_WINDOW_HIGH, max_size)
	var/appetite = reading ? reading.appetite : 1
	var/list/sizes = list()
	var/largest = 0
	for(var/datum/round_event_control/event as anything in candidate_events())
		if(isnull(event) || event.roundstart != roundstart)
			continue
		if(!roundstart && is_ambient(event))
			continue
		if(!include_antags && is_antag_event(event))
			continue
		var/size = event_size(event)
		if(size > high || size <= 0)
			continue
		if(!can_pick(event, pop))
			continue
		sizes[event] = size
		largest = max(largest, size)
	if(!length(sizes))
		return null
	// A target bigger than any single event (high intensity) would leave the window empty and pick nothing at all.
	// Aim at the biggest events we have instead. The rest of the gap is filled by later picks.
	wanted = min(wanted, largest)
	var/low = wanted * SMART_REACTIVE_WINDOW_LOW
	// For a crowd that wants fights, a smaller threat is a fine pick for a big gap: the rest is filled by the next ones
	var/threat_low = reading?.fighter_present ? wanted * SMART_REACTIVE_THREAT_WINDOW_LOW : low
	var/list/in_window = list()
	var/datum/round_event_control/best_under
	var/best_under_size = 0
	for(var/datum/round_event_control/event as anything in sizes)
		var/size = sizes[event]
		if(size >= low || (size >= threat_low && is_threat(event)))
			var/weight = repetition_weight(event) * family_weight(event)
			// Summon Events: the wizard's own events turn up far more often while it lasts
			if(event.wizardevent)
				weight *= SMART_REACTIVE_SUMMON_EVENTS_WIZARD_WEIGHT
			if(is_threat(event))
				// Fighters want bad guys: threats weigh appetite squared, so I CRAVE BLOOD makes them about three times as likely
				weight *= clamp(appetite * appetite, 0.1, 4)
			else if(appetite > 1 && ((TAG_DESTRUCTIVE in event.tags) || (TAG_SPACE in event.tags)))
				// Hazards with nobody to fight (meteors, rods, dust) give way to threats for a crowd that wants fights
				weight /= appetite
			// pick_weight rolls whole numbers, so scale up to keep fractional weights apart
			in_window[event] = max(round(weight * 100), 1)
		else if(size > best_under_size)
			best_under = event
			best_under_size = size
	if(length(in_window))
		return pick_weight(in_window)
	// Nothing near the wanted size. Something a bit smaller is fine, as long as it is worth the trouble.
	if(best_under && best_under_size >= wanted * 0.35)
		return best_under
	return null

/// Schedules an event and remembers what it should do to the chaos meter
/datum/storyteller/smart_reactive/proc/buy(datum/round_event_control/event, reason)
	var/size = event_size(event)
	bought_count++
	var/list/entry
	var/family = event_family(event)
	LAZYADD(family_picks[family], world.time)
	if(!is_ambient(event))
		entry = list("size" = size, "at" = world.time, "event" = event, "antags_before" = length(GLOB.current_living_antags), "checked" = !is_antag_event(event))
		residuals += list(entry)
	var/admin_links = ""
	if(event.roundstart && !SSticker.HasRoundStarted())
		SSgamemode.TriggerEvent(event)
	else
		// A threat that skipped its player minimum would be refunded by the same check when it fires, so it skips that check
		var/skip_checks = waives_minimum(event) && event_population() < event.min_players
		SSgamemode.schedule_event(event, SMART_REACTIVE_FIRE_DELAY, 0, skip_checks)
		// Tag the scheduled event, so a refund when it fails to run can free up its share of the target
		var/scheduled_count = length(SSgamemode.scheduled_events)
		var/datum/scheduled_event/scheduled = scheduled_count ? SSgamemode.scheduled_events[scheduled_count] : null
		if(scheduled?.event == event)
			if(entry)
				scheduled.smart_reactive_entry = entry
			// Repeat the cancel links here, since this is the line admins read
			admin_links = " Runs in [SMART_REACTIVE_FIRE_DELAY / (1 SECONDS)] seconds. [smart_reactive_admin_links(scheduled)]"
	note("Picked [event.name] (size [size]). [reason].")
	message_admins("Smart Reactive picked [event.name] (size [size]). [reason].[admin_links]")
	log_dynamic("Smart Reactive picked [event.name] (size [size]). [reason].")

/// Chaos still expected from events we bought, fading as their effects take over in the measurements
/datum/storyteller/smart_reactive/proc/current_residual()
	var/total = 0
	for(var/list/entry as anything in residuals.Copy())
		var/age = world.time - entry["at"]
		var/left = entry["size"] * (0.5 ** (age / SMART_REACTIVE_RESIDUAL_HALF_LIFE))
		if(left < 0.2)
			residuals -= list(entry)
			continue
		total += left
	return round(total, 0.1)

/**
 * Backstop for rolls the hooks in rolls.dm do not cover. A few minutes after an antagonist or ghost role event, if it
 * never reported a taker (or an AI-run stand-in) and no new antagonist showed up, it counts as a roll nobody took.
 */
/datum/storyteller/smart_reactive/proc/check_pending_antags()
	for(var/list/entry as anything in residuals.Copy())
		if(entry["checked"] || world.time - entry["at"] < SMART_REACTIVE_ANTAG_CHECK_DELAY)
			continue
		entry["checked"] = TRUE
		var/datum/round_event_control/event = entry["event"]
		if(event?.smart_reactive_filled_at && event.smart_reactive_filled_at >= entry["at"])
			continue
		if(length(GLOB.current_living_antags) > entry["antags_before"])
			continue
		roll_not_taken(event, entry)

/// Finds the newest unchecked entry for an event we bought
/datum/storyteller/smart_reactive/proc/pending_entry(datum/round_event_control/event)
	for(var/i in length(residuals) to 1 step -1)
		var/list/entry = residuals[i]
		if(entry["event"] == event && !entry["checked"])
			return entry

/// Someone (or the AI-run stand-in) took a roll we bought. Its chaos is real, so keep counting it.
/datum/storyteller/smart_reactive/proc/roll_taken(datum/round_event_control/event)
	var/list/entry = pending_entry(event)
	if(entry)
		entry["checked"] = TRUE

/**
 * Nobody took a roll we bought. The old storytellers dropped the event and the budget with it. Here the share of the
 * target comes back, the next assessment runs right away and buys something of the same size, and the event itself
 * is only left out for a while, so it can be offered again later in the shift.
 */
/datum/storyteller/smart_reactive/proc/roll_not_taken(datum/round_event_control/event, list/entry, why = "Nobody took")
	if(isnull(entry))
		entry = pending_entry(event)
	if(isnull(entry) || !(entry in residuals))
		return FALSE // Not one of ours (an admin ran it), or already handled
	residuals -= list(entry)
	if(event)
		declined_until[event] = world.time + SMART_REACTIVE_DECLINED_TIME
		// It never really happened, so it does not count against its family
		var/family = event_family(event)
		var/list/picks = family_picks[family]
		if(length(picks))
			picks.len--
			if(!length(picks))
				family_picks -= family
	refill_size = max(refill_size, entry["size"])
	refill_for = event ? event.name : "an event"
	pressure_ready_at = world.time
	next_assessment = world.time
	note("[why] [refill_for]. Its share of the target is free again, and the next pick replaces it with something of size [entry["size"]]. It can be offered again in [DisplayTimeText(SMART_REACTIVE_DECLINED_TIME)].")
	message_admins("Smart Reactive: [LOWER_TEXT(why)] [refill_for]. Picking a replacement of the same size.")
	log_dynamic("Smart Reactive: [LOWER_TEXT(why)] [refill_for]. Picking a replacement of size [entry["size"]].")
	return TRUE

/datum/storyteller/smart_reactive/proc/note(text)
	decisions += "[gameTimestamp()] [text]"
	if(length(decisions) > SMART_REACTIVE_LOG_LENGTH)
		decisions.Cut(1, length(decisions) - SMART_REACTIVE_LOG_LENGTH + 1)

/**
 * Roundstart. The lobby has no AMAS units yet and nobody has gear, so the target comes from the ready players'
 * answers with ordinary readiness. Roundstart antagonists may take part of it, and the rest is left for the shift.
 * Called in a loop by the gamemode subsystem, so it does all its buying on the first call and then says it is done.
 */
/datum/storyteller/smart_reactive/handle_tracks()
	if(SSticker.HasRoundStarted())
		return FALSE
	var/list/appetites = COMBAT_PREF_APPETITES
	var/ready = 0
	var/appetite_total = 0
	var/fighter = FALSE
	for(var/mob/dead/new_player/player as anything in GLOB.new_player_list)
		if(player.ready != PLAYER_READY_TO_PLAY || !player.client)
			continue
		ready++
		var/appetite = appetites[player.client.combat_appetite_answer()]
		appetite_total += appetite
		if(appetite > 1)
			fighter = TRUE
	if(!ready)
		note("Roundstart: nobody ready, no roundstart events.")
		return FALSE
	var/appetite = appetite_total / ready
	var/budget = SMART_REACTIVE_TARGET_PER_ROOT_HEAD * sqrt(ready) * appetite * intensity() * SMART_REACTIVE_ROUNDSTART_SHARE
	if(appetite < SMART_REACTIVE_PEACEFUL_APPETITE)
		note("Roundstart: a peaceful crowd ([ready] ready, appetite [round(appetite, 0.01)]), no roundstart antagonists.")
		return FALSE
	note("Roundstart: [ready] ready, appetite [round(appetite, 0.01)][fighter ? ", fighters present" : ""], budget [round(budget, 0.1)].")
	for(var/i in 1 to SMART_REACTIVE_ROUNDSTART_MAX)
		var/datum/round_event_control/event = pick_event(budget, budget * SMART_REACTIVE_WINDOW_HIGH, roundstart = TRUE)
		if(isnull(event))
			break
		var/size = event_size(event)
		if(is_antag_event(event))
			roundstart_antags++
		buy(event, "Roundstart budget [round(budget, 0.1)]")
		budget -= size
		if(budget < SMART_REACTIVE_MIN_GAP)
			break
	// Midround antagonists should not stack on the roundstart ones straight away
	pressure_ready_at = world.time + CONFIG_GET(number/maverick_director_cooldown_minutes) * (1 MINUTES)
	return FALSE
