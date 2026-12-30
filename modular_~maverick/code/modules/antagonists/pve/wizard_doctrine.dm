/**
 * How the AI wizard picks its fights.
 *
 * Raging Mages (Aeri's doctrine): with more than one wizard aboard, AI or player, each AI wizard fights the others for
 * dominance, and still kills the crew at random. Its priorities, in order: whatever threatens its life right now, rival
 * wizards, ordinary people, and last, recreational vandalism when there is nobody to hurt.
 *
 * Antimagic: a null rod, an iconoclast slug or any other antimagic stops its spells cold. Against someone it cannot
 * touch with magic, or when its own magic is suppressed, it closes in with a real melee weapon if it has one, shoots a
 * gun that is not magic if it has one, and otherwise gets away and picks on somebody else.
 */

/// Another wizard, AI or player, alive: a rival for the station
/datum/amas_brain/pve/wizard/proc/is_rival(mob/living/person)
	return person != body && person.stat != DEAD && IS_WIZARD(person)

/// Wizards are never on each other's side. Everyone else goes by the usual factions.
/datum/amas_brain/pve/wizard/is_ally(mob/living/other)
	if(IS_WIZARD(other) && other != body)
		return FALSE
	var/datum/amas_brain/pve/other_brain = GLOB.amas_pve_brains[other]
	if(istype(other_brain, /datum/amas_brain/pve/wizard))
		return FALSE
	return ..()

/// Whether someone shrugs off magic: a null rod, an iconoclast slug, an antimagic implant. Asking costs them no charge.
/datum/amas_brain/pve/wizard/proc/blocks_magic(mob/living/person)
	return person.can_block_magic(MAGIC_RESISTANCE, charge_cost = 0)

/// Whether our own magic is suppressed, by an iconoclast slug in us or antimagic we picked up
/datum/amas_brain/pve/wizard/proc/silenced()
	return body.can_block_magic(MAGIC_RESISTANCE, charge_cost = 0)

/// Whether we can still hurt someone without magic: a real melee weapon, or a gun that is not magic
/datum/amas_brain/pve/wizard/proc/can_fight_without_magic()
	var/obj/item/weapon = melee_weapon()
	if(weapon && weapon_force(weapon) >= AMAS_PVE_WIZARD_GOOD_WEAPON_FORCE)
		return TRUE
	return !isnull(mundane_gun())

/// A gun we can fire that is not magic, like one from Summon Guns. Staffs, wands and conjured rifles are magic.
/datum/amas_brain/pve/wizard/proc/mundane_gun()
	for(var/obj/item/gun/gun in body.get_all_contents())
		if(istype(gun, /obj/item/gun/magic) || istype(gun, /obj/item/gun/ballistic/rifle/enchanted) || !gun_is_weapon(gun))
			continue
		if(istype(gun, /obj/item/gun/ballistic))
			pve_reload(gun)
		if(gun.can_shoot())
			return gun
	return null

/// Whether we are keeping away from someone our magic cannot touch
/datum/amas_brain/pve/wizard/proc/avoiding(mob/living/person)
	for(var/datum/weakref/person_ref as anything in avoided)
		if(person_ref.resolve() == person)
			return avoided[person_ref] > world.time
	return FALSE

/// We keep running from whoever we are avoiding, not only from foes
/datum/amas_brain/pve/wizard/still_threatened_by(mob/living/threat)
	return ..() || avoiding(threat)

/**
 * Backs off from someone we cannot fight: a blink if our magic still works, else on foot, and leaves them alone for a
 * while. Returns TRUE if we are getting away.
 *
 * Already running from them, we keep running. A failed try waits AMAS_PVE_WIZARD_DISENGAGE_GAP before the next, however
 * it is called. The line about antimagic is said once, when the suppression starts (run_mouth()), so this one only
 * speaks if the bark gap allows. Snapshot 128: the escape ended the tick it started and restarted 43 times, with a forced
 * line each time.
 */
/datum/amas_brain/pve/wizard/proc/disengage(mob/living/foe)
	var/datum/amas_task/flee/running = current_task
	if(istype(running) && running.threat_ref?.resolve() == foe)
		return TRUE
	if(world.time < next_disengage_at)
		return FALSE
	next_disengage_at = world.time + AMAS_PVE_WIZARD_DISENGAGE_GAP
	for(var/datum/weakref/person_ref as anything in avoided.Copy())
		if(avoided[person_ref] <= world.time || isnull(person_ref.resolve()))
			avoided -= person_ref
	avoided[WEAKREF(foe)] = world.time + AMAS_PVE_WIZARD_AVOID_TIME
	if(istype(current_task, /datum/amas_task/pve_fight))
		end_task()
	if(!silenced() && blink_away(foe))
		log_activity("Blinked away from [foe]: [blocks_magic(foe) ? "they are protected from magic" : "my magic cannot reach them"].")
		return TRUE
	var/datum/amas_task/flee/flee = new(src)
	flee.threat_ref = WEAKREF(foe)
	if(!flee.pick_target())
		qdel(flee)
		return FALSE
	var/list/reasons = list()
	if(silenced())
		reasons += "my magic is suppressed"
	if(blocks_magic(foe))
		reasons += "[foe] is protected from magic"
	log_activity("Backing off from [foe][length(reasons) ? ": [english_list(reasons)]" : ""].")
	bark("antimagic")
	give_task(flee)
	return TRUE

/**
 * Recreational vandalism: with nobody to hurt and nothing better to do, the wizard wrecks something for fun. A fireball
 * or spell cards from a safe distance, or a staff, blade or boot up close. Never anything near space, so it does not
 * vent the room and itself with it.
 */
/datum/amas_task/wizard_vandalize
	name = "Vandalising"
	/// Whether we already did our damage
	var/done = FALSE

/datum/amas_task/wizard_vandalize/pick_target()
	var/datum/amas_brain/pve/wizard/wizard = brain
	if(world.time < wizard.next_vandal_at || !wizard.departed || wizard.lying_low() || wizard.pick_foe())
		return FALSE
	var/static/list/vandal_targets = typecacheof(list(
		/obj/machinery/vending,
		/obj/machinery/computer/arcade,
		/obj/item/kirbyplants,
		/obj/structure/sink,
	))
	var/list/choices = list()
	for(var/obj/thing in view(AMAS_WITNESS_RANGE, wizard.body))
		if(!is_type_in_typecache(thing, vandal_targets) || !isturf(thing.loc) || thing.resistance_flags & INDESTRUCTIBLE)
			continue
		if(amas_rune_spot_vents(get_turf(thing)))
			continue
		choices += thing
	if(!length(choices))
		// Nothing worth breaking here; look again later
		wizard.next_vandal_at = world.time + AMAS_PVE_WIZARD_VANDAL_RETRY
		return FALSE
	target = pick(choices)
	return TRUE

/datum/amas_task/wizard_vandalize/still_needed()
	var/obj/thing = target
	return !done && !QDELETED(thing) && isturf(thing.loc)

/// A fireball or spell cards from far enough off not to catch ourselves
/datum/amas_task/wizard_vandalize/act_from_range(mob/living/worker)
	var/datum/amas_brain/pve/wizard/wizard = brain
	var/distance = get_dist(worker, target)
	if(distance < AMAS_PVE_WIZARD_FIREBALL_SAFE_RANGE || !(target in view(AMAS_WITNESS_RANGE, worker)))
		return FALSE
	for(var/spell_type in shuffle(list(/datum/action/cooldown/spell/pointed/projectile/fireball, /datum/action/cooldown/spell/pointed/projectile/spell_cards)))
		if(!wizard.spell_ready(spell_type))
			continue
		wizard.stop_moving()
		if(wizard.cast(spell_type, target))
			wizard.cast_bark(spell_type)
			finish(wizard)
			return TRUE
	return FALSE

/datum/amas_task/wizard_vandalize/do_job(mob/living/worker)
	var/datum/amas_brain/pve/wizard/wizard = brain
	var/obj/thing = target
	var/obj/item/weapon = wizard.melee_weapon()
	worker.set_combat_mode(TRUE)
	if(weapon && wizard.take_in_hand(weapon))
		wizard.wield(weapon)
		worker.face_atom(thing)
		weapon.melee_attack_chain(worker, thing)
	else
		// No weapon: a good kick, the way a player in combat mode would boot it
		worker.face_atom(thing)
		worker.do_attack_animation(thing, ATTACK_EFFECT_KICK)
		playsound(thing, 'sound/effects/bang.ogg', 50, TRUE)
		worker.visible_message(span_danger("[worker] kicks [thing]!"))
		thing.take_damage(AMAS_PVE_WIZARD_KICK_DAMAGE, BRUTE, MELEE, TRUE, get_dir(worker, thing), 0)
	finish(wizard)

/datum/amas_task/wizard_vandalize/proc/finish(datum/amas_brain/pve/wizard/wizard)
	done = TRUE
	wizard.next_vandal_at = world.time + rand(AMAS_PVE_WIZARD_VANDAL_GAP_MIN, AMAS_PVE_WIZARD_VANDAL_GAP_MAX)
	wizard.log_activity("Vandalised [target] for fun.")
	if(prob(40))
		wizard.bark("taunt")

/datum/amas_task/wizard_vandalize/describe()
	return "wrecking [target] in [get_area_name(target, TRUE)] for fun"

/datum/amas_task/wizard_vandalize/brief()
	return "Vandalising"

/**
 * Shut in on the station, we get ourselves out before anything else: Knock if a shut door is close enough, then Teleport,
 * which may spend the scroll's last charge since this is a rescue, then a jaunt or a blink. Round two of snapshot 128:
 * the wizard called the crew for help twice before trying any of these.
 */
/datum/amas_brain/pve/wizard/get_out_own_way(list/exits)
	if(..())
		return TRUE
	if(body.stat != STABLE || HAS_TRAIT(body, TRAIT_INCAPACITATED))
		return FALSE
	var/datum/action/cooldown/spell/aoe/knock/knock = known_spell(/datum/action/cooldown/spell/aoe/knock)
	if(knock?.IsAvailable(feedback = FALSE))
		for(var/obj/machinery/door/door as anything in exits)
			if(QDELETED(door) || !door.density || get_dist(body, door) > knock.aoe_radius)
				continue
			if(cast(/datum/action/cooldown/spell/aoe/knock))
				log_activity("Shut in at [get_area_name(body, TRUE)]. Cast Knock to get out.")
				return TRUE
			break
	if(teleport_to(far_area_name(), spare_scroll = FALSE))
		log_activity("Shut in. Teleported out.")
		return TRUE
	if(cast(/datum/action/cooldown/spell/jaunt/ethereal_jaunt) || blink_away(rescue = TRUE))
		log_activity("Shut in. Slipped out by magic.")
		return TRUE
	return FALSE
