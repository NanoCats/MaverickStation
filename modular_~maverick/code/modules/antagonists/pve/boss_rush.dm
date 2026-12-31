/**
 * Boss Rush: a debug mode for testing NPC antagonists without waiting for the storyteller.
 *
 * An admin starts it from the AMAS control panel's Tools tab, or with the Boss Rush verb. It deploys each picked NPC
 * antagonist once, in a random order. Each one is announced with what it is and where it landed, and admins and ghosts
 * get a link that follows it. The next one comes a short breather after the current one goes down, or when the time
 * limit runs out. After the last one, Boss Rush ends with a summary: how long each boss lasted, how it ended, and who
 * died while it was out.
 *
 * Every NPC antagonist the storyteller can run by itself needs a /datum/boss_rush_entry here. The boss_rush_roster unit
 * test fails if a ghost role event has a wild_type with no entry, so new ones can't be forgotten.
 */

#define BOSS_RUSH_PLACE_HALLWAYS "Station hallways"
#define BOSS_RUSH_PLACE_USUAL "Their usual way in"
#define BOSS_RUSH_PLACE_HERE "Where I stand"

/// How many victims a summary line names before it just counts
#define BOSS_RUSH_NAMED_VICTIMS 5
/// How often we look at a boss that went down but may still get back up, like a changeling in Reviving Stasis
#define BOSS_RUSH_RISE_CHECK (5 SECONDS)
/// How long we wait on a boss that went down but may still get back up before we count it as killed
#define BOSS_RUSH_RISE_WAIT (3 MINUTES)

/// The Boss Rush, made the first time an admin starts one
GLOBAL_DATUM(boss_rush, /datum/boss_rush)

/datum/boss_rush
	/// Whether bosses are being deployed
	var/running = FALSE
	/// Entries still to come. Each picked entry comes once.
	var/list/datum/boss_rush_entry/queue = list()
	/// Where bosses are put: one of the BOSS_RUSH_PLACE defines
	var/placement = BOSS_RUSH_PLACE_HALLWAYS
	/// The spot the admin stood on, for BOSS_RUSH_PLACE_HERE
	var/turf/here
	/// How long a boss gets before the next one comes anyway. The old one stays.
	var/time_limit = 10 MINUTES
	/// The pause between a boss going down and the next one
	var/breather = 30 SECONDS
	/// Whether the station hears about each boss too, not only admins and ghosts
	var/station_announcement = TRUE
	/// The boss we are waiting on: a mob, or a structure like a Fleshmind core
	var/atom/movable/current_boss
	/// The entry the current boss came from
	var/datum/boss_rush_entry/current_entry
	/// Timer that looks at a downed boss that may still get back up
	var/rise_timer
	/// world.time the current boss went down while it could still get back up, or 0
	var/down_since = 0
	/// How the current boss went down, kept while we wait to see whether it gets back up
	var/down_outcome
	/// The record for the current boss
	var/datum/boss_rush_record/current_record
	/// Timer for the next deployment, or the current boss's time limit
	var/next_timer
	/// world.time the next boss is due
	var/next_due = 0
	/// One record per boss deployed, in order
	var/list/datum/boss_rush_record/records = list()
	/// The last summary, kept for the panel and for admins who missed it
	var/last_summary

/datum/boss_rush/Destroy()
	stop()
	here = null
	QDEL_LIST(records)
	return ..()

/// Starts a rush through the picked entries. The first boss comes after a few seconds.
/datum/boss_rush/proc/start(list/datum/boss_rush_entry/picked, new_placement, turf/new_here)
	if(!length(picked))
		return FALSE
	stop()
	queue = shuffle(picked.Copy())
	placement = new_placement
	here = new_here
	QDEL_LIST(records)
	running = TRUE
	RegisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH, PROC_REF(on_someone_died), override = TRUE)
	schedule_next(5 SECONDS)
	return TRUE

/// Stops the rush. The boss out now stays unless delete_boss is set.
/datum/boss_rush/proc/stop(delete_boss = FALSE)
	if(!running)
		return
	running = FALSE
	UnregisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH)
	if(next_timer)
		deltimer(next_timer)
		next_timer = null
	next_due = 0
	queue = list()
	var/atom/movable/boss = current_boss
	end_boss(delete_boss ? "deleted by an admin" : "still going when Boss Rush was stopped")
	if(delete_boss && !QDELETED(boss))
		qdel(boss)

/// Deploys the next boss in a moment
/datum/boss_rush/proc/schedule_next(delay)
	if(next_timer)
		deltimer(next_timer)
	next_due = world.time + delay
	next_timer = addtimer(CALLBACK(src, PROC_REF(deploy_next)), delay, TIMER_STOPPABLE)

/**
 * Deploys the next boss now, or ends the rush when every boss has had its turn. Returns the boss, or null.
 * A boss still out when this runs ran out of time: it stays where it is, and we stop waiting on it.
 */
/datum/boss_rush/proc/deploy_next(turf/forced_spot)
	// Called early by an admin or a test, a deployment still waiting must not fire as well
	if(next_timer)
		deltimer(next_timer)
		next_timer = null
	if(!running)
		return null
	if(current_boss)
		if(down_since)
			message_admins("Boss Rush: time is up for [current_record.name]. It is down, but it could still get back up. [ADMIN_FLW(current_boss)]")
			end_boss("[down_outcome], though it could still get back up when its time ran out")
		else
			message_admins("Boss Rush: time is up for [current_record.name], but it is still out there and stays where it is. [ADMIN_FLW(current_boss)]")
			end_boss("still alive when its time ran out")
	if(!length(queue))
		finish()
		return null
	var/datum/boss_rush_entry/entry = queue[1]
	queue.Cut(1, 2)
	var/use_usual = placement == BOSS_RUSH_PLACE_USUAL || entry.picks_own_spot
	var/turf/spot = forced_spot
	// An entry whose own event picks the site needs no spot from us. Rolling a placeholder turf first only gave it one more
	// way to fail (snapshot 128: "found nowhere to put it" though the event had sites to pick from).
	if(isnull(spot) && !entry.picks_own_spot)
		switch(placement)
			if(BOSS_RUSH_PLACE_HERE)
				spot = here
			if(BOSS_RUSH_PLACE_USUAL)
				spot = entry.usual_spawn_turf()
		if(isnull(spot))
			// No usual way in on this map, or no spot was saved: a hallway always works
			use_usual = FALSE
			spot = boss_rush_hallway_turf()
		if(isnull(spot))
			skip_entry(entry, "found nowhere on the station to put it")
			return null
	var/atom/movable/boss
	try
		boss = entry.deploy(spot, use_usual)
	catch(var/exception/error)
		stack_trace("Boss Rush: deploying [entry.type] failed: [error]")
	if(QDELETED(boss))
		skip_entry(entry, entry.picks_own_spot ? "its own event could not start it" : "it failed to spawn")
		return null
	// Some bosses end up somewhere other than the spot they were given, like a Fleshmind core placed by its own event
	var/turf/landed = get_turf(boss) || spot
	if(isnull(landed))
		skip_entry(entry, "it spawned nowhere on the map")
		qdel(boss)
		return null
	current_boss = boss
	current_entry = entry
	current_record = new(entry.name, use_usual ? entry.usual_way_text(landed) : get_area_name(landed, TRUE), boss)
	records += current_record
	if(isliving(boss))
		RegisterSignal(boss, COMSIG_LIVING_DEATH, PROC_REF(on_boss_down))
	RegisterSignal(boss, COMSIG_QDELETING, PROC_REF(on_boss_down))
	announce(boss, landed)
	if(time_limit > 0)
		next_due = world.time + time_limit
		next_timer = addtimer(CALLBACK(src, PROC_REF(deploy_next)), time_limit, TIMER_STOPPABLE)
	else
		next_due = 0
	return boss

/// Records an entry that could not be deployed and moves on to the next one
/datum/boss_rush/proc/skip_entry(datum/boss_rush_entry/entry, reason)
	message_admins("Boss Rush: skipped [entry.name], because [reason].")
	log_admin("Boss Rush: skipped [entry.name] ([reason]).")
	var/datum/boss_rush_record/skipped = new(entry.name, null)
	skipped.outcome = "skipped, because [reason]"
	records += skipped
	schedule_next(5 SECONDS)

/// Closes the current boss's record and stops watching it
/datum/boss_rush/proc/end_boss(outcome)
	if(isnull(current_boss))
		return
	UnregisterSignal(current_boss, list(COMSIG_LIVING_DEATH, COMSIG_LIVING_REVIVE, COMSIG_QDELETING))
	if(rise_timer)
		deltimer(rise_timer)
		rise_timer = null
	down_since = 0
	down_outcome = null
	current_record.close(outcome)
	current_boss = null
	current_entry = null
	current_record = null

/// The current boss died or was destroyed: a short breather, then the next one
/datum/boss_rush/proc/on_boss_down(atom/movable/source)
	SIGNAL_HANDLER
	if(source != current_boss)
		return
	var/outcome = "destroyed"
	if(isliving(source))
		var/mob/living/living_boss = source
		if(living_boss.stat == DEAD)
			outcome = living_boss.lastattacker ? "killed by [living_boss.lastattacker]" : "killed"
			// A changeling that dies can fall into Reviving Stasis and get back up. Dead is not done until we know it stays down.
			if(!QDELETED(living_boss) && current_entry?.may_get_back_up(living_boss))
				wait_for_rise(living_boss, outcome)
				return
		else
			outcome = "deleted"
	boss_is_down(outcome)

/// The current boss is down for good: close its record, then a short breather and the next one
/datum/boss_rush/proc/boss_is_down(outcome)
	var/datum/boss_rush_record/record = current_record
	end_boss(outcome)
	if(!running)
		return
	message_admins("Boss Rush: [record.name] is down after [DisplayTimeText(record.lasted())], [outcome].[length(queue) ? " The next one comes in [DisplayTimeText(breather)]." : " That was the last one."]")
	schedule_next(length(queue) ? breather : 2 SECONDS)

/// The boss died but may get back up: keep it as the current boss and look again in a moment
/datum/boss_rush/proc/wait_for_rise(mob/living/boss, outcome)
	if(!down_since)
		down_since = world.time
		message_admins("Boss Rush: [current_record.name] went down, [outcome], but it may still get back up. Waiting to see. [ADMIN_FLW(boss)]")
	down_outcome = outcome
	RegisterSignal(boss, COMSIG_LIVING_REVIVE, PROC_REF(on_boss_rose), override = TRUE)
	if(rise_timer)
		deltimer(rise_timer)
	rise_timer = addtimer(CALLBACK(src, PROC_REF(check_rise)), BOSS_RUSH_RISE_CHECK, TIMER_STOPPABLE)

/// Still down: count it as killed once it can no longer get up, or once we have waited long enough
/datum/boss_rush/proc/check_rise()
	rise_timer = null
	var/mob/living/boss = current_boss
	if(!running || !isliving(boss) || !down_since)
		return
	if(boss.stat != DEAD)
		return
	if(world.time - down_since < BOSS_RUSH_RISE_WAIT && current_entry?.may_get_back_up(boss))
		rise_timer = addtimer(CALLBACK(src, PROC_REF(check_rise)), BOSS_RUSH_RISE_CHECK, TIMER_STOPPABLE)
		return
	boss_is_down(down_outcome)

/// It got back up: the fight goes on
/datum/boss_rush/proc/on_boss_rose(mob/living/source)
	SIGNAL_HANDLER
	if(source != current_boss || !down_since)
		return
	UnregisterSignal(source, COMSIG_LIVING_REVIVE)
	if(rise_timer)
		deltimer(rise_timer)
		rise_timer = null
	down_since = 0
	down_outcome = null
	current_record.times_risen++
	message_admins("Boss Rush: [current_record.name] got back up. The fight goes on. [ADMIN_FLW(source)]")

/// Counts crew who die while a boss is out, against that boss
/datum/boss_rush/proc/on_someone_died(datum/source, mob/living/died, gibbed)
	SIGNAL_HANDLER
	if(isnull(current_record) || died == current_boss || GLOB.amas_pve_brains[died])
		return
	if(!ishuman(died) && !iscyborg(died))
		return
	current_record.add_victim(died, current_boss)

/// Tells admins and ghosts where the boss is, with a link to follow it, and the station if that is on
/datum/boss_rush/proc/announce(atom/movable/boss, turf/spot)
	var/number = length(records)
	var/where = current_record.where
	var/follow_link = "<a href='byond://?_src_=holder;[HrefToken(forceGlobal = TRUE)];adminplayerobservefollow=[REF(boss)]'>Follow it</a>"
	var/jump_link = "<a href='byond://?_src_=holder;[HrefToken(forceGlobal = TRUE)];adminplayerobservecoodjump=1;X=[spot.x];Y=[spot.y];Z=[spot.z]'>Jump to where it landed</a>"
	message_admins(span_adminnotice("<b>Boss Rush #[number]:</b> [current_record.name] deployed to [where]. [follow_link] | [jump_link]"))
	log_admin("Boss Rush: [current_record.name] ([boss.type]) deployed at [AREACOORD(spot)].")
	deadchat_broadcast(" [current_record.name] deployed to [where].", "<b>Boss Rush</b>", follow_target = boss, turf_target = spot, message_type = DEADCHAT_ANNOUNCEMENT)
	if(station_announcement)
		minor_announce("[current_record.name] deployed to [where].", "Boss Rush")

/// Every boss has had its turn: post the summary and stop
/datum/boss_rush/proc/finish()
	stop()
	post_summary()
	deadchat_broadcast(" finished. [length(records)] NPC antagonists deployed.", "<b>Boss Rush</b>", message_type = DEADCHAT_ANNOUNCEMENT)
	if(station_announcement)
		minor_announce("Boss Rush complete.", "Boss Rush")

/// Shows admins how the rush went, and keeps it for the panel
/datum/boss_rush/proc/post_summary()
	if(!length(records))
		return
	last_summary = summary()
	to_chat(GLOB.admins, boxed_message(last_summary))
	log_admin("Boss Rush results: [strip_html_full(last_summary)]")

/// The end of rush report: one line per boss, then totals
/datum/boss_rush/proc/summary()
	var/list/lines = list("<b>Boss Rush results</b>")
	var/player_deaths = 0
	var/unit_deaths = 0
	var/other_deaths = 0
	var/boss_kills = 0
	var/total_time = 0
	for(var/datum/boss_rush_record/record as anything in records)
		lines += record.summary_line()
		player_deaths += record.player_deaths
		unit_deaths += record.unit_deaths
		other_deaths += record.other_deaths
		boss_kills += record.boss_kills
		total_time += record.lasted()
	lines += "<b>Total:</b> [length(records)] bosses over [DisplayTimeText(total_time)]. Deaths while they were out: [player_deaths] players, [unit_deaths] AMAS units, [other_deaths] pets and NPCs. Killed by the bosses themselves: [boss_kills]."
	return jointext(lines, "\n")

/// A line for the AMAS control panel
/datum/boss_rush/proc/status_text()
	if(!running)
		return last_summary ? "Off. The last rush had [length(records)] bosses; its results went to admin chat" : "Off"
	var/list/parts = list()
	if(current_boss)
		parts += "[current_record.name] is out[next_due ? " ([DisplayTimeText(max(next_due - world.time, 0))] left)" : ""]"
	else if(next_due)
		parts += "next boss in [DisplayTimeText(max(next_due - world.time, 0))]"
	parts += "[length(queue)] still to come"
	return jointext(parts, ", ")

/**
 * What happened to one boss in a rush.
 */
/datum/boss_rush_record
	/// What the boss was
	var/name
	/// Where it was deployed, as announced
	var/where
	/// world.time it was deployed
	var/started_at
	/// world.time it went down or we stopped waiting on it, or null while it is out
	var/ended_at
	/// How it ended
	var/outcome = "still out"
	/// Players who died while it was out: bodies a person plays or played
	var/player_deaths = 0
	/// AMAS units who died while it was out
	var/unit_deaths = 0
	/// Pets, monkeys and other NPCs who died while it was out
	var/other_deaths = 0
	/// Deaths the boss itself dealt the last blow for, of all three kinds
	var/boss_kills = 0
	/// Names the boss went by: a changeling changes its face, and a kill is credited by the attacker's name
	var/list/boss_names = list()
	/// How many times it went down and got back up
	var/times_risen = 0
	/// Names of the first few who died
	var/list/victims = list()
	/// The boss itself, to tell whether one that ran out its time is still out there
	var/datum/weakref/boss_ref
	/// Set when we stopped waiting on the boss while it was still alive
	var/left_alive = FALSE

/datum/boss_rush_record/New(name, where, atom/movable/boss)
	src.name = name
	src.where = where
	started_at = world.time
	if(boss)
		boss_ref = WEAKREF(boss)
		note_boss_name(boss)

/// Remembers the name the boss goes by right now
/datum/boss_rush_record/proc/note_boss_name(atom/movable/boss)
	if(QDELETED(boss))
		return
	var/mob/living/living_boss = boss
	boss_names |= isliving(boss) ? living_boss.real_name : boss.name

/datum/boss_rush_record/proc/close(new_outcome)
	outcome = new_outcome
	ended_at = world.time
	left_alive = still_out_there()

/// How long the boss was out
/datum/boss_rush_record/proc/lasted()
	return (ended_at || world.time) - started_at

/**
 * Counts a death against the boss. Snapshot 145 counted Pun Pun and three monkeys as four player deaths: only a body a
 * person plays, or played before they left it, counts as a player now.
 */
/datum/boss_rush_record/proc/add_victim(mob/living/died, atom/movable/boss)
	if(SSamas.brain_of(died))
		unit_deaths++
	else if(boss_rush_is_player(died))
		player_deaths++
	else
		other_deaths++
	note_boss_name(boss)
	if(died.lastattacker && (died.lastattacker in boss_names))
		boss_kills++
	if(length(victims) < BOSS_RUSH_NAMED_VICTIMS)
		victims += died.real_name

/// Whether a person plays this body or played it: a mind with a key, or a ckey on the body
/proc/boss_rush_is_player(mob/living/body)
	return !!(body.ckey || body.mind?.key)

/// Whether the boss is still alive and in the round
/datum/boss_rush_record/proc/still_out_there()
	var/atom/movable/boss = boss_ref?.resolve()
	if(QDELETED(boss))
		return FALSE
	if(isliving(boss))
		var/mob/living/living_boss = boss
		return living_boss.stat != DEAD
	return TRUE

/datum/boss_rush_record/proc/summary_line()
	if(isnull(where))
		return "<b>[name]:</b> [outcome]."
	var/afterwards = ""
	if(left_alive)
		afterwards = still_out_there() ? " It is still out there now." : " It went down later."
	var/deaths = player_deaths + unit_deaths + other_deaths
	var/death_text = "nobody died"
	if(deaths)
		death_text = "[deaths] died ([player_deaths] players, [unit_deaths] AMAS units, [other_deaths] pets and NPCs: [jointext(victims, ", ")][deaths > length(victims) ? " and more" : ""]), [boss_kills] of them at its own hands"
	var/risen_text = times_risen ? " It got back up [times_risen] time\s." : ""
	return "<b>[name]:</b> deployed to [where], lasted [DisplayTimeText(lasted())], [outcome].[risen_text] While it was out, [death_text].[afterwards]"

/**
 * A random open spot in a station hallway, primary hallways first. The boss lands in plain sight, which is the point
 * of a debug mode. Null only on a map without usable hallways or station floor.
 */
/proc/boss_rush_hallway_turf()
	for(var/hallway_type in list(/area/station/hallway/primary, /area/station/hallway))
		var/list/turfs = get_area_turfs(hallway_type, 0, TRUE)
		for(var/attempt in 1 to 50)
			if(!length(turfs))
				break
			var/turf/candidate = pick_n_take(turfs)
			if(boss_rush_spot_ok(candidate))
				return candidate
	return get_safe_random_station_turf()

/// Whether a boss can stand here: station floor with air, nothing solid in the way
/proc/boss_rush_spot_ok(turf/candidate)
	if(!isopenturf(candidate) || isgroundlessturf(candidate) || candidate.density || !is_station_level(candidate.z))
		return FALSE
	if(!is_safe_turf(candidate))
		return FALSE
	for(var/atom/movable/thing in candidate)
		if(thing.density)
			return FALSE
	return TRUE

/// One entry per selectable boss, made once
/proc/boss_rush_entries()
	var/static/list/datum/boss_rush_entry/entries
	if(isnull(entries))
		entries = list()
		for(var/entry_type in subtypesof(/datum/boss_rush_entry))
			var/datum/boss_rush_entry/entry = new entry_type
			if(entry.selectable)
				entries += entry
			else
				qdel(entry)
	return entries

/**
 * One kind of NPC antagonist Boss Rush can deploy.
 *
 * Its mob type is the same one the storyteller spawns when no ghost takes the role, so Boss Rush tests exactly what
 * shows up in a real round.
 */
/datum/boss_rush_entry
	/// What the announcement calls it
	var/name = "Debug boss"
	/// What to spawn: usually a mob that sets itself up as an NPC antagonist in Initialize, or a structure like a Fleshmind core
	var/atom/movable/mob_type
	/// Whether admins can pick it. Off for the base type and test entries.
	var/selectable = FALSE
	/// Whether it always comes its usual way, whatever placement the admin picked, because its own event decides where
	var/picks_own_spot = FALSE

/// Where this kind of antagonist comes in during a real round, or null to use a hallway instead
/datum/boss_rush_entry/proc/usual_spawn_turf()
	return null

/// How the announcement names the usual way in
/datum/boss_rush_entry/proc/usual_way_text(turf/spot)
	return get_area_name(spot, TRUE)

/// Spawns the boss at a spot. usual_way is set when the spot came from usual_spawn_turf().
/// Whether this boss, dead right now, could still get back up by itself, so Boss Rush waits before it counts the kill
/datum/boss_rush_entry/proc/may_get_back_up(mob/living/boss)
	return FALSE

/datum/boss_rush_entry/proc/deploy(turf/spot, usual_way)
	return new mob_type(spot)

/datum/boss_rush_entry/voidwalker
	name = "Voidwalker"
	mob_type = /mob/living/basic/voidwalker/wild
	selectable = TRUE

/datum/boss_rush_entry/voidwalker/usual_spawn_turf()
	return find_space_spawn()

/datum/boss_rush_entry/voidwalker/usual_way_text(turf/spot)
	return "space near the station"

/datum/boss_rush_entry/voidwalker/deploy(turf/spot, usual_way)
	. = ..()
	playsound(spot, 'sound/effects/magic/ethereal_exit.ogg', 50, TRUE, -1)

/datum/boss_rush_entry/changeling
	name = "Space Changeling"
	mob_type = /mob/living/carbon/human/pve_changeling
	selectable = TRUE

/// Reviving Stasis: a dead changeling with the chemicals for it gets back up
/datum/boss_rush_entry/changeling/may_get_back_up(mob/living/boss)
	var/datum/amas_brain/pve/changeling/brain = GLOB.amas_pve_brains[boss]
	return istype(brain) && brain.can_get_back_up()

/datum/boss_rush_entry/changeling/usual_spawn_turf()
	return amas_changeling_meteor_start()

/datum/boss_rush_entry/changeling/usual_way_text(turf/spot)
	return "a meat meteor headed for the station"

/// Its usual way in is a meat meteor, like the real event
/datum/boss_rush_entry/changeling/deploy(turf/spot, usual_way)
	var/mob/living/carbon/human/pve_changeling/changeling = new mob_type(spot)
	if(usual_way)
		var/obj/effect/meteor/meaty/changeling/meteor = new(spot, get_random_station_turf())
		changeling.forceMove(meteor)
	return changeling

/datum/boss_rush_entry/nightmare
	name = "Nightmare"
	mob_type = /mob/living/carbon/human/pve_nightmare
	selectable = TRUE

/datum/boss_rush_entry/nightmare/usual_spawn_turf()
	return find_maintenance_spawn(atmos_sensitive = TRUE, require_darkness = TRUE)

/datum/boss_rush_entry/lone_operative
	name = "Lone Operative"
	mob_type = /mob/living/carbon/human/pve_lone_operative
	selectable = TRUE

/datum/boss_rush_entry/lone_operative/usual_spawn_turf()
	return find_maintenance_spawn()

/// Put down on the station, a wizard skips the den and the Federation announces it at once
/datum/boss_rush_entry/wizard
	name = "Space Wizard"
	mob_type = /mob/living/carbon/human/pve_wizard
	selectable = TRUE

/datum/boss_rush_entry/wizard/usual_spawn_turf()
	SSmapping.lazy_load_template(LAZY_TEMPLATE_KEY_WIZARDDEN)
	if(!length(GLOB.wizardstart))
		return null
	return get_turf(pick(GLOB.wizardstart))

/datum/boss_rush_entry/wizard/usual_way_text(turf/spot)
	return "the Wizard Federation den"

/**
 * A Fleshmind outbreak, started through Bubberstation's own Fleshmind event the way it starts when no ghost takes the
 * Wirepriest: the event places the processor core, and Maverick's NPC Wirepriest wakes beside it where that is built in.
 * The event picks the spot, so placement does not apply. Boss Rush waits on the core.
 */
/datum/boss_rush_entry/fleshmind
	name = "Fleshmind"
	mob_type = /obj/structure/fleshmind/structure/core
	selectable = TRUE
	picks_own_spot = TRUE

/// The event picks its own site, so spot is always null here
/datum/boss_rush_entry/fleshmind/deploy(turf/spot, usual_way)
	// The event's fallback crashes when it finds nowhere to grow. Check first so a bad map reads as a skip, not a runtime.
	if(isnull(wireweed_get_valid_loc()))
		return null
	var/list/cores_before = GLOB.fleshmind_cores.Copy()
	var/datum/round_event/fleshmind/outbreak = new(FALSE)
	SSevents.running -= outbreak
	outbreak.fallback_spawn()
	qdel(outbreak)
	for(var/obj/structure/fleshmind/structure/core/core as anything in GLOB.fleshmind_cores)
		if(!(core in cores_before) && !QDELETED(core))
			return core
	return null

ADMIN_VERB(boss_rush, R_SPAWN, "Boss Rush", "Debug mode for NPC antagonists: deploys each one once, announced with a link to follow it, then sums up how it went.", ADMIN_CATEGORY_EVENTS)
	if(SSticker.current_state != GAME_STATE_PLAYING)
		to_chat(user, span_warning("Boss Rush needs a round in progress."))
		return
	var/datum/boss_rush/rush = GLOB.boss_rush
	if(rush?.running)
		boss_rush_running_menu(user, rush)
		return
	var/list/entries_by_name = list()
	for(var/datum/boss_rush_entry/entry as anything in boss_rush_entries())
		entries_by_name[entry.name] = entry
	var/selections = tgui_input_checkboxes(user, "Which NPC antagonists? Each comes once, one at a time, in a random order. A summary follows the last one.", "Boss Rush", sort_list(assoc_to_keys(entries_by_name)), min_checked = 1)
	// TGUI returns [name, index] pairs. Native input returns a single name.
	var/list/picked_names = list()
	if(istext(selections) && entries_by_name[selections])
		picked_names += selections
	else if(islist(selections))
		for(var/list/choice in selections)
			if(length(choice) && istext(choice[1]) && entries_by_name[choice[1]])
				picked_names |= choice[1]
	if(!length(picked_names))
		return
	var/new_placement = tgui_alert(user, "Where do they land? Hallways put them in plain sight. Their usual way in is the same as a real round (maintenance, space, a meteor, the wizard den). Fleshmind always comes where its own event puts it.", "Boss Rush", list(BOSS_RUSH_PLACE_HALLWAYS, BOSS_RUSH_PLACE_USUAL, BOSS_RUSH_PLACE_HERE))
	if(!new_placement)
		return
	var/list/picked = list()
	for(var/name in picked_names)
		picked += entries_by_name[name]
	if(isnull(GLOB.boss_rush))
		GLOB.boss_rush = new
	rush = GLOB.boss_rush
	rush.start(picked, new_placement, get_turf(user.mob))
	log_admin("[key_name(user)] started Boss Rush: [jointext(picked_names, ", ")], placed in [LOWER_TEXT(new_placement)].")
	message_admins("[key_name_admin(user)] started Boss Rush: [jointext(picked_names, ", ")]. The first boss comes in a few seconds.")
	BLACKBOX_LOG_ADMIN_VERB("Boss Rush")

/// What an admin can do while Boss Rush is running
/proc/boss_rush_running_menu(client/user, datum/boss_rush/rush)
	var/static/list/choices = list("Next boss now", "Change time limit", "Station announcements on or off", "Stop", "Stop and delete the current boss")
	var/choice = tgui_input_list(user, "Boss Rush is running: [rush.status_text()].", "Boss Rush", choices)
	if(!choice || !rush.running)
		return
	switch(choice)
		if("Next boss now")
			rush.deploy_next()
			message_admins("[key_name_admin(user)] skipped Boss Rush to the next boss.")
		if("Change time limit")
			var/minutes = tgui_input_number(user, "Minutes a boss gets before the next one comes anyway. The old one stays. 0 waits for it to go down, however long that takes.", "Boss Rush", rush.time_limit / (1 MINUTES), max_value = 120, min_value = 0)
			if(isnull(minutes))
				return
			rush.time_limit = minutes MINUTES
			message_admins("[key_name_admin(user)] set the Boss Rush time limit to [minutes] minutes. It counts from the next boss.")
		if("Station announcements on or off")
			rush.station_announcement = !rush.station_announcement
			message_admins("[key_name_admin(user)] turned Boss Rush station announcements [rush.station_announcement ? "on" : "off"].")
		if("Stop", "Stop and delete the current boss")
			rush.stop(delete_boss = (choice == "Stop and delete the current boss"))
			log_admin("[key_name(user)] stopped Boss Rush.")
			message_admins("[key_name_admin(user)] stopped Boss Rush.")
			rush.post_summary()

#undef BOSS_RUSH_PLACE_HALLWAYS
#undef BOSS_RUSH_PLACE_USUAL
#undef BOSS_RUSH_PLACE_HERE
#undef BOSS_RUSH_NAMED_VICTIMS
#undef BOSS_RUSH_RISE_CHECK
#undef BOSS_RUSH_RISE_WAIT
