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
	/// Damage taken lately, as world.time to amount, so a grievance weighs what a hit did and not only that it landed
	var/list/recent_damage = list()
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
	RegisterSignal(body, COMSIG_BEING_STRIPPED, PROC_REF(on_body_stripped))
	RegisterSignal(body, COMSIG_ATOM_BULLET_ACT, PROC_REF(on_body_shot))
	RegisterSignal(body, COMSIG_MOB_AFTER_APPLY_DAMAGE, PROC_REF(on_body_damaged))
	watch_drops()
	if(iscyborg(body))
		RegisterSignal(body, COMSIG_AMAS_UNIT_EMAGGED, PROC_REF(on_emagged))

/datum/amas_brain/proc/on_body_attacked(datum/source, atom/attacker, attack_flags)
	SIGNAL_HANDLER
	wake_up()
	last_hit_at = world.time
	if(!isliving(attacker) || attacker == body)
		return
	INVOKE_ASYNC(src, PROC_REF(handle_attack_after_landing), attacker, attack_flags)

/// Lets the hit land first, so its damage is on the books when we weigh it
/datum/amas_brain/proc/handle_attack_after_landing(mob/living/offender, attack_flags)
	sleep(1)
	handle_attack(offender, attack_flags)

/datum/amas_brain/proc/on_body_damaged(datum/source, damage, damagetype)
	SIGNAL_HANDLER
	if(damage <= 0 || damagetype == STAMINA || damagetype == OXY)
		return
	var/now = "[world.time]"
	recent_damage[now] += damage

/// The damage we took in the last moment, which is what the hit that just landed did
/datum/amas_brain/proc/take_recent_damage()
	var/total = 0
	for(var/stamp in recent_damage)
		if(world.time - text2num(stamp) <= AMAS_HIT_DAMAGE_WINDOW)
			total += recent_damage[stamp]
	recent_damage.Cut()
	return total

/// Cyborgs have no blood, but a bullet through one still throws oil about
/datum/amas_brain/proc/on_body_shot(datum/source, obj/projectile/hitting_projectile, def_zone, piercing_hit, blocked)
	SIGNAL_HANDLER
	wake_up()
	if(hitting_projectile.damage_type != BRUTE || hitting_projectile.damage <= 0 || blocked >= 100)
		return
	// A unit with oil in it bleeds it the usual way
	if(CAN_HAVE_BLOOD(body))
		return
	var/turf/spot = get_turf(body)
	if(isnull(spot))
		return
	new /obj/effect/temp_visual/dir_setting/bloodsplatter(spot, hitting_projectile.dir, BLOOD_COLOR_OIL)
	if(prob(50))
		new /obj/effect/decal/cleanable/blood/oil(spot)

/**
 * Someone is taking things off us. A body that can fight it does, the way a player would: it keeps hold of its things,
 * tells them off, and it counts like a shove, so someone who keeps at it ends up reported. A body that is down,
 * cuffed or stunned cannot stop it.
 *
 * Putting things on a body is never refused: that is someone dressing a patient after surgery, not taking its kit.
 * A body lying down or strapped to a bed or table lets people take its clothes off, the way a patient lets a doctor.
 * Whatever comes off a body that could not stop it gets put back on later (see regear.dm).
 */
/datum/amas_brain/proc/on_body_stripped(datum/source, mob/living/stripper, obj/item/item)
	SIGNAL_HANDLER
	wake_up()
	if(!isliving(stripper) || stripper == body)
		return NONE
	if(isnull(item) || (item.loc != body && !(item in body.get_all_gear())))
		return NONE // Being dressed or handed something, not robbed
	// A friend taking our things off, like a roboticist with us on the table, gets them. We still want them back after.
	// Snapshot 191: repaired units walked off and left their uniforms in Robotics for Aeri to put back on them.
	if(on_our_side(stripper) || emag_master_ref?.resolve() == stripper)
		remember_stripped(item)
		return NONE
	if(body.stat != STABLE || body.incapacitated || HAS_TRAIT(body, TRAIT_RESTRAINED) || body.IsStun() || body.IsParalyzed() || body.IsKnockdown())
		remember_stripped(item)
		return NONE
	if(body.body_position == LYING_DOWN || body.buckled)
		remember_stripped(item)
		return NONE
	INVOKE_ASYNC(src, PROC_REF(refuse_strip), stripper)
	return COMPONENT_CANT_STRIP

/datum/amas_brain/proc/refuse_strip(mob/living/stripper)
	if(QDELETED(stripper) || QDELETED(body))
		return
	if(world.time >= next_warning_at)
		next_warning_at = world.time + 4 SECONDS
		body.face_atom(stripper)
		body.visible_message(span_warning("[body] pulls away from [stripper]!"))
		body.say(strip_line(), forced = "AMAS stripped")
	// Holding on to our things is everyone's. What it means after that depends on whose side we are on.
	if(!is_crew())
		handle_attack(stripper, ATTACKER_SHOVING)
		return
	SSamas.note_hit(stripper, body)
	add_grievance(stripper, ATTACKER_SHOVING)

/// What a body says when someone tries to take its things
/datum/amas_brain/proc/strip_line()
	return amas_line("strip")

/// Works out what an attack on us means, outside the signal handler since it can speak and radio
/datum/amas_brain/proc/handle_attack(mob/living/offender, attack_flags)
	if(QDELETED(offender) || QDELETED(body))
		return
	if(amas_is_creature(offender) || SSamas.brain_of(offender))
		return
	if(emag_master_ref?.resolve() == offender)
		return
	SSamas.note_hit(offender, body)
	add_grievance(offender, attack_flags)
	if(attack_flags & ATTACKER_SHOVING)
		answer_shove(offender)

/// What a body does about being shoved, beyond telling them off. Security overrides this.
/datum/amas_brain/proc/answer_shove(mob/living/offender)
	return

/// How much a shove counts toward turning hostile. Pushing an officer around counts for more.
/datum/amas_brain/proc/shove_points()
	return 0.5

/datum/amas_brain/proc/on_body_died(datum/source, gibbed)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(on_own_death))

/// What we do as we die. Each side answers this its own way: the crew reports who did it.
/datum/amas_brain/proc/on_own_death()
	if(is_crew())
		report_own_death()

/// A body destroyed with someone hitting it lately is a crime, if anyone saw
/datum/amas_brain/proc/report_own_death()
	AMAS_CREW_ONLY
	var/mob/living/killer = SSamas.last_attacker_of(body)
	// Another crew unit's stray shot is no crime. An NPC antagonist's kill is: snapshot 189's syndicate agents went unreported.
	var/datum/amas_brain/killer_brain = killer ? SSamas.brain_of(killer) : null
	if(isnull(killer) || killer_brain?.is_crew())
		return
	var/security = istype(src, /datum/amas_brain/security)
	var/crime = security ? "Destroying a security unit" : "Destroying an AMAS unit"
	var/crime_stars = security ? 4 : 3
	if(SSamas.crime_seen(killer, crime, crime_stars, body))
		return
	// Nobody else saw it, but an officer's body camera saw who shot it down
	if(security && !emag_master_ref && (killer in view(AMAS_WITNESS_RANGE, get_turf(body))))
		var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(killer)
		entry.add_charge(crime, crime_stars, "[body.real_name]'s body camera", killer)
		entry.seen(killer)
		return
	// Nobody saw it at all, but a unit going dark mid-fight shows on the monitors. Snapshot 189: syndicate agents killed
	// the engineers at the engine one by one and security never heard of it.
	SSamas.report_unit_down(body)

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
		if(amas_is_creature(other) || SSamas.stars_on(other) >= 2 || is_hostile_to(other))
			return TRUE
	return FALSE

/**
 * How much a hit counts toward turning hostile. It goes by the damage it did: a .22 graze is not a grenade.
 * A hit that did no damage we could measure counts as one ordinary hit.
 */
/datum/amas_brain/proc/hit_points(damage)
	if(damage <= 0)
		return 1
	return clamp(damage / AMAS_GRIEVANCE_DAMAGE_PER_POINT, 0.25, AMAS_GRIEVANCE_HOSTILE)

/**
 * The friendly fire allowance. Someone shooting into a fight with something dangerous near us could believably have
 * been aiming at it, so the hit counts for less. Someone who walked up and hit us meant it, so it counts for more.
 */
/datum/amas_brain/proc/aim_factor(mob/living/offender)
	if(body.Adjacent(offender))
		return AMAS_GRIEVANCE_POINT_BLANK
	if(had_other_target(offender))
		return 0.5
	return 1

/datum/amas_brain/proc/add_grievance(mob/living/offender, attack_flags, damage = take_recent_damage())
	var/shove = attack_flags & ATTACKER_SHOVING
	var/points = shove ? shove_points() : hit_points(damage)
	// A shove from someone in charge reads as getting moved out of the way, not picking a fight (Aeri, Dec 31)
	if(shove && amas_has_authority(offender))
		points *= AMAS_AUTHORITY_SHOVE_FACTOR
	if(amas_is_severe_hit(offender, attack_flags))
		points = AMAS_GRIEVANCE_HOSTILE
	else if(!shove)
		points *= aim_factor(offender)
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
		warn_attacker(offender, firm = TRUE, shove = shove)
	else
		warn_attacker(offender, firm = FALSE, shove = shove)

/datum/amas_brain/proc/warn_attacker(mob/living/offender, firm, shove = FALSE)
	if(world.time < next_warning_at || body.stat != STABLE)
		return
	next_warning_at = world.time + 4 SECONDS
	body.face_atom(offender)
	var/line
	if(shove)
		line = shove_line(offender, firm)
	else
		line = firm ? firm_warning_line(offender) : friendly_fire_line(offender)
	body.say(line, forced = "AMAS friendly fire")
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
	AMAS_CREW_ONLY
	var/officer = istype(src, /datum/amas_brain/security)
	var/crime = officer ? "Assault on an officer" : "Assault"
	var/crime_stars = officer ? 3 : 2
	if(SSamas.crime_seen(offender, crime, crime_stars, body))
		return
	if(officer && !emag_master_ref)
		var/datum/amas_wanted/entry = SSamas.get_or_make_wanted(offender)
		entry.add_charge(crime, crime_stars, body.real_name, offender)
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
	AMAS_CREW_ONLY
	if(emag_master_ref)
		check_emag()
		return
	if(current_task?.ordered || istype(current_task, /datum/amas_task/defend))
		return
	if(react_to_monster())
		return
	var/flee_range = danger_flee_range()
	var/mob/living/threat = closest_hostile() || closest_visible_threat(flee_range) || closest_dangerous_wildlife(flee_range, ignore_weak = TRUE)
	if(isnull(threat))
		return
	// Mining trips shoot and kite wildlife themselves. A melee retaliation would cancel the trip.
	if(istype(src, /datum/amas_brain/mining) && istype(current_task, /datum/amas_task/mining_trip) && is_mining_level(body.z) && amas_is_wildlife(threat))
		var/datum/amas_brain/mining/miner = src
		if(miner.is_threat(threat) && amas_clear_shot(body, threat))
			return
	// Nobody outruns a bee. A pest on us gets swatted, and one buzzing around the room gets ignored.
	// Soak 5: a janitor spent 4 minutes running from a bee that kept up, and science emptied for 17 minutes.
	if(amas_is_swarm_pest(threat))
		if(body.Adjacent(threat) && can_swat(threat))
			start_fighting_back(threat)
		return
	// Someone hitting us up close gets hit back while we are in good shape, the way a person would
	if(should_fight_back(threat))
		start_fighting_back(threat)
		return
	if(istype(current_task, /datum/amas_task/flee))
		return
	// Someone with a gun out is a danger from across the room, not only up close
	if(get_dist(body, threat) > flee_range && !amas_has_gun_out(threat))
		return
	var/datum/amas_task/flee/flee = new(src)
	flee.threat_ref = WEAKREF(threat)
	if(!flee.pick_target())
		qdel(flee)
		// Nowhere to run: cornered, so fight with what we have
		if(body.Adjacent(threat) && fight_back_weapon(take = FALSE) != FALSE)
			start_fighting_back(threat)
		return
	log_activity("Getting away from [threat].")
	give_task(flee)

/// Whether we hit back at someone instead of getting away: they are right on us, hit us just now, and we can take it
/datum/amas_brain/proc/should_fight_back(mob/living/threat)
	if(!body.Adjacent(threat) || world.time - last_hit_at > AMAS_FIGHT_BACK_WINDOW)
		return FALSE
	var/trained = istype(src, /datum/amas_brain/mining) || istype(src, /datum/amas_brain/security)
	// Someone with a gun has no reason to stay close. Crew without the training get out of the way instead of trading
	// punches. Snapshot 191: brig physicians and paramedics brawled with syndicate commandos and died doing it.
	if(!trained && amas_has_gun_out(threat) && !iscyborg(body))
		return FALSE
	if(threat.stat != STABLE || body.health / max(body.maxHealth, 1) < (trained ? AMAS_RETREAT_HEALTH : AMAS_FIGHT_BACK_HEALTH))
		return FALSE
	// A cyborg with nothing to swing gets away instead
	return fight_back_weapon(take = FALSE) != FALSE

/// Whether we can swat a pest that is on us: in good enough shape, with something to hit it with or bare hands
/datum/amas_brain/proc/can_swat(mob/living/pest)
	if(body.health / max(body.maxHealth, 1) < AMAS_FIGHT_BACK_HEALTH)
		return FALSE
	return fight_back_weapon(take = FALSE) != FALSE

/**
 * Tiny stinging things like bees: too fast to run from and too small to hit from across a room, but one swat kills.
 * People swat them when they land and otherwise get on with their day.
 */
/proc/amas_is_swarm_pest(mob/living/creature)
	if(creature.mob_size != MOB_SIZE_TINY || creature.client || creature.mind)
		return FALSE
	return isnull(amas_monster_of(creature)) && !amas_has_ranged_attack(creature)

/datum/amas_brain/proc/start_fighting_back(mob/living/threat)
	var/datum/amas_task/defend/defend = new(src)
	defend.target = threat
	log_activity("Fighting back against [threat].")
	give_task(defend)

/**
 * The best thing we have to hit with: the hardest hitting item held or carried, or a cyborg module. Guns are left
 * alone, since only security draws those. With take set, puts it in our hand.
 * Returns the item, null to fight with bare hands, or FALSE when we have nothing to fight with at all.
 */
/datum/amas_brain/proc/fight_back_weapon(take = TRUE)
	var/obj/item/best
	if(iscyborg(body))
		var/mob/living/silicon/robot/unit = body
		for(var/obj/item/module in unit.model?.modules)
			if(module.force >= AMAS_FIGHT_BACK_MIN_FORCE && !isgun(module) && (isnull(best) || module.force > best.force))
				best = module
		if(isnull(best))
			return FALSE
		if(take && !amas_hold_module(unit, best))
			return FALSE
		return best
	best = best_melee_weapon()
	if(isnull(best) || !take || (best in body.held_items))
		return best
	if(!free_a_hand() || !body.put_in_hands(best))
		return null
	return best

/// One swing at whoever we are fighting off, with a weapon or bare hands, timed by our reflexes
/datum/amas_brain/proc/fight_back_at(mob/living/threat)
	var/obj/item/weapon = fight_back_weapon()
	if(weapon == FALSE)
		return FALSE
	if(weapon)
		return hit_with(weapon, threat, "(AMAS self-defence)")
	return attack_when_ready(threat, CALLBACK(src, PROC_REF(punch_now), WEAKREF(threat)))

/datum/amas_brain/proc/punch_now(datum/weakref/target_ref)
	var/mob/living/target = target_ref.resolve()
	if(QDELETED(target) || !body.Adjacent(target))
		return FALSE
	body.face_atom(target)
	body.set_combat_mode(TRUE)
	body.UnarmedAttack(target, TRUE, list())
	log_combat(body, target, "punched", null, "(AMAS self-defence)")
	return TRUE

/**
 * Fighting back against someone hitting us up close. It lasts while they stay on us and we are in good shape,
 * then we get away from them like anyone else would.
 */
/datum/amas_task/defend
	name = "Fighting back"
	continuous = TRUE

/datum/amas_task/defend/pick_target()
	return FALSE

/datum/amas_task/defend/still_needed()
	var/mob/living/threat = target
	if(QDELETED(threat) || threat.stat != STABLE || threat.z != brain.body.z || get_dist(brain.body, threat) > 2)
		return FALSE
	if(brain.body.health / max(brain.body.maxHealth, 1) < AMAS_FIGHT_BACK_HEALTH)
		return FALSE
	// A bee on us gets swatted whether or not it has stung yet
	if(amas_is_swarm_pest(threat))
		return TRUE
	return world.time - brain.last_hit_at <= AMAS_FIGHT_BACK_WINDOW

/datum/amas_task/defend/do_job(mob/living/worker)
	brain.fight_back_at(target)

/datum/amas_task/defend/on_end(mob/living/worker)
	if(!iscyborg(worker))
		worker.set_combat_mode(FALSE)

/datum/amas_task/defend/describe()
	return "fighting off [target] in [get_area_name(brain.body, TRUE)]"

/// Called when a crime this body saw went straight on the record. Security overrides this.
/datum/amas_brain/proc/on_crime_witnessed(mob/living/offender, crime)
	return

/// What a body says when it is hit once
/datum/amas_brain/proc/friendly_fire_line(mob/living/offender)
	return amas_line("friendly_fire")

/// What a body says when it is hit again soon after
/datum/amas_brain/proc/firm_warning_line(mob/living/offender)
	return amas_line("firm_warning")

/// What a body screams when an obvious threat, like a nuclear operative, opens fire on it
/datum/amas_brain/proc/threat_attack_line(datum/amas_threat/threat)
	return amas_line("threat_attack", amas_callout_fill(threat.callout, get_area_name(body, TRUE)), threat.callout)

/// What a body says when it has had enough
/datum/amas_brain/proc/hostile_line(mob/living/offender)
	return amas_line("hostile")

/**
 * Gets a body out of a hostile person's way: to a spot further from them, out of reach.
 */
/datum/amas_task/flee
	name = "Getting out of the way"
	/// Who we are getting away from
	var/datum/weakref/threat_ref

/**
 * Picks somewhere to run: out of the threat's sight if there is such a spot close by, as a person ducks round a corner
 * from a gunman, else just further away.
 */
/datum/amas_task/flee/pick_target()
	var/mob/living/threat = threat_ref?.resolve()
	if(isnull(threat))
		return FALSE
	var/turf/here = get_turf(brain.body)
	var/threat_distance = get_dist(here, threat)
	var/turf/best
	var/best_score = -INFINITY
	var/list/in_sight = view(AMAS_WITNESS_RANGE, threat)
	for(var/turf/open/spot in RANGE_TURFS(AMAS_FLEE_RANGE, here))
		var/distance = get_dist(spot, threat)
		var/hidden = !(spot in in_sight)
		if((!hidden && distance <= threat_distance) || distance < 2 || spot.is_blocked_turf() || !brain.is_reachable(spot))
			continue
		// Behind a wall counts as hidden, and so does the space outside it. Nobody runs out into space to hide.
		if(((isspaceturf(spot) || isopenspaceturf(spot)) && !amas_flying(brain.body)) || !amas_turf_is_safe(spot, brain.body))
			continue
		// Hiding counts for more than distance, and a short run for a little more than a long one
		var/score = distance + (hidden ? 20 : 0) - get_dist(here, spot) * 0.5
		if(score > best_score)
			best_score = score
			best = spot
	target = best
	return !isnull(target)

/// Whether someone is holding a gun
/proc/amas_has_gun_out(mob/living/person)
	for(var/obj/item/gun/gun in person.held_items)
		return TRUE
	return FALSE

/datum/amas_task/flee/still_needed()
	var/mob/living/threat = threat_ref?.resolve()
	return !QDELETED(target) && threat && threat.stat != DEAD && brain.still_threatened_by(threat) && !brain.body.Adjacent(target)

/// Whether someone we are running from is still a danger to us. The crew goes by who turned hostile and loose wildlife.
/datum/amas_brain/proc/still_threatened_by(mob/living/threat)
	return is_hostile_to(threat) || amas_is_dangerous_wildlife(threat)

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
 * Vermin like mice never count: nobody runs from a mouse or calls security on one. The janitor deals with them.
 */
/proc/amas_is_dangerous_wildlife(mob/living/creature, loose_counts = FALSE)
	if(QDELETED(creature) || creature.stat == DEAD)
		return FALSE
	// A monster is a danger the moment it shows itself, whoever runs it
	if(amas_monster_of(creature))
		return !isnull(amas_monster_on_show(creature))
	if(!amas_is_wildlife(creature) || amas_is_vermin(creature))
		return FALSE
	// Every monkey is born neutral, so its mood decides it, not its faction
	if(ismonkey(creature))
		return amas_monkey_is_dangerous(creature)
	if(creature.has_faction(list(FACTION_NEUTRAL, FACTION_STATION)))
		return FALSE
	var/mob/living/prey = creature.ai_controller?.blackboard[BB_CURRENT_TARGET]
	if(isliving(prey) && prey.stat != DEAD)
		return !amas_is_wildlife(prey)
	// A hostile creature off lavaland is a danger before it picks someone: a space carp loose in a hallway does
	// not get a pass for being between bites. Snapshot 74: carp circled MaxTac and nobody lifted a gun.
	// Only security hunts these down. The rest of the crew keep to their own rules on idle wildlife.
	return loose_counts && !is_mining_level(creature.z) && amas_creature_is_hostile(creature)

/// Whether a creature is the kind that attacks people: it hunts, and it bites hard enough or shoots
/proc/amas_creature_is_hostile(mob/living/creature)
	if(isnull(creature.ai_controller) && !istype(creature, /mob/living/simple_animal/hostile))
		return FALSE
	if(creature.ai_controller && isnull(creature.ai_controller.blackboard[BB_TARGETING_STRATEGY]))
		return FALSE
	return amas_has_ranged_attack(creature) || creature.melee_damage_upper >= AMAS_HAZARD_MIN_BITE

/// A monkey is dangerous once it is out for blood: always angry, or holding a grudge against someone who is not an animal
/proc/amas_monkey_is_dangerous(mob/living/carbon/monkey)
	var/datum/ai_controller/brain = monkey.ai_controller
	if(isnull(brain) || brain.blackboard[BB_MONKEY_TAMED])
		return FALSE
	if(brain.blackboard[BB_MONKEY_AGGRESSIVE])
		return TRUE
	for(var/mob/living/enemy in brain.blackboard[BB_MONKEY_ENEMIES])
		if(enemy.stat != DEAD && !amas_is_wildlife(enemy))
			return TRUE
	return FALSE

/**
 * Whether a creature is too weak to bother this body. Something with no bite and no ranged attack, like a goldgrub,
 * bothers nobody. A cyborg's plating also takes a small critter's bites in stride.
 * Round 70: a cargo borg ran from a clown bug, a 10 health pest that only knocks down people, 44 times.
 * The soak after: a miner borg kept running from goldgrubs onto lava it could not reach.
 */
/datum/amas_brain/proc/shrugs_off(mob/living/creature)
	if(amas_monster_of(creature) || amas_has_ranged_attack(creature))
		return FALSE
	if(creature.melee_damage_upper <= 0)
		return TRUE
	return iscyborg(body) && creature.melee_damage_upper < AMAS_HAZARD_MIN_BITE

/// Whether a creature can hurt someone from a distance: spits, shoots or fires beams
/proc/amas_has_ranged_attack(mob/living/creature)
	if(creature.GetComponent(/datum/component/ranged_attacks))
		return TRUE
	var/mob/living/simple_animal/hostile/old_style = creature
	return istype(old_style) && old_style.ranged

/// The closest dangerous creature we can see within range, or null. Getting out of the way passes over ones too weak to bother us.
/datum/amas_brain/proc/closest_dangerous_wildlife(range = AMAS_WITNESS_RANGE, ignore_weak = FALSE, loose_counts = FALSE)
	var/mob/living/closest
	for(var/mob/living/creature in view(range, body))
		if(!amas_is_dangerous_wildlife(creature, loose_counts) || (ignore_weak && shrugs_off(creature)) || !is_reachable(creature))
			continue
		// A bee across the room is no reason to drop anything. One on us is.
		if(ignore_weak && amas_is_swarm_pest(creature) && !body.Adjacent(creature))
			continue
		// One we gave up on stays given up on for a while, or we turn right back to it
		if(skip_until[REF(creature)] > world.time)
			continue
		// Lying stunned it is no danger for now. With nothing that can finish it, we leave it be rather than shoot at it
		// until our cell runs flat.
		if(!can_kill_creatures() && amas_wildlife_stunned(creature))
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
	/// Shots and blows spent on it so far. Past AMAS_CULL_ATTACK_BUDGET with it still alive, our weapons are not doing it.
	var/attacks = 0

/datum/amas_task/cull_wildlife/pick_target()
	return FALSE

/datum/amas_task/cull_wildlife/proc/set_creature(mob/living/creature)
	target = creature
	last_seen_at = world.time

/datum/amas_task/cull_wildlife/still_needed()
	var/mob/living/creature = target
	if(QDELETED(creature) || creature.stat == DEAD || creature.z != brain.body.z)
		return FALSE
	// Stunned and out of the fight, with only a stun weapon that cannot finish it: stop shooting it and move on
	if(!brain.can_kill_creatures() && amas_wildlife_stunned(creature))
		brain.log_activity("[creature] is down and my weapons cannot finish it. Leaving it.")
		return FALSE
	if(attacks >= AMAS_CULL_ATTACK_BUDGET)
		brain.skip_until[REF(creature)] = world.time + AMAS_CULL_GIVE_UP_TIME
		brain.log_activity("Spent [attacks] shots and blows on [creature] and it is still up. Leaving it for [DisplayTimeText(AMAS_CULL_GIVE_UP_TIME)].")
		return FALSE
	// A monster that fades from sight, like a voidwalker slipping back into space, is lost from view even if it is still there
	if((creature in view(AMAS_WITNESS_RANGE, brain.body)) && (isnull(amas_monster_of(creature)) || amas_monster_on_show(creature)))
		last_seen_at = world.time
	return world.time - last_seen_at <= AMAS_PURSUIT_MEMORY

/datum/amas_task/cull_wildlife/act_from_range(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	var/mob/living/creature = target
	if(!(creature in view(AMAS_WITNESS_RANGE, worker)))
		return FALSE
	// A bee darts off the tile before the shot lands. Soak 5: a security cyborg emptied its cell twice at bees in
	// Mech Bay and never hit one. Close in and swat it instead.
	if(amas_is_swarm_pest(creature))
		return FALSE
	// Right beside us: back off from a biter if we can and shoot as we go, else fight it where we stand
	if(get_dist(worker, creature) <= 1)
		var/obj/item/gun/close_gun = officer.get_gun(TRUE)
		if(!close_gun?.can_shoot() || amas_has_ranged_attack(creature) || !officer.back_away_from(creature))
			return FALSE
		if(officer.shoot_at(creature, TRUE))
			attacks++
		return TRUE
	// A glass door allows sight. Save the attack budget until the shot can reach the animal.
	for(var/turf/spot as anything in get_line(worker, creature))
		for(var/obj/machinery/door/door in spot)
			if(door.density)
				return FALSE
	// Webs catch most shots. Close in and use the baton instead.
	if(amas_webs_on_shot(worker, creature))
		return FALSE
	var/obj/item/gun/gun = officer.get_gun(TRUE)
	var/keeps_distance = gun?.can_shoot() && !amas_has_ranged_attack(creature) && amas_clear_shot(worker, creature)
	if(officer.shoot_at(creature, TRUE))
		attacks++
	if(!keeps_distance)
		return FALSE
	// Something that only bites gets shot from where we stand, and backed away from once it comes close, rather than
	// walked up to. Snapshot 128 soaks: officers closed in on giant spiders and went from full health to broken in nine
	// seconds of their bites.
	if(get_dist(worker, creature) <= AMAS_CULL_KEEP_AWAY)
		officer.back_away_from(creature)
	else
		officer.stop_moving()
	return TRUE

/**
 * Whether spider webs lie on the line of a shot, the target's own tile included. A web stops most bullets and beams
 * that fly into it. Soak 11: an officer spent 40 shots on a hunter spider sitting in its webs and walked away, and the
 * engineers it kept from the maintenance SMES left the station on 6 of 188 APCs.
 */
/proc/amas_webs_on_shot(atom/shooter, atom/target)
	var/turf/start = get_turf(shooter)
	for(var/turf/spot as anything in get_line(start, get_turf(target)))
		if(spot != start && (locate(/obj/structure/spider/stickyweb) in spot))
			return TRUE
	return FALSE

/datum/amas_task/cull_wildlife/do_job(mob/living/worker)
	var/datum/amas_brain/security/officer = brain
	if(amas_is_swarm_pest(target))
		if(officer.strike(target) || officer.fight_back_at(target))
			attacks++
		return
	if(amas_webs_on_shot(worker, target))
		if(officer.strike(target) || officer.shoot_at(target, TRUE))
			attacks++
		return
	if(officer.shoot_at(target, TRUE) || officer.strike(target))
		attacks++

/datum/amas_task/cull_wildlife/describe()
	return "putting down [target] in [get_area_name(target, TRUE)]"

/// Whether a creature lies stunned: knocked over or paralyzed, but awake and alive
/proc/amas_wildlife_stunned(mob/living/creature)
	return creature.stat == STABLE && (HAS_TRAIT(creature, TRAIT_INCAPACITATED) || creature.IsKnockdown() || creature.IsParalyzed())

/// Whether we carry anything that can kill. A security cyborg without a laser module only has its disabler.
/datum/amas_brain/proc/can_kill_creatures()
	if(!iscyborg(body))
		return TRUE
	var/mob/living/silicon/robot/unit = body
	var/obj/item/gun/energy/gun = amas_cyborg_gun(unit, TRUE)
	return gun && amas_gun_has_mode(gun, TRUE)

/// Tiny pests that can barely scratch anyone, like mice and cockroaches. Bees are tiny too, but their sting carries venom.
/proc/amas_is_vermin(mob/living/creature)
	if(creature.mob_size != MOB_SIZE_TINY || creature.melee_damage_upper > 2 || istype(creature, /mob/living/basic/bee))
		return FALSE
	return !creature.client && !creature.mind

/// What a body says when someone shoves it
/datum/amas_brain/proc/shove_line(mob/living/offender, firm)
	if(!firm && amas_has_authority(offender))
		return amas_line("shove_authority")
	return amas_line(firm ? "shove_firm" : "shove")

/**
 * Whether someone is in charge, the way crew defer to them when shoved: a head of staff, security, or Central Command
 * and its response teams. Goes by their job, or the ID they wear for someone with no station job.
 */
/proc/amas_has_authority(mob/living/person)
	if(!isliving(person) || SSamas.brain_of(person))
		return FALSE
	if(amas_is_officer(person))
		return TRUE
	var/datum/job/job = person.mind?.assigned_role
	if(job && (job.job_flags & JOB_HEAD_OF_STAFF))
		return TRUE
	var/obj/item/card/id/card = person.get_idcard(hand_first = FALSE)
	if(istype(card?.trim, /datum/id_trim/centcom))
		return TRUE
	var/datum/job/card_job = amas_card_job(card)
	return !!(card_job?.job_flags & JOB_HEAD_OF_STAFF)

/**
 * Anything an AMAS body had knocked out of its hands, it goes back for, the way a player grabs their gun off the floor
 * after a shove. Only drops that happen right as the body is hit count, so a unit putting something down on purpose
 * never chases it.
 */
/datum/amas_brain
	/// Items knocked out of our hands, keyed by weakref, with the world.time we stop caring about them
	var/list/knocked_loose = list()

/datum/amas_brain/proc/watch_drops()
	RegisterSignal(body, COMSIG_MOB_UNEQUIPPED_ITEM, PROC_REF(on_body_dropped))

/datum/amas_brain/proc/on_body_dropped(datum/source, obj/item/item, force, atom/newloc)
	SIGNAL_HANDLER
	on_item_left(item, newloc)
	if(world.time - last_hit_at > 1 SECONDS || !isturf(newloc) || iscyborg(body))
		return
	// An item deleted as it leaves us (a changeling putting its arm blade away) has no weakref to keep. A null key here
	// made knocked_loose_item() call resolve() on null and broke the think loop (snapshot 145).
	if(QDELETED(item))
		return
	var/datum/weakref/item_ref = WEAKREF(item)
	if(isnull(item_ref))
		return
	knocked_loose[item_ref] = world.time + AMAS_KNOCKED_LOOSE_MEMORY
	log_activity("Had [item] knocked out of my hands.")

/// Something left our body, by any means: dropped, knocked loose, stripped or put away
/datum/amas_brain/proc/on_item_left(obj/item/item, atom/newloc)
	return

/// The closest thing knocked out of our hands that is still on the floor near us, or null
/datum/amas_brain/proc/knocked_loose_item()
	var/obj/item/closest
	for(var/datum/weakref/item_ref as anything in knocked_loose)
		var/obj/item/item = item_ref?.resolve()
		if(QDELETED(item) || world.time > knocked_loose[item_ref] || !isturf(item.loc) || item.z != body.z || get_dist(body, item) > AMAS_KNOCKED_LOOSE_RANGE)
			knocked_loose -= item_ref
			continue
		if(isnull(closest) || get_dist(body, item) < get_dist(body, closest))
			closest = item
	return closest

/// Goes back for anything knocked out of our hands before doing anything else. Returns TRUE if we are on it.
/datum/amas_brain/proc/check_knocked_loose()
	if(istype(current_task, /datum/amas_task/retrieve_item) || current_task?.ordered || !length(knocked_loose))
		return istype(current_task, /datum/amas_task/retrieve_item)
	var/obj/item/item = knocked_loose_item()
	if(isnull(item))
		return FALSE
	var/datum/amas_task/retrieve_item/retrieve = new(src)
	retrieve.target = item
	if(!is_reachable(get_turf(item)))
		knocked_loose -= WEAKREF(item)
		qdel(retrieve)
		return FALSE
	give_task(retrieve)
	return TRUE

/// Picks something we dropped back up off the floor
/datum/amas_task/retrieve_item
	name = "Picking up a dropped item"

/datum/amas_task/retrieve_item/pick_target()
	return FALSE

/datum/amas_task/retrieve_item/still_needed()
	var/obj/item/item = target
	return !QDELETED(item) && isturf(item.loc) && get_dist(brain.body, item) <= AMAS_KNOCKED_LOOSE_RANGE + 2

/datum/amas_task/retrieve_item/do_job(mob/living/worker)
	var/obj/item/item = target
	brain.knocked_loose -= WEAKREF(item)
	if(!brain.free_a_hand())
		return
	worker.put_in_hands(item)
	brain.log_activity("Picked [item] back up.")

/datum/amas_task/retrieve_item/describe()
	return "grabbing [target] off the floor"

/**
 * Backs away from a creature for a moment, to keep it out of biting range while we shoot. Only onto a safe floor tile
 * that takes us further from it. Returns TRUE if we started backing away.
 */
/datum/amas_brain/proc/back_away_from(mob/living/creature)
	if(body.buckled || body.pulledby || body.stat != STABLE || HAS_TRAIT(body, TRAIT_IMMOBILIZED))
		return FALSE
	var/turf/here = get_turf(body)
	var/turf/away = get_step_away(body, creature)
	if(isnull(away) || away == here || away.density || isspaceturf(away) || isgroundlessturf(away) || !amas_turf_is_safe(away, body))
		return FALSE
	if(locate(/mob/living) in away)
		return FALSE
	if(here.LinkBlockedWithAccess(away, new /datum/can_pass_info(body, get_path_access())))
		return FALSE
	stop_moving()
	GLOB.move_manager.move_away(body, creature, AMAS_CULL_KEEP_AWAY + 2, max(body.cached_multiplicative_slowdown, 1), 1 SECONDS)
	return TRUE

/**
 * An officer with a gun that can fire keeps using it up close: a step back from whoever is on them, then the shot, or a
 * shot from where they stand when there is no room. Boss Rush 145: officers swung their flashlights at a target next to
 * them instead of backing off to shoot. When an officer does swing, the activity log says why.
 */
/datum/amas_brain/security/fight_back_at(mob/living/threat)
	if(iscyborg(body) || amas_is_swarm_pest(threat))
		return ..()
	var/lethal = lethal_against(threat)
	var/obj/item/gun/gun = get_gun(lethal)
	if(!gun?.can_shoot())
		note_melee_fallback(threat, isnull(gun) ? "no gun to hand" : "[gun] is empty")
		return ..()
	var/gun_hand = body.get_held_index_of_item(gun)
	if(gun_hand && body.active_hand_index != gun_hand)
		body.swap_hand(gun_hand)
	if(get_dist(body, threat) <= 1 && back_away_from(threat))
		note_melee_fallback(threat, null)
		return TRUE
	note_melee_fallback(threat, null)
	return shoot_at(threat, lethal)

/// Logs why an officer is hitting someone up close instead of shooting, once each time the reason changes
/datum/amas_brain/security/proc/note_melee_fallback(mob/living/threat, reason)
	if(reason == last_melee_reason)
		return
	last_melee_reason = reason
	if(reason)
		var/obj/item/weapon = fight_back_weapon(take = FALSE)
		log_activity("Fighting [threat] up close with [weapon || "my fists"]: [reason].")

/datum/amas_brain/security
	/// Why we last fell back to hitting someone instead of shooting, so the log says it once
	var/last_melee_reason

/**
 * A crew unit killed with nobody to see it. Its suit sensors or its cyborg link drop off the monitors, so security
 * hears of a possible attack where it went down: the warden sends someone, or with no warden on duty, the nearest
 * free officer goes.
 */
/datum/controller/subsystem/amas/proc/report_unit_down(mob/living/unit)
	var/turf/spot = get_turf(unit)
	if(isnull(spot) || is_mining_level(spot.z) || is_centcom_level(spot.z))
		return
	for(var/datum/amas_brain/security/warden/warden in all_brains())
		if(warden.body.stat != STABLE)
			continue
		security_radio(warden.body, "Lost [unit.real_name] in [amas_spoken_place(spot)]. Possible attack.")
		warden.add_incident(AMAS_INCIDENT_VIOLENCE, spot, null)
		return
	var/datum/amas_incident/incident = new(AMAS_INCIDENT_VIOLENCE, spot, null)
	var/datum/amas_brain/responder = amas_find_responder(incident)
	if(responder)
		responder.give_task(incident.make_task(responder))
		security_radio(responder.body, "Lost contact with [unit.real_name] in [amas_spoken_place(spot)]. Checking it out.")
		responder.log_activity("Going to check where [unit.real_name] went dark in [get_area_name(spot, TRUE)].")
	qdel(incident)
