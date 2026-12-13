/**
 * Friendly fire and grudges, for every AMAS body.
 *
 * Each body keeps a grievance score against each person who hits it. One light hit gets a "watch your fire",
 * and it counts for half when something hostile stood nearby that the shooter could have been aiming at.
 * A second hit soon after gets a firmer warning. Repeated hits, or one heavy hit, turn the body hostile:
 * it reports the assault, and a security unit fights back while anyone else gets out of the way.
 * Grievances fade over a few minutes of peace. Only an attack that became a crime spreads to other units,
 * through the security records. A grudge stays with the unit that holds it.
 */
/datum/amas_brain
	/// When anything last hit us
	var/last_hit_at = 0
	/// Grievance points per attacker, keyed by weakref, as they stood when last updated
	var/list/grievances = list()
	/// When each grievance was last updated, so it can fade
	var/list/grievance_updated = list()
	/// Attackers we are hostile to, keyed by weakref, with the world.time we calm down
	var/list/hostile_until = list()
	/// When we may warn someone again, so a burst of fire gets one warning
	var/next_warning_at = 0
	/// Whoever emagged us, while we serve them
	var/datum/weakref/emag_master_ref
	/// When that service ends and we shut down
	var/emag_until = 0

/// Every body hears about it when someone attacks it
/datum/amas_brain/proc/watch_attacks()
	body.AddElement(/datum/element/relay_attackers)
	RegisterSignal(body, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_body_attacked))
	RegisterSignal(body, COMSIG_LIVING_DEATH, PROC_REF(on_body_died))
	if(iscyborg(body))
		RegisterSignal(body, COMSIG_AMAS_UNIT_EMAGGED, PROC_REF(on_emagged))

/datum/amas_brain/proc/on_body_attacked(datum/source, atom/attacker, attack_flags)
	SIGNAL_HANDLER
	last_hit_at = world.time
	if(!isliving(attacker) || attacker == body)
		return
	INVOKE_ASYNC(src, PROC_REF(handle_attack), attacker, attack_flags)

/// Works out what an attack on us means, outside the signal handler since it can speak and radio
/datum/amas_brain/proc/handle_attack(mob/living/offender, attack_flags)
	if(QDELETED(offender) || QDELETED(body))
		return
	if(amas_is_wildlife(offender) || SSamas.brain_of(offender))
		return
	if(emag_master_ref?.resolve() == offender)
		return
	SSamas.note_hit(offender, body)
	add_grievance(offender, attack_flags)

/// A body destroyed with someone hitting it lately is a crime, if anyone saw
/datum/amas_brain/proc/on_body_died(datum/source, gibbed)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(report_own_death))

/datum/amas_brain/proc/report_own_death()
	var/mob/living/killer = SSamas.last_attacker_of(body)
	if(isnull(killer) || SSamas.brain_of(killer))
		return
	var/security = istype(src, /datum/amas_brain/security)
	SSamas.crime_seen(killer, security ? "Destroying a security unit" : "Destroying an AMAS unit", security ? 4 : 3, body)

/// Grievance points against someone, after fading for the time since they last hit us
/datum/amas_brain/proc/grievance_against(mob/living/offender)
	var/datum/weakref/offender_ref = WEAKREF(offender)
	var/points = grievances[offender_ref]
	if(!points)
		return 0
	var/faded = (world.time - grievance_updated[offender_ref]) / AMAS_GRIEVANCE_DECAY
	return max(points - faded, 0)

/datum/amas_brain/proc/is_hostile_to(mob/living/person)
	return hostile_until[WEAKREF(person)] > world.time

/// Whether something hostile stood near us that a shooter could have been aiming at instead
/datum/amas_brain/proc/had_other_target(mob/living/offender)
	if(body.Adjacent(offender))
		return FALSE
	for(var/mob/living/other in view(5, body))
		if(other == body || other == offender || other.stat == DEAD)
			continue
		if(amas_is_wildlife(other) || SSamas.stars_on(other) >= 2 || is_hostile_to(other))
			return TRUE
	return FALSE

/datum/amas_brain/proc/add_grievance(mob/living/offender, attack_flags)
	var/points = (attack_flags & ATTACKER_SHOVING) ? 0.5 : 1
	if(amas_is_severe_hit(offender, attack_flags))
		points = AMAS_GRIEVANCE_HOSTILE
	else if(had_other_target(offender))
		points *= 0.5
	var/datum/weakref/offender_ref = WEAKREF(offender)
	var/total = grievance_against(offender) + points
	grievances[offender_ref] = total
	grievance_updated[offender_ref] = world.time
	if(is_hostile_to(offender))
		hostile_until[offender_ref] = world.time + AMAS_HOSTILE_TIME
		return
	// No "watch your fire" for a nuclear operative or a known criminal: they meant it
	var/datum/amas_threat/threat = amas_threat_on(offender)
	if(threat || SSamas.stars_on(offender) >= 2)
		turn_hostile(offender, threat)
		return
	if(total >= AMAS_GRIEVANCE_HOSTILE)
		turn_hostile(offender)
	else if(total >= AMAS_GRIEVANCE_FIRM)
		warn_attacker(offender, firm = TRUE)
	else
		warn_attacker(offender, firm = FALSE)

/datum/amas_brain/proc/warn_attacker(mob/living/offender, firm)
	if(world.time < next_warning_at || body.stat != STABLE)
		return
	next_warning_at = world.time + 4 SECONDS
	body.face_atom(offender)
	body.say(firm ? firm_warning_line(offender) : friendly_fire_line(offender), forced = "AMAS friendly fire")
	log_activity("[firm ? "Warned" : "Forgave"] [offender] for hitting [iscyborg(body) ? "this unit" : "me"].")

/// Enough is enough: report the attack and treat the attacker as hostile for a while
/datum/amas_brain/proc/turn_hostile(mob/living/offender, datum/amas_threat/threat)
	hostile_until[WEAKREF(offender)] = world.time + AMAS_HOSTILE_TIME
	if(body.stat == STABLE)
		body.say(threat ? threat_attack_line(threat) : hostile_line(offender), forced = "AMAS hostile")
	log_activity("Hostile to [offender] after repeated attacks.")
	log_game("AMAS: [body.real_name] turned hostile to [key_name(offender)] at [AREACOORD(body)].")
	report_attack_on_self(offender)
	if(threat && ishuman(offender))
		SSamas.threat_seen(offender, threat)
	end_task()

/// The attack on us is a crime. Anyone else who saw it reports it. If nobody did, we report it ourselves.
/datum/amas_brain/proc/report_attack_on_self(mob/living/offender)
	var/officer = istype(src, /datum/amas_brain/security)
	var/crime = officer ? "Assault on an officer" : "Assault"
	var/crime_stars = officer ? 3 : 2
	if(SSamas.crime_seen(offender, crime, crime_stars, body))
		return
	if(officer && !emag_master_ref)
		var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(offender)
		entry.add_charge(crime, crime_stars, body.real_name)
		entry.seen(offender)
		return
	if(can_work())
		start_witness_call(offender, crime, crime_stars)

/// The closest person in sight we are hostile to, or null
/datum/amas_brain/proc/closest_hostile()
	var/mob/living/closest
	for(var/datum/weakref/offender_ref as anything in hostile_until)
		if(hostile_until[offender_ref] <= world.time)
			hostile_until -= offender_ref
			continue
		var/mob/living/offender = offender_ref.resolve()
		if(isnull(offender) || offender.stat == DEAD || offender.z != body.z || !(offender in view(AMAS_WITNESS_RANGE, body)))
			continue
		if(isnull(closest) || get_dist(body, offender) < get_dist(body, closest))
			closest = offender
	return closest

/**
 * Called every tick before tasks. Drops work for anything that cannot wait: an emag, or someone hostile in sight.
 * Bodies that are not security get out of a hostile person's way.
 */
/datum/amas_brain/proc/check_danger()
	if(emag_master_ref)
		check_emag()
		return
	if(istype(current_task, /datum/amas_task/flee) || current_task?.ordered)
		return
	var/mob/living/threat = closest_hostile() || closest_dangerous_wildlife(5)
	if(isnull(threat) || get_dist(body, threat) > 5)
		return
	var/datum/amas_task/flee/flee = new(src)
	flee.threat_ref = WEAKREF(threat)
	if(!flee.pick_target())
		qdel(flee)
		return
	log_activity("Getting away from [threat].")
	give_task(flee)

/// Called when a crime this body saw went straight on the record. Security overrides this.
/datum/amas_brain/proc/on_crime_witnessed(mob/living/offender, crime)
	return

/// What a body says when it is hit once
/datum/amas_brain/proc/friendly_fire_line(mob/living/offender)
	if(iscyborg(body))
		return pick("Caution: friendly fire detected.", "Please watch your fire.", "Impact registered. Check your target.")
	if(department == DEPARTMENT_SCIENCE)
		return pick("Ow! Careful with that!", "Watch where you're pointing that thing!", "Was that really necessary?")
	return pick("Hey, watch it!", "Ow! Watch your fire!", "Careful!", "Easy there!")

/// What a body says when it is hit again soon after
/datum/amas_brain/proc/firm_warning_line(mob/living/offender)
	if(iscyborg(body))
		return pick("Repeated impacts logged. Cease immediately.", "Final warning. Cease hostile action.")
	if(department == DEPARTMENT_SCIENCE)
		return pick("Stop that! I mean it!", "One more time and I'm calling security!")
	return pick("I said knock it off!", "Do that again and you'll regret it.", "Last warning!")

/// What a body screams when an obvious threat, like a nuclear operative, opens fire on it
/datum/amas_brain/proc/threat_attack_line(datum/amas_threat/threat)
	var/place = uppertext(get_area_name(body, TRUE))
	if(iscyborg(body))
		return pick("Under fire from [LOWER_TEXT(threat.callout)]. [capitalize(LOWER_TEXT(place))].", "Hostile [LOWER_TEXT(threat.callout)] engaging this unit in [get_area_name(body, TRUE)].")
	return pick("OH GOD, [threat.callout]! [place]!", "[threat.callout] IN [place]! HELP!", "[threat.callout]! [threat.callout] IN [place]!")

/// What a body says when it has had enough
/datum/amas_brain/proc/hostile_line(mob/living/offender)
	if(iscyborg(body))
		return pick("Hostile action confirmed. Responding.", "Threat identified.")
	if(department == DEPARTMENT_SCIENCE)
		return pick("My God, what are you doing?!", "Get away from me!", "Somebody help! Security!")
	return pick("That's it!", "Get away from me!", "You asked for it!")

/**
 * Gets a body out of a hostile person's way: to a spot further from them, out of reach.
 */
/datum/amas_task/flee
	name = "Getting out of the way"
	/// Who we are getting away from
	var/datum/weakref/threat_ref

/datum/amas_task/flee/pick_target()
	var/mob/living/threat = threat_ref?.resolve()
	if(isnull(threat))
		return FALSE
	var/threat_distance = get_dist(brain.body, threat)
	var/turf/best
	var/best_distance = threat_distance
	for(var/turf/open/spot in RANGE_TURFS(7, get_turf(brain.body)))
		var/distance = get_dist(spot, threat)
		if(distance <= best_distance || spot.is_blocked_turf() || !brain.is_reachable(spot))
			continue
		best_distance = distance
		best = spot
	target = best
	return !isnull(target)

/datum/amas_task/flee/still_needed()
	var/mob/living/threat = threat_ref?.resolve()
	return !QDELETED(target) && threat && threat.stat != DEAD && (brain.is_hostile_to(threat) || amas_is_dangerous_wildlife(threat)) && !brain.body.Adjacent(target)

/datum/amas_task/flee/describe()
	var/mob/living/threat = threat_ref?.resolve()
	return "getting away from [threat ? threat : "an attacker"]"

/datum/amas_task/flee/Destroy()
	threat_ref = null
	return ..()

/datum/controller/subsystem/amas/proc/brain_of(mob/living/body)
	return automatons[body] || units[body]

/**
 * Whether a creature is a danger to the crew: wildlife that is not a pet or station animal, going for someone who is not
 * wildlife. A carp chasing a crewman counts. A carp floating about minding its own business does not, yet.
 */
/proc/amas_is_dangerous_wildlife(mob/living/creature)
	if(QDELETED(creature) || creature.stat == DEAD || !amas_is_wildlife(creature))
		return FALSE
	if(creature.has_faction(list(FACTION_NEUTRAL, FACTION_STATION)))
		return FALSE
	var/mob/living/prey = creature.ai_controller?.blackboard[BB_CURRENT_TARGET]
	if(!isliving(prey) || prey.stat == DEAD)
		return FALSE
	return !amas_is_wildlife(prey)

/// The closest dangerous creature we can see within range, or null
/datum/amas_brain/proc/closest_dangerous_wildlife(range = AMAS_WITNESS_RANGE)
	var/mob/living/closest
	for(var/mob/living/creature in view(range, body))
		if(!amas_is_dangerous_wildlife(creature))
			continue
		if(isnull(closest) || get_dist(body, creature) < get_dist(body, closest))
			closest = creature
	return closest

/**
 * Security puts down dangerous wildlife it sees on the station: shot to kill, baton up close, no arrest.
 * It only goes after a creature it can see, and gives up once it loses sight of it for a few seconds.
 */
/datum/amas_task/cull_wildlife
	name = "Putting down a creature"
	continuous = TRUE
	/// When we last saw the creature
	var/last_seen_at = 0

/datum/amas_task/cull_wildlife/pick_target()
	return FALSE

/datum/amas_task/cull_wildlife/proc/set_creature(mob/living/creature)
	target = creature
	last_seen_at = world.time

/datum/amas_task/cull_wildlife/still_needed()
	var/mob/living/creature = target
	if(QDELETED(creature) || creature.stat == DEAD || creature.z != brain.body.z)
		return FALSE
	if(creature in view(AMAS_WITNESS_RANGE, brain.body))
		last_seen_at = world.time
	return world.time - last_seen_at <= AMAS_PURSUIT_MEMORY

/datum/amas_task/cull_wildlife/act_from_range(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/mob/living/creature = target
	if(get_dist(worker, creature) <= 1 || !(creature in view(AMAS_WITNESS_RANGE, worker)))
		return FALSE
	officer.shoot_at(creature, TRUE)
	return FALSE

/datum/amas_task/cull_wildlife/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	if(!officer.shoot_at(target, TRUE))
		officer.strike(target)

/datum/amas_task/cull_wildlife/describe()
	return "putting down [target] in [get_area_name(target, TRUE)]"
