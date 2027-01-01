/**
 * Combat skill: AMAS units fight like people, not like RoboCop.
 *
 * Each unit rolls two levels when it comes online, each from 0 (a sluggish newbie) to 1 (a very robust human player):
 * its reflexes and its aim. They are rolled apart, so a quick fighter can still be a poor shot, as with people.
 * Each roll is the average of three dice, so most units land in the middle and only a few are near either end.
 * Nobody is better than the best profile; the roll is clamped there.
 *
 * Reflexes set two things:
 * - Reaction time: how long a unit takes to act on a target it has just noticed, or to notice that someone it is
 *   chasing went another way.
 * - Pace: the shortest time between two attacks. A brain thinks once a second, so even the best attacks once a second,
 *   which is slower than a robust human with a gun.
 * Aim sets how often a shot at range goes wide. Up close nobody misses, and a target that is down is easier to hit.
 *
 * NPC antagonists roll on the same curve, a little higher (AMAS_SKILL_NPC_ANTAG_BIAS).
 *
 * Admins tune the best and worst profiles, where most units land and how wide the spread is with "AMAS Combat Skill".
 * Changing a profile applies to every unit at once, since each unit only keeps its levels.
 */
/datum/controller/subsystem/amas
	/// Reaction time of the best unit, in deciseconds. The ceiling: a very robust human player.
	var/skill_best_reaction = 3
	/// Reaction time of the worst unit, in deciseconds. A sluggish newbie.
	var/skill_worst_reaction = 15
	/// Chance in percent that the best unit's shot at range goes wide
	var/skill_best_miss = 15
	/// Chance in percent that the worst unit's shot at range goes wide
	var/skill_worst_miss = 60
	/// Shortest time between attacks for the best unit, in deciseconds
	var/skill_best_pace = 10
	/// Shortest time between attacks for the worst unit, in deciseconds
	var/skill_worst_pace = 20
	/// Where most units land, in percent of the way from the worst profile to the best
	var/skill_center = 50
	/// How wide the spread is, in percent. 0 puts every unit at the center, 50 reaches from worst to best.
	var/skill_spread = 50

/// A fresh skill level between 0 and 1. Bias moves the roll up (or down), but it never goes past the best.
/datum/controller/subsystem/amas/proc/roll_combat_skill(bias = 0)
	// Three dice averaged, from -0.5 to 0.5 with most rolls near 0
	var/roll = (rand() + rand() + rand()) / 3 - 0.5
	return clamp(skill_center / 100 + roll * 2 * skill_spread / 100 + bias, 0, 1)

/datum/amas_brain
	/// How quick this unit's reflexes are, from 0 (a sluggish newbie) to 1 (a very robust human player)
	var/combat_skill = 0.5
	/// How good a shot this unit is, on the same scale. Rolled apart from its reflexes.
	var/aim_skill = 0.5
	/// Added to the skill roll for this kind of unit
	var/skill_bias = 0
	/// What we are fighting right now
	var/datum/weakref/engaged_ref
	/// When we last went for what we are fighting
	var/engaged_last_at = 0
	/// When our reflexes let us attack next
	var/attack_ready_at = 0
	/// An attack timed to land between two thinks
	var/attack_timer

/datum/amas_brain/New(mob/living/new_body, atom/new_home, datum/amas_watchdog/new_assignment, datum/job/new_job)
	roll_skills()
	return ..()

/// Rolls our reflexes and our aim afresh
/datum/amas_brain/proc/roll_skills()
	combat_skill = SSamas.roll_combat_skill(skill_bias)
	aim_skill = SSamas.roll_combat_skill(skill_bias)

/datum/amas_brain/Destroy()
	deltimer(attack_timer)
	attack_timer = null
	engaged_ref = null
	return ..()

/datum/amas_brain/security/enforcer
	skill_bias = AMAS_SKILL_ENFORCER_BIAS

/datum/amas_brain/pve
	skill_bias = AMAS_SKILL_NPC_ANTAG_BIAS

/// A value between the worst and best profile, for our reflexes
/datum/amas_brain/proc/skill_value(best, worst)
	return worst + (best - worst) * combat_skill

/// Deciseconds from noticing a target to first acting on it
/datum/amas_brain/proc/reaction_time()
	return round(skill_value(SSamas.skill_best_reaction, SSamas.skill_worst_reaction), 0.1)

/// Percent chance that a shot at range goes wide
/datum/amas_brain/proc/miss_chance()
	return round(SSamas.skill_worst_miss + (SSamas.skill_best_miss - SSamas.skill_worst_miss) * aim_skill, 0.1)

/// Shortest deciseconds between two attacks
/datum/amas_brain/proc/attack_pace()
	return round(skill_value(SSamas.skill_best_pace, SSamas.skill_worst_pace), 0.1)

/// One line for the panel and logs
/datum/amas_brain/proc/describe_skill()
	return "reflexes [round(combat_skill * 100)]% (reacts in [reaction_time() / 10]s, attacks every [attack_pace() / 10]s at best), aim [round(aim_skill * 100)]% (misses [miss_chance()]% at range)"

/**
 * Runs an attack once our reflexes allow it.
 *
 * A target we just noticed takes our reaction time before the first attack, and every attack after that waits our pace.
 * An attack due before the next think is timed to the moment, so reflexes are not rounded to the brain's tick.
 * Returns TRUE if the attack happens now or before our next think, FALSE while we are still reacting.
 */
/datum/amas_brain/proc/attack_when_ready(atom/target, datum/callback/attack)
	if(engaged_ref?.resolve() != target || world.time - engaged_last_at > AMAS_SKILL_FORGET_TIME)
		engaged_ref = WEAKREF(target)
		attack_ready_at = world.time + reaction_time()
		deltimer(attack_timer)
		attack_timer = null
	engaged_last_at = world.time
	if(attack_timer)
		return TRUE
	var/wait = attack_ready_at - world.time
	if(wait >= AMAS_SKILL_THINK_TIME)
		return FALSE
	if(wait <= 0)
		return run_attack(attack)
	attack_timer = addtimer(CALLBACK(src, PROC_REF(run_attack), attack), wait, TIMER_STOPPABLE)
	return TRUE

/// Makes the attack and starts the wait for the next one. Returns TRUE if it went off.
/datum/amas_brain/proc/run_attack(datum/callback/attack)
	attack_timer = null
	if(QDELETED(body) || !can_work() || is_paused())
		return FALSE
	if(!attack.Invoke())
		return FALSE
	attack_ready_at = world.time + attack_pace()
	return TRUE

/// Where a shot really goes. Up close we never miss. At range a worse shot goes wide more often, and a downed target is easier.
/datum/amas_brain/proc/aim_at(mob/living/target)
	var/turf/target_turf = get_turf(target)
	if(get_dist(body, target_turf) <= 1)
		return target
	var/chance = miss_chance()
	if(amas_is_easy_target(target))
		chance /= AMAS_SKILL_EASY_TARGET_FACTOR
	if(!prob(chance))
		return target
	var/list/wide = RANGE_TURFS(1, target_turf) - target_turf - get_turf(body)
	return length(wide) ? pick(wide) : target

/// Shoots someone with this gun once our reflexes allow. Returns TRUE if the shot goes off now or very soon.
/datum/amas_brain/proc/shoot_with(obj/item/gun/gun, mob/living/target, reason)
	if(isnull(gun) || !gun.can_shoot())
		return FALSE
	return attack_when_ready(target, CALLBACK(src, PROC_REF(fire_now), WEAKREF(gun), WEAKREF(target), reason))

/datum/amas_brain/proc/fire_now(datum/weakref/gun_ref, datum/weakref/target_ref, reason)
	var/obj/item/gun/gun = gun_ref.resolve()
	var/mob/living/target = target_ref.resolve()
	if(QDELETED(gun) || QDELETED(target) || get(gun, /mob/living) != body || !gun.can_shoot())
		return FALSE
	if(target.z != body.z || !(target in view(AMAS_WITNESS_RANGE, body)))
		return FALSE
	// Seeing someone through a window is not a shot at them. Round 70: a miner fired 353 shots from inside the outpost.
	if(!amas_clear_shot(body, target))
		return FALSE
	body.face_atom(target)
	if(!gun.try_fire_gun(aim_at(target), body))
		return FALSE
	log_combat(body, target, "shot at", gun, reason)
	return TRUE

/// Hits someone next to us with this weapon once our reflexes allow. Returns TRUE if the blow lands now or very soon.
/datum/amas_brain/proc/hit_with(obj/item/weapon, mob/living/target, reason, list/modifiers)
	if(isnull(weapon))
		return FALSE
	return attack_when_ready(target, CALLBACK(src, PROC_REF(hit_now), WEAKREF(weapon), WEAKREF(target), reason, modifiers))

/datum/amas_brain/proc/hit_now(datum/weakref/weapon_ref, datum/weakref/target_ref, reason, list/modifiers)
	var/obj/item/weapon = weapon_ref.resolve()
	var/mob/living/target = target_ref.resolve()
	if(QDELETED(weapon) || QDELETED(target) || get(weapon, /mob/living) != body || !body.Adjacent(target))
		return FALSE
	body.face_atom(target)
	weapon.melee_attack_chain(body, target, modifiers)
	log_combat(body, target, "attacked", weapon, reason)
	return TRUE

/// A target that is down or pinned in place is easier to hit
/proc/amas_is_easy_target(mob/living/target)
	// A nest or anything else that never moves
	if(!isliving(target))
		return TRUE
	return target.body_position == LYING_DOWN || HAS_TRAIT(target, TRAIT_IMMOBILIZED) || HAS_TRAIT(target, TRAIT_INCAPACITATED) || target.buckled

ADMIN_VERB(amas_combat_skill, R_ADMIN, "AMAS Combat Skill", "Tune how well AMAS units fight: the best and worst reaction time, aim and pace, where most units land, and how wide the spread is.", ADMIN_CATEGORY_DEBUG)
	var/list/choices = list(
		"Best reaction time ([SSamas.skill_best_reaction / 10]s)" = "best_reaction",
		"Worst reaction time ([SSamas.skill_worst_reaction / 10]s)" = "worst_reaction",
		"Best miss chance ([SSamas.skill_best_miss]%)" = "best_miss",
		"Worst miss chance ([SSamas.skill_worst_miss]%)" = "worst_miss",
		"Best pace ([SSamas.skill_best_pace / 10]s between attacks)" = "best_pace",
		"Worst pace ([SSamas.skill_worst_pace / 10]s between attacks)" = "worst_pace",
		"Where most units land ([SSamas.skill_center]% of the way to the best)" = "center",
		"How wide the spread is ([SSamas.skill_spread]%)" = "spread",
		"Re-roll every unit now" = "reroll",
	)
	var/picked = tgui_input_list(user, "Best is a very robust human player, the most any unit can be. Worst is a sluggish newbie.", "AMAS Combat Skill", choices)
	if(isnull(picked))
		return
	var/setting = choices[picked]
	var/value
	switch(setting)
		if("best_reaction", "worst_reaction")
			value = tgui_input_number(user, "Seconds from noticing a target to the first attack:", "AMAS Combat Skill", SSamas.vars["skill_[setting]"] / 10, 10, 0, round_value = FALSE)
			if(isnull(value))
				return
			SSamas.vars["skill_[setting]"] = round(value * 10, 0.1)
		if("best_pace", "worst_pace")
			value = tgui_input_number(user, "Shortest seconds between two attacks. A unit thinks once a second, so under 1 makes no difference.", "AMAS Combat Skill", SSamas.vars["skill_[setting]"] / 10, 10, 0, round_value = FALSE)
			if(isnull(value))
				return
			SSamas.vars["skill_[setting]"] = round(value * 10, 0.1)
		if("best_miss", "worst_miss")
			value = tgui_input_number(user, "Percent chance a shot at range goes wide:", "AMAS Combat Skill", SSamas.vars["skill_[setting]"], 100, 0)
			if(isnull(value))
				return
			SSamas.vars["skill_[setting]"] = value
		if("center", "spread")
			value = tgui_input_number(user, setting == "center" ? "Where most units land, in percent of the way from worst to best. New units only; re-roll to apply now." : "How wide the spread is, in percent. 0 puts everyone at the center. New units only; re-roll to apply now.", "AMAS Combat Skill", SSamas.vars["skill_[setting]"], 100, 0)
			if(isnull(value))
				return
			SSamas.vars["skill_[setting]"] = value
		if("reroll")
			for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
				brain.roll_skills()
			for(var/mob/living/body as anything in GLOB.amas_pve_brains)
				var/datum/amas_brain/pve/npc = GLOB.amas_pve_brains[body]
				npc?.roll_skills()
			value = "done"
	log_admin("[key_name(user)] set AMAS combat skill [setting] to [value].")
	message_admins("[key_name_admin(user)] set AMAS combat skill [setting] to [value].")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Combat Skill")

/**
 * The pass flags of the shot a person's gun in hand would fire next, like PASSGLASS for a laser. Snapshot 81: units
 * with laser guns never shot through windows, though their shots would have gone through.
 */
/proc/amas_loaded_shot_passes(atom/shooter)
	var/mob/living/holder = shooter
	if(!istype(holder))
		return NONE
	var/obj/item/gun/gun = holder.get_active_held_item()
	if(!istype(gun))
		return NONE
	var/obj/item/ammo_casing/casing = gun.chambered
	if(isnull(casing?.loaded_projectile) && istype(gun, /obj/item/gun/energy))
		var/obj/item/gun/energy/energy_gun = gun
		casing = energy_gun.ammo_type?[energy_gun.select]
	var/obj/projectile/shot = casing?.loaded_projectile
	if(isnull(shot) && casing)
		shot = casing.projectile_type
		return initial(shot.pass_flags) & (PASSGLASS | PASSGRILLE)
	return shot ? shot.pass_flags & (PASSGLASS | PASSGRILLE) : NONE

/**
 * Whether a shot from here would get to the target: nothing solid on the line between, like a wall, a window, a shut
 * door or a rock. Tables and the like let shots over, and people on the line are left to the shooter's own judgement.
 */
/proc/amas_clear_shot(atom/shooter, atom/target)
	var/turf/start = get_turf(shooter)
	var/turf/finish = get_turf(target)
	if(isnull(start) || isnull(finish) || start.z != finish.z)
		return FALSE
	// What the loaded shot flies through: a laser goes through glass and grilles, a bullet does not
	var/shot_passes = amas_loaded_shot_passes(shooter)
	var/turf/previous = start
	for(var/turf/spot as anything in get_line(start, finish))
		if(spot == start)
			continue
		if(spot.density)
			return FALSE
		var/dir_in = get_dir(previous, spot)
		// Leaving the tile we came from through a window or a railing on its edge
		for(var/obj/thing in previous)
			if((thing.flags_1 & ON_BORDER_1) && thing.density && (thing.dir & dir_in) && !(thing.pass_flags_self & (PASSTABLE | shot_passes)))
				return FALSE
		for(var/obj/thing in spot)
			if(!thing.density || (thing.pass_flags_self & (PASSTABLE | LETPASSTHROW | shot_passes)))
				continue
			if(thing.flags_1 & ON_BORDER_1)
				if(thing.dir & REVERSE_DIR(dir_in))
					return FALSE
				continue
			if(spot == finish && istype(thing, /obj/structure))
				continue
			return FALSE
		previous = spot
	return TRUE
