/**
 * The PVE space wizard: when nobody takes the space wizard role, the game runs one.
 *
 * Its goal is leadership's: complete the grand rituals, and kill anyone who gets in its way.
 *
 * It plays the role the way the wizard guide teaches a player to. It wakes in the Wizard Den, buys a loadout from its own
 * spellbook, looks around for a while and reads its scroll of teleportation to get aboard. On the station it goes to the
 * area its Grand Ritual points at, picks a spot where the rune will not blow a wall out into space, draws the rune and
 * chants the three steps. Each finished rune points it at the next area. At the seventh it picks a grand finale.
 *
 * Everything goes through the real systems: spells are cast through their own checks (cooldowns, robes, hands, antimagic),
 * the rune through the Grand Ritual action and the rune's own invocation, and the scroll and the Teleport spell through
 * their own casts. Lose the robes and the robed spells stop working, as they would for a player. It goes back for them.
 *
 * It is a chaos agent and needs no reason to kill: anyone who comes near it is fair game, and it finishes off whoever it
 * puts down. It goes first for whoever is armed and attacking it, then officers, then whoever else is closest. How close
 * someone has to come before it bothers with them is rolled once per wizard. It casts what fits the moment:
 * magic missile on a crowd, fireballs from a safe distance, a smite or a hulk's fists up close, repulse or blink when it
 * is mobbed, an EMP for cyborgs and androids. Hurt badly, it gets away by jaunt, blink or teleport, lies low for a while
 * and goes back to its rituals. Its reflexes and aim come from the AMAS skill roll, so how well it does changes from
 * wizard to wizard.
 */
/datum/amas_brain/pve/wizard
	name = "Wizard"
	pve_faction = "wizard"
	pve_lines = "wizard"
	task_types = list(
		/datum/amas_task/wizard_regear,
		/datum/amas_task/wizard_lie_low,
		/datum/amas_task/wizard_finish_off,
		/datum/amas_task/wizard_invoke_rune,
		/datum/amas_task/wizard_draw_rune,
		/datum/amas_task/wizard_vandalize,
		/datum/amas_task/patrol,
	)
	/// What we bought from the spellbook, by name, for logs and admins
	var/loadout
	/// Rituals we saved points for, by entry type, cast once we have been aboard a little while
	var/list/pending_rituals = list()
	/// world.time we cast our saved Rituals
	var/ritual_at = 0
	/// Below this share of our health we get away from the fight, rolled once so wizards differ
	var/flee_health = 0.4
	/// Anyone closer than this is fair game, attacking us or not. Rolled once, so some wizards are bloodier than others.
	var/prey_range = 4
	/// Whether we have left the den for the station
	var/departed = FALSE
	/// world.time we read the scroll and leave the den
	var/depart_at = 0
	/// world.time until which we keep our head down after getting away
	var/lie_low_until = 0
	/// world.time we next look for a defensive spell to cast
	var/next_spell_check = 0
	/// Our own hat and robe, so we know them when we lost them
	var/datum/weakref/hat_ref
	var/datum/weakref/robe_ref
	/// The spot picked for the next rune, and the area it was picked for
	var/datum/weakref/rune_spot_ref
	var/rune_spot_area
	/// world.time we may Blink again. Blink is for getting out of a corner, not for getting around.
	var/next_blink_at = 0
	/// world.time we next try to get back aboard when out in space
	var/next_rescue_at = 0
	/// world.time we may shout again
	var/next_bark_at = 0
	/// world.time we may yelp again when hit
	var/next_hurt_at = 0
	/// world.time we next taunt anyone in sight when not fighting
	var/next_taunt_at = 0
	/// Officers we already mocked, by weakref
	var/list/mocked_officers = list()
	/// Rival wizards we already called out, by weakref
	var/list/called_out_rivals = list()
	/// People our magic cannot touch, by weakref, and until when we leave them alone
	var/list/avoided = list()
	/// world.time we may wreck something for fun again
	var/next_vandal_at = 0
	/// Whether our magic was suppressed last time we looked, so we complain once when it goes
	var/was_silenced = FALSE
	/// world.time we may try to back off again after a try, so a failed escape is not retried every tick
	var/next_disengage_at = 0
	/// Whether the Wizard Federation has announced us
	var/announced = FALSE
	/// Whether we have said our last words
	var/said_last_words = FALSE

/datum/amas_brain/pve/wizard/New(mob/living/new_body, atom/new_home, datum/amas_watchdog/new_assignment, datum/job/new_job)
	flee_health = AMAS_PVE_WIZARD_FLEE_HEALTH_MIN + rand() * (AMAS_PVE_WIZARD_FLEE_HEALTH_MAX - AMAS_PVE_WIZARD_FLEE_HEALTH_MIN)
	prey_range = rand(AMAS_PVE_WIZARD_PREY_RANGE_MIN, AMAS_PVE_WIZARD_PREY_RANGE_MAX)
	return ..()

/datum/amas_brain/pve/wizard/Destroy()
	mocked_officers = null
	called_out_rivals = null
	avoided = null
	hat_ref = null
	robe_ref = null
	rune_spot_ref = null
	return ..()

/// Buys a loadout and remembers our garb. A wizard put down on the station by an admin starts there; one in the den waits a little first.
/datum/amas_brain/pve/wizard/setup_body()
	. = ..()
	var/mob/living/carbon/human/wizard = body
	if(istype(wizard))
		if(istype(wizard.head, /obj/item/clothing/head/wizard))
			hat_ref = WEAKREF(wizard.head)
		if(istype(wizard.wear_suit, /obj/item/clothing/suit/wizrobe))
			robe_ref = WEAKREF(wizard.wear_suit)
	buy_loadout()
	if(in_den())
		depart_at = world.time + rand(AMAS_PVE_WIZARD_DEN_TIME_MIN, AMAS_PVE_WIZARD_DEN_TIME_MAX)
	else
		departed = TRUE
	ritual_at = max(depart_at, world.time) + rand(AMAS_PVE_WIZARD_RITUAL_DELAY_MIN, AMAS_PVE_WIZARD_RITUAL_DELAY_MAX)
	next_taunt_at = world.time + rand(AMAS_PVE_WIZARD_TAUNT_GAP_MIN, AMAS_PVE_WIZARD_TAUNT_GAP_MAX)
	// Put down on the station by an admin, there is no den to wait in: the Federation announces us at once
	if(departed)
		announce()

/// Whether we are still in the Wizard Den
/datum/amas_brain/pve/wizard/proc/in_den()
	return istype(get_area(body), /area/centcom/wizard_station)

/// Rolls a loadout from the whole spellbook and buys it, through the book's own purchase, the way a player's clicks do
/datum/amas_brain/pve/wizard/proc/buy_loadout()
	var/obj/item/spellbook/book = locate() in body.get_all_contents()
	if(isnull(book))
		log_activity("No spellbook to learn from.")
		return FALSE
	var/list/bought = roll_loadout(book)
	book.refunds_allowed = FALSE
	loadout = loadout_names(bought, book)
	var/ritual_note = length(pending_rituals) ? ", saving points for [loadout_names(pending_rituals, book)]" : ""
	log_activity("Learned [loadout][ritual_note].")
	log_game("PVE wizard [key_name(body)] learned [loadout][ritual_note] ([book.uses] points left).")
	return TRUE

/// Our Grand Ritual action
/datum/amas_brain/pve/wizard/proc/ritual()
	var/datum/antagonist/wizard/wizard_datum = IS_WIZARD(body)
	return wizard_datum?.ritual

/**
 * Whether the Grand Ritual is ready to draw the next rune, or will be by the time we get there. Until then we leave the
 * rune alone and roam, fight or vandalise. Round two of snapshot 128: the wizard teleported to the ritual area and
 * stood on the spot for 95 seconds waiting for the ritual to gather itself.
 */
/datum/amas_brain/pve/wizard/proc/ritual_ready_soon()
	var/datum/action/cooldown/grand_ritual/ritual = ritual()
	return ritual && ritual.next_use_time <= world.time + AMAS_PVE_WIZARD_RITUAL_LEAD

/// The rune we drew and have not finished, if any
/datum/amas_brain/pve/wizard/proc/current_rune()
	var/datum/action/cooldown/grand_ritual/ritual = ritual()
	var/obj/effect/grand_rune/rune = ritual?.rune?.resolve()
	return QDELETED(rune) ? null : rune

/// The spell of exactly this type that we know, or null. Item spells like the scroll's count while we hold the item.
/datum/amas_brain/pve/wizard/proc/known_spell(spell_type)
	for(var/datum/action/cooldown/spell/known in body.actions)
		if(known.type == spell_type)
			return known
	return null

/// Whether a spell of ours would go off now, through the same checks a player's click goes through
/datum/amas_brain/pve/wizard/proc/spell_ready(spell_type)
	var/datum/action/cooldown/spell/known = known_spell(spell_type)
	return known?.IsAvailable(feedback = FALSE)

/// Whether a spell of ours comes off its cooldown within this long, robes and all. For holding back instead of charging in.
/datum/amas_brain/pve/wizard/proc/spell_soon(spell_type, within = 8 SECONDS)
	var/datum/action/cooldown/spell/known = known_spell(spell_type)
	if(isnull(known))
		return FALSE
	if(known.next_use_time - world.time > within)
		return FALSE
	return known.can_cast_spell(feedback = FALSE)

/// Casts a spell at once, the way a player's click on its button (and on the target, for an aimed spell) would
/datum/amas_brain/pve/wizard/proc/cast(spell_type, atom/aim)
	var/datum/action/cooldown/spell/known = known_spell(spell_type)
	if(isnull(known) || !known.IsAvailable(feedback = FALSE))
		return FALSE
	if(known.click_to_activate)
		if(isnull(aim))
			return FALSE
		body.face_atom(aim)
		. = known.Trigger(body, NONE, aim)
	else
		. = known.Trigger(body)
	if(.)
		log_activity("Cast [known.name][aim && aim != body ? " at [aim]" : ""].")

/// Casts a spell at a foe once our reflexes allow, like a shot. Returns TRUE if it goes off now or very soon.
/datum/amas_brain/pve/wizard/proc/cast_on_foe(spell_type, mob/living/foe, aim_carefully = TRUE)
	if(!spell_ready(spell_type))
		return FALSE
	return attack_when_ready(foe, CALLBACK(src, PROC_REF(cast_now), spell_type, WEAKREF(foe), aim_carefully))

/datum/amas_brain/pve/wizard/proc/cast_now(spell_type, datum/weakref/foe_ref, aim_carefully)
	var/mob/living/foe = foe_ref.resolve()
	if(QDELETED(foe) || foe.z != body.z)
		return FALSE
	var/datum/action/cooldown/spell/known = known_spell(spell_type)
	if(isnull(known))
		return FALSE
	var/atom/aim = known.click_to_activate ? (aim_carefully ? aim_at(foe) : foe) : null
	if(!cast(spell_type, aim))
		return FALSE
	cast_bark(spell_type)
	log_combat(body, foe, "cast [known.name] at", null, "(PVE [name])")
	return TRUE

/// Whether we are a hulk right now, from Mutate
/datum/amas_brain/pve/wizard/proc/is_hulk()
	var/mob/living/carbon/human/wizard = body
	return istype(wizard) && wizard.dna?.check_mutation(/datum/mutation/hulk/wizardly)

/// Whether we still wear the hat and robe the robed spells need
/datum/amas_brain/pve/wizard/proc/wears_garb()
	var/mob/living/carbon/human/wizard = body
	if(!istype(wizard))
		return FALSE
	return istype(wizard.head, /obj/item/clothing/head/wizard) && istype(wizard.wear_suit, /obj/item/clothing/suit/wizrobe)

/// Our hat or robe, wherever they ended up, if they still exist and are not on us
/datum/amas_brain/pve/wizard/proc/lost_garb()
	var/list/lost = list()
	var/mob/living/carbon/human/wizard = body
	for(var/datum/weakref/garb_ref in list(hat_ref, robe_ref))
		var/obj/item/garb = garb_ref?.resolve()
		if(QDELETED(garb) || garb == wizard.head || garb == wizard.wear_suit)
			continue
		lost += garb
	return lost

/**
 * Who is fair game. Whoever attacked us, as for every PVE antagonist. Security, on sight. Anyone who comes up to our rune,
 * or who has our hat or robe. And anyone else who comes close: a wizard needs no reason.
 */
/datum/amas_brain/pve/wizard/is_foe(mob/living/person)
	. = ..()
	if(. || QDELETED(person) || person.stat == DEAD || person == body || is_ally(person))
		return
	if(!ishuman(person) && !iscyborg(person))
		return FALSE
	// Raging Mages: any other wizard is a rival for the station
	if(is_rival(person))
		return TRUE
	if(amas_is_officer(person))
		return TRUE
	var/obj/effect/grand_rune/rune = current_rune()
	if(rune && get_dist(person, rune) <= AMAS_PVE_WIZARD_RUNE_GUARD_RANGE)
		return TRUE
	for(var/obj/item/garb as anything in lost_garb())
		if(get(garb, /mob/living) == person)
			return TRUE
	return get_dist(body, person) <= prey_range

/**
 * Who to deal with first: whoever is armed and attacking us, then anyone attacking us, then officers, then whoever is
 * closest. Someone stunned waits until the ones on their feet are dealt with. Someone unconscious is no fight at all:
 * the finisher (wizard_finish_off) goes for them once nobody awake is left.
 */
/datum/amas_brain/pve/wizard/pick_foe()
	var/mob/living/best
	var/best_score = INFINITY
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, body))
		if(!is_foe(person) || !worth_fighting(person))
			continue
		// Someone our magic cannot touch, while we have nothing else to hit them with, we leave alone
		if(!can_fight_without_magic() && (avoiding(person) || silenced() || blocks_magic(person)))
			continue
		var/score = get_dist(body, person)
		// 1. Whatever threatens our life right now
		if(attacked_us(person))
			score -= 30
			if(amas_visibly_armed(person))
				score -= 10
		// 2. Rival wizards, players too
		else if(is_rival(person))
			score -= 20
		// 3. Everyone else, officers first
		else if(amas_is_officer(person))
			score -= 5
		if(HAS_TRAIT(person, TRAIT_INCAPACITATED))
			score += 40
		if(score < best_score)
			best_score = score
			best = person
	return best

/// Officers always come for a wizard, so it never walks the halls looking for trouble: it walks where it means to go
/datum/amas_brain/pve/wizard/get_patrol_area_types()
	var/list/patrol_area_types = list()
	for(var/area_type in GLOB.the_station_areas)
		if(ispath(area_type, /area/station/maintenance) || ispath(area_type, /area/station/hallway))
			patrol_area_types += area_type
	return patrol_area_types

/// With Knock we open any door we come to, so we plan our walks as if every door were ours
/datum/amas_brain/pve/wizard/get_path_access()
	if(known_spell(/datum/action/cooldown/spell/aoe/knock))
		return SSid_access.get_region_access_list(list(REGION_ALL_STATION))
	return ..()

/// In the den, we get ready and leave. In a jaunt, we drift away from our foes. Otherwise we think like any PVE antagonist.
/datum/amas_brain/pve/wizard/think()
	if(!departed)
		think_in_den()
		return
	if(istype(body.loc, /obj/effect/dummy/phased_mob))
		drift_in_jaunt()
		return
	if(!isturf(body.loc))
		return
	// Out in space we cannot walk anywhere, so all that matters is getting back
	if(stranded())
		get_back_aboard()
		return
	cast_rituals()
	if(move_loop)
		knock_if_blocked()
	return ..()

/// Whether we are out in space (or over a drop), where we cannot walk
/datum/amas_brain/pve/wizard/proc/stranded()
	var/turf/here = get_turf(body)
	return isspaceturf(here) || isopenspaceturf(here)

/// Gets us off space and back onto solid ground: a Blink if ground is close, else Teleport or the scroll, else a jaunt
/datum/amas_brain/pve/wizard/proc/get_back_aboard()
	if(world.time < next_rescue_at || body.stat != STABLE || HAS_TRAIT(body, TRAIT_INCAPACITATED))
		return
	next_rescue_at = world.time + AMAS_PVE_WIZARD_RESCUE_CHECK
	set_doing("Getting back aboard")
	if(blink_away(rescue = TRUE) || teleport_to(far_area_name() || arrival_area_name(), spare_scroll = FALSE) || cast(/datum/action/cooldown/spell/jaunt/ethereal_jaunt))
		bark("lost")
		log_activity("Out in space at [AREACOORD(body)]. Getting back aboard.")

/**
 * Blinks somewhere safe: solid ground we can stand and breathe on, and with a foe given, out of their reach. Blink lands
 * at random, so we only cast it when a safe spot is in range, and the spell then lands us only on one. Outside a rescue
 * from space, we wait a while between blinks.
 */
/datum/amas_brain/pve/wizard/proc/blink_away(mob/living/foe, rescue = FALSE)
	if(!rescue && world.time < next_blink_at)
		return FALSE
	var/datum/action/cooldown/spell/teleport/radius_turf/blink/blink = known_spell(/datum/action/cooldown/spell/teleport/radius_turf/blink)
	if(isnull(blink) || !blink.IsAvailable(feedback = FALSE))
		return FALSE
	var/spot_found = FALSE
	for(var/turf/spot as anything in RANGE_TURFS(blink.outer_tele_radius, body))
		if(get_dist(spot, body) <= blink.inner_tele_radius || !amas_safe_landing_spot(spot))
			continue
		if(foe && get_dist(spot, foe) < AMAS_PVE_WIZARD_BLINK_CLEARANCE)
			continue
		spot_found = TRUE
		break
	if(!spot_found)
		return FALSE
	var/turf/before = get_turf(body)
	blink.amas_safe_landing = TRUE
	blink.amas_land_away_from = foe ? WEAKREF(foe) : null
	cast(/datum/action/cooldown/spell/teleport/radius_turf/blink)
	blink.amas_safe_landing = FALSE
	blink.amas_land_away_from = null
	if(get_turf(body) == before)
		return FALSE
	next_blink_at = world.time + rand(AMAS_PVE_WIZARD_BLINK_GAP_MIN, AMAS_PVE_WIZARD_BLINK_GAP_MAX)
	return TRUE

/// Says one of our own lines for the key, not too often
/// Says one of our own lines for the key, not too often unless forced. Returns TRUE if we said something.
/datum/amas_brain/pve/wizard/proc/bark(key, force = FALSE)
	if((!force && world.time < next_bark_at) || body.stat == DEAD)
		return FALSE
	var/line = amas_line(key)
	if(!length(line))
		return FALSE
	next_bark_at = world.time + AMAS_PVE_WIZARD_BARK_GAP
	body.say(line, forced = "AMAS PVE wizard")
	return TRUE

/// Our lines are in wizard_lines.dm, not with the crew's
/datum/amas_brain/pve/wizard/pve_line_pool(key)
	return GLOB.amas_pve_wizard_lines[key]

/datum/amas_brain/pve/wizard/on_engage(mob/living/foe)
	bark("taunt")

/// The Wizard Federation tells the station we are coming. An AI wizard always lets it.
/datum/amas_brain/pve/wizard/proc/announce()
	if(announced)
		return
	announced = TRUE
	amas_wizard_federation_announce(null, body)

/// A shout as we cast an attack spell: one for the spell if it has its own, else any casting line
/datum/amas_brain/pve/wizard/proc/cast_bark(spell_type)
	if(!prob(AMAS_PVE_WIZARD_CAST_BARK_CHANCE))
		return
	var/static/list/own_lines = list(
		/datum/action/cooldown/spell/pointed/projectile/fireball = "cast_fireball",
		/datum/action/cooldown/spell/pointed/projectile/lightningbolt = "cast_lightning",
	)
	var/key = own_lines[spell_type]
	if(key && prob(60) && bark(key))
		return
	bark("cast")

/// Anyone hitting us gets an earful, now and then, within the same gap as every other line
/datum/amas_brain/pve/wizard/handle_attack(mob/living/offender, attack_flags)
	. = ..()
	if(QDELETED(body) || world.time < next_hurt_at || body.stat == DEAD || !prob(AMAS_PVE_WIZARD_HURT_BARK_CHANCE))
		return
	next_hurt_at = world.time + AMAS_PVE_WIZARD_HURT_GAP
	bark("hurt")

/// Mocks each officer who comes at us, once; taunts whoever is around now and then; and says our last words near the end
/datum/amas_brain/pve/wizard/proc/run_mouth()
	if(!departed || body.stat == DEAD)
		return
	if(!said_last_words && (body.health <= body.maxHealth * AMAS_PVE_WIZARD_LAST_WORDS_HEALTH || body.stat != STABLE))
		said_last_words = TRUE
		bark("last_words", force = TRUE)
		return
	var/silenced_now = silenced()
	if(silenced_now && !was_silenced)
		was_silenced = TRUE
		bark("antimagic", force = TRUE)
		return
	was_silenced = silenced_now
	for(var/mob/living/rival in view(AMAS_WITNESS_RANGE, body))
		if(!is_rival(rival))
			continue
		var/datum/weakref/rival_ref = WEAKREF(rival)
		if(rival_ref in called_out_rivals)
			continue
		called_out_rivals += rival_ref
		bark("rival", force = TRUE)
		return
	for(var/mob/living/officer in view(AMAS_PVE_WIZARD_OFFICER_RANGE, body))
		if(officer.stat != STABLE || !amas_is_officer(officer))
			continue
		var/datum/weakref/officer_ref = WEAKREF(officer)
		if(officer_ref in mocked_officers)
			continue
		mocked_officers += officer_ref
		bark("officer", force = TRUE)
		return
	if(world.time < next_taunt_at || body.stat != STABLE)
		return
	next_taunt_at = world.time + rand(AMAS_PVE_WIZARD_TAUNT_GAP_MIN, AMAS_PVE_WIZARD_TAUNT_GAP_MAX)
	for(var/mob/living/carbon/human/listener in view(AMAS_WITNESS_RANGE, body))
		if(listener != body && listener.stat == STABLE)
			bark("taunt")
			return

/// Last words we never got to say go out as a gasp. The brain hears of the death through watch_attacks().
/datum/amas_brain/pve/wizard/on_own_death()
	if(said_last_words || QDELETED(body))
		return
	said_last_words = TRUE
	var/line = amas_line("last_words")
	if(length(line))
		body.visible_message(span_warning("[body] gasps, \"[line]\""))

/// A shut door next to us that will not open for us: Knock opens it, and every other door close by
/datum/amas_brain/pve/wizard/proc/knock_if_blocked()
	for(var/obj/machinery/door/door in orange(1, body))
		if(!door.density || door.allowed(body))
			continue
		cast(/datum/action/cooldown/spell/aoe/knock)
		return

/// Waits out our time in the den, then reads the scroll for somewhere quiet near our first ritual
/datum/amas_brain/pve/wizard/proc/think_in_den()
	if(!in_den())
		departed = TRUE
		log_activity("Arrived on the station.")
		return
	if(world.time >= depart_at - AMAS_PVE_WIZARD_ANNOUNCE_LEAD)
		announce()
	if(world.time < depart_at || HAS_TRAIT(body, TRAIT_INCAPACITATED))
		return
	set_doing("Reading the scroll of teleportation")
	var/area_name = arrival_area_name()
	if(isnull(area_name) || !read_scroll(area_name))
		depart_at = world.time + 10 SECONDS
		return
	departed = !in_den()
	if(departed)
		ritual_at = world.time + rand(AMAS_PVE_WIZARD_RITUAL_DELAY_MIN, AMAS_PVE_WIZARD_RITUAL_DELAY_MAX)
		bark("arrival", force = TRUE)
		log_activity("Teleported to [area_name].")
		log_game("PVE wizard [key_name(body)] teleported aboard to [area_name] at [AREACOORD(body)].")

/// Where to come aboard: our first ritual area, unless it is somewhere security sits, then quiet maintenance
/datum/amas_brain/pve/wizard/proc/arrival_area_name()
	var/datum/action/cooldown/grand_ritual/ritual = ritual()
	ritual?.validate_area()
	var/area/goal = ritual ? GLOB.areas_by_type[ritual.target_area] : null
	if(goal && !istype(goal, /area/station/security) && !istype(goal, /area/station/command) && GLOB.teleportlocs[goal.name])
		return goal.name
	var/list/quiet = list()
	for(var/name in GLOB.teleportlocs)
		var/area/place = GLOB.teleportlocs[name]
		if(istype(place, /area/station/maintenance) && is_station_level(place.z))
			quiet += name
	return length(quiet) ? pick(quiet) : null

/// The name GLOB.teleportlocs has for an area type, or null when the area cannot be teleported to
/proc/amas_teleport_name(area_type)
	var/area/place = GLOB.areas_by_type[area_type]
	if(isnull(place) || isnull(GLOB.teleportlocs[place.name]))
		return null
	return place.name

/// Reads the scroll of teleportation for an area, the way a player picks one from its list. Returns TRUE if we went.
/datum/amas_brain/pve/wizard/proc/read_scroll(area_name)
	var/obj/item/teleportation_scroll/scroll = locate() in body.get_all_contents()
	if(isnull(scroll) || scroll.uses <= 0)
		return FALSE
	// Out of the pocket first: an item worn in a slot does not go straight into a hand
	if(scroll.loc == body && !(scroll in body.held_items))
		body.temporarilyRemoveItemFromInventory(scroll)
	if(!take_in_hand(scroll))
		if(isnull(scroll.loc))
			scroll.forceMove(body.drop_location())
		return FALSE
	var/datum/action/cooldown/spell/teleport/area_teleport/wizard/scroll/teleport = locate() in scroll.actions
	if(isnull(teleport))
		return FALSE
	var/turf/before = get_turf(body)
	teleport.amas_chosen_area = area_name
	teleport.amas_safe_landing = TRUE
	teleport.Trigger(body)
	teleport.amas_chosen_area = null
	teleport.amas_safe_landing = FALSE
	return get_turf(body) != before

/// Teleports to an area by the Teleport spell, or by the scroll while it has a use to spare. Returns TRUE if we went.
/datum/amas_brain/pve/wizard/proc/teleport_to(area_name, spare_scroll = TRUE)
	if(isnull(area_name))
		return FALSE
	var/datum/action/cooldown/spell/teleport/area_teleport/wizard/teleport = known_spell(/datum/action/cooldown/spell/teleport/area_teleport/wizard)
	if(teleport?.IsAvailable(feedback = FALSE))
		var/turf/before = get_turf(body)
		teleport.amas_chosen_area = area_name
		teleport.amas_safe_landing = TRUE
		teleport.Trigger(body)
		teleport.amas_chosen_area = null
		teleport.amas_safe_landing = FALSE
		if(get_turf(body) != before)
			log_activity("Teleported to [area_name].")
			return TRUE
	var/obj/item/teleportation_scroll/scroll = locate() in body.get_all_contents()
	if(scroll && scroll.uses > (spare_scroll ? 1 : 0) && read_scroll(area_name))
		log_activity("Read the scroll to teleport to [area_name].")
		return TRUE
	return FALSE

/// In a jaunt we can pass through anything: drift a few steps away from whoever we were fighting
/datum/amas_brain/pve/wizard/proc/drift_in_jaunt()
	var/obj/effect/dummy/phased_mob/holder = body.loc
	var/mob/living/away_from = pick_foe_anywhere()
	var/direction = away_from ? get_dir(away_from, holder) : pick(GLOB.cardinals)
	// Over space, we drift to the closest solid ground instead, or we would come out of the jaunt still lost
	var/turf/here = get_turf(holder)
	if(isspaceturf(here) || isopenspaceturf(here))
		var/turf/ground
		for(var/turf/spot as anything in RANGE_TURFS(AMAS_PVE_WIZARD_SAFE_GROUND_RANGE, here))
			if(!amas_safe_landing_spot(spot))
				continue
			if(isnull(ground) || get_dist(here, spot) < get_dist(here, ground))
				ground = spot
		if(ground)
			direction = get_dir(here, ground)
	for(var/step in 0 to 2)
		addtimer(CALLBACK(src, PROC_REF(drift_step), WEAKREF(holder), direction), step * 3)

/datum/amas_brain/pve/wizard/proc/drift_step(datum/weakref/holder_ref, direction)
	var/obj/effect/dummy/phased_mob/holder = holder_ref.resolve()
	if(QDELETED(holder) || QDELETED(body) || body.loc != holder)
		return
	holder.relaymove(body, direction || pick(GLOB.cardinals))

/// The closest foe we know of in sight, awake or not, for knowing which way is away
/datum/amas_brain/pve/wizard/proc/pick_foe_anywhere()
	var/mob/living/closest
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, get_turf(body)))
		if(!is_foe(person))
			continue
		if(isnull(closest) || get_dist(body, person) < get_dist(body, closest))
			closest = person
	return closest

/// Whether we are keeping our head down after getting away
/datum/amas_brain/pve/wizard/proc/lying_low()
	return world.time < lie_low_until

/**
 * Defensive spells come first, every second: get away when badly hurt, throw back a crowd, put out what runs on power.
 * While lying low we do not go looking for a fight, but anyone right on top of us still gets one.
 */
/datum/amas_brain/pve/wizard/check_urgent()
	run_mouth()
	// Magic suppressed and nothing else to fight with: get away from whoever is coming at us
	if(departed && silenced() && !can_fight_without_magic() && !istype(current_task, /datum/amas_task/flee))
		var/mob/living/threat = pick_foe_anywhere()
		if(threat && get_dist(body, threat) <= AMAS_PVE_WIZARD_OFFICER_RANGE)
			disengage(threat)
			return
	if(departed && world.time >= next_spell_check)
		next_spell_check = world.time + AMAS_PVE_WIZARD_SPELL_CHECK
		use_defensive_spells()
	if(lying_low())
		var/mob/living/foe = pick_foe()
		if(isnull(foe) || get_dist(body, foe) > 1)
			return
	return ..()

/datum/amas_brain/pve/wizard/proc/use_defensive_spells()
	if(body.stat != STABLE || HAS_TRAIT(body, TRAIT_INCAPACITATED))
		return
	var/list/close_foes = list()
	var/list/foes_in_sight = list()
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, body))
		if(!is_foe(person) || IS_UNCONSCIOUS_OR_CRIT(person))
			continue
		foes_in_sight += person
		if(get_dist(body, person) <= 2)
			close_foes += person
	if(!length(foes_in_sight))
		return
	var/hurt = body.health < body.maxHealth * flee_health
	if(hurt && !lying_low() && get_away(close_foes, foes_in_sight))
		return
	// Mobbed, or one on top of us while hurt: freeze them in time, or throw them all back
	if(length(close_foes) >= 2 || (length(close_foes) && hurt))
		if(prob(50) && cast(/datum/action/cooldown/spell/timestop))
			return
		if(cast(/datum/action/cooldown/spell/aoe/repulse/wizard))
			return
		if(cast(/datum/action/cooldown/spell/timestop))
			return
	// Cyborgs, androids and energy weapons all go quiet under an EMP
	for(var/mob/living/person as anything in foes_in_sight)
		if(get_dist(body, person) > 4)
			continue
		if(iscyborg(person) || HAS_TRAIT(person, TRAIT_SYNTHETIC) || (locate(/obj/item/gun/energy) in person.held_items) || (locate(/obj/item/melee/baton) in person.held_items))
			if(cast(/datum/action/cooldown/spell/emp/disable_tech))
				return
			break
	// Chanting at the rune with someone coming: put a wall between us
	var/obj/effect/grand_rune/rune = current_rune()
	if(rune?.is_in_use && known_spell(/datum/action/cooldown/spell/forcewall))
		var/mob/living/nearest = foes_in_sight[1]
		for(var/mob/living/person as anything in foes_in_sight)
			if(get_dist(body, person) < get_dist(body, nearest))
				nearest = person
		if(get_dist(body, nearest) <= 5)
			body.setDir(get_dir(body, nearest))
			cast(/datum/action/cooldown/spell/forcewall)

/// Gets out of a fight we are losing: jaunt, teleport, blink, or the scroll as a last resort. Returns TRUE if we got away.
/datum/amas_brain/pve/wizard/proc/get_away(list/close_foes, list/foes_in_sight)
	var/got_away = FALSE
	// Smoke first, so they lose sight of where we went
	cast(/datum/action/cooldown/spell/smoke)
	// A stimpack to run faster and shrug off stuns on the way
	cast(/datum/action/cooldown/spell/stimpack)
	if(cast(/datum/action/cooldown/spell/jaunt/ethereal_jaunt))
		got_away = TRUE
	else if(teleport_to(far_area_name(), spare_scroll = FALSE))
		got_away = TRUE
	else if(length(close_foes) && blink_away(close_foes[1]))
		got_away = TRUE
	if(!got_away)
		return FALSE
	bark("flee")
	lie_low_until = world.time + AMAS_PVE_WIZARD_LIE_LOW_TIME
	if(istype(current_task, /datum/amas_task/pve_fight))
		end_task()
	log_activity("Hurt and outnumbered. Getting away to lie low.")
	log_game("PVE wizard [key_name(body)] got away from a fight at [AREACOORD(body)].")
	return TRUE

/// A maintenance area far from here, to lie low in
/datum/amas_brain/pve/wizard/proc/far_area_name()
	var/list/far = list()
	for(var/name in GLOB.teleportlocs)
		var/area/place = GLOB.teleportlocs[name]
		if(!istype(place, /area/station/maintenance) || place.z != body.z || place == get_area(body))
			continue
		far += name
	return length(far) ? pick(far) : null

/// Whether a foe at this distance is one to throw a spell at from here, rather than walking up to
/datum/amas_brain/pve/wizard/has_ranged_attack(mob/living/foe)
	if(silenced() || blocks_magic(foe))
		return !isnull(mundane_gun())
	if(is_hulk())
		return FALSE
	var/distance = get_dist(body, foe)
	if(distance >= AMAS_PVE_WIZARD_FIREBALL_SAFE_RANGE && spell_soon(/datum/action/cooldown/spell/pointed/projectile/fireball))
		return TRUE
	if(spell_soon(/datum/action/cooldown/spell/aoe/magic_missile) || spell_soon(/datum/action/cooldown/spell/pointed/projectile/lightningbolt))
		return TRUE
	for(var/option in attack_options(foe))
		if(!ispath(option, /datum/action/cooldown/spell/touch))
			return TRUE
	return !isnull(ready_gun())

/**
 * One attack on a foe, picked the way a wizard player would: magic missile first, since it stuns everyone in sight and
 * cannot miss; fireballs from a safe distance; a lightning bolt in between; up close a smite, or a hulk's fists. With
 * nothing ready and someone closing in, we back off instead of trading punches.
 */
/datum/amas_brain/pve/wizard/attack_foe(mob/living/foe)
	body.set_combat_mode(TRUE)
	var/distance = get_dist(body, foe)
	// Antimagic on them or in us: a real weapon or a plain gun, or we get out of there
	if(silenced() || blocks_magic(foe))
		var/obj/item/gun/plain_gun = mundane_gun()
		if(plain_gun && distance > 1 && amas_clear_shot(body, foe) && take_in_hand(plain_gun))
			return shoot_with(plain_gun, foe, "(PVE [name])")
		var/obj/item/blade = melee_weapon()
		if(blade && weapon_force(blade) >= AMAS_PVE_WIZARD_GOOD_WEAPON_FORCE)
			if(!body.Adjacent(foe) || !take_in_hand(blade))
				return FALSE
			wield(blade)
			return hit_with(blade, foe, "(PVE [name])")
		return disengage(foe)
	var/list/options = attack_options(foe)
	while(length(options))
		var/picked = pick_weight(options)
		options -= picked
		if(use_attack(picked, foe))
			return TRUE
	// Staffs, wands, and any gun we picked up or summoned, from range
	var/obj/item/gun/gun = ready_gun()
	if(gun && distance > 1 && amas_clear_shot(body, foe) && take_in_hand(gun))
		return shoot_with(gun, foe, "(PVE [name])")
	var/obj/item/weapon = melee_weapon()
	var/good_weapon = weapon && weapon_force(weapon) >= AMAS_PVE_WIZARD_GOOD_WEAPON_FORCE
	// Up close, a hulk's fists or a real weapon. Anything weaker waits until we have tried to make some space.
	if(body.Adjacent(foe))
		if(is_hulk())
			return attack_when_ready(foe, CALLBACK(src, PROC_REF(punch_now), WEAKREF(foe)))
		if(good_weapon && take_in_hand(weapon))
			wield(weapon)
			return hit_with(weapon, foe, "(PVE [name])")
	// Nothing ready and they are closing in: blink away, or back off a step. A wizard with a real weapon stands its ground.
	if(distance <= 2 && !is_hulk() && !good_weapon)
		if(blink_away(foe))
			return TRUE
		var/turf/back = get_step_away(body, foe)
		if(back && !back.is_blocked_turf(exclude_mobs = FALSE))
			step_away(body, foe)
			return TRUE
	if(body.Adjacent(foe))
		return ..()
	return FALSE

/// Charges the hand with Smite, then touches them with it. Returns TRUE while that is under way.
/datum/amas_brain/pve/wizard/proc/smite(mob/living/foe)
	return touch_attack(/datum/action/cooldown/spell/touch/smite, foe)

/// The best weapon in reach, two-handed ones like Mjolnir counted as wielded (amas/melee_choice.dm)
/datum/amas_brain/pve/wizard/melee_weapon()
	return best_melee_weapon()

/// How hard a weapon hits in our hands, wielded if it takes two
/datum/amas_brain/pve/wizard/proc/weapon_force(obj/item/weapon)
	return swing_force(weapon)

/**
 * Picks where to draw the next rune in a ritual area. The rune flattens everything around it, walls included, so a spot
 * near space would vent the room and us with it. A spot with nothing in the way and nobody watching is best. If no spot
 * is that good, anywhere the rune can go will do, as it would for a player in a hurry.
 */
/datum/amas_brain/pve/wizard/proc/pick_rune_spot(area_type)
	var/turf/cached = rune_spot_ref?.resolve()
	if(cached && rune_spot_area == area_type && amas_rune_spot_ok(cached))
		return cached
	var/area/place = GLOB.areas_by_type[area_type]
	if(isnull(place))
		return null
	var/list/turfs = get_area_turfs(area_type, place.z ? place.z : body.z)
	if(!length(turfs))
		return null
	turfs = shuffle(turfs)
	var/turf/best
	var/best_score = INFINITY
	var/turf/fallback
	var/samples = 0
	for(var/turf/spot as anything in turfs)
		if(samples >= AMAS_PVE_WIZARD_SPOT_SAMPLES)
			break
		if(!amas_rune_spot_ok(spot))
			continue
		samples++
		fallback ||= spot
		if(amas_rune_spot_vents(spot))
			continue
		var/score = 0
		for(var/atom/movable/thing in range(1, spot))
			if(thing.density)
				score += 2
		for(var/mob/living/person in view(AMAS_WITNESS_RANGE, spot))
			if(person != body && person.stat != DEAD)
				score += 3
		if(score < best_score)
			best_score = score
			best = spot
	best ||= fallback
	rune_spot_ref = best ? WEAKREF(best) : null
	rune_spot_area = area_type
	return best

/// Whether the Grand Ritual would let us draw here: solid floor all around, and no other rune close by
/proc/amas_rune_spot_ok(turf/spot)
	if(!isopenturf(spot) || spot.is_blocked_turf(exclude_mobs = TRUE))
		return FALSE
	for(var/turf/nearby as anything in RANGE_TURFS(1, spot))
		if(is_type_in_typecache(nearby, GLOB.amas_rune_blacklisted_turfs))
			return FALSE
	if(locate(/obj/effect/grand_rune) in range(3, spot))
		return FALSE
	return TRUE

/// Whether drawing here could open the room to space: space or open space within two tiles, or a portable tank in the way
/proc/amas_rune_spot_vents(turf/spot)
	for(var/turf/nearby as anything in RANGE_TURFS(2, spot))
		if(isspaceturf(nearby) || isopenspaceturf(nearby))
			return TRUE
	for(var/obj/machinery/portable_atmospherics/tank in range(1, spot))
		return TRUE
	return FALSE

/// The same floors the Grand Ritual refuses to draw on
GLOBAL_LIST_INIT(amas_rune_blacklisted_turfs, typecacheof(list(
	/turf/closed/indestructible,
	/turf/open/chasm,
	/turf/open/indestructible,
	/turf/open/lava,
	/turf/open/openspace,
	/turf/open/space,
)))

/**
 * Picks the seventh rune's grand finale, as the radial menu lets a player. Armageddon is never one: it kills the wizard
 * and leaves the station a singularity or endless meteors. Finales still waiting on their minimum round time are left out.
 */
/proc/amas_pve_pick_finale(obj/effect/grand_rune/finale/rune)
	var/round_time_passed = world.time - SSticker.round_start_time
	var/list/choices = list()
	for(var/finale_type in subtypesof(/datum/grand_finale))
		if(ispath(finale_type, /datum/grand_finale/armageddon) || ispath(finale_type, /datum/grand_finale/cheese) || ispath(finale_type, /datum/grand_finale/immortality))
			continue
		var/datum/grand_finale/finale = new finale_type()
		if(!finale.name || !finale.desc || !finale.icon || !finale.icon_state || finale.minimum_time >= round_time_passed)
			qdel(finale)
			continue
		choices += finale
	rune.chosen_effect = TRUE
	if(!length(choices))
		return null // Continuation: just another rune's worth of trouble
	var/datum/grand_finale/picked = pick_n_take(choices)
	QDEL_LIST(choices)
	rune.finale_effect = picked
	rune.invoke_time = rune.get_invoke_time()
	if(picked.glow_colour)
		rune.spell_colour = picked.glow_colour
	rune.add_filter("finale_picked_glow", 2, list("type" = "outline", "color" = rune.spell_colour, "size" = 2))
	return picked

/**
 * Drawing the next grand rune: getting to the ritual area, by teleport when it is far, then onto the spot, then the
 * Grand Ritual action draws it there.
 */
/datum/amas_task/wizard_draw_rune
	name = "Drawing a grand rune"
	continuous = TRUE

/datum/amas_task/wizard_draw_rune/pick_target()
	var/datum/amas_brain/pve/wizard/wizard = brain
	var/datum/action/cooldown/grand_ritual/ritual = wizard.ritual()
	if(isnull(ritual) || wizard.current_rune() || !wizard.ritual_ready_soon())
		return FALSE
	ritual.validate_area()
	target = wizard.pick_rune_spot(ritual.target_area)
	return !isnull(target)

/datum/amas_task/wizard_draw_rune/still_needed()
	var/datum/amas_brain/pve/wizard/wizard = brain
	var/datum/action/cooldown/grand_ritual/ritual = wizard.ritual()
	if(isnull(ritual) || wizard.current_rune() || QDELETED(target))
		return FALSE
	return ritual.drawing_rune || (istype(get_area(target), ritual.target_area) && amas_rune_spot_ok(target))

/datum/amas_task/wizard_draw_rune/interaction_spot(atom/thing)
	return get_turf(thing)

/// Far away or on another level: teleport over, the way a wizard player does
/datum/amas_task/wizard_draw_rune/act_from_range(mob/living/worker)
	var/datum/amas_brain/pve/wizard/wizard = brain
	if(target.z == worker.z && get_dist(worker, target) <= AMAS_PVE_WIZARD_TELEPORT_DISTANCE && wizard.is_reachable(target))
		return FALSE
	var/datum/action/cooldown/grand_ritual/ritual = wizard.ritual()
	if(wizard.teleport_to(amas_teleport_name(ritual.target_area)))
		wizard.stop_moving()
		return TRUE
	return FALSE

/datum/amas_task/wizard_draw_rune/do_job(mob/living/worker)
	var/datum/amas_brain/pve/wizard/wizard = brain
	var/datum/action/cooldown/grand_ritual/ritual = wizard.ritual()
	if(ritual.drawing_rune)
		return
	if(worker.loc != target)
		worker.Move(target, get_dir(worker, target))
		return
	if(!ritual.IsAvailable(feedback = FALSE))
		return // The ritual is still gathering itself after the last rune
	wizard.set_doing("Drawing a grand rune in [get_area_name(target, TRUE)]")
	wizard.bark("rune")
	ritual.Trigger(worker)

/datum/amas_task/wizard_draw_rune/describe()
	return "drawing a grand rune in [get_area_name(target, TRUE)]"

/datum/amas_task/wizard_draw_rune/brief()
	return "Drawing a rune"

/**
 * Invoking the rune we drew: three steps of chanting. Breaking off to fight is fine; the rune keeps the steps already done.
 */
/datum/amas_task/wizard_invoke_rune
	name = "Invoking a grand rune"
	continuous = TRUE

/datum/amas_task/wizard_invoke_rune/pick_target()
	var/datum/amas_brain/pve/wizard/wizard = brain
	target = wizard.current_rune()
	return !isnull(target)

/datum/amas_task/wizard_invoke_rune/still_needed()
	var/obj/effect/grand_rune/rune = target
	return !QDELETED(rune) && rune.times_invoked < 3

/datum/amas_task/wizard_invoke_rune/interaction_spot(atom/thing)
	return get_turf(thing)

/datum/amas_task/wizard_invoke_rune/do_job(mob/living/worker)
	var/obj/effect/grand_rune/rune = target
	if(rune.is_in_use)
		return
	if(istype(rune, /obj/effect/grand_rune/finale))
		var/obj/effect/grand_rune/finale/finale_rune = rune
		if(!finale_rune.chosen_effect)
			var/datum/grand_finale/picked = amas_pve_pick_finale(finale_rune)
			brain.log_activity("Chose the grand finale: [picked ? picked.name : "Continuation"].")
			log_game("PVE wizard [key_name(worker)] chose the grand finale [picked ? picked.name : "Continuation"] at [AREACOORD(rune)].")
	brain.set_doing("Invoking a grand rune in [get_area_name(rune, TRUE)]")
	rune.attack_hand(worker)

/datum/amas_task/wizard_invoke_rune/describe()
	return "invoking a grand rune in [get_area_name(target, TRUE)]"

/datum/amas_task/wizard_invoke_rune/brief()
	return "Invoking a rune"

/**
 * Lying low after getting away: off to quiet maintenance until the time is up and nobody is after us.
 */
/datum/amas_task/wizard_lie_low
	name = "Lying low"
	continuous = TRUE

/datum/amas_task/wizard_lie_low/pick_target()
	var/datum/amas_brain/pve/wizard/wizard = brain
	if(!wizard.lying_low())
		return FALSE
	var/turf/best
	var/mob/living/foe = wizard.pick_foe_anywhere()
	for(var/turf/open/spot in view(AMAS_WITNESS_RANGE, wizard.body))
		if(spot.is_blocked_turf(exclude_mobs = TRUE) || !istype(get_area(spot), /area/station/maintenance))
			continue
		if(isnull(best) || (foe && get_dist(spot, foe) > get_dist(best, foe)))
			best = spot
	target = best || get_turf(wizard.body)
	return TRUE

/datum/amas_task/wizard_lie_low/still_needed()
	var/datum/amas_brain/pve/wizard/wizard = brain
	return wizard.lying_low() || !isnull(wizard.pick_foe_anywhere())

/datum/amas_task/wizard_lie_low/do_job(mob/living/worker)
	return

/datum/amas_task/wizard_lie_low/describe()
	return "lying low in [get_area_name(target, TRUE)]"

/datum/amas_task/wizard_lie_low/brief()
	return "Lying low"

/**
 * Getting our hat or robe back from where it fell. Whoever is holding it is a foe, so the fight takes care of them.
 */
/datum/amas_task/wizard_regear
	name = "Getting the robes back"

/datum/amas_task/wizard_regear/pick_target()
	var/datum/amas_brain/pve/wizard/wizard = brain
	for(var/obj/item/garb as anything in wizard.lost_garb())
		if(!isturf(garb.loc) || garb.z != wizard.body.z || get_dist(wizard.body, garb) > AMAS_PVE_WIZARD_REGEAR_RANGE)
			continue
		target = garb
		return TRUE
	return FALSE

/datum/amas_task/wizard_regear/still_needed()
	var/obj/item/garb = target
	return !QDELETED(garb) && isturf(garb.loc)

/datum/amas_task/wizard_regear/do_job(mob/living/worker)
	var/datum/amas_brain/pve/wizard/wizard = brain
	var/obj/item/garb = target
	if(!wizard.take_in_hand(garb))
		return
	var/mob/living/carbon/human/wizard_body = worker
	var/slot = istype(garb, /obj/item/clothing/head) ? ITEM_SLOT_HEAD : ITEM_SLOT_OCLOTHING
	var/obj/item/in_the_way = wizard_body.get_item_by_slot(slot)
	if(in_the_way)
		wizard_body.dropItemToGround(in_the_way)
	if(wizard_body.equip_to_slot_if_possible(garb, slot, disable_warning = TRUE))
		wizard.log_activity("Put [garb] back on.")

/datum/amas_task/wizard_regear/describe()
	return "picking [target] back up in [get_area_name(target, TRUE)]"

/datum/amas_task/wizard_regear/brief()
	return "Getting the robes back"

/**
 * Finishing off whoever we put down, once nobody else is on their feet against us. Those who attacked us go first.
 */
/datum/amas_task/wizard_finish_off
	name = "Finishing someone off"
	continuous = TRUE

/datum/amas_task/wizard_finish_off/pick_target()
	var/datum/amas_brain/pve/wizard/wizard = brain
	if(wizard.lying_low())
		return FALSE
	var/mob/living/closest
	var/closest_score = INFINITY
	for(var/mob/living/person in view(AMAS_WITNESS_RANGE, wizard.body))
		if(person.stat == DEAD || person == wizard.body || (!ishuman(person) && !iscyborg(person)) || wizard.is_ally(person) || IS_WIZARD(person))
			continue
		if(!IS_UNCONSCIOUS_OR_CRIT(person))
			if(wizard.is_foe(person))
				return FALSE // Someone still on their feet comes first
			continue
		var/score = get_dist(wizard.body, person) - (wizard.attacked_us(person) ? 20 : 0)
		if(score < closest_score)
			closest_score = score
			closest = person
	target = closest
	return !isnull(target)

/// Over once they are dead, or back on their feet: someone awake is a fight again, which the foe scan picks up
/datum/amas_task/wizard_finish_off/still_needed()
	var/mob/living/victim = target
	return !QDELETED(victim) && victim.stat != DEAD && victim.z == brain.body.z && IS_UNCONSCIOUS_OR_CRIT(victim)

/datum/amas_task/wizard_finish_off/act_from_range(mob/living/worker)
	var/datum/amas_brain/pve/wizard/wizard = brain
	var/mob/living/victim = target
	if(get_dist(worker, victim) < AMAS_PVE_WIZARD_FIREBALL_SAFE_RANGE || !amas_clear_shot(worker, victim))
		return FALSE
	if(!wizard.spell_ready(/datum/action/cooldown/spell/pointed/projectile/fireball))
		return FALSE
	wizard.stop_moving()
	wizard.cast_on_foe(/datum/action/cooldown/spell/pointed/projectile/fireball, victim, aim_carefully = FALSE)
	return TRUE

/datum/amas_task/wizard_finish_off/do_job(mob/living/worker)
	var/datum/amas_brain/pve/wizard/wizard = brain
	var/mob/living/victim = target
	if(wizard.smite(victim))
		return
	var/obj/item/weapon = wizard.melee_weapon()
	if(weapon && wizard.take_in_hand(weapon))
		wizard.wield(weapon)
		wizard.hit_with(weapon, victim, "(PVE [wizard.name] finishing off)")
		return
	wizard.attack_when_ready(victim, CALLBACK(wizard, TYPE_PROC_REF(/datum/amas_brain, punch_now), WEAKREF(victim)))

/datum/amas_task/wizard_finish_off/describe()
	return "finishing off [target] in [get_area_name(target, TRUE)]"

/datum/amas_task/wizard_finish_off/brief()
	return "Finishing someone off"

/// Whether this person attacked us and we still hold it against them
/datum/amas_brain/pve/proc/attacked_us(mob/living/person)
	for(var/datum/weakref/foe_ref as anything in foes)
		if(foe_ref.resolve() == person)
			return foes[foe_ref] > world.time
	return FALSE

/datum/action/cooldown/spell/teleport/area_teleport
	/// Set by an AI caster just before it casts: the area to go to, by its name in GLOB.teleportlocs
	var/amas_chosen_area

/datum/action/cooldown/spell/teleport
	/// Set by an AI caster just before it casts: land only where it can stand, breathe and walk. A player takes the risk
	/// of a Blink into space; the AI cannot push off and float back, so it would be stuck out there.
	var/amas_safe_landing = FALSE
	/// Set with it for a Blink away from a foe: land out of their reach if we can
	var/datum/weakref/amas_land_away_from

/datum/action/cooldown/spell/teleport/radius_turf/get_destinations(atom/center)
	return amas_landings(..())

/datum/action/cooldown/spell/teleport/area_teleport/get_destinations(atom/center)
	return amas_landings(..())

/// The spell's own picks, cut down to safe ground for an AI caster. If none is safe, the spell's picks stand, since a
/// teleport with nowhere to go errors out.
/datum/action/cooldown/spell/teleport/proc/amas_landings(list/destinations)
	if(!amas_safe_landing)
		return destinations
	var/atom/away_from = amas_land_away_from?.resolve()
	var/list/safe = list()
	var/list/clear = list()
	for(var/turf/spot as anything in destinations)
		if(!amas_safe_landing_spot(spot))
			continue
		safe += spot
		if(away_from && get_dist(spot, away_from) >= AMAS_PVE_WIZARD_BLINK_CLEARANCE)
			clear += spot
	if(length(clear))
		return clear
	return length(safe) ? safe : destinations

/// Whether an AI can land here and carry on: open ground with gravity and air, nothing in the way, no space, drop, lava or chasm
/proc/amas_safe_landing_spot(turf/open/spot)
	if(!istype(spot) || isspaceturf(spot) || isopenspaceturf(spot) || islava(spot) || ischasm(spot))
		return FALSE
	if(spot.is_blocked_turf(exclude_mobs = TRUE) || !spot.has_gravity())
		return FALSE
	return amas_spot_holds_air(spot)

/// The AI wizard's antagonist datum: no lair trip (the event puts the body in the den), no rename prompt, and the Grand Ritual as its goal
/datum/antagonist/wizard/pve
	name = "\improper Space Wizard"
	move_to_lair = FALSE
	allow_rename = FALSE
	give_objectives = FALSE
	can_assign_self_objectives = FALSE

/datum/antagonist/wizard/pve/on_gain()
	var/datum/objective/custom/ritual_goal = new()
	ritual_goal.owner = owner
	ritual_goal.explanation_text = "Complete the Grand Ritual, and kill anyone who gets in your way."
	objectives += ritual_goal
	. = ..()
	var/mob/living/wizard_body = owner.current
	wizard_body.fully_replace_character_name(wizard_body.real_name, "[pick(GLOB.wizard_first)] [pick(GLOB.wizard_second)]")

/**
 * The PVE wizard's body. The space wizard event puts it in the Wizard Den. Admins can spawn one anywhere; on the station
 * it skips the den and gets to work at once.
 */
/mob/living/carbon/human/pve_wizard

/mob/living/carbon/human/pve_wizard/Initialize(mapload)
	. = ..()
	INVOKE_ASYNC(src, PROC_REF(become_wizard))

/// Becomes a wizard and takes over the body. Taking over can wait on timers, which Initialize must not.
/mob/living/carbon/human/pve_wizard/proc/become_wizard()
	mind_initialize()
	mind.add_antag_datum(/datum/antagonist/wizard/pve)
	randomize_human_appearance(~(RANDOMIZE_SPECIES | RANDOMIZE_NAME))
	dna.update_dna_identity()
	new /datum/amas_brain/pve/wizard(src, get_turf(src))

/**
 * The space wizard event. Bubberstation's storytellers had none, so a wizard only came when an admin made one. Ghosts get
 * the first pick of the role; with no taker the game runs one. It can come midround, or at roundstart as TG's wizard
 * does, but only once a round between the two.
 */
/datum/round_event_control/pve_wizard
	name = "Spawn Space Wizard"
	typepath = /datum/round_event/ghost_role/pve_wizard
	weight = AMAS_PVE_WIZARD_EVENT_WEIGHT
	max_occurrences = 1
	shared_occurence_type = "space_wizard"
	track = EVENT_TRACK_GHOSTSET
	tags = list(TAG_COMBAT, TAG_MAGIC, TAG_NPC_ANTAG, TAG_OUTSIDER_ANTAG)
	earliest_start = 35 MINUTES
	min_players = 20
	category = EVENT_CATEGORY_INVASION
	description = "A space wizard comes from the Wizard Federation to perform the Grand Ritual."
	smart_reactive_size = 15

/// One wizard a round, whether it came at roundstart or midround
/datum/round_event_control/pve_wizard/can_spawn_event(players_amt, allow_magic = FALSE)
	. = ..()
	if(. && get_occurences() >= max_occurrences)
		return FALSE

/// The roundstart space wizard: in the den when the shift starts, the way TG runs a roundstart wizard
/datum/round_event_control/pve_wizard/roundstart
	name = "Roundstart Space Wizard"
	roundstart = TRUE
	earliest_start = 0
	weight = AMAS_PVE_WIZARD_ROUNDSTART_WEIGHT
	description = "A space wizard is in the den when the shift starts, there to perform the Grand Ritual."

/datum/round_event/ghost_role/pve_wizard
	minimum_required = 1
	role_name = "Space Wizard"
	fakeable = FALSE
	wild_type = /mob/living/carbon/human/pve_wizard

/**
 * Gives ghosts the usual window to take the role. With no ghosts around at all, the poll would end at once and the AI
 * wizard would appear the moment the event fired, so we wait out the window anyway, in case someone dies or observes.
 */
/datum/round_event/ghost_role/pve_wizard/proc/poll_for_wizard()
	var/deadline = world.time + AMAS_PVE_WIZARD_SIGNUP_TIME
	while(world.time < deadline)
		if(locate(/mob/dead/observer) in GLOB.player_list)
			return SSpolling.poll_ghost_candidates(check_jobban = ROLE_WIZARD, role = ROLE_WIZARD_MIDROUND, poll_time = max(deadline - world.time, 10 SECONDS), alert_pic = /obj/item/clothing/head/wizard, role_name_text = "space wizard", amount_to_pick = 1)
		sleep(2 SECONDS)
	return null

/datum/round_event/ghost_role/pve_wizard/spawn_role()
	SSmapping.lazy_load_template(LAZY_TEMPLATE_KEY_WIZARDDEN)
	if(!length(GLOB.wizardstart))
		return MAP_ERROR
	var/turf/den_spot = get_turf(pick(GLOB.wizardstart))
	var/mob/chosen_one = poll_for_wizard()
	if(isnull(chosen_one))
		return spawn_wild_instead(den_spot)
	var/mob/living/carbon/human/wizard = new(den_spot)
	wizard.PossessByPlayer(chosen_one.key)
	wizard.mind.add_antag_datum(/datum/antagonist/wizard)
	message_admins("[ADMIN_LOOKUPFLW(wizard)] has been made into a space wizard by an event.")
	wizard.log_message("was spawned as a space wizard by an event.", LOG_GAME)
	spawned_mobs += wizard
	return SUCCESSFUL_SPAWN
