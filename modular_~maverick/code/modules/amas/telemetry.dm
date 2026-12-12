/**
 * Combat telemetry: measures how people fight, so the AMAS skill range can be set from real play.
 *
 * Off by default. Turn it on with MAVERICK_AMAS_COMBAT_TELEMETRY or the "AMAS Combat Telemetry" admin verb.
 * It follows every player in a body and every AMAS unit, and writes amas_combat.log in the round's log folder:
 * - Reaction time: from a target coming into view (within AMAS_WITNESS_RANGE, the same range AMAS uses) to the first
 *   attack on it. A wait longer than AMAS_TELEMETRY_MAX_REACTION is a choice, not a reaction, and is left out.
 * - Hit rate: shots fired against shots that hit a living target. Shotgun pellets each count as a hit.
 * - Pace: time between attacks on the same target.
 * - Time to down: from the first attack to the target falling, going down or dying.
 * - Damage taken.
 * AMAS units are logged with their skill level, so their numbers sit next to the humans' in the same log.
 */
GLOBAL_DATUM(amas_telemetry, /datum/amas_telemetry)

/// Starts combat telemetry if it is not running
/proc/amas_telemetry_start()
	if(!GLOB.amas_telemetry)
		GLOB.amas_telemetry = new
	return GLOB.amas_telemetry

/// Stops combat telemetry, writing a last summary first
/proc/amas_telemetry_stop()
	if(!GLOB.amas_telemetry)
		return
	GLOB.amas_telemetry.write_summary()
	QDEL_NULL(GLOB.amas_telemetry)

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
	for(var/key in fighters)
		var/datum/amas_fighter_stats/stats = fighters[key]
		if(stats.shots || stats.swings)
			write("  [stats.summary()]")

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
	var/hits = 0
	var/swings = 0
	var/engaged_count = 0
	var/damage_taken = 0
	var/stamina_taken = 0
	var/list/reactions = list()
	var/list/gaps = list()
	var/list/downs = list()

/datum/amas_fighter_stats/New(datum/amas_telemetry/new_owner, mob/living/fighter)
	owner = new_owner
	fighter_ref = WEAKREF(fighter)
	var/datum/amas_brain/brain = SSamas.brain_of(fighter)
	label = brain ? "[fighter.real_name] (AMAS, skill [round(brain.combat_skill * 100)]%)" : "[fighter.real_name] ([fighter.ckey || "no key"])"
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
		last_seen[key] = world.time
	for(var/key in last_seen)
		if(world.time - last_seen[key] > AMAS_SKILL_FORGET_TIME)
			last_seen -= key
			first_seen -= key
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

/// Counts an attack on someone: the first one in a while is a new engagement, with a reaction time
/datum/amas_fighter_stats/proc/note_attack(mob/living/target)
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
	var/reaction = first_seen[key] ? world.time - first_seen[key] : null
	if(!isnull(reaction) && reaction <= AMAS_TELEMETRY_MAX_REACTION)
		reactions += reaction
		owner.write("[label] went for [target.real_name] [reaction / 10]s after seeing them.")
	else
		owner.write("[label] went for [target.real_name][isnull(reaction) ? " without having them in view" : " long after seeing them"].")

/// The living target of a click on a person or the tile they stand on
/datum/amas_fighter_stats/proc/living_at(atom/clicked)
	if(isliving(clicked))
		return clicked
	var/mob/living/fighter = fighter_ref.resolve()
	for(var/mob/living/other in get_turf(clicked))
		if(other != fighter && other.stat != DEAD)
			return other
	return null

/datum/amas_fighter_stats/proc/on_fired_gun(mob/living/source, obj/item/gun/gun, atom/target)
	SIGNAL_HANDLER
	shots++
	RegisterSignal(gun, COMSIG_PROJECTILE_ON_HIT, PROC_REF(on_projectile_hit), override = TRUE)
	note_attack(living_at(target))

/datum/amas_fighter_stats/proc/on_projectile_hit(obj/item/gun/source, atom/movable/firer, atom/target)
	SIGNAL_HANDLER
	if(firer == fighter_ref.resolve() && isliving(target) && target != firer)
		hits++

/datum/amas_fighter_stats/proc/on_item_attack(mob/living/source, mob/living/target)
	SIGNAL_HANDLER
	swings++
	note_attack(target)

/datum/amas_fighter_stats/proc/on_unarmed_attack(mob/living/source, atom/target, proximity)
	SIGNAL_HANDLER
	if(!proximity || !source.combat_mode || !isliving(target))
		return
	swings++
	note_attack(target)

/datum/amas_fighter_stats/proc/on_damage(mob/living/source, damage, damagetype)
	SIGNAL_HANDLER
	if(damage <= 0)
		return
	if(damagetype == STAMINA)
		stamina_taken += damage
	else
		damage_taken += damage

/// One line with everything we know about this fighter
/datum/amas_fighter_stats/proc/summary()
	var/list/parts = list(label)
	parts += "[shots] shots, [hits] hits[shots ? " ([round(min(hits, shots) / shots * 100)]%)" : ""]"
	parts += "[swings] melee"
	parts += "[engaged_count] fights"
	if(length(reactions))
		parts += "reaction median [amas_percentile(reactions, 50) / 10]s, fastest tenth [amas_percentile(reactions, 10) / 10]s"
	if(length(gaps))
		parts += "pace median [amas_percentile(gaps, 50) / 10]s, fastest tenth [amas_percentile(gaps, 10) / 10]s"
	if(length(downs))
		parts += "time to down median [amas_percentile(downs, 50) / 10]s"
	parts += "took [round(damage_taken)] damage and [round(stamina_taken)] stamina"
	return jointext(parts, "; ")

/// The value at this percent through a list of numbers, lowest first
/proc/amas_percentile(list/values, percent)
	var/list/sorted = sortTim(values.Copy(), GLOBAL_PROC_REF(cmp_numeric_asc))
	var/index = clamp(round(percent / 100 * (length(sorted) - 1)) + 1, 1, length(sorted))
	return sorted[index]

ADMIN_VERB(amas_combat_telemetry, R_ADMIN, "AMAS Combat Telemetry", "Record how players and AMAS units fight, to tune the AMAS skill range. Shows the numbers so far, or switches it on and off.", ADMIN_CATEGORY_DEBUG)
	var/list/choices = list(GLOB.amas_telemetry ? "Show the numbers so far" : null, GLOB.amas_telemetry ? "Switch it off" : "Switch it on")
	list_clear_nulls(choices)
	var/picked = tgui_input_list(user, "Combat telemetry is [GLOB.amas_telemetry ? "on" : "off"]. It writes amas_combat.log in the round's log folder.", "AMAS Combat Telemetry", choices)
	switch(picked)
		if("Switch it on")
			amas_telemetry_start()
		if("Switch it off")
			amas_telemetry_stop()
		if("Show the numbers so far")
			var/list/lines = GLOB.amas_telemetry?.summary_lines()
			to_chat(user, boxed_message("<b>AMAS combat telemetry</b><br>[length(lines) ? jointext(lines, "<br>") : "Nobody has fought yet."]"))
			return
		else
			return
	log_admin("[key_name(user)] switched AMAS combat telemetry [GLOB.amas_telemetry ? "on" : "off"].")
	message_admins("[key_name_admin(user)] switched AMAS combat telemetry [GLOB.amas_telemetry ? "on" : "off"].")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Combat Telemetry")
