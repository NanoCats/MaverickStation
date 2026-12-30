/// The shared succubus milk datum. Bimbo growth borrows its growth procs so the text matches the chem.
/datum/component/bimbo/proc/succubus_milk()
	RETURN_TYPE(/datum/reagent/drug/aphrodisiac/succubus_milk)
	return GLOB.chemical_reagents_list[/datum/reagent/drug/aphrodisiac/succubus_milk]

/// Quirk holders chose the size floor. Everyone else needs the breast enlargement pref.
/datum/component/bimbo/proc/can_grow()
	if(from_quirk)
		return TRUE
	var/mob/living/carbon/human/holder = parent
	return holder.mob_consents(/datum/preference/toggle/erp/breast_enlargement)

/**
 * Raises breast and butt size to the floor for the current intensity.
 * Only touches organs the holder already has. Never shrinks anything.
 * instant snaps straight to the floor, otherwise it grows one size per call.
 */
/datum/component/bimbo/proc/enforce_size_floor(instant = FALSE)
	if(!can_grow())
		return
	var/mob/living/carbon/human/holder = parent
	var/fraction = get_intensity() / BIMBO_MAX_INTENSITY
	var/changed = FALSE

	var/obj/item/organ/genital/breasts/breasts = holder.get_organ_slot(ORGAN_SLOT_BREASTS)
	if(breasts && grow_to_floor(breasts, round(BIMBO_BREAST_FLOOR_MAX * fraction), instant))
		changed = TRUE
		if(!instant)
			to_chat(holder, span_userlove("Your chest feels a little heavier. You straighten your shoulders."))

	var/obj/item/organ/genital/butt/butt = holder.get_organ_slot(ORGAN_SLOT_BUTT)
	if(butt && grow_to_floor(butt, round(BIMBO_BUTT_FLOOR_MAX * fraction), instant))
		changed = TRUE
		if(!instant)
			holder.visible_message(
				span_userlove("[holder]'s hips round out, a little curvier than a moment ago."),
				span_userlove("Your hips feel heavier[holder.w_uniform ? ", and your clothes hug them tighter" : ""]."),
				pref_to_check = /datum/preference/toggle/erp/bimbofication,
			)

	if(changed)
		holder.update_body()

/// Returns TRUE if the genital grew.
/datum/component/bimbo/proc/grow_to_floor(obj/item/organ/genital/genital, floor, instant)
	if(genital.genital_size >= floor)
		return FALSE
	genital.set_size(instant ? floor : genital.genital_size + 1)
	genital.update_sprite_suffix()
	return TRUE

/// Puts the lipstick back on if it was washed off or changed.
/datum/component/bimbo/proc/apply_lipstick()
	var/mob/living/carbon/human/holder = parent
	if(holder.lip_style == "lipstick" && holder.lip_color == lipstick_color)
		return
	if(!holder.get_bodypart(BODY_ZONE_HEAD))
		return
	holder.update_lips("lipstick", lipstick_color)
	holder.visible_message(
		span_userlove("[holder]'s lips shimmer as a fresh coat of glossy lipstick appears on them."),
		span_userlove("Your lips tingle as a fresh coat of lipstick blooms across them."),
	)

/**
 * Takes the next step of the THOT Accelerator makeover, one per call: hair, then figure, then breasts.
 * Each part checks its own pref. Returns TRUE if anything changed.
 */
/datum/component/bimbo/proc/makeover_step(hair_color)
	var/mob/living/carbon/human/holder = parent

	if(hair_color && holder.hair_color != hair_color && holder.get_bodypart(BODY_ZONE_HEAD))
		holder.set_haircolor(hair_color, update = TRUE)
		holder.visible_message(
			span_userlove("[holder]'s hair shimmers and turns a glossy new shade."),
			span_userlove("Your scalp tingles as your hair changes color."),
		)
		return TRUE

	if(holder.gender != FEMALE || holder.physique != FEMALE)
		// set_gender checks the gender change pref itself
		holder.set_gender(FEMALE)
		if(holder.gender == FEMALE && holder.physique != FEMALE)
			holder.physique = FEMALE
			holder.update_body()
			holder.update_appearance(UPDATE_OVERLAYS)
			holder.visible_message(
				span_userlove("[holder]'s figure softens and reshapes into a curvier silhouette."),
				span_userlove("Your whole body tingles as your figure softens and curves."),
			)
			return TRUE

	if(!holder.get_organ_slot(ORGAN_SLOT_BREASTS) && holder.dna?.mutant_bodyparts[ORGAN_SLOT_BREASTS])
		// Same growth, text and pref check as a succubus milk overdose
		return !!succubus_milk().create_breasts(holder)

	return FALSE

/**
 * The reality overwrite from a Bimbonium overdose.
 *
 * Reality decides you were always a bimbo:
 * - Clothes: jumpsuit, shoes, hat, neck and gloves turn into slutty pink versions; mask and suit vanish.
 *   Pressure and internals gear is never touched. Pockets, accessories and anything stored inside drop or carry over.
 * - Job: every ID card registered to you reads "Slut", and so does the crew manifest. With no ID, you get one.
 *   Access is never touched. PDAs you carry or that are registered to you turn pink.
 * - You black out for a moment and come to confused.
 */
/datum/component/bimbo/proc/reality_overwrite()
	var/mob/living/carbon/human/holder = parent
	overwrite_wardrobe()
	overwrite_job()

	bimbo_heart_burst(get_turf(holder))
	holder.visible_message(
		span_userlove("Reality hiccups around [holder] in a flash of pink, and [holder.p_they()] crumple[holder.p_s()] in a giggly heap!"),
		span_userlove("The world goes pink. Then it goes out."),
	)
	holder.Unconscious(BIMBO_OVERWRITE_KNOCKOUT)
	addtimer(CALLBACK(src, PROC_REF(wake_from_overwrite)), BIMBO_OVERWRITE_KNOCKOUT)
	count_overwrite()

/datum/component/bimbo/proc/wake_from_overwrite()
	var/mob/living/carbon/human/holder = parent
	if(holder.stat == DEAD)
		return
	var/job_title = holder.mind?.assigned_role?.title
	var/list/lines = list(
		span_userlove(span_bold(span_big("Reality Overwrite"))),
		span_userlove(span_bold("You are a Bimbo!")),
		span_userlove(pick("You smooth your outfit and check your reflection. Still gorgeous. Obviously.", "You blink twice. Ugh. The floor. You hope somebody got your good side.")),
		"You've always looked this way. Your ID has always said <b>[BIMBO_ID_ASSIGNMENT]</b>. Whoever took your staff photo knew exactly what they were doing.",
	)
	if(job_title)
		lines += "You're still the <b>[job_title]</b>. Same qualifications, same responsibilities, same access."
	if(SSeconomy.bank_accounts_by_id["[holder.account_id]"])
		lines += "LustWish pays you a talent retainer on top of your regular pay."
	lines += "Long instructions are a pain. Give yourself a second with unfamiliar consoles. A cute outfit does wonders for your mood."
	if(hardcore)
		lines += span_bold("Permanent. Your character has no memory of a different life.")
	else
		lines += "Pentacamphor clears the added haze. Your outfit, job title and access stay as they are."
	to_chat(holder, boxed_message(span_userlove(jointext(lines, "<br><br>"))))

/// Swaps each worn piece for its slutty version. Mask and suit just go, except an armor vest, which becomes a fashion armor vest.
/datum/component/bimbo/proc/overwrite_wardrobe()
	var/mob/living/carbon/human/holder = parent
	var/static/list/replacements = list(
		"[ITEM_SLOT_ICLOTHING]" = /obj/item/clothing/under/stripper_outfit/bimbo,
		"[ITEM_SLOT_FEET]" = /obj/item/clothing/shoes/high_heels/bimbo,
		"[ITEM_SLOT_HEAD]" = /obj/item/clothing/ears/kinky_headphones,
		"[ITEM_SLOT_NECK]" = /obj/item/clothing/neck/human_petcollar/bimbo,
		"[ITEM_SLOT_GLOVES]" = /obj/item/clothing/gloves/latex_gloves,
	)
	for(var/slot_text in replacements)
		var/slot = text2num(slot_text)
		var/new_type = replacements[slot_text]
		var/obj/item/old_item = holder.get_item_by_slot(slot)
		if(istype(old_item, new_type) || (old_item && (!can_transform(old_item) || is_thematic_piece(old_item))))
			if(slot == ITEM_SLOT_NECK)
				lock_kept_collar(old_item)
			continue
		transform_worn(old_item, new new_type(holder.drop_location()), slot)

	repaint_modsuit()

	for(var/slot in list(ITEM_SLOT_MASK, ITEM_SLOT_OCLOTHING))
		var/obj/item/old_item = holder.get_item_by_slot(slot)
		if(!old_item || !can_transform(old_item) || is_thematic_piece(old_item))
			continue
		// An armor vest stays armor, just cuter
		if(slot == ITEM_SLOT_OCLOTHING && istype(old_item, /obj/item/clothing/suit/armor/vest))
			bimbo_fashion_vest_swap(holder)
			continue
		if(holder.temporarilyRemoveItemFromInventory(old_item, force = TRUE, idrop = FALSE))
			spill_contents(old_item)
			qdel(old_item)

/// A collar the overwrite leaves on gets locked on for good, the same as the slut collar it would have become.
/datum/component/bimbo/proc/lock_kept_collar(obj/item/worn)
	if(!is_bimbo_lockable_collar(worn))
		return FALSE
	ADD_TRAIT(worn, TRAIT_NODROP, BIMBO_TRAIT_SOURCE)
	worn.resistance_flags |= INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	return TRUE

/// Any neck piece that is a collar: pet, kink, LustWish, or just named one.
/proc/is_bimbo_lockable_collar(obj/item/worn)
	if(!istype(worn, /obj/item/clothing/neck))
		return FALSE
	return worn.kink_collar || findtext(LOWER_TEXT(worn.name), "collar")

/// A MODsuit is never taken off you, but a GAGS one gets repainted in LustWish colors.
/datum/component/bimbo/proc/repaint_modsuit()
	var/mob/living/carbon/human/holder = parent
	var/obj/item/mod/control/suit = holder.back
	if(!istype(suit))
		return
	suit.fit_lustwish_modules(holder)
	if(suit.bimbo_paint(BIMBO_LUSTWISH_SUIT_PALETTE))
		suit.lustwish_painted = TRUE

/obj/item/mod/control
	/// Painted in LustWish colors by a reality overwrite. Bimbos find it cute.
	var/lustwish_painted = FALSE

/**
 * Worn items the overwrite may replace or delete.
 * Never MOD pieces, no-drop or indestructible items, anything that keeps out vacuum, or a mask feeding internals.
 */
/datum/component/bimbo/proc/can_transform(obj/item/worn)
	if(HAS_TRAIT(worn, TRAIT_NODROP) || istype(worn, /obj/item/mod) || (worn.resistance_flags & INDESTRUCTIBLE))
		return FALSE
	if(isclothing(worn))
		var/obj/item/clothing/clothes = worn
		if(istype(clothes, /obj/item/clothing/head/helmet) || istype(clothes, /obj/item/clothing/suit/bio_suit) || istype(clothes, /obj/item/clothing/gloves/color/yellow))
			return FALSE
		if(istype(clothes, /obj/item/clothing/suit/armor) && !istype(clothes, /obj/item/clothing/suit/armor/vest))
			return FALSE
		if((clothes.clothing_flags & STOPSPRESSUREDAMAGE) || clothes.max_heat_protection_temperature >= FIRE_SUIT_MAX_TEMP_PROTECT)
			return FALSE
		if(clothes.clothing_flags & MASKINTERNALS)
			return FALSE
	return TRUE

/**
 * Worn pieces that already fit the look, so the overwrite leaves them on: anything from LustWish,
 * bimbo-coded outfits (cheerleader, schoolgirl, bunny suits and more, see bimbo_outfits.dm), dresses, skirts, maid outfits and heels. You picked it, and reality agrees.
 */
/proc/is_thematic_piece(obj/item/worn)
	if(isnull(worn))
		return FALSE
	if(findtext("[worn.icon]", "lewd_items") || findtext("[worn.worn_icon]", "lewd_items"))
		return TRUE
	if(istype(worn, /obj/item/clothing/under/dress))
		return TRUE
	if(is_type_in_typecache(worn, GLOB.bimbo_coded_outfits))
		return TRUE
	if(is_type_in_typecache(worn, GLOB.bimbo_lustwish_stock))
		return TRUE
	var/worn_name = LOWER_TEXT(worn.name)
	if(istype(worn, /obj/item/clothing/under) && findtext(worn_name, "bunny"))
		return TRUE
	for(var/word in list("skirt", "dress", "maid", "heel", "stocking", "garter", "corset", "lingerie", "bikini"))
		if(findtext(worn_name, word))
			return TRUE
	return FALSE

/// Swaps old_item (may be null) for new_item in a slot. Accessories move over, and anything inside drops.
/datum/component/bimbo/proc/transform_worn(obj/item/old_item, obj/item/new_item, slot)
	var/mob/living/carbon/human/holder = parent
	if(old_item && !holder.temporarilyRemoveItemFromInventory(old_item, force = TRUE, idrop = FALSE))
		qdel(new_item)
		return FALSE
	if(!holder.equip_to_slot_if_possible(new_item, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		// Could not wear it: put the old item back
		if(old_item)
			holder.equip_to_slot_if_possible(old_item, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE)
		qdel(new_item)
		return FALSE
	if(old_item)
		var/obj/item/clothing/under/old_uniform = old_item
		var/obj/item/clothing/under/new_uniform = new_item
		if(istype(old_uniform) && istype(new_uniform))
			for(var/obj/item/clothing/accessory/accessory as anything in old_uniform.attached_accessories)
				old_uniform.remove_accessory(accessory)
				if(!new_uniform.attach_accessory(accessory, attach_message = FALSE))
					accessory.forceMove(holder.drop_location())
		spill_contents(old_item)
		qdel(old_item)
	return TRUE

/// Drops whatever was stored in an item that is about to vanish
/datum/component/bimbo/proc/spill_contents(obj/item/vanishing)
	var/mob/living/carbon/human/holder = parent
	var/atom/drop_spot = holder.drop_location()
	// A key that only fits the vanishing collar would be junk on the floor
	for(var/obj/item/key/kink_collar/collar_key in vanishing)
		if(collar_key.key_id == REF(vanishing))
			qdel(collar_key)
	if(vanishing.atom_storage)
		vanishing.atom_storage.remove_all(drop_spot)
	for(var/obj/item/inside in vanishing)
		inside.forceMove(drop_spot)

/**
 * The IDs this person is using right now: the one they wear (or the one in their worn PDA) and any in their hands.
 * Cards registered to someone else don't count, so a HoP handling the crew's cards leaves them alone.
 */
/datum/component/bimbo/proc/get_ids_in_use()
	var/mob/living/carbon/human/holder = parent
	var/list/obj/item/card/id/advanced/cards = list()
	var/list/obj/item/candidates = list(holder.wear_id, holder.get_active_held_item(), holder.get_inactive_held_item())
	for(var/obj/item/candidate in candidates)
		var/obj/item/card/id/advanced/card = candidate.GetID()
		if(!istype(card))
			continue
		if(card.registered_name && card.registered_name != holder.real_name)
			continue
		cards |= card
	return cards

/**
 * The ID you wear (or hold) reads "Slut", and so does the manifest. Cards in your bag and other people's cards are left alone.
 * PDAs you carry or that are registered to you turn pink. With no ID of yours anywhere, a new one appears on you.
 */
/datum/component/bimbo/proc/overwrite_job()
	var/mob/living/carbon/human/holder = parent
	var/list/obj/item/card/id/advanced/cards = get_ids_in_use()
	var/datum/bank_account/account = SSeconomy.bank_accounts_by_id["[holder.account_id]"]

	if(!length(cards))
		var/has_spare = FALSE
		for(var/obj/item/card/id/advanced/spare in holder.get_all_contents())
			if(spare.registered_name == holder.real_name)
				has_spare = TRUE
				break
		if(!has_spare)
			var/obj/item/card/id/advanced/new_card = new(holder.drop_location())
			new_card.registered_name = holder.real_name
			new_card.registered_age = holder.age
			if(account)
				new_card.registered_account = account
				LAZYADD(account.bank_cards, new_card)
			SSid_access.apply_trim_to_card(new_card, /datum/id_trim/maverick_bimbo)
			restyle_card(new_card)
			new_card.update_label()
			if(!holder.equip_to_slot_if_possible(new_card, ITEM_SLOT_ID, disable_warning = TRUE))
				holder.put_in_hands(new_card)
			cards += new_card

	for(var/obj/item/card/id/advanced/card as anything in cards)
		if(card.assignment == BIMBO_ID_ASSIGNMENT && (card.trim_assignment_override == BIMBO_ID_ASSIGNMENT || card.trim?.assignment == BIMBO_ID_ASSIGNMENT))
			continue
		SSid_access.apply_trim_override(card, /datum/id_trim/maverick_bimbo, check_forged = FALSE)
		// The label reads the real assignment, so it changes too. Access is separate and stays.
		card.assignment = BIMBO_ID_ASSIGNMENT
		restyle_card(card)
		card.update_label()

	GLOB.manifest.modify(holder.real_name, BIMBO_ID_ASSIGNMENT, BIMBO_ID_ASSIGNMENT)
	// LustWish pays a retainer on top of the paycheck. They were hired for their body.
	if(account)
		account.bimbo_retainer = TRUE

	// Every PDA you carry turns pink, wherever it sits (pocket, belt, bag), and so do PDAs registered to you elsewhere
	var/list/obj/item/modular_computer/pdas = list()
	for(var/obj/item/modular_computer/pda/pda in holder.get_all_contents())
		pdas |= pda
	for(var/messenger_ref in GLOB.pda_messengers)
		var/datum/computer_file/program/messenger/messenger = GLOB.pda_messengers[messenger_ref]
		var/obj/item/modular_computer/pda/pda = messenger?.computer
		if(istype(pda) && pda.saved_identification == holder.real_name)
			pdas |= pda
	for(var/obj/item/modular_computer/pda/pda as anything in pdas)
		if(pda.saved_identification && pda.saved_identification != holder.real_name)
			continue
		// Plain tablet config: head and captain configs want more colors and crash the renderer with two
		pda.set_greyscale(BIMBO_PDA_COLORS, /datum/greyscale_config/tablet)
		pda.update_slot_icon()
		if(!pda.saved_identification || pda.saved_identification == holder.real_name)
			pda.imprint_id(holder.real_name, BIMBO_ID_ASSIGNMENT)
		pda.device_theme = PDA_THEME_BIMBO
	holder.update_ID_card()

/**
 * Plain cards turn LustWish black. Gold cards stay gold, as proof of how you got there.
 * Every other special card keeps its look. All of them get the new description.
 */
/datum/component/bimbo/proc/restyle_card(obj/item/card/id/advanced/card)
	if(istype(card, /obj/item/card/id/advanced/gold))
		card.desc = BIMBO_ID_GOLD_DESC
	else
		card.desc = BIMBO_ID_DESC
		if(card.type == /obj/item/card/id/advanced)
			card.icon_state = "card_black"
			card.assigned_icon_state = "assigned_syndicate"
	card.update_icon()

/**
 * One hexacrocin overdose roll.
 * Needs the bimbofication pref. Returns TRUE if anything happened.
 */
/proc/bimbo_hit(mob/living/carbon/human/target)
	if(!istype(target) || !target.mob_consents(/datum/preference/toggle/erp/bimbofication))
		return FALSE
	var/datum/component/bimbo/bimbo = target.GetComponent(/datum/component/bimbo) || target.AddComponent(/datum/component/bimbo)
	if(!bimbo)
		return FALSE
	bimbo.adjust_bonus(BIMBO_HIT_INTENSITY)
	target.visible_message(
		span_userlove("[target] blinks, then breaks into a bubbly, airheaded giggle."),
		span_userlove("Your head feels light and bubbly."),
	)
	return TRUE

/// A burst of pink hearts and a little sparkle sound
/proc/bimbo_heart_burst(turf/where)
	if(!where)
		return
	for(var/i in 1 to 3)
		new /obj/effect/temp_visual/heart(where)
	playsound(where, 'sound/effects/magic/charge.ogg', 40, TRUE, frequency = 1.5)

/**
 * Turns the armor vest [holder] is wearing into a fashion armor vest with the same protection and suit storage.
 * This is the only way to get one. Returns the new vest, or null if there was nothing to swap.
 */
/proc/bimbo_fashion_vest_swap(mob/living/carbon/human/holder)
	var/obj/item/clothing/suit/armor/vest/old_vest = holder.wear_suit
	if(!istype(old_vest) || istype(old_vest, /obj/item/clothing/suit/armor/vest/fashion) || is_thematic_piece(old_vest))
		return null
	if(HAS_TRAIT(old_vest, TRAIT_NODROP) || (old_vest.resistance_flags & INDESTRUCTIBLE))
		return null
	var/obj/item/clothing/suit/armor/vest/fashion/new_vest = new(holder.drop_location())
	new_vest.set_armor(old_vest.get_armor())
	new_vest.allowed = old_vest.allowed?.Copy()
	var/obj/item/stored = holder.s_store
	if(!holder.temporarilyRemoveItemFromInventory(old_vest, force = TRUE, idrop = FALSE))
		qdel(new_vest)
		return null
	if(!holder.equip_to_slot_if_possible(new_vest, ITEM_SLOT_OCLOTHING, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		holder.equip_to_slot_if_possible(old_vest, ITEM_SLOT_OCLOTHING, disable_warning = TRUE, bypass_equip_delay_self = TRUE)
		qdel(new_vest)
		return null
	// Taking the old vest off dropped whatever hung on it
	if(stored && !QDELETED(stored) && stored.loc != holder)
		holder.equip_to_slot_if_possible(stored, ITEM_SLOT_SUITSTORE, disable_warning = TRUE, bypass_equip_delay_self = TRUE)
	var/atom/drop_spot = holder.drop_location()
	if(old_vest.atom_storage)
		old_vest.atom_storage.remove_all(drop_spot)
	for(var/obj/item/inside in old_vest)
		inside.forceMove(drop_spot)
	qdel(old_vest)
	return new_vest
