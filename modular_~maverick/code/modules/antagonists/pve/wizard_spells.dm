/**
 * The AI wizard's spellbook: every entry it knows how to use, and how it rolls a loadout from them.
 *
 * Each wizard rolls its own loadout from this pool with the spellbook's ten points, so no two play alike: Knock for doors,
 * two ways to hurt people, usually a way out, sometimes a Ritual (cast once it is aboard), and the rest of the points on
 * anything else here, staffs, wands, perks and odd spells included. Entries left out are ones it cannot play yet: ghost
 * roles (apprentice, guardian, demons), mind swap and rod form, and anything that needs a player's judgement. Entries
 * Maverick's spellbook leaves out (the staff of change, summon ghosts and the rest Bubberstation disabled) stay out.
 */

/// Roles in the AI wizard's spell pool
#define AMAS_WIZ_ATTACK "attack"
#define AMAS_WIZ_ESCAPE "escape"
#define AMAS_WIZ_SUPPORT "support"
#define AMAS_WIZ_RITUAL "ritual"

/// Every spellbook entry the AI wizard can use, as entry = list(role, how likely it is to roll)
/proc/amas_pve_wizard_spell_pool()
	var/static/list/pool = list(
		// Ways to hurt people
		/datum/spellbook_entry/fireball = list(AMAS_WIZ_ATTACK, 10),
		/datum/spellbook_entry/magicm = list(AMAS_WIZ_ATTACK, 8),
		/datum/spellbook_entry/lightningbolt = list(AMAS_WIZ_ATTACK, 8),
		/datum/spellbook_entry/spell_cards = list(AMAS_WIZ_ATTACK, 7),
		/datum/spellbook_entry/disintegrate = list(AMAS_WIZ_ATTACK, 6),
		/datum/spellbook_entry/fleshtostone = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/mutate = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/bees = list(AMAS_WIZ_ATTACK, 7),
		/datum/spellbook_entry/summon_simians = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/barnyard = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/lightning_packet = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/infinite_guns = list(AMAS_WIZ_ATTACK, 6),
		/datum/spellbook_entry/arcane_barrage = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/item/staffchaos = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/item/staffanimation = list(AMAS_WIZ_ATTACK, 4),
		/datum/spellbook_entry/item/staffshrink = list(AMAS_WIZ_ATTACK, 3),
		/datum/spellbook_entry/item/lockerstaff = list(AMAS_WIZ_ATTACK, 3),
		/datum/spellbook_entry/item/spellblade = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/item/wands = list(AMAS_WIZ_ATTACK, 5),
		/datum/spellbook_entry/item/mjolnir = list(AMAS_WIZ_ATTACK, 4),
		/datum/spellbook_entry/item/singularity_hammer = list(AMAS_WIZ_ATTACK, 3),
		/datum/spellbook_entry/item/highfrequencyblade = list(AMAS_WIZ_ATTACK, 3),
		// Ways out of a fight
		/datum/spellbook_entry/jaunt = list(AMAS_WIZ_ESCAPE, 8),
		/datum/spellbook_entry/blink = list(AMAS_WIZ_ESCAPE, 6),
		/datum/spellbook_entry/teleport = list(AMAS_WIZ_ESCAPE, 5),
		/datum/spellbook_entry/smoke = list(AMAS_WIZ_ESCAPE, 4),
		/datum/spellbook_entry/magical_stimpack = list(AMAS_WIZ_ESCAPE, 4),
		// Everything else that helps in a fight, and the perks
		/datum/spellbook_entry/repulse = list(AMAS_WIZ_SUPPORT, 6),
		/datum/spellbook_entry/disabletech = list(AMAS_WIZ_SUPPORT, 5),
		/datum/spellbook_entry/forcewall = list(AMAS_WIZ_SUPPORT, 4),
		/datum/spellbook_entry/timestop = list(AMAS_WIZ_SUPPORT, 5),
		/datum/spellbook_entry/blind = list(AMAS_WIZ_SUPPORT, 5),
		/datum/spellbook_entry/tie_shoes = list(AMAS_WIZ_SUPPORT, 3),
		/datum/spellbook_entry/the_traps = list(AMAS_WIZ_SUPPORT, 4),
		/datum/spellbook_entry/spacetime_dist = list(AMAS_WIZ_SUPPORT, 3),
		/datum/spellbook_entry/scream_for_me = list(AMAS_WIZ_SUPPORT, 3),
		/datum/spellbook_entry/duffelbag = list(AMAS_WIZ_SUPPORT, 3),
		// Four Hands is left out: the AI wizard carries at most AMAS_WIZ_MAX_ITEMS items and has no use for the extra
		// hands. Put it back once it can fill them on purpose.
		/datum/spellbook_entry/perks/magnetism = list(AMAS_WIZ_SUPPORT, 3),
		/datum/spellbook_entry/perks/slime_friends = list(AMAS_WIZ_SUPPORT, 2),
		/datum/spellbook_entry/perks/transparence = list(AMAS_WIZ_SUPPORT, 2),
		/datum/spellbook_entry/perks/wormborn = list(AMAS_WIZ_SUPPORT, 2),
		/datum/spellbook_entry/perks/dejavu = list(AMAS_WIZ_SUPPORT, 2),
		// Rituals: bought with points saved for them, once the wizard is aboard
		/datum/spellbook_entry/summon/events = list(AMAS_WIZ_RITUAL, 5),
		/datum/spellbook_entry/summon/guns = list(AMAS_WIZ_RITUAL, 3),
		/datum/spellbook_entry/summon/magic = list(AMAS_WIZ_RITUAL, 3),
	)
	return pool

/// Chance the AI wizard saves points for a Ritual
#define AMAS_WIZ_RITUAL_CHANCE 40
/// Chance it takes a way out of a fight
#define AMAS_WIZ_ESCAPE_CHANCE 70
/// The most staffs, blades and other items it carries: it has two hands and one suit storage slot
#define AMAS_WIZ_MAX_ITEMS 2

/// The book's entry of exactly this type. A typed locate would also match its subtypes, like the discount wand belt.
/proc/amas_spellbook_entry(obj/item/spellbook/book, entry_type)
	for(var/datum/spellbook_entry/entry as anything in book.entries)
		if(entry.type == entry_type)
			return entry
	return null

/**
 * Rolls a loadout and buys it from the book, the way a player's clicks would. Returns the entry types bought, with the
 * Ritual we are saving points for kept apart in pending_rituals.
 */
/datum/amas_brain/pve/wizard/proc/roll_loadout(obj/item/spellbook/book)
	var/list/pool = amas_pve_wizard_spell_pool()
	var/list/bought = list()
	var/items = 0
	var/saved = 0
	// Knock first: without it, doors stop us
	if(buy_entry(book, /datum/spellbook_entry/knock))
		bought += /datum/spellbook_entry/knock
	if(prob(AMAS_WIZ_RITUAL_CHANCE))
		var/datum/spellbook_entry/ritual_entry = roll_entry(book, pool, AMAS_WIZ_RITUAL, bought, book.uses)
		if(ritual_entry)
			pending_rituals += ritual_entry.type
			saved = ritual_entry.cost
	var/list/plan = list(AMAS_WIZ_ATTACK, AMAS_WIZ_ATTACK)
	if(prob(AMAS_WIZ_ESCAPE_CHANCE))
		plan += AMAS_WIZ_ESCAPE
	for(var/role in plan)
		var/datum/spellbook_entry/entry = roll_entry(book, pool, role, bought, book.uses - saved, items >= AMAS_WIZ_MAX_ITEMS)
		if(entry && buy_entry(book, entry.type))
			bought += entry.type
			if(istype(entry, /datum/spellbook_entry/item))
				items++
	// The rest of the points on anything at all, rituals aside
	for(var/tries in 1 to 20)
		if(book.uses - saved <= 0)
			break
		var/datum/spellbook_entry/entry = roll_entry(book, pool, null, bought, book.uses - saved, items >= AMAS_WIZ_MAX_ITEMS)
		if(isnull(entry))
			break
		if(buy_entry(book, entry.type))
			bought += entry.type
			if(istype(entry, /datum/spellbook_entry/item))
				items++
	return bought

/// A random entry from the pool that we can still buy with this many points. With a role, only that role's entries.
/datum/amas_brain/pve/wizard/proc/roll_entry(obj/item/spellbook/book, list/pool, role, list/bought, points, no_items = FALSE)
	var/list/weighted = list()
	for(var/entry_type in pool)
		var/list/info = pool[entry_type]
		if(role ? info[1] != role : info[1] == AMAS_WIZ_RITUAL)
			continue
		if((entry_type in bought) || (entry_type in pending_rituals))
			continue
		var/datum/spellbook_entry/entry = amas_spellbook_entry(book, entry_type)
		if(isnull(entry) || entry.cost > points || !entry.can_be_purchased())
			continue
		if(no_items && istype(entry, /datum/spellbook_entry/item))
			continue
		// can_buy checks the book's points, so spare the points we saved by asking with what we may spend
		var/old_uses = book.uses
		book.uses = points
		var/allowed = entry.can_buy(body, book)
		book.uses = old_uses
		if(!allowed)
			continue
		weighted[entry] = info[2]
	return length(weighted) ? pick_weight(weighted) : null

/// Buys one entry through the book, without its purchase log, which is kept by player key. Returns TRUE if we got it.
/datum/amas_brain/pve/wizard/proc/buy_entry(obj/item/spellbook/book, entry_type)
	var/datum/spellbook_entry/entry = amas_spellbook_entry(book, entry_type)
	if(isnull(entry) || !entry.can_buy(body, book))
		return FALSE
	var/result = entry.buy_spell(body, book, log_buy = FALSE)
	if(!result)
		log_activity("Could not learn [entry.name] from the spellbook.")
		return FALSE
	entry.times++
	book.uses -= entry.cost
	// A staff or blade lands in our hands: put it away so the next one has somewhere to go
	if(isitem(result))
		stow_item(result)
	return TRUE

/// Puts a bought item where a wizard keeps it: the robe's suit storage, the belt, the bag, or failing that a hand
/datum/amas_brain/pve/wizard/proc/stow_item(obj/item/thing)
	var/mob/living/carbon/human/wizard = body
	if(!istype(wizard))
		return
	if(thing.loc == wizard && !(thing in wizard.held_items))
		return
	wizard.temporarilyRemoveItemFromInventory(thing)
	if(wizard.equip_to_slot_if_possible(thing, ITEM_SLOT_SUITSTORE, disable_warning = TRUE))
		return
	if(wizard.equip_to_slot_if_possible(thing, ITEM_SLOT_BELT, disable_warning = TRUE))
		return
	if(wizard.back?.atom_storage?.attempt_insert(thing, wizard, messages = FALSE))
		return
	if(wizard.put_in_hands(thing))
		return
	// Both hands full: put away whatever in them is not a weapon, like the spellbook, and take it in that hand. Then a
	// held weapon small enough for the bag, so a bulky buy like Mjollnir is not the one left behind (#198's tests).
	var/list/to_bag = list()
	for(var/obj/item/held in wizard.held_items)
		if(!isgun(held) && weapon_force(held) < AMAS_PVE_WIZARD_GOOD_WEAPON_FORCE)
			to_bag.Insert(1, held)
		else
			to_bag += held
	for(var/obj/item/held as anything in to_bag)
		if(wizard.back?.atom_storage?.attempt_insert(held, wizard, messages = FALSE) && wizard.put_in_hands(thing))
			return
	log_activity("Nowhere to carry [thing]. Left it on the floor.")
	thing.forceMove(wizard.drop_location())

/// Casts the Rituals we saved points for, once we have been aboard a little while
/datum/amas_brain/pve/wizard/proc/cast_rituals()
	if(!length(pending_rituals) || world.time < ritual_at || body.stat != STABLE)
		return
	var/obj/item/spellbook/book = locate() in body.get_all_contents()
	if(isnull(book))
		pending_rituals.Cut()
		return
	for(var/entry_type in pending_rituals.Copy())
		pending_rituals -= entry_type
		var/datum/spellbook_entry/entry = amas_spellbook_entry(book, entry_type)
		if(isnull(entry) || !entry.can_be_purchased() || !buy_entry(book, entry_type))
			continue
		bark("ritual")
		log_activity("Cast the [entry.name] ritual.")
		log_game("PVE wizard [key_name(body)] cast the [entry.name] ritual at [AREACOORD(body)].")
		message_admins("The NPC wizard [ADMIN_LOOKUPFLW(body)] cast the [entry.name] ritual.")

/// The names of what we learned, for the logs and the admin panel
/datum/amas_brain/pve/wizard/proc/loadout_names(list/entry_types, obj/item/spellbook/book)
	var/list/names = list()
	for(var/entry_type in entry_types)
		var/datum/spellbook_entry/entry = amas_spellbook_entry(book, entry_type)
		names += entry ? entry.name : "[entry_type]"
	return english_list(names)

/**
 * The attack spells and items, each with when it fits. attack_foe picks among the ones that fit at random, weighted,
 * so a wizard with five ways to hurt someone uses all five, not just the strongest.
 */
/datum/amas_brain/pve/wizard/proc/attack_options(mob/living/foe)
	var/list/options = list()
	var/distance = get_dist(body, foe)
	var/clear = amas_clear_shot(body, foe)
	var/down = IS_UNCONSCIOUS_OR_CRIT(foe)
	var/adjacent = body.Adjacent(foe)
	if(clear && distance <= 7 && !down && spell_ready(/datum/action/cooldown/spell/aoe/magic_missile))
		options[/datum/action/cooldown/spell/aoe/magic_missile] = 10
	if(clear && distance >= AMAS_PVE_WIZARD_FIREBALL_SAFE_RANGE && spell_ready(/datum/action/cooldown/spell/pointed/projectile/fireball))
		options[/datum/action/cooldown/spell/pointed/projectile/fireball] = 9
	if(clear && distance >= 2 && spell_ready(/datum/action/cooldown/spell/pointed/projectile/lightningbolt))
		options[/datum/action/cooldown/spell/pointed/projectile/lightningbolt] = 7
	if(clear && distance >= 2 && spell_ready(/datum/action/cooldown/spell/pointed/projectile/spell_cards))
		options[/datum/action/cooldown/spell/pointed/projectile/spell_cards] = 7
	if(clear && distance <= 7 && ishuman(foe) && !foe.is_blind() && spell_ready(/datum/action/cooldown/spell/pointed/blind))
		options[/datum/action/cooldown/spell/pointed/blind] = 5
	if(clear && distance <= 7 && ishuman(foe) && spell_ready(/datum/action/cooldown/spell/pointed/untie_shoes))
		options[/datum/action/cooldown/spell/pointed/untie_shoes] = 2
	if(clear && distance <= 7 && ishuman(foe) && !down && spell_ready(/datum/action/cooldown/spell/pointed/barnyardcurse))
		options[/datum/action/cooldown/spell/pointed/barnyardcurse] = 5
	if(distance <= 4 && !down && spell_ready(/datum/action/cooldown/spell/conjure/bee))
		options[/datum/action/cooldown/spell/conjure/bee] = 6
	if(distance <= 6 && !down && spell_ready(/datum/action/cooldown/spell/conjure/simian))
		options[/datum/action/cooldown/spell/conjure/simian] = 5
	if(distance <= 4 && spell_ready(/datum/action/cooldown/spell/conjure/the_traps))
		options[/datum/action/cooldown/spell/conjure/the_traps] = 3
	if(distance <= 5 && !down && spell_ready(/datum/action/cooldown/spell/spacetime_dist))
		options[/datum/action/cooldown/spell/spacetime_dist] = 2
	if(distance <= 5 && !is_hulk() && spell_ready(/datum/action/cooldown/spell/apply_mutations/mutate))
		options[/datum/action/cooldown/spell/apply_mutations/mutate] = 5
	if(clear && distance >= 2 && distance <= 6 && (packet_in_hand() || spell_ready(/datum/action/cooldown/spell/conjure_item/spellpacket)))
		options[/datum/action/cooldown/spell/conjure_item/spellpacket] = 5
	for(var/gun_spell in list(/datum/action/cooldown/spell/conjure_item/infinite_guns/gun, /datum/action/cooldown/spell/conjure_item/infinite_guns/arcane_barrage))
		if(clear && distance >= 2 && isnull(ready_gun()) && spell_ready(gun_spell))
			options[gun_spell] = 8
	if(adjacent)
		for(var/touch_spell in list(
			/datum/action/cooldown/spell/touch/smite,
			/datum/action/cooldown/spell/touch/flesh_to_stone,
			/datum/action/cooldown/spell/touch/scream_for_me,
			/datum/action/cooldown/spell/touch/duffelbag,
		))
			if(known_spell(touch_spell) && (spell_ready(touch_spell) || touch_hand_ready(touch_spell)))
				options[touch_spell] = (touch_spell == /datum/action/cooldown/spell/touch/smite) ? 8 : 5
	return options

/// Uses one attack option on a foe. Returns TRUE if it is under way.
/datum/amas_brain/pve/wizard/proc/use_attack(spell_type, mob/living/foe)
	if(ispath(spell_type, /datum/action/cooldown/spell/touch))
		return touch_attack(spell_type, foe)
	if(spell_type == /datum/action/cooldown/spell/conjure_item/spellpacket)
		return throw_packet(foe)
	if(ispath(spell_type, /datum/action/cooldown/spell/conjure_item/infinite_guns))
		// Both hands free to conjure the gun, then shoot it like any gun
		free_a_hand()
		free_a_hand()
		if(!cast(spell_type))
			return FALSE
		var/obj/item/gun/gun = ready_gun()
		return gun && take_in_hand(gun) && shoot_with(gun, foe, "(PVE [name] conjured gun)")
	// A curse lands on whoever we click, so we click them; a projectile goes where we aim, misses and all
	if(ispath(spell_type, /datum/action/cooldown/spell/pointed) && !ispath(spell_type, /datum/action/cooldown/spell/pointed/projectile))
		return cast_on_foe(spell_type, foe, aim_carefully = FALSE)
	return cast_on_foe(spell_type, foe)

/// Whether a touch spell's hand is already charged and waiting
/datum/amas_brain/pve/wizard/proc/touch_hand_ready(spell_type)
	var/datum/action/cooldown/spell/touch/spell = known_spell(spell_type)
	return spell && !QDELETED(spell.attached_hand)

/// Charges the hand with a touch spell, then touches them with it. Returns TRUE while that is under way.
/datum/amas_brain/pve/wizard/proc/touch_attack(spell_type, mob/living/foe)
	var/datum/action/cooldown/spell/touch/spell = known_spell(spell_type)
	if(isnull(spell))
		return FALSE
	if(QDELETED(spell.attached_hand))
		if(!spell.IsAvailable(feedback = FALSE) || !free_a_hand() || !cast(spell_type))
			return FALSE
	var/obj/item/melee/touch_attack/hand = spell.attached_hand
	if(QDELETED(hand) || !take_in_hand(hand))
		return FALSE
	return hit_with(hand, foe, "(PVE [name] [spell.name])")

/// A lightning packet in one of our hands, if we conjured one
/datum/amas_brain/pve/wizard/proc/packet_in_hand()
	return locate(/obj/item/spellpacket/lightningbolt) in body.held_items

/// Conjures a lightning packet if we have none in hand, then throws it at them
/datum/amas_brain/pve/wizard/proc/throw_packet(mob/living/foe)
	var/obj/item/spellpacket/lightningbolt/packet = packet_in_hand()
	if(isnull(packet))
		if(!free_a_hand() || !cast(/datum/action/cooldown/spell/conjure_item/spellpacket))
			return FALSE
		packet = packet_in_hand()
	if(isnull(packet) || !take_in_hand(packet))
		return FALSE
	return attack_when_ready(foe, CALLBACK(src, PROC_REF(throw_now), WEAKREF(packet), WEAKREF(foe)))

/datum/amas_brain/pve/wizard/proc/throw_now(datum/weakref/item_ref, datum/weakref/foe_ref)
	var/obj/item/thrown = item_ref.resolve()
	var/mob/living/foe = foe_ref.resolve()
	if(QDELETED(thrown) || QDELETED(foe) || !(thrown in body.held_items) || foe.z != body.z)
		return FALSE
	if(!take_in_hand(thrown))
		return FALSE
	body.face_atom(foe)
	body.throw_item(aim_at(foe))
	log_combat(body, foe, "threw [thrown] at", null, "(PVE [name])")
	return TRUE

/// Staffs and wands that would help a foe, or do nothing in a fight, are not weapons to us
/datum/amas_brain/pve/wizard/gun_is_weapon(obj/item/gun/gun)
	var/static/list/useless = typecacheof(list(
		/obj/item/gun/magic/staff/healing,
		/obj/item/gun/magic/staff/door,
		/obj/item/gun/magic/wand/resurrection,
		/obj/item/gun/magic/wand/door,
		/obj/item/gun/magic/wand/safety,
		/obj/item/gun/magic/wand/nothing,
	))
	return !is_type_in_typecache(gun, useless)

/// A two-handed weapon like Mjolnir hits hard only wielded, so we take it in both hands first
/datum/amas_brain/pve/wizard/proc/wield(obj/item/weapon)
	if(isnull(weapon.GetComponent(/datum/component/two_handed)) || HAS_TRAIT(weapon, TRAIT_WIELDED))
		return
	free_a_hand()
	weapon.attack_self(body)

#undef AMAS_WIZ_RITUAL_CHANCE
#undef AMAS_WIZ_ESCAPE_CHANCE
#undef AMAS_WIZ_MAX_ITEMS
#undef AMAS_WIZ_ATTACK
#undef AMAS_WIZ_ESCAPE
#undef AMAS_WIZ_SUPPORT
#undef AMAS_WIZ_RITUAL

/// The purchase log is kept by player key. An AI-run wizard has none, and a null key would break the log's list.
/datum/spellbook_entry/log_purchase(key)
	if(isnull(key))
		return
	return ..()
