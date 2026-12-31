/**
 * Going loud: when an antagonist stops hiding, everyone sees its banner and hears its music.
 *
 * alert_threat_loud() is the one call. It puts up the antagonist's preset banner under the id "threat_[preset]", and
 * keeps track of who is behind it. Several of the same kind share one banner. When the last of them dies or is
 * deleted, the banner turns into a green THREAT NEUTRALIZED for a moment. One that does nothing for
 * ALERT_THREAT_QUIET_TIME has its banner taken down quietly, and the next thing it does puts it back.
 *
 * It is no divining rod: someone has to have seen the threat. NPC antagonists give themselves away easily, players only
 * when they do something blatant in front of a witness (alert_threat_witnessed()).
 * - NPC wizard: the Wizard Federation's announcement. A player wizard: casting a spell, or attacking
 *   someone, in view of a witness.
 * - NPC changeling: going loud: seen at work, attacked, or breaking out of restraints. Any changeling:
 *   growing a weapon or armour, absorbing someone or bursting into a headslug, in view of a witness.
 * - NPC lone operative and nightmare: their first fight. A player nuclear operative or
 *   nightmare: attacking someone in view of a witness.
 * - NPC voidwalker: its first blow on someone. A player voidwalker: a blow in view of a witness.
 * - Blob: the level 5 biohazard announcement.
 * - Fleshmind: its first level up, which it announces.
 * - The nuke: arming it puts up a blue countdown, disarming it a green one.
 * Doing anything while loud keeps the banner up. Once it has gone quiet, only another of these puts it back.
 */

/datum/controller/subsystem/amas
	/// Every antagonist kind that went loud this round, by preset
	var/list/alert_threats = list()

/**
 * An antagonist went loud.
 *
 * * preset - its banner in alert_banner_presets(): "wizard", "changeling" and so on
 * * source - who or what it is. The banner stays while it is around, and turns green when it dies or is deleted.
 * * goes_quiet - whether its banner comes down after ALERT_THREAT_QUIET_TIME of doing nothing. Off for things that do not
 *   move or fight, like a blob or the fleshmind, which are loud for as long as they live.
 */
/proc/alert_threat_loud(preset, datum/source, goes_quiet = TRUE)
	var/list/presets = alert_banner_presets()
	if(isnull(SSamas) || isnull(presets[preset]) || QDELETED(source))
		return
	var/datum/alert_threat/threat = SSamas.alert_threats[preset]
	if(isnull(threat))
		threat = new(preset)
		SSamas.alert_threats[preset] = threat
	threat.goes_quiet = goes_quiet
	threat.add_source(source)
	threat.raise()

/// Something stopped being a threat without dying, like a fleshmind whose last level fell
/proc/alert_threat_gone(preset, datum/source)
	var/datum/alert_threat/threat = SSamas?.alert_threats[preset]
	threat?.source_down(source)

/datum/alert_threat
	/// Its preset, and the end of its banner's id
	var/preset
	/// Who is behind it and still up, by weakref
	var/list/datum/weakref/live = list()
	/// Everyone who was ever behind it, by weakref, so a revival can put the banner back
	var/list/datum/weakref/known = list()
	/// When it last did anything
	var/last_active = 0
	/// Whether its banner comes down after a while of doing nothing
	var/goes_quiet = TRUE
	/// Whether its banner is up
	var/raised = FALSE

/datum/alert_threat/New(new_preset)
	. = ..()
	preset = new_preset

/datum/alert_threat/proc/banner_id()
	return "threat_[preset]"

/datum/alert_threat/proc/add_source(datum/source)
	var/datum/weakref/source_ref = WEAKREF(source)
	var/mob/living/living_source = source
	if(!(source_ref in live) && !(istype(living_source) && living_source.stat == DEAD))
		live += source_ref
	if(source_ref in known)
		return
	known += source_ref
	RegisterSignal(source, COMSIG_QDELETING, PROC_REF(on_source_deleted))
	if(isliving(source))
		RegisterSignal(source, COMSIG_LIVING_DEATH, PROC_REF(on_source_died))
		RegisterSignals(source, list(COMSIG_MOB_APPLY_DAMAGE, COMSIG_MOB_FIRED_GUN, COMSIG_MOB_CAST_SPELL, COMSIG_HOSTILE_POST_ATTACKINGTARGET), PROC_REF(on_source_active))

/// Puts the banner up, or keeps it up, and starts the clock on going quiet
/datum/alert_threat/proc/raise()
	if(!length(live))
		return
	last_active = world.time
	if(!raised)
		raised = TRUE
		SSamas.clear_alert_banner("threat_neutralized")
		show_alert_preset(preset, banner_id())
		log_game("Alert banner: [preset] went loud.")
	if(goes_quiet)
		addtimer(CALLBACK(src, PROC_REF(check_quiet)), ALERT_THREAT_QUIET_TIME + 1, TIMER_UNIQUE | TIMER_OVERRIDE)

/// Doing anything while loud keeps the banner up. It does not put a banner back that went quiet: being seen does that.
/datum/alert_threat/proc/on_source_active(datum/source)
	SIGNAL_HANDLER
	if(raised)
		last_active = world.time

/datum/alert_threat/proc/check_quiet()
	if(!raised || !goes_quiet)
		return
	if(world.time - last_active < ALERT_THREAT_QUIET_TIME)
		addtimer(CALLBACK(src, PROC_REF(check_quiet)), ALERT_THREAT_QUIET_TIME - (world.time - last_active) + 1, TIMER_UNIQUE | TIMER_OVERRIDE)
		return
	raised = FALSE
	clear_alert_banner(banner_id())
	log_game("Alert banner: [preset] went quiet.")

/datum/alert_threat/proc/on_source_died(datum/source)
	SIGNAL_HANDLER
	source_down(source)

/datum/alert_threat/proc/on_source_deleted(datum/source)
	SIGNAL_HANDLER
	source_down(source)
	known -= WEAKREF(source)

/// One of them is down. With the last of them down, the banner turns green.
/datum/alert_threat/proc/source_down(datum/source)
	live -= WEAKREF(source)
	if(length(live))
		return
	var/was_raised = raised
	raised = FALSE
	clear_alert_banner(banner_id())
	if(was_raised)
		show_alert_preset("neutralized", "threat_neutralized")
		log_game("Alert banner: [preset] neutralized.")

/**
 * Whether anyone besides the actor and their victim can see the actor: a conscious person who is not blind, or a
 * working cyborg. A camera does not count; AMAS security learns from cameras its own way.
 */
/proc/alert_threat_witnessed(mob/living/actor, mob/living/victim)
	if(QDELETED(actor))
		return FALSE
	for(var/mob/living/onlooker in viewers(AMAS_WITNESS_RANGE, actor))
		if(onlooker == actor || onlooker == victim || onlooker.stat == DEAD || IS_UNCONSCIOUS_OR_CRIT(onlooker))
			continue
		if(ishuman(onlooker))
			var/mob/living/carbon/human/person = onlooker
			if(!person.is_blind())
				return TRUE
		else if(iscyborg(onlooker))
			return TRUE
	return FALSE

/// The actor did something blatant: goes loud if someone saw it
/proc/alert_threat_seen(preset, mob/living/actor, mob/living/victim)
	if(alert_threat_witnessed(actor, victim))
		alert_threat_loud(preset, actor)

/**
 * Watches a player antagonist's body for something blatant done in front of a witness: attacking someone, shooting,
 * and for a wizard, casting a spell. Added by the antagonist datum, so it follows them into a new body.
 */
/datum/component/alert_watch
	/// Their banner in alert_banner_presets()
	var/preset
	/// Whether casting any spell gives them away
	var/spells_give_away = FALSE

/datum/component/alert_watch/Initialize(new_preset, new_spells_give_away = FALSE)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	preset = new_preset
	spells_give_away = new_spells_give_away

/datum/component/alert_watch/RegisterWithParent()
	RegisterSignal(parent, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_item_attack))
	RegisterSignal(parent, COMSIG_LIVING_UNARMED_ATTACK, PROC_REF(on_unarmed_attack))
	RegisterSignal(parent, COMSIG_MOB_FIRED_GUN, PROC_REF(on_fired_gun))
	if(spells_give_away)
		RegisterSignal(parent, COMSIG_MOB_CAST_SPELL, PROC_REF(on_cast_spell))

/datum/component/alert_watch/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_MOB_ITEM_ATTACK, COMSIG_LIVING_UNARMED_ATTACK, COMSIG_MOB_FIRED_GUN, COMSIG_MOB_CAST_SPELL))

/datum/component/alert_watch/proc/on_item_attack(datum/source, mob/living/target, mob/living/user)
	SIGNAL_HANDLER
	if(isliving(target) && target != parent)
		alert_threat_seen(preset, parent, target)

/datum/component/alert_watch/proc/on_unarmed_attack(datum/source, atom/target, proximity_flag, list/modifiers)
	SIGNAL_HANDLER
	var/mob/living/attacker = parent
	if(proximity_flag && attacker.combat_mode && isliving(target) && target != parent)
		alert_threat_seen(preset, parent, target)

/datum/component/alert_watch/proc/on_fired_gun(datum/source, obj/item/gun/gun, atom/target)
	SIGNAL_HANDLER
	alert_threat_seen(preset, parent, isliving(target) ? target : null)

/datum/component/alert_watch/proc/on_cast_spell(datum/source, datum/action/cooldown/spell/spell, atom/cast_on)
	SIGNAL_HANDLER
	alert_threat_seen(preset, parent, isliving(cast_on) && cast_on != parent ? cast_on : null)

/datum/antagonist/wizard/apply_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/body = mob_override || owner?.current
	if(isliving(body))
		body.AddComponent(/datum/component/alert_watch, "wizard", TRUE)

/datum/antagonist/wizard/remove_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/body = mob_override || owner?.current
	qdel(body?.GetComponent(/datum/component/alert_watch))

/datum/antagonist/nukeop/apply_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/body = mob_override || owner?.current
	if(isliving(body))
		body.AddComponent(/datum/component/alert_watch, "lone_op")

/datum/antagonist/nukeop/remove_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/body = mob_override || owner?.current
	qdel(body?.GetComponent(/datum/component/alert_watch))

/datum/antagonist/nightmare/apply_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/body = mob_override || owner?.current
	if(isliving(body))
		body.AddComponent(/datum/component/alert_watch, "nightmare")

/datum/antagonist/nightmare/remove_innate_effects(mob/living/mob_override)
	. = ..()
	var/mob/living/body = mob_override || owner?.current
	qdel(body?.GetComponent(/datum/component/alert_watch))

/**
 * A changeling gives itself away by what grows out of it: a weapon or armour, absorbing someone, or bursting into a
 * headslug. Absorbing and the headslug count as they start, since both take the changeling out of sight after.
 */
/datum/action/changeling/try_to_sting(mob/living/user, mob/living/target)
	var/obvious_from_the_start = istype(src, /datum/action/changeling/absorb_dna) || istype(src, /datum/action/changeling/headcrab)
	if(obvious_from_the_start && can_sting(user, target))
		alert_threat_seen("changeling", user, target)
	. = ..()
	if(QDELETED(user))
		return
	var/datum/action/changeling/weapon/weapon_power = src
	if(istype(weapon_power) && (locate(weapon_power.weapon_type) in user.held_items))
		alert_threat_seen("changeling", user)
		return
	var/datum/action/changeling/suit/suit_power = src
	if(istype(suit_power) && ishuman(user))
		var/mob/living/carbon/human/person = user
		if(istype(person.wear_suit, suit_power.suit_type))
			alert_threat_seen("changeling", user)

/// An NPC wizard goes loud with the Federation's announcement. A player's announcement is their own choice and gives
/// nothing away by itself; their spells do, when someone sees them.
/datum/amas_brain/pve/wizard/announce()
	var/had_announced = announced
	. = ..()
	if(!had_announced && announced)
		alert_threat_loud("wizard", body)

/// An NPC changeling's banner goes up when it goes loud
/datum/amas_brain/pve/changeling/go_loud(reason)
	var/was_loud = loud
	. = ..()
	if(!was_loud && loud)
		alert_threat_loud("changeling", body)

/// An NPC lone operative or nightmare goes loud when it picks its first fight
/datum/amas_brain/pve/lone_operative/on_engage(mob/living/foe)
	. = ..()
	alert_threat_loud("lone_op", body)

/datum/amas_brain/pve/nightmare/on_engage(mob/living/foe)
	. = ..()
	alert_threat_loud("nightmare", body)

/// A voidwalker's blow on someone gives it away: at once for one the game runs, in front of a witness for a player's
/mob/living/basic/voidwalker/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(alert_on_attack))

/mob/living/basic/voidwalker/proc/alert_on_attack(datum/source, atom/target, result)
	SIGNAL_HANDLER
	if(!ishuman(target))
		return
	if(isnull(client) && isnull(mind?.key))
		alert_threat_loud("voidwalker", src)
	else
		alert_threat_seen("voidwalker", src, target)

/// The blob goes loud with the level 5 biohazard announcement
/mob/eye/blob/process()
	var/had_announced = has_announced
	. = ..()
	if(!had_announced && has_announced && !QDELETED(src))
		alert_threat_loud("blob", src, goes_quiet = FALSE)

/// The fleshmind goes loud the first time it grows a level, and is gone when its last level falls
/datum/fleshmind_controller/level_up()
	. = ..()
	alert_threat_loud("fleshmind", src, goes_quiet = FALSE)

/datum/fleshmind_controller/level_down()
	. = ..()
	if(level <= 0)
		alert_threat_gone("fleshmind", src)

/// Arming a nuke puts up a countdown for everyone
/obj/machinery/nuclearbomb/arm_nuke(mob/armer)
	. = ..()
	if(istype(src, /obj/machinery/nuclearbomb/beer) || !timing)
		return
	clear_alert_banner("nuke_disarmed")
	show_alert_preset("nuke_armed", "nuke_[REF(src)]", countdown = get_time_left() SECONDS)

/obj/machinery/nuclearbomb/disarm_nuke(mob/disarmer)
	. = ..()
	if(isnull(SSamas.alert_banners["nuke_[REF(src)]"]))
		return
	clear_alert_banner("nuke_[REF(src)]")
	show_alert_preset("nuke_disarmed")

/obj/machinery/nuclearbomb/Destroy()
	clear_alert_banner("nuke_[REF(src)]")
	return ..()
