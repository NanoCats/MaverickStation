/**
 * PVE antagonists: AI-run stand-ins for antagonist roles, for when no player takes the role.
 *
 * They run on the same body layer as AMAS units (pathing, combat skill, aim and reflexes), but they are not AMAS staff.
 * They are kept off the AMAS rosters, so AMAS treats them like any person: it sees what they wear, reports their crimes,
 * fights back when they attack and sends security after them. Each antagonist is a brain subtype with its own tasks.
 *
 * Their allegiance is the opposing force, so none of the crew's decisions run for them: no reports, no department radio,
 * no Robotics, no heads' orders. Where a decision depends on whose side a unit is on, this type has its own answer.
 * See amas/allegiance.dm.
 *
 * Fighting comes first. Anyone of another faction who attacks a PVE body, or gets in the way of its goal, is a foe. A
 * foe in sight is shot with whatever gun the body has ready, or hit with its best weapon up close.
 */
/datum/amas_brain/pve
	name = "PVE antagonist"
	answers_to_law = TRUE
	can_doze = FALSE
	department = DEPARTMENT_UNASSIGNED
	/// Bodies in this faction leave each other alone
	var/pve_faction = "hostile"
	/// Whether a body of the crew in sight counts as a foe even when it has done nothing to us
	var/attacks_on_sight = FALSE
	/// Foes, by weakref, and when we stop holding a grudge
	var/list/foes = list()
	/// world.time we next look around for someone to fight
	var/next_foe_scan = 0
	/// world.time we next check whether we are standing on the station proper, and look for a way aboard if not
	var/next_foothold_check = 0
	/// Whether we already noted that we found no way aboard from where we are
	var/noted_no_way_aboard = FALSE
	/// The radio channel our own side talks on, like the Syndicate channel. Null: we have nobody to call.
	var/side_channel
	/// Our own set of spoken lines, by name. Null speaks like the crew, which suits a changeling in disguise. With a set
	/// named, a key it has no line for says nothing. See pve_line_pool().
	var/pve_lines

/datum/amas_brain/pve/Destroy()
	foes = null
	GLOB.amas_pve_brains -= body
	return ..()

/// Not AMAS staff: kept off the rosters, so the rest of AMAS sees a person, not a colleague
/datum/amas_brain/pve/register_body()
	watch_attacks()

/// Looks like a person, not a unit: no program readout on examine
/datum/amas_brain/pve/on_body_examined(datum/source, mob/user, list/examine_list)
	return

/**
 * Where we go aboard the emergency shuttle. The crew gets aboard when it docks; we board only when our own objective
 * calls for it, and a subtype that wants out that way returns a spot (AMAS_EVAC_SEAT). Boarding itself is shared.
 */
/datum/amas_brain/pve/evac_role()
	return null

/// Anyone who hits us is a foe, unless they are one of ours
/datum/amas_brain/pve/handle_attack(mob/living/offender, attack_flags)
	if(QDELETED(offender) || QDELETED(body) || is_ally(offender))
		return
	mark_foe(offender)

/**
 * Says something on our own side's channel, on a radio we carry that has it. Never the crew's channels, never the
 * common channel and never out loud: if we cannot reach our own side, nobody hears it. Returns TRUE if it went out.
 */
/datum/amas_brain/pve/proc/radio_own_side(message)
	if(isnull(side_channel) || body.stat != STABLE)
		return FALSE
	var/obj/item/radio/own = amas_own_radio(body)
	if(isnull(own) || !(side_channel in own.channels))
		return FALSE
	own.talk_into(body, message, side_channel)
	return TRUE

/// With our own pool of lines, we say only what it has for the key, and nothing for a crew line it lacks
/datum/amas_brain/pve/amas_line(key, list/fill, specific)
	if(isnull(pve_lines))
		return ..()
	var/list/pool = pve_line_pool(key)
	if(!length(pool))
		return ""
	return amas_fill_line(pick(pool), fill)

/// Our own lines for a key: by default the "key_[pve_lines]" pool in lines.dm. A subtype with its own file overrides this.
/datum/amas_brain/pve/proc/pve_line_pool(key)
	return GLOB.amas.lines["[key]_[pve_lines]"]

/// Called when we pick a fight with a foe, for a battle cry and the like
/datum/amas_brain/pve/proc/on_engage(mob/living/foe)
	return

/datum/amas_brain/pve/proc/is_ally(mob/living/other)
	var/datum/amas_brain/pve/other_brain = GLOB.amas_pve_brains[other]
	return other_brain?.pve_faction == pve_faction

/datum/amas_brain/pve/proc/mark_foe(mob/living/foe, duration = AMAS_PVE_GRUDGE_TIME)
	if(!isliving(foe) || foe == body || is_ally(foe))
		return
	foes[WEAKREF(foe)] = world.time + duration

/// An NPC antagonist runs from its own foes. They are kept in foes, not in the crew's hostility list.
/datum/amas_brain/pve/still_threatened_by(mob/living/threat)
	return is_foe(threat)

/// Whether this person is one to fight right now
/datum/amas_brain/pve/proc/is_foe(mob/living/person)
	if(QDELETED(person) || person == body || person.stat == DEAD || is_ally(person))
		return FALSE
	for(var/datum/weakref/foe_ref as anything in foes)
		if(foe_ref.resolve() == person)
			return foes[foe_ref] > world.time
	return attacks_on_sight && (ishuman(person) || iscyborg(person))

/// Adrift in space, we ask our own side for a pickup, if we have a channel to ask on
/datum/amas_brain/pve/call_for_pickup(turf/here)
	radio_own_side("Adrift near [get_area_name(here, TRUE)]. Need a pickup.")

/// Shut in, we ask our own side to get us out. Nobody on the station opens a door for us.
/datum/amas_brain/pve/ask_to_be_let_out(area/place, obj/machinery/door/door)
	radio_own_side("Shut in [place ? place.name : "here"]. Need a way out.")

/// Out in space or on a catwalk, "shut in" means we have not got aboard yet: climb in rather than wait at a door
/datum/amas_brain/pve/get_out_own_way(list/exits)
	return plan_way_in()

/**
 * Something in the way that the crew would ask engineering to clear: we have nobody to ask, so we break it. A blow with
 * whatever we would fight with, or a kick. Round two of snapshot 128: the wizard called Engineering about a plank
 * barricade and gave up.
 */
/datum/amas_brain/pve/break_through(atom/movable/blocker)
	if(!isobj(blocker) || (blocker.resistance_flags & INDESTRUCTIBLE) || !body.Adjacent(blocker) || body.stat != STABLE)
		return FALSE
	if(world.time < body.next_move)
		return TRUE
	var/obj/thing = blocker
	body.set_combat_mode(TRUE)
	body.face_atom(thing)
	var/obj/item/weapon = best_melee_weapon()
	if(weapon && take_in_hand(weapon))
		weapon.melee_attack_chain(body, thing)
	else
		body.do_attack_animation(thing, ATTACK_EFFECT_KICK)
		playsound(thing, 'sound/effects/bang.ogg', 50, TRUE)
		body.visible_message(span_danger("[body] kicks [thing]!"))
		thing.take_damage(AMAS_PVE_WIZARD_KICK_DAMAGE, BRUTE, MELEE, TRUE, get_dir(body, thing), 0)
	body.changeNext_move(CLICK_CD_MELEE)
	return TRUE

/**
 * Whether we still have to get aboard: on a station level but not on the station proper, out in space or on a catwalk
 * or hut that only space joins to the rest. Round two of snapshot 128: the changeling from the meat meteor stalked a
 * botanist from out in space, tried to walk to a transit tube and asked to be let out of space.
 */
/datum/amas_brain/pve/proc/needs_foothold()
	var/turf/here = get_turf(body)
	if(isnull(here) || !is_station_level(here.z))
		return FALSE
	var/area/place = get_area(here)
	if(!istype(place, /area/space) && !istype(place, /area/station))
		return FALSE
	return !amas_station_mainland(here)

/**
 * Off the station proper, we climb aboard before going after anyone, unless a foe is right on us. Returns TRUE if we
 * are climbing in.
 */
/datum/amas_brain/pve/proc/get_aboard_first()
	if(!needs_foothold())
		noted_no_way_aboard = FALSE
		return FALSE
	var/datum/amas_task/pve_fight/fight = current_task
	if(istype(fight) && fight.target && body.Adjacent(fight.target))
		return FALSE
	if(plan_way_in())
		noted_no_way_aboard = FALSE
		if(istype(fight))
			end_task()
		return TRUE
	// The search is not cheap, and nothing changes quickly out here
	next_foothold_check = world.time + AMAS_PVE_FOOTHOLD_RETRY
	if(!noted_no_way_aboard)
		noted_no_way_aboard = TRUE
		log_activity("Outside the station at [amas_note_where(body)] with no way aboard from here.")
	return FALSE

/// The foe in sight we should deal with first: one who can still fight back, the closest of them
/datum/amas_brain/pve/proc/pick_foe()
	var/mob/living/best
	var/best_score = INFINITY
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, body))
		if(!is_foe(person) || !worth_fighting(person))
			continue
		var/score = get_dist(body, person)
		// Someone stunned can wait
		if(HAS_TRAIT(person, TRAIT_INCAPACITATED))
			score += 10
		if(score < best_score)
			best_score = score
			best = person
	return best

/**
 * Whether a foe is one for a fight: still awake. Someone unconscious or in critical condition is no fight, so a fight
 * against them would end the moment it started. What happens to them is up to the goal tasks, like a wizard's finisher.
 */
/datum/amas_brain/pve/proc/worth_fighting(mob/living/person)
	return !IS_UNCONSCIOUS_OR_CRIT(person)

/// A foe in sight takes us off whatever we were doing, once we stand on the station proper
/datum/amas_brain/pve/check_urgent()
	. = ..()
	if(world.time >= next_foothold_check)
		next_foothold_check = world.time + AMAS_PVE_SCAN_INTERVAL
		if(get_aboard_first())
			return
	if(world.time < next_foe_scan || istype(current_task, /datum/amas_task/pve_fight))
		return
	next_foe_scan = world.time + AMAS_PVE_SCAN_INTERVAL
	for(var/datum/weakref/foe_ref as anything in foes)
		var/mob/living/old_foe = foe_ref.resolve()
		if(foes[foe_ref] <= world.time || QDELETED(old_foe))
			foes -= foe_ref
	var/mob/living/foe = pick_foe()
	if(isnull(foe))
		return
	var/datum/amas_task/pve_fight/fight = new(src)
	fight.target = foe
	log_activity("Engaging [foe].")
	give_task(fight)
	on_engage(foe)

/// Our best gun that can fire, reloading a ballistic one from spare magazines if we have to. Null if none.
/datum/amas_brain/pve/proc/ready_gun()
	var/list/guns = list()
	for(var/obj/item/gun/gun in body.held_items)
		guns += gun
	for(var/obj/item/gun/gun in body.get_all_contents())
		if(!(gun in guns) && !istype(gun.loc, /obj/item/mod/module))
			guns += gun
	for(var/obj/item/gun/gun as anything in guns)
		if(!gun_is_weapon(gun))
			continue
		if(istype(gun, /obj/item/gun/ballistic))
			pve_reload(gun)
		if(gun.can_shoot())
			return gun
	return null

/// Whether a gun is one to fight with. Subtypes leave out guns that would help a foe, like a staff of healing.
/datum/amas_brain/pve/proc/gun_is_weapon(obj/item/gun/gun)
	return TRUE

/// Puts a fresh magazine in a ballistic gun from what we carry
/datum/amas_brain/pve/proc/pve_reload(obj/item/gun/ballistic/gun)
	if(gun.can_shoot())
		return TRUE
	if(gun.internal_magazine || isnull(gun.accepted_magazine_type))
		return FALSE
	if(gun.magazine?.ammo_count())
		gun.rack(body)
		return gun.can_shoot()
	var/obj/item/ammo_box/magazine/fresh
	for(var/obj/item/ammo_box/magazine/mag in body.get_all_contents())
		if(mag != gun.magazine && istype(mag, gun.accepted_magazine_type) && mag.ammo_count())
			fresh = mag
			break
	if(isnull(fresh))
		return FALSE
	if(gun.magazine)
		var/obj/item/ammo_box/magazine/spent = gun.magazine
		gun.magazine = null
		spent.forceMove(body.drop_location())
	gun.magazine = fresh
	fresh.forceMove(gun)
	playsound(gun, gun.load_sound, gun.load_sound_volume, gun.load_sound_vary)
	gun.chamber_round()
	if(!gun.chambered)
		gun.rack(body)
	gun.update_appearance()
	body.visible_message(span_warning("[body] slaps a fresh magazine into [gun]."))
	return gun.can_shoot()

/// Takes an item into a hand, freeing one first. Returns TRUE if it is in hand.
/datum/amas_brain/pve/proc/take_in_hand(obj/item/item)
	if(item in body.held_items)
		var/hand = body.get_held_index_of_item(item)
		if(hand && body.active_hand_index != hand)
			body.swap_hand(hand)
		return TRUE
	if(!free_a_hand())
		return FALSE
	if(item.loc?.atom_storage)
		item.loc.atom_storage.attempt_remove(item, body.drop_location())
	if(!body.put_in_hands(item))
		return FALSE
	var/hand = body.get_held_index_of_item(item)
	if(hand && body.active_hand_index != hand)
		body.swap_hand(hand)
	return TRUE

/// One attack on a foe: a shot if we have a clear one, else a blow up close. Returns TRUE if an attack is under way.
/datum/amas_brain/pve/proc/attack_foe(mob/living/foe)
	body.set_combat_mode(TRUE)
	var/obj/item/gun/gun = ready_gun()
	if(gun && get_dist(body, foe) > 1 && amas_clear_shot(body, foe) && take_in_hand(gun))
		return shoot_with(gun, foe, "(PVE [name])")
	if(!body.Adjacent(foe))
		return FALSE
	// Up close, a real weapon. Something improvised only when we have no gun ready, which beats it point blank.
	var/obj/item/weapon = melee_weapon()
	if(weapon && (isnull(gun) || amas_is_real_weapon(weapon)) && take_in_hand(weapon))
		return hit_with(weapon, foe, "(PVE [name])")
	if(gun && take_in_hand(gun))
		return shoot_with(gun, foe, "(PVE [name])")
	return attack_when_ready(foe, CALLBACK(src, PROC_REF(punch_now), WEAKREF(foe)))

/// Whether we can attack this foe from where we stand. A gun for most; a wizard has its spells.
/datum/amas_brain/pve/proc/has_ranged_attack(mob/living/foe)
	return !isnull(ready_gun())

/// The hardest hitting thing we carry that is not a gun. Subtypes with a better idea (an arm blade) override this.
/datum/amas_brain/pve/proc/melee_weapon()
	return best_melee_weapon()

/// Every PVE brain by its body, so faction checks need not go through the AMAS rosters
GLOBAL_LIST_EMPTY(amas_pve_brains)

/datum/amas_brain/pve/New(mob/living/new_body, atom/new_home, datum/amas_watchdog/new_assignment, datum/job/new_job)
	GLOB.amas_pve_brains[new_body] = src
	return ..()

/**
 * Fighting a foe: shooting from where we stand when we can, closing in when we cannot. It lasts while the foe is up
 * and we can find them.
 */
/datum/amas_task/pve_fight
	name = "Fighting"
	continuous = TRUE
	/// world.time we last saw our foe
	var/last_seen_at = 0

/datum/amas_task/pve_fight/New(datum/amas_brain/new_brain)
	. = ..()
	last_seen_at = world.time

/datum/amas_task/pve_fight/pick_target()
	return FALSE

/datum/amas_task/pve_fight/still_needed()
	var/mob/living/foe = target
	var/datum/amas_brain/pve/hostile = brain
	if(QDELETED(foe) || foe.stat == DEAD || foe.z != brain.body.z || !hostile.is_foe(foe))
		return FALSE
	// Someone down for good is no longer a fight. The goal tasks decide what happens to them.
	if(!hostile.worth_fighting(foe))
		return FALSE
	if(foe in view(AMAS_WITNESS_RANGE, brain.body))
		last_seen_at = world.time
		return TRUE
	return world.time - last_seen_at < AMAS_PVE_LOSE_TRACK_TIME

/**
 * Shoots when we have a clear shot. Close by, we stand and shoot. Further off we keep closing in as we shoot, so a foe
 * who runs does not get away while we stand still: the lone operative chasing the captain stopped for every shot.
 * Without a shot we walk up to them.
 */
/datum/amas_task/pve_fight/act_from_range(mob/living/worker)
	var/mob/living/foe = target
	if(get_dist(worker, foe) <= 1)
		return FALSE
	var/datum/amas_brain/pve/hostile = brain
	if(!(foe in view(AMAS_WITNESS_RANGE, worker)) || !amas_clear_shot(worker, foe) || !hostile.has_ranged_attack(foe))
		return FALSE
	if(get_dist(worker, foe) > AMAS_PVE_STANDOFF_RANGE)
		hostile.head_to(foe)
	else
		hostile.stop_moving()
	hostile.attack_foe(foe)
	return TRUE

/datum/amas_task/pve_fight/do_job(mob/living/worker)
	var/datum/amas_brain/pve/hostile = brain
	hostile.attack_foe(target)

/datum/amas_task/pve_fight/describe()
	return "fighting [target] in [get_area_name(brain.body, TRUE)]"

/datum/amas_task/pve_fight/brief()
	return "Fighting [target]"
