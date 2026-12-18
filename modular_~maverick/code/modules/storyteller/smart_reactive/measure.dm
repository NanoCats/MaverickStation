/**
 * Smart Reactive's eyes. One reading looks at the station once and writes down the three things the director steers by:
 *
 * - Appetite: how much fighting the players want, from their "How much do you like fighting?" answers.
 * - Readiness: how well the crew could handle trouble right now. Armed, armored, security and medical on shift,
 *   AMAS units included. Player bodies are weighted by their combat record.
 * - Chaos: how much is going wrong right now. Recent deaths, people down or hurt, live antagonists, hostile creatures,
 *   fires, breaches and the alert level.
 *
 * Every number that goes into the target is kept on the reading, so the admin panel can show why it came out as it did.
 */
/datum/smart_reactive_reading
	/// world.time this was taken
	var/taken_at = 0
	/// Living crew on the station level, players and AMAS units
	var/headcount = 0
	/// Of those, how many a player controls
	var/player_count = 0
	/// AMAS units among the headcount
	var/amas_count = 0
	/// Of those, how many are automatons
	var/automaton_count = 0
	/// Of those, how many are cyborgs
	var/cyborg_count = 0
	/// Answer -> how many players gave it
	var/list/pref_counts = list()
	/// Mean appetite of the players. 1 when nobody is playing.
	var/appetite = 1
	/// Whether at least one player wants fights
	var/fighter_present = FALSE

	// Readiness inputs
	var/armed = 0
	var/armored = 0
	var/security = 0
	var/medical = 0
	/// 0 to 1
	var/readiness_score = 0
	/// What the target is multiplied by, 0.6 to 1.4
	var/readiness = 1

	// Chaos inputs
	var/recent_deaths = 0
	var/downed = 0
	var/hurt = 0
	var/antags = 0
	var/hostiles = 0
	var/burning_tiles = 0
	var/breaches = 0
	var/alert_level = SEC_LEVEL_GREEN
	/// Chaos from events we bought that has not shown up in the other numbers yet
	var/residual = 0
	/// Source -> points, for the panel
	var/list/chaos_parts = list()
	var/chaos = 0

/// Whether a mob counts as station crew for the director
/proc/smart_reactive_is_crew(mob/living/body)
	if(QDELETED(body) || body.stat == DEAD)
		return FALSE
	var/turf/here = get_turf(body)
	if(!here || !is_station_level(here.z))
		return FALSE
	var/datum/job/role = body.mind?.assigned_role
	// Someone with no job, like an admin who spawned themselves in, is still a person on the station
	if(isnull(role) || istype(role, /datum/job/unassigned))
		return ishuman(body) || issilicon(body)
	return !!(role.job_flags & JOB_CREW_MEMBER)

/// Observers the ghost poll would actually ask about a role.
/// Mirrors the silent filters in SSpolling.poll_candidates and is_eligible, so a ghost
/// who never ticked the role, or has ghost roles turned off, does not count.
/proc/smart_reactive_ghost_count(role)
	. = 0
	if(!(GLOB.ghost_role_flags & GHOSTROLE_STATION_SENTIENCE))
		return
	for(var/mob/dead/observer/ghost in GLOB.player_list)
		if(smart_reactive_would_poll(ghost, role))
			.++

/// TRUE if the ghost poll would offer this observer the role
/proc/smart_reactive_would_poll(mob/dead/observer/ghost, role)
	var/client/player = ghost.client
	if(isnull(player) || isnull(ghost.key))
		return FALSE
	var/datum/preferences/prefs = player.prefs
	if(!prefs.read_preference(/datum/preference/toggle/ghost_roles))
		return FALSE
	if(player.holder && !prefs.read_preference(/datum/preference/toggle/ghost_roles_as_admin))
		return FALSE
	if(is_banned_from(ghost.ckey, BAN_ANTAGONIST) || is_banned_from(ghost.ckey, BAN_GHOST_TAKEOVER))
		return FALSE
	// Only roles with an Antagonists tab checkbox are gated by it
	if(role && (role in get_all_antag_flags()))
		if(!(role in prefs.be_special))
			return FALSE
		if(player.get_days_to_play_antag(role) > 0)
			return FALSE
		if(is_banned_from(ghost.ckey, list(ROLE_SYNDICATE, role)))
			return FALSE
	return TRUE

/// Takes a fresh look at the station
/datum/smart_reactive_reading/proc/take(datum/storyteller/smart_reactive/director)
	taken_at = world.time
	var/list/amas_bodies = list()
	if(SSamas.initialized)
		for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
			if(!QDELETED(brain.body))
				amas_bodies[brain.body] = brain
	read_crew(amas_bodies)
	read_chaos(amas_bodies, director)

/// Headcount, appetite and readiness
/datum/smart_reactive_reading/proc/read_crew(list/amas_bodies)
	var/list/appetites = COMBAT_PREF_APPETITES
	for(var/answer in appetites)
		pref_counts[answer] = 0
	var/appetite_total = 0
	var/combat_weight = 0
	var/list/counted = list()
	var/datum/combat_record/record = get_combat_record()

	for(var/mob/living/body as anything in GLOB.alive_player_list)
		if(!isliving(body) || !body.client || !smart_reactive_is_crew(body))
			continue
		counted[body] = TRUE
		headcount++
		player_count++
		var/answer = body.client.combat_appetite_answer()
		pref_counts[answer]++
		appetite_total += appetites[answer]
		if(appetites[answer] > 1)
			fighter_present = TRUE
		var/proficiency = record.proficiency(body.ckey)
		combat_weight += proficiency
		read_gear(body, proficiency)
		count_department(body.mind?.assigned_role)

	for(var/mob/living/body as anything in amas_bodies)
		if(counted[body] || body.client || QDELETED(body) || body.stat == DEAD)
			continue
		var/turf/here = get_turf(body)
		if(!here || !is_station_level(here.z))
			continue
		var/datum/amas_brain/brain = amas_bodies[body]
		headcount++
		amas_count++
		if(iscyborg(body))
			cyborg_count++
		else
			automaton_count++
		combat_weight += 1
		read_gear(body, 1)
		count_department(brain.job)

	appetite = player_count ? appetite_total / player_count : 1
	if(!headcount)
		readiness_score = 0
		readiness = 0.6
		return
	var/armed_share = min(armed / combat_weight, 1)
	var/armored_share = min(armored / combat_weight, 1)
	// One security body per eight crew and one medic per ten is a fully covered station
	var/security_share = min(security / max(headcount / 8, 1), 1)
	var/medical_share = min(medical / max(headcount / 10, 1), 1)
	readiness_score = 0.35 * armed_share + 0.2 * armored_share + 0.25 * security_share + 0.2 * medical_share
	readiness = 0.6 + 0.8 * readiness_score

/datum/smart_reactive_reading/proc/count_department(datum/job/role)
	if(isnull(role))
		return
	if(role.departments_bitflags & DEPARTMENT_BITFLAG_SECURITY)
		security++
	if(role.departments_bitflags & DEPARTMENT_BITFLAG_MEDICAL)
		medical++

/// Adds this body's weapons and armor, scaled by how well they fight
/datum/smart_reactive_reading/proc/read_gear(mob/living/body, weight)
	if(iscyborg(body))
		var/mob/living/silicon/robot/borg = body
		if(istype(borg.model, /obj/item/robot_model/security))
			armed += weight
			armored += weight
		return
	var/list/gear = body.get_equipped_items(INCLUDE_POCKETS | INCLUDE_HELD)
	var/is_armed = FALSE
	var/is_armored = FALSE
	for(var/obj/item/thing as anything in gear)
		if(!is_armed && smart_reactive_is_weapon(thing))
			is_armed = TRUE
		if(!is_armored && (thing.slot_flags & (ITEM_SLOT_OCLOTHING | ITEM_SLOT_HEAD)) && thing.loc == body && smart_reactive_is_armor(thing, body))
			is_armored = TRUE
		// One level into bags and belts, where most guns live
		if(!is_armed && thing.atom_storage)
			for(var/obj/item/inside in thing.contents)
				if(smart_reactive_is_weapon(inside))
					is_armed = TRUE
					break
		if(is_armed && is_armored)
			break
	if(is_armed)
		armed += weight
	if(is_armored)
		armored += weight

/proc/smart_reactive_is_weapon(obj/item/thing)
	if(istype(thing, /obj/item/gun))
		return TRUE
	return thing.force >= SMART_REACTIVE_ARMED_FORCE

/proc/smart_reactive_is_armor(obj/item/thing, mob/living/body)
	if(!ishuman(body))
		return FALSE
	var/mob/living/carbon/human/person = body
	if(thing != person.wear_suit && thing != person.head)
		return FALSE
	return thing.get_armor_rating(MELEE) >= SMART_REACTIVE_ARMORED_RATING || thing.get_armor_rating(BULLET) >= SMART_REACTIVE_ARMORED_RATING

/// Everything going wrong on the station right now
/datum/smart_reactive_reading/proc/read_chaos(list/amas_bodies, datum/storyteller/smart_reactive/director)
	// Crew: dead recently, down, badly hurt. People, automatons and cyborgs alike, player or AMAS.
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		read_casualty(person, amas_bodies)
	for(var/mob/living/silicon/robot/borg in GLOB.silicon_mobs)
		read_casualty(borg, amas_bodies)

	// Antagonists still alive
	for(var/mob/living/antag as anything in GLOB.current_living_antags)
		if(!QDELETED(antag) && antag.stat != DEAD)
			antags++

	// Hostile creatures loose on the station
	for(var/mob/living/creature as anything in GLOB.mob_living_list)
		if(smart_reactive_is_hostile(creature, amas_bodies))
			hostiles++

	// Fire
	for(var/obj/effect/hotspot/flame as anything in SSair.hotspots)
		if(flame.z && is_station_level(flame.z))
			burning_tiles++

	// Breaches: rooms whose air alarm reads dangerous pressure
	for(var/obj/machinery/airalarm/alarm as anything in GLOB.air_alarms)
		if(alarm.danger_level >= AIR_ALARM_ALERT_HAZARD && is_station_level(alarm.z))
			breaches++

	alert_level = SSsecurity_level.get_current_level_as_number()
	residual = director ? director.current_residual() : 0

	chaos_parts = list(
		"Recent deaths" = recent_deaths * SMART_REACTIVE_CHAOS_DEATH,
		"People down" = downed * SMART_REACTIVE_CHAOS_CRIT,
		"People badly hurt" = hurt * SMART_REACTIVE_CHAOS_HURT,
		"Live antagonists" = antags * SMART_REACTIVE_CHAOS_ANTAG,
		"Hostile creatures" = min(hostiles * SMART_REACTIVE_CHAOS_HOSTILE, SMART_REACTIVE_CHAOS_HOSTILE_MAX),
		"Fires" = min(burning_tiles / SMART_REACTIVE_FIRE_TILES_PER_POINT, SMART_REACTIVE_CHAOS_FIRE_MAX),
		"Breaches and bad air" = min(breaches * SMART_REACTIVE_CHAOS_BREACH, SMART_REACTIVE_CHAOS_BREACH_MAX),
		"Alert level" = smart_reactive_alert_chaos(alert_level),
		"Recent events settling in" = residual,
	)
	chaos = 0
	for(var/part in chaos_parts)
		chaos_parts[part] = round(chaos_parts[part], 0.1)
		chaos += chaos_parts[part]

/// Counts one crew member who died recently, is down or is badly hurt
/datum/smart_reactive_reading/proc/read_casualty(mob/living/body, list/amas_bodies)
	if(QDELETED(body))
		return
	var/turf/here = get_turf(body)
	if(!here || !is_station_level(here.z))
		return
	if(!body.client && !amas_bodies[body] && !body.mind)
		return
	if(body.stat == DEAD)
		if(body.timeofdeath && world.time - body.timeofdeath < SMART_REACTIVE_DEATH_MEMORY)
			recent_deaths++
		return
	if(body.stat >= SOFT_CRIT)
		downed++
	else if(body.health < body.maxHealth * 0.5)
		hurt++

/// Blue is the baseline. Amber means a real problem, red means full mobilization.
/proc/smart_reactive_alert_chaos(level)
	switch(level)
		if(SEC_LEVEL_AMBER)
			return 2
		if(SEC_LEVEL_RED)
			return 4
		if(SEC_LEVEL_DELTA)
			return 8
		if(SEC_LEVEL_EPSILON, SEC_LEVEL_GAMMA)
			return 6
	return 0

/// A creature that is a danger to the crew: not crew, not an AMAS unit, not a pet, and able to hurt someone
/proc/smart_reactive_is_hostile(mob/living/creature, list/amas_bodies)
	if(QDELETED(creature) || creature.stat == DEAD || creature.client)
		return FALSE
	if(ishuman(creature) || issilicon(creature) || amas_bodies[creature])
		return FALSE
	if(!isbasicmob(creature) && !isanimal(creature))
		return FALSE
	if(creature.has_faction(list(FACTION_NEUTRAL, FACTION_STATION)))
		return FALSE
	var/damage = 0
	if(isbasicmob(creature))
		var/mob/living/basic/basic = creature
		damage = basic.melee_damage_upper
	else
		var/mob/living/simple_animal/animal = creature
		damage = animal.melee_damage_upper
	if(damage < 5)
		return FALSE
	var/turf/here = get_turf(creature)
	return here && is_station_level(here.z) && istype(get_area(here), /area/station)

/datum/smart_reactive_reading/proc/target_for(intensity)
	var/target = SMART_REACTIVE_TARGET_PER_ROOT_HEAD * sqrt(max(headcount, 0)) * appetite * readiness * intensity
	if(fighter_present)
		target = max(target, SMART_REACTIVE_FIGHTER_FLOOR * intensity)
	return round(target, 0.1)

/// The lists and numbers the admin panel shows
/datum/smart_reactive_reading/proc/panel_data()
	var/list/prefs = list()
	for(var/answer in pref_counts)
		prefs += list(list("answer" = answer, "count" = pref_counts[answer]))
	var/list/parts = list()
	for(var/part in chaos_parts)
		parts += list(list("name" = part, "points" = chaos_parts[part]))
	return list(
		"headcount" = headcount,
		"players" = player_count,
		"amas" = amas_count,
		"automatons" = automaton_count,
		"cyborgs" = cyborg_count,
		"event_population" = SSgamemode.active_crew,
		"event_automatons" = SSgamemode.amas_automaton_crew,
		"event_cyborgs" = SSgamemode.amas_cyborg_crew,
		"prefs" = prefs,
		"appetite" = round(appetite, 0.01),
		"fighter_present" = fighter_present,
		"armed" = round(armed, 0.1),
		"armored" = round(armored, 0.1),
		"security" = security,
		"medical" = medical,
		"readiness_score" = round(readiness_score, 0.01),
		"readiness" = round(readiness, 0.01),
		"chaos_parts" = parts,
		"chaos" = round(chaos, 0.1),
		"taken_ago" = round((world.time - taken_at) / (1 SECONDS)),
	)
