/// Cute clothes feel good. Bulky protective gear does not.
/datum/component/bimbo/proc/update_fashion_mood()
	var/static/list/bulky_gear = typecacheof(list(
		/obj/item/clothing/suit/bio_suit,
		/obj/item/clothing/suit/hazardvest,
		/obj/item/clothing/suit/mod,
		/obj/item/clothing/suit/space,
		/obj/item/clothing/suit/utility,
	))
	var/mob/living/carbon/human/holder = parent
	var/new_mood
	if(holder.wear_suit && is_type_in_typecache(holder.wear_suit, bulky_gear) && !is_lustwish_modsuit_part(holder.wear_suit))
		new_mood = /datum/mood_event/bimbo_ugly_outfit
	else if(is_wearing_cute_outfit())
		new_mood = /datum/mood_event/bimbo_cute_outfit

	var/datum/mood_event/current = holder.mob_mood?.mood_events["bimbo_fashion"]
	if(current?.type == new_mood)
		return
	if(new_mood)
		holder.add_mood_event("bimbo_fashion", new_mood)
	else
		holder.clear_mood_event("bimbo_fashion")

/// Both ordinary high heels and the seamless pair count in addition to the outfit mood.
/datum/component/bimbo/proc/update_heels_mood()
	var/mob/living/carbon/human/holder = parent
	var/datum/quirk/equipping/seamless_clothes/heels_quirk = holder.get_quirk(/datum/quirk/equipping/seamless_clothes)
	var/wearing_heels = !!(istype(holder.shoes, /obj/item/clothing/shoes/high_heels) || (heels_quirk?.shoes && holder.shoes == heels_quirk.shoes))
	var/has_mood = !!holder.mob_mood?.mood_events["bimbo_heels"]
	if(wearing_heels == has_mood)
		return
	if(wearing_heels)
		holder.add_mood_event("bimbo_heels", /datum/mood_event/bimbo_seamless_heels)
	else
		holder.clear_mood_event("bimbo_heels")

/datum/component/bimbo/proc/is_wearing_cute_outfit()
	var/mob/living/carbon/human/holder = parent
	if(has_synergy(/datum/quirk/equipping/seamless_clothes))
		return TRUE
	if(istype(holder.w_uniform, /obj/item/clothing/under/dress))
		return TRUE
	var/uniform_name = LOWER_TEXT(holder.w_uniform?.name)
	if(findtext(uniform_name, "skirt") || findtext(uniform_name, "dress") || findtext(uniform_name, "maid"))
		return TRUE
	if(findtext(LOWER_TEXT(holder.shoes?.name), "heel"))
		return TRUE
	// Anything from LustWish counts, and so does anything else that fits the look
	for(var/obj/item/worn in list(holder.w_uniform, holder.wear_suit, holder.shoes, holder.gloves, holder.wear_neck, holder.head, holder.ears, holder.wear_mask, holder.glasses))
		if(is_thematic_piece(worn))
			return TRUE
	return FALSE

/// Cancels part of the holder's negative mood. Thinking about bad stuff is hard.
/datum/component/bimbo/proc/update_bliss()
	var/mob/living/carbon/human/holder = parent
	var/datum/mood/mood = holder.mob_mood
	if(!mood)
		return
	var/negative_total = 0
	for(var/category in mood.mood_events)
		if(category == "bimbo_bliss" || category == "bimbo_fashion" || category == "bimbo_restless")
			continue
		var/datum/mood_event/event = mood.mood_events[category]
		if(!event.hidden && event.mood_change < 0)
			negative_total -= event.mood_change

	// Bliss is itself a positive event. Convert the intended relief back to raw points.
	var/offset = 0
	if(mood.positive_mood_modifier > 0)
		offset = round(negative_total * max(0, mood.negative_mood_modifier) * bliss_fraction() / mood.positive_mood_modifier)
	var/datum/mood_event/bliss = mood.mood_events["bimbo_bliss"]
	if(offset < 1)
		if(bliss)
			holder.clear_mood_event("bimbo_bliss")
		return
	if(!bliss)
		holder.add_mood_event("bimbo_bliss", /datum/mood_event/bimbo_bliss)
		bliss = mood.mood_events["bimbo_bliss"]
	if(bliss && bliss.mood_change != offset)
		bliss.mood_change = offset
		mood.update_mood()

/// A rewritten past makes ordinary worries seem distant. Fashion still matters.
/datum/component/bimbo/proc/bliss_fraction()
	if(hardcore && !transforming)
		return BIMBO_BLISS_PERMANENT
	if(overwrites && bonus)
		return BIMBO_BLISS_OVERWRITE
	return BIMBO_BLISS_MAX * get_effective_intensity() / BIMBO_MAX_INTENSITY

/// Reuse the same sources of satisfaction as the existing satiety system.
/datum/component/bimbo/proc/update_needs_mood()
	var/mob/living/carbon/human/holder = parent
	var/datum/mood_event/current = holder.mob_mood?.mood_events["bimbo_restless"]
	var/desired
	if(!(from_quirk || hardcore) || !holder.mob_mood || world.time < satiated_until || needs_met() || !holder.mob_consents(/datum/preference/toggle/erp))
		needs_unmet_since = null
	else if(isnull(needs_unmet_since))
		needs_unmet_since = world.time
	else if(world.time >= needs_unmet_since + BIMBO_SATIETY_DURATION)
		desired = hardcore ? /datum/mood_event/bimbo_restless/hardcore : /datum/mood_event/bimbo_restless
	if(current?.type == desired)
		return
	if(current)
		holder.clear_mood_event("bimbo_restless")
	if(desired)
		holder.add_mood_event("bimbo_restless", desired)

/datum/mood_event/bimbo_restless
	description = span_userlove("I could use a little attention. Even a mirror would do.")
	mood_change = -2

/datum/mood_event/bimbo_restless/hardcore
	description = span_userlove("Okay, seriously. When did I turn invisible?")
	mood_change = -5

/datum/mood_event/bimbo_attention
	description = span_userlove("Ooh, somebody's paying attention to me!")
	mood_change = 3
	timeout = 2 MINUTES

/datum/mood_event/bimbo_mirror
	description = span_userlove("I look sooo good.")
	mood_change = 2
	timeout = 3 MINUTES

/datum/mood_event/bimbo_cute_outfit
	description = span_userlove("This outfit is super cute.")
	mood_change = 2

/datum/mood_event/bimbo_seamless_heels
	description = span_userlove("These heels fit like they were made for me.")
	mood_change = BIMBO_SEAMLESS_HEELS_MOOD

/datum/mood_event/bimbo_ugly_outfit
	description = span_userlove("I'm sure it's very practical. I hate it.")
	mood_change = -2

/// mood_change is set at runtime by the bimbo component
/datum/mood_event/bimbo_bliss
	description = span_userlove("I was upset about something a minute ago. It seemed really important at the time.")
	mood_change = 0

/datum/mood_event/bimbo_pulse
	description = span_userlove("Everything is so pink and fuzzy and nice!")
	mood_change = 4
	timeout = 2 MINUTES

/// A MODsuit in LustWish colors is cute, actually. The overwrite paints it, and so does any paint job with LustWish pink in it.
/datum/component/bimbo/proc/is_lustwish_modsuit_part(obj/item/worn)
	if(!istype(worn, /obj/item/clothing/suit/mod))
		return FALSE
	var/mob/living/carbon/human/holder = parent
	var/obj/item/mod/control/suit = holder.back
	if(istype(suit) && suit.lustwish_painted)
		return TRUE
	return !!findtext(LOWER_TEXT(worn.greyscale_colors), LOWER_TEXT(BIMBO_LUSTWISH_PINK))
