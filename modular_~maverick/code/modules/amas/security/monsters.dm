/**
 * Monster sightings: creatures every crewmember knows on sight as deadly, whoever is behind them.
 *
 * A voidwalker is a voidwalker whether a ghost took the role or the game runs it, so these are matched by what the
 * creature is, not by whether it has a player. Wildlife only counts as dangerous once it goes for someone. A monster
 * counts the moment it is seen. Unseen does not count: a voidwalker hiding in space is see-through, so nobody reacts to it
 * until it shows itself.
 *
 * What a sighting sets off:
 * - Crew automatons scream, run, and call it in on the radio.
 * - Security calls it in on its own channel and puts it down, shoot to kill, with no arrest.
 * - The AMAS core asks for the monster's alert level. The heads get their usual grace to raise it first.
 * - Once the monster takes or kills someone in front of an AMAS unit, the core asks for its harm alert level as well.
 *
 * To add a monster, add a subtype below with its mob types and callout.
 */
/datum/amas_monster
	/// What it is called in the logs and the alert reason
	var/name = "Monster"
	/// What gets shouted on the radio, before " in <place>!"
	var/callout = "MONSTER"
	/// Mob types that are this monster, subtypes included
	var/list/mob_types = list()
	/// The alert level the AMAS core asks for once it is seen. Null for none.
	var/raises_alert
	/// The alert level the AMAS core asks for once it takes or kills someone in front of a unit. Null for none.
	var/harm_alert
	/// Below this alpha it is too faint to make out
	var/min_alpha = 64

/datum/amas_monster/New()
	mob_types = typecacheof(mob_types)

/// Whether a creature is this monster
/datum/amas_monster/proc/matches(mob/living/creature)
	return is_type_in_typecache(creature, mob_types)

/// Whether it can be seen at all right now: out in the open and not see-through
/datum/amas_monster/proc/on_show(mob/living/creature)
	return isturf(creature.loc) && creature.alpha >= min_alpha && creature.invisibility <= SEE_INVISIBLE_LIVING

/datum/amas_monster/voidwalker
	name = "Voidwalker"
	callout = "VOIDWALKER"
	mob_types = list(/mob/living/basic/voidwalker)
	raises_alert = SEC_LEVEL_BLUE
	harm_alert = SEC_LEVEL_AMBER

/// Every kind of monster AMAS knows on sight
/datum/amas_globals/var/list/monsters

/proc/init_amas_monsters()
	var/list/monsters = list()
	for(var/monster_type in subtypesof(/datum/amas_monster))
		monsters += new monster_type
	return monsters

/// What monster a creature is, or null if it is not one
/proc/amas_monster_of(mob/living/creature)
	if(!isliving(creature))
		return null
	for(var/datum/amas_monster/monster as anything in GLOB.amas.monsters)
		if(monster.matches(creature))
			return monster
	return null

/// What monster a creature is, if it is alive and can be seen right now, or null
/proc/amas_monster_on_show(mob/living/creature)
	if(QDELETED(creature) || creature.stat == DEAD)
		return null
	var/datum/amas_monster/monster = amas_monster_of(creature)
	if(monster?.on_show(creature))
		return monster
	return null

/datum/controller/subsystem/amas
	/// Monster ref with the world.time it may be called in on the radio again
	var/list/monster_callouts = list()

/**
 * A unit just saw a monster. It goes out on the radio, once a while per monster, and the core asks for the alert.
 * Returns TRUE if this unit made the call.
 */
/datum/controller/subsystem/amas/proc/monster_seen(datum/amas_brain/brain, mob/living/creature)
	var/datum/amas_monster/monster = amas_monster_of(creature)
	if(isnull(monster) || brain.emag_master_ref || is_within_radio_jammer_range(brain.body))
		return FALSE
	var/key = REF(creature)
	if(world.time < monster_callouts[key])
		return FALSE
	monster_callouts[key] = world.time + AMAS_MONSTER_CALLOUT_COOLDOWN
	// Officers call it in on their own channel. Everyone else calls for help on the common channel, as crew do.
	var/channel = istype(brain, /datum/amas_brain/security) ? RADIO_CHANNEL_SECURITY : null
	dispatch_radio(brain.body, "[monster.callout] in [get_area_name(creature, TRUE)]!", channel)
	brain.log_activity("Called in a [LOWER_TEXT(monster.name)].")
	log_game("AMAS: [brain.body.real_name] called in a [LOWER_TEXT(monster.name)] at [AREACOORD(creature)].")
	if(monster.raises_alert)
		request_alert(monster.raises_alert, "[LOWER_TEXT(monster.name)] sighted at [AREACOORD(creature)]")
	return TRUE

/**
 * A monster took or killed someone. If an AMAS unit saw it happen, or was the one taken, the core asks for the monster's
 * harm alert. Nobody seeing it means nobody knows yet.
 */
/datum/controller/subsystem/amas/proc/monster_struck(mob/living/creature, mob/living/victim, what)
	var/datum/amas_monster/monster = amas_monster_of(creature)
	if(isnull(monster?.harm_alert))
		return FALSE
	if(isnull(brain_of(victim)) && !length(witnesses_of(creature)))
		return FALSE
	return request_alert(monster.harm_alert, "[LOWER_TEXT(monster.name)] [what] [victim.real_name] at [AREACOORD(victim)]")

/mob/living/basic/voidwalker/take_them(mob/living/victim)
	SSamas.monster_struck(src, victim, "took")
	return ..()

/datum/amas_brain
	/// When this body may scream at a monster again
	var/next_monster_scream = 0

/// The closest monster on show that we can see within range, or null
/datum/amas_brain/proc/closest_monster(range = AMAS_WITNESS_RANGE)
	var/mob/living/closest
	for(var/mob/living/creature in view(range, body))
		if(creature == body || isnull(amas_monster_on_show(creature)))
			continue
		if(isnull(closest) || get_dist(body, creature) < get_dist(body, closest))
			closest = creature
	return closest

/**
 * Crew who see a monster scream, call it in and run, the way a person would. Cornered, they fight with what they have.
 * Returns TRUE if a monster in sight took over what we are doing.
 */
/datum/amas_brain/proc/react_to_monster()
	var/mob/living/monster = closest_monster()
	if(isnull(monster))
		return FALSE
	if(world.time >= next_monster_scream && body.stat == STABLE && !iscyborg(body))
		next_monster_scream = world.time + AMAS_MONSTER_SCREAM_COOLDOWN
		body.emote("scream")
	SSamas.monster_seen(src, monster)
	var/datum/amas_task/flee/fleeing = current_task
	if(istype(fleeing) && fleeing.threat_ref?.resolve() == monster)
		return TRUE
	var/datum/amas_task/flee/flee = new(src)
	flee.threat_ref = WEAKREF(monster)
	if(!flee.pick_target())
		qdel(flee)
		if(body.Adjacent(monster) && fight_back_weapon(take = FALSE) != FALSE)
			start_fighting_back(monster)
		return TRUE
	log_activity("Running from [monster].")
	give_task(flee)
	return TRUE

/datum/amas_globals/New()
	. = ..()
	monsters = init_amas_monsters()
