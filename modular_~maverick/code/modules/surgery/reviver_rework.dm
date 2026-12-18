/// How often the reviver implant patches its owner while it works
#define REVIVER_PATCH_INTERVAL (2 SECONDS)
/// The shortest recharge after any save
#define REVIVER_MIN_RECHARGE (2 MINUTES)
/// The longest recharge, however big the save was
#define REVIVER_MAX_RECHARGE (15 MINUTES)

/**
 * The reviver implant, made to do what it says. Upstream it stops patching the moment its owner is out of crit, so they
 * stand up one hit from going down again, and a save that small recharges in seconds.
 *
 * Now, once it kicks in, it keeps its owner down and works until they are back to half health and nothing is about to
 * kill them: it puts out fire, restarts a stopped heart, closes the worst wound each pass, tops blood back up to a safe
 * level and brings body temperature back from the edge. Everything it does adds to the recharge, so a big save costs a
 * long wait, and every save costs at least two minutes. Bringing someone back from death still adds ten minutes.
 */
/obj/item/organ/cyberimp/chest/reviver
	/// Health, as a share of max health, it patches its owner back up to before it lets them wake
	var/wake_at_health = 0.5
	/// Whether this save already brought its owner back from death. It only does that once a save.
	var/revived_this_save = FALSE
	COOLDOWN_DECLARE(next_patch)

/obj/item/organ/cyberimp/chest/reviver/try_heal()
	if(isnull(owner))
		return
	if(reviving)
		if(!COOLDOWN_FINISHED(src, next_patch))
			return
		COOLDOWN_START(src, next_patch, REVIVER_PATCH_INTERVAL)
		if(owner.stat == DEAD && revived_this_save)
			// Killed again while it worked: bringing them back the first time spent its charge
			revive_cost = REVIVER_MAX_RECHARGE
			finish_save()
			return
		var/work = heal()
		// Done, or nothing left it can do: a body it cannot bring back, or damage it does not mend
		if(patched_up() || (!work && (owner.stat != DEAD || owner.can_defib() != DEFIB_POSSIBLE)))
			finish_save()
		return
	if(!COOLDOWN_FINISHED(src, reviver_cooldown) || HAS_TRAIT(owner, TRAIT_SUICIDED))
		return
	if(!IS_UNCONSCIOUS_OR_CRIT(owner))
		return
	revive_cost = 0
	revived_this_save = FALSE
	reviving = TRUE
	to_chat(owner, span_notice("You feel a faint buzzing as your reviver implant starts patching your wounds..."))
	COOLDOWN_START(src, defib_cooldown, 8 SECONDS)
	COOLDOWN_START(src, next_patch, 3 SECONDS)

/// Whether its owner is back on their feet's worth of health and nothing in reach of it is still killing them
/obj/item/organ/cyberimp/chest/reviver/proc/patched_up()
	if(owner.stat == DEAD || owner.health < owner.maxHealth * wake_at_health)
		return FALSE
	return !length(lethal_problems())

/// What the implant can still fix that would kill its owner outright, by name
/obj/item/organ/cyberimp/chest/reviver/proc/lethal_problems()
	var/list/problems = list()
	var/datum/status_effect/fire_handler/fire_stacks/fire = owner.has_status_effect(/datum/status_effect/fire_handler/fire_stacks)
	if(fire?.on_fire && !HAS_TRAIT(owner, TRAIT_NO_EXTINGUISH))
		problems += "fire"
	if(iscarbon(owner))
		var/mob/living/carbon/carbon_owner = owner
		if(carbon_owner.undergoing_cardiac_arrest())
			problems += "heart"
		for(var/datum/wound/wound as anything in carbon_owner.all_wounds)
			if(wound.severity >= WOUND_SEVERITY_MODERATE && wound.severity < WOUND_SEVERITY_LOSS)
				problems += "wound"
				break
	if(CAN_HAVE_BLOOD(owner) && owner.get_blood_volume() < BLOOD_VOLUME_SAFE)
		problems += "blood"
	if(owner.bodytemperature < BODYTEMP_COLD_DAMAGE_LIMIT || owner.bodytemperature > BODYTEMP_HEAT_DAMAGE_LIMIT)
		problems += "temperature"
	return problems

/**
 * One pass of patching. Returns the work done, which is also what it adds to the recharge.
 * Each thing it fixes costs recharge time: a point of brute or burn a second, a closed wound twenty seconds a level of severity.
 */
/obj/item/organ/cyberimp/chest/reviver/heal()
	if(COOLDOWN_FINISHED(src, defib_cooldown) && owner.stat == DEAD)
		revive_dead()
		if(owner.stat != DEAD)
			revived_this_save = TRUE
	var/work = 0
	var/list/problems = lethal_problems()
	if("fire" in problems)
		owner.extinguish_mob()
		work += 15 SECONDS
	if("heart" in problems)
		var/mob/living/carbon/carbon_owner = owner
		carbon_owner.set_heartattack(FALSE)
		work += 20 SECONDS
	if("wound" in problems)
		var/mob/living/carbon/carbon_owner = owner
		var/datum/wound/worst
		for(var/datum/wound/wound as anything in carbon_owner.all_wounds)
			if(wound.severity < WOUND_SEVERITY_MODERATE || wound.severity >= WOUND_SEVERITY_LOSS)
				continue
			if(isnull(worst) || wound.severity > worst.severity || (wound.severity == worst.severity && wound.blood_flow > worst.blood_flow))
				worst = wound
		work += 20 SECONDS * max(worst.severity, 1)
		worst.remove_wound()
	if("blood" in problems)
		var/missing = min(BLOOD_VOLUME_SAFE - owner.get_blood_volume(), 25)
		owner.adjust_blood_volume(missing)
		work += missing * 0.3 SECONDS
	if("temperature" in problems)
		var/change = owner.bodytemperature < BODYTEMP_NORMAL ? min(BODYTEMP_NORMAL - owner.bodytemperature, 20) : -min(owner.bodytemperature - BODYTEMP_NORMAL, 20)
		owner.adjust_bodytemperature(change)
		work += 3 SECONDS

	var/body_damage_patched = FALSE
	var/oxy = min(owner.get_oxy_loss(), 10)
	if(oxy)
		owner.adjust_oxy_loss(-oxy, updating_health = FALSE)
		work += oxy * 0.2 SECONDS
	var/brute = min(owner.get_brute_loss(), 4)
	if(brute)
		owner.adjust_brute_loss(-brute, updating_health = FALSE)
		work += brute * 1 SECONDS
		body_damage_patched = TRUE
	var/burn = min(owner.get_fire_loss(), 4)
	if(burn)
		owner.adjust_fire_loss(-burn, updating_health = FALSE)
		work += burn * 1 SECONDS
		body_damage_patched = TRUE
	var/tox = min(owner.get_tox_loss(), 2)
	if(tox)
		owner.adjust_tox_loss(-tox, updating_health = FALSE)
		work += tox * 1.5 SECONDS
	if(oxy || brute || burn || tox)
		owner.updatehealth()
	// Kept under while it works, so nobody stands up half patched
	if(owner.stat != DEAD)
		owner.Unconscious(REVIVER_PATCH_INTERVAL + 1 SECONDS)
	if(body_damage_patched && prob(35))
		owner.visible_message(span_warning("[owner]'s body twitches a bit."), span_notice("You feel like something is patching your injured body."))
	revive_cost += work
	return work

/// Done patching: wake them and start the recharge, longer the more it had to do
/obj/item/organ/cyberimp/chest/reviver/proc/finish_save()
	reviving = FALSE
	var/recharge = clamp(revive_cost, REVIVER_MIN_RECHARGE, REVIVER_MAX_RECHARGE)
	COOLDOWN_START(src, reviver_cooldown, recharge)
	if(owner.stat != DEAD)
		owner.SetUnconscious(0)
	to_chat(owner, span_notice("Your reviver implant shuts down and starts recharging. It will be ready again in [DisplayTimeText(recharge)]."))
	log_game("[key_name(owner)]'s reviver implant finished a save at [owner.health] health, recharging for [DisplayTimeText(recharge)].")

#undef REVIVER_PATCH_INTERVAL
#undef REVIVER_MIN_RECHARGE
#undef REVIVER_MAX_RECHARGE
