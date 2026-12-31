/**
 * Combat telemetry: measures how people fight, so the AMAS skill range can be set from real play.
 *
 * Configured by MAVERICK_AMAS_COMBAT_TELEMETRY. Toggle in AMAS Telemetry.
 * It follows every player in a body and every AMAS unit, and writes amas_combat.log in the round's log folder:
 * - Reaction time: from a target coming into view (within AMAS_WITNESS_RANGE, the same range AMAS uses) to the first
 *   attack on it. A wait longer than AMAS_TELEMETRY_MAX_REACTION is a choice, not a reaction, and is left out.
 * - Hit rate: shots fired against shots that hit a living target. Pellets and burst projectiles past the first that
 *   hit on the same shot are counted on their own, so a shotgun never shows over 100%.
 * - Pace: time between attacks on the same target.
 * - Time to down: from the first attack to the target falling, going down or dying.
 * - Damage taken, split into what landed before the fighter went down and what landed on them while down.
 * - Reaction time leaves out the time spent walking up to someone for a melee attack. That walk is logged as closing time.
 * AMAS units are logged with their skill level, so their numbers sit next to the humans' in the same log.
 */
/datum/amas_globals/var/datum/amas_telemetry/telemetry

/// Starts combat telemetry if it is not running
/proc/amas_telemetry_start()
	if(!GLOB.amas.telemetry)
		GLOB.amas.telemetry = new
	return GLOB.amas.telemetry

/// Stops combat telemetry, writing a last summary first
/proc/amas_telemetry_stop()
	if(!GLOB.amas.telemetry)
		return
	GLOB.amas.telemetry.write_summary()
	QDEL_NULL(GLOB.amas.telemetry)

/datum/controller/subsystem/amas/Initialize()
	if(CONFIG_GET(flag/maverick_amas_combat_telemetry))
		amas_telemetry_start()
	return ..()

/datum/amas_telemetry
	/// Everyone we follow, keyed by REF() of their mob
	var/list/fighters = list()
	/// The log we write to
	var/log_path
	/// When the next summary goes in the log
	var/next_summary_at = 0

/datum/amas_telemetry/New()
	log_path = "[GLOB.log_directory]/amas_combat.log"
	next_summary_at = world.time + AMAS_TELEMETRY_SUMMARY_TIME
	write("Combat telemetry started.")
	START_PROCESSING(SSfastprocess, src)

/datum/amas_telemetry/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	for(var/key in fighters)
		qdel(fighters[key])
	fighters.Cut()
	return ..()

/datum/amas_telemetry/proc/write(text)
	WRITE_LOG(log_path, "[round_timestamp()] [text]")

/datum/amas_telemetry/process(seconds_per_tick)
	var/list/followed = list()
	for(var/mob/living/person in GLOB.player_list)
		if(person.client && person.stat != DEAD)
			followed += person
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.body && brain.body.stat != DEAD)
			followed |= brain.body
	for(var/mob/living/fighter as anything in followed)
		var/datum/amas_fighter_stats/stats = stats_for(fighter)
		stats.look(fighter)
	if(world.time >= next_summary_at)
		next_summary_at = world.time + AMAS_TELEMETRY_SUMMARY_TIME
		write_summary()

/// The stats we keep on someone, made on first sight
/datum/amas_telemetry/proc/stats_for(mob/living/fighter)
	var/key = REF(fighter)
	var/datum/amas_fighter_stats/stats = fighters[key]
	if(isnull(stats))
		stats = new(src, fighter)
		fighters[key] = stats
	return stats

/datum/amas_telemetry/proc/write_summary()
	write("Summary:")
	var/skipped = 0
	for(var/key in fighters)
		var/datum/amas_fighter_stats/stats = fighters[key]
		if(!stats.shots && !stats.swings)
			continue
		// Only fighters whose numbers moved since the last summary get a line
		var/line = stats.summary()
		if(line == stats.last_summary)
			skipped++
			continue
		stats.last_summary = line
		write("  [line]")
	if(skipped)
		write("  ([skipped] more with no change since the last summary)")

/datum/amas_telemetry/proc/summary_lines()
	var/list/lines = list()
	for(var/key in fighters)
		var/datum/amas_fighter_stats/stats = fighters[key]
		if(stats.shots || stats.swings)
			lines += stats.summary()
	return lines

/// One person's or unit's combat numbers
/datum/amas_fighter_stats
	var/datum/amas_telemetry/owner
	var/datum/weakref/fighter_ref
	/// Name and key as they were when we started following them
	var/label
	/// Targets in view, by REF(), with when they came into view
	var/list/first_seen = list()
	/// Targets in view, by REF(), with when we last saw them
	var/list/last_seen = list()
	/// Targets we are fighting, by REF(), as list(start, last attack, weakref, downed)
	var/list/engagements = list()
	var/shots = 0
	/// Shots that hit a living target
	var/hits = 0
	/// Extra pellets or burst projectiles that hit on a shot that already hit
	var/extra_hits = 0
	/// Shots fired so far, used to number each shot so a second pellet from the same one is not a second hit
	var/shot_serial = 0
	/// The guns we fired, by REF(), with the number of the newest shot from each
	var/list/gun_shot = list()
	/// The shot each gun last scored a hit with, by REF() of the gun
	var/list/gun_hit_shot = list()
	/// The line we wrote at the last summary, so an unchanged fighter is not written again
	var/last_summary
	/// Targets in reach for a melee attack, by REF(), with when they first came within reach
	var/list/first_in_reach = list()
	var/swings = 0
	var/engaged_count = 0
	var/damage_taken = 0
	var/stamina_taken = 0
	/// Damage that landed on us while we were already down
	var/damage_while_down = 0
	var/list/closings = list()
	var/list/reactions = list()
	var/list/gaps = list()
	var/list/downs = list()

/datum/amas_fighter_stats/New(datum/amas_telemetry/new_owner, mob/living/fighter)
	owner = new_owner
	fighter_ref = WEAKREF(fighter)
	var/datum/amas_brain/brain = SSamas.brain_of(fighter)
	var/datum/amas_brain/pve/npc = GLOB.amas_pve_brains[fighter]
	if(brain)
		label = "[fighter.real_name] (AMAS, skill [round(brain.combat_skill * 100)]%, aim [round(brain.aim_skill * 100)]%)"
	else if(npc)
		label = "[fighter.real_name] (NPC antagonist, skill [round(npc.combat_skill * 100)]%, aim [round(npc.aim_skill * 100)]%)"
	else
		label = "[fighter.real_name] ([fighter.ckey || "no key"])"
	RegisterSignal(fighter, COMSIG_MOB_FIRED_GUN, PROC_REF(on_fired_gun))
	RegisterSignal(fighter, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_item_attack))
	RegisterSignal(fighter, COMSIG_LIVING_UNARMED_ATTACK, PROC_REF(on_unarmed_attack))
	RegisterSignal(fighter, COMSIG_MOB_APPLY_DAMAGE, PROC_REF(on_damage))

/datum/amas_fighter_stats/Destroy()
	var/mob/living/fighter = fighter_ref?.resolve()
	if(fighter)
		UnregisterSignal(fighter, list(COMSIG_MOB_FIRED_GUN, COMSIG_MOB_ITEM_ATTACK, COMSIG_LIVING_UNARMED_ATTACK, COMSIG_MOB_APPLY_DAMAGE))
	owner = null
	return ..()

/// Notes who we can see, and who we have put down
/datum/amas_fighter_stats/proc/look(mob/living/fighter)
	for(var/mob/living/other in view(AMAS_WITNESS_RANGE, fighter))
		if(other == fighter || other.stat == DEAD)
			continue
		var/key = REF(other)
		if(isnull(last_seen[key]) || world.time - last_seen[key] > AMAS_SKILL_FORGET_TIME)
			first_seen[key] = world.time
			first_in_reach -= key
		last_seen[key] = world.time
		if(isnull(first_in_reach[key]) && get_dist(fighter, other) <= 1)
			first_in_reach[key] = world.time
	for(var/key in last_seen)
		if(world.time - last_seen[key] > AMAS_SKILL_FORGET_TIME)
			last_seen -= key
			first_seen -= key
			first_in_reach -= key
	for(var/key in engagements)
		var/list/engagement = engagements[key]
		var/datum/weakref/target_ref = engagement[3]
		var/mob/living/target = target_ref.resolve()
		if(!engagement[4] && target && (target.stat >= SOFT_CRIT || amas_is_subdued(target)))
			engagement[4] = TRUE
			var/took = world.time - engagement[1]
			downs += took
			owner.write("[label] put down [target.real_name] [took / 10]s after the first attack.")
		if(isnull(target) || world.time - engagement[2] > AMAS_SKILL_FORGET_TIME)
			engagements -= key

/**
 * Counts an attack on someone: the first one in a while is a new engagement, with a reaction time.
 * For a melee attack, the walk up to the target is closing time and is taken out of the reaction.
 */
/datum/amas_fighter_stats/proc/note_attack(mob/living/target, melee = FALSE)
	if(!istype(target))
		return
	var/mob/living/fighter = fighter_ref.resolve()
	if(isnull(fighter) || target == fighter)
		return
	var/key = REF(target)
	var/list/engagement = engagements[key]
	if(engagement && world.time - engagement[2] <= AMAS_SKILL_FORGET_TIME)
		var/gap = world.time - engagement[2]
		if(gap > 0)
			gaps += gap
		engagement[2] = world.time
		return
	engaged_count++
	engagements[key] = list(world.time, world.time, WEAKREF(target), FALSE)
	if(!first_seen[key])
		owner.write("[label] went for [target.real_name] without having them in view.")
		return
	var/since_seen = world.time - first_seen[key]
	var/closing = 0
	if(melee && first_in_reach[key])
		closing = max(first_in_reach[key] - first_seen[key], 0)
	var/reaction = since_seen - closing
	var/closing_note = closing ? ", [closing / 10]s of it closing in" : ""
	if(closing)
		closings += closing
	if(reaction <= AMAS_TELEMETRY_MAX_REACTION)
		reactions += reaction
		owner.write("[label] went for [target.real_name] [since_seen / 10]s after seeing them[closing_note]. Reaction [reaction / 10]s.")
	else
		owner.write("[label] went for [target.real_name] [since_seen / 10]s after seeing them[closing_note]. Too slow to count as a reaction.")

/**
 * The living target of a click on a person or the tile they stand on. A shot at an empty tile next to someone still
 * counts against them, and an AMAS unit's shot counts against whoever it is fighting.
 */
/datum/amas_fighter_stats/proc/living_at(atom/clicked)
	if(isliving(clicked))
		return clicked
	var/mob/living/fighter = fighter_ref.resolve()
	var/turf/spot = get_turf(clicked)
	if(isnull(spot))
		return null
	for(var/mob/living/other in spot)
		if(other != fighter && other.stat != DEAD)
			return other
	var/datum/amas_brain/brain = fighter && SSamas.brain_of(fighter)
	var/mob/living/fought = brain?.current_task?.target
	if(istype(fought) && fought != fighter && get_dist(fought, spot) <= 2)
		return fought
	for(var/mob/living/other in orange(1, spot))
		if(other != fighter && other.stat != DEAD)
			return other
	return null

/datum/amas_fighter_stats/proc/on_fired_gun(mob/living/source, obj/item/gun/gun, atom/target)
	SIGNAL_HANDLER
	shots++
	shot_serial++
	gun_shot[REF(gun)] = shot_serial
	RegisterSignal(gun, COMSIG_PROJECTILE_ON_HIT, PROC_REF(on_projectile_hit), override = TRUE)
	note_attack(living_at(target))

/datum/amas_fighter_stats/proc/on_projectile_hit(obj/item/gun/source, atom/movable/firer, atom/target)
	SIGNAL_HANDLER
	if(firer != fighter_ref.resolve() || !isliving(target) || target == firer)
		return
	// Pellets from one shell, or the rest of a burst, hit on the same shot: one hit, the rest counted apart
	var/gun_key = REF(source)
	var/shot = gun_shot[gun_key]
	if(shot && gun_hit_shot[gun_key] == shot)
		extra_hits++
		return
	gun_hit_shot[gun_key] = shot
	hits++

/datum/amas_fighter_stats/proc/on_item_attack(mob/living/source, mob/living/target)
	SIGNAL_HANDLER
	swings++
	note_attack(target, melee = TRUE)

/datum/amas_fighter_stats/proc/on_unarmed_attack(mob/living/source, atom/target, proximity)
	SIGNAL_HANDLER
	if(!proximity || !source.combat_mode || !isliving(target))
		return
	swings++
	note_attack(target, melee = TRUE)

/datum/amas_fighter_stats/proc/on_damage(mob/living/source, damage, damagetype)
	SIGNAL_HANDLER
	if(damage <= 0)
		return
	if(damagetype == STAMINA)
		stamina_taken += damage
	else if(source.stat >= SOFT_CRIT || source.health <= 0)
		damage_while_down += damage
	else
		damage_taken += damage

/// One line with everything we know about this fighter
/datum/amas_fighter_stats/proc/summary()
	var/list/parts = list(label)
	parts += "[shots] shots, [hits] hit[shots ? " ([round(min(hits, shots) / shots * 100)]%)" : ""][extra_hits ? ", plus [extra_hits] extra pellets or burst rounds" : ""]"
	parts += "[swings] melee"
	parts += "[engaged_count] fights"
	if(length(reactions))
		parts += "reaction median [amas_percentile(reactions, 50) / 10]s, fastest tenth [amas_percentile(reactions, 10) / 10]s"
	if(length(gaps))
		parts += "pace median [amas_percentile(gaps, 50) / 10]s, fastest tenth [amas_percentile(gaps, 10) / 10]s"
	if(length(closings))
		parts += "closing in median [amas_percentile(closings, 50) / 10]s"
	if(length(downs))
		parts += "time to down median [amas_percentile(downs, 50) / 10]s"
	parts += "took [round(damage_taken)] damage before going down[damage_while_down ? " and [round(damage_while_down)] more while down" : ""], and [round(stamina_taken)] stamina"
	return jointext(parts, "; ")

/// The value at this percent through a list of numbers, lowest first
/proc/amas_percentile(list/values, percent)
	var/list/sorted = sortTim(values.Copy(), GLOBAL_PROC_REF(cmp_numeric_asc))
	var/index = clamp(round(percent / 100 * (length(sorted) - 1)) + 1, 1, length(sorted))
	return sorted[index]

ADMIN_VERB(amas_telemetry, R_ADMIN, "AMAS Telemetry", "Control combat and interaction logs for this round or review combat statistics.", ADMIN_CATEGORY_DEBUG)
	var/combat = GLOB.amas.telemetry ? "Stop combat logging" : "Start combat logging"
	var/interactions = SSamas.interaction_log_path ? "Stop interaction logging" : "Start interaction logging"
	var/list/options = list(combat, interactions)
	if(GLOB.amas.telemetry)
		options += "Show combat statistics"
	var/picked = tgui_input_list(user, "This round only. Logs are saved in amas_combat.log and amas_interactions.log.", "AMAS Telemetry", options)
	if(!picked || !check_rights_for(user, R_ADMIN))
		return
	switch(picked)
		if("Start combat logging")
			amas_telemetry_start()
		if("Stop combat logging")
			amas_telemetry_stop()
		if("Start interaction logging")
			SSamas.start_interaction_log()
		if("Stop interaction logging")
			SSamas.stop_interaction_log()
		if("Show combat statistics")
			var/list/lines = GLOB.amas.telemetry?.summary_lines()
			to_chat(user, boxed_message("<b>AMAS combat telemetry</b><br>[length(lines) ? jointext(lines, "<br>") : "Nobody has fought yet."]"))
			return
		else
			return
	log_admin("[key_name(user)] selected [picked] in AMAS Telemetry.")
	message_admins("[key_name_admin(user)] selected [picked] in AMAS Telemetry.")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Telemetry")
