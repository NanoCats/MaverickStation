/datum/quirk/bimbo
	name = "Bimbo"
	desc = "Requires Bimbofication enabled. You talk like a total airhead, lose your train of thought and look fabulous doing it. Your figure has a minimum size and your lipstick never comes off."
	icon = FA_ICON_FACE_KISS_WINK_HEART
	value = -6
	gain_text = span_purple("Your thoughts go all soft and fuzzy.")
	lose_text = span_notice("Your head feels clear and sharp again.")
	medical_record_text = "Patient shows a short attention span and poor recall of long words. Responds well to compliments."
	mail_goodies = list(/obj/item/lipstick/quantum, /obj/item/clothing/shoes/high_heels, /obj/item/clothing/gloves/evening)
	erp_quirk = TRUE

/datum/quirk_constant_data/bimbo
	associated_typepath = /datum/quirk/bimbo
	customization_options = list(
		/datum/preference/numeric/bimbo_intensity,
		/datum/preference/color/bimbo_lipstick_color,
		/datum/preference/toggle/bimbo_hardcore,
	)

/datum/quirk/bimbo/add(client/client_source)
	if(inert)
		return
	var/intensity = client_source?.prefs.read_preference(/datum/preference/numeric/bimbo_intensity) || BIMBO_QUIRK_MIN_INTENSITY
	var/color = client_source?.prefs.read_preference(/datum/preference/color/bimbo_lipstick_color) || BIMBO_DEFAULT_LIPSTICK_COLOR
	if(client_source?.prefs.read_preference(/datum/preference/toggle/bimbo_hardcore))
		gain_text = null
		// Delay the component too. Its first refresh would otherwise give the ending away.
		addtimer(CALLBACK(src, PROC_REF(start_shift_onset), quirk_holder, intensity, color), rand(10 SECONDS, 2 MINUTES))
		return
	apply_baseline(intensity, color)

/datum/quirk/bimbo/proc/start_shift_onset(mob/living/carbon/human/original_holder, intensity, color)
	if(!ishuman(original_holder) || QDELETED(original_holder) || quirk_holder != original_holder || !original_holder.has_quirk(type))
		return
	if(original_holder.stat == DEAD || !original_holder.client)
		RegisterSignals(original_holder, list(COMSIG_LIVING_REVIVE, COMSIG_MOB_LOGIN), PROC_REF(resume_shift_onset), override = TRUE)
		return
	if(!bimbo_quirk_allowed(original_holder.client.prefs))
		return
	if(original_holder.mind?.GetComponent(/datum/component/bimbo_history))
		return
	original_holder.gain_trauma(/datum/brain_trauma/very_special/bimbo_hardcore, TRAUMA_RESILIENCE_ABSOLUTE)
	apply_baseline(intensity, color)

/// A disconnect or death during the random delay must not permanently skip the onset.
/datum/quirk/bimbo/proc/resume_shift_onset(mob/living/carbon/human/holder)
	SIGNAL_HANDLER
	if(holder != quirk_holder || holder.stat == DEAD || !holder.client)
		return
	UnregisterSignal(holder, list(COMSIG_LIVING_REVIVE, COMSIG_MOB_LOGIN))
	var/datum/preferences/prefs = holder.client.prefs
	addtimer(CALLBACK(src, PROC_REF(start_shift_onset), holder, prefs.read_preference(/datum/preference/numeric/bimbo_intensity), prefs.read_preference(/datum/preference/color/bimbo_lipstick_color)), 1)

/datum/quirk/bimbo/proc/apply_baseline(intensity, color)
	var/datum/component/bimbo/bimbo = quirk_holder.GetComponent(/datum/component/bimbo)
	if(!bimbo)
		quirk_holder.AddComponent(/datum/component/bimbo, intensity, TRUE, color)
		return
	bimbo.lipstick_color = color
	bimbo.set_baseline(intensity, TRUE)

/// A voluntary bimbo starts the round with a little LustWish gift box, once, if her toy preferences allow it.
/datum/quirk/bimbo/add_unique(client/client_source)
	if(!bimbo_kit_allowed(client_source))
		return
	var/obj/item/storage/box/bimbo_starter_kit/kit = new(get_turf(quirk_holder))
	if(quirk_holder.equip_to_storage(kit, ITEM_SLOT_BACK, indirect_action = TRUE))
		kit_spot = "in your bag"
	else if(quirk_holder.put_in_hands(kit))
		kit_spot = "in your hands"
	else
		kit_spot = "at your feet"

/datum/quirk/bimbo/post_add()
	. = ..()
	if(kit_spot)
		to_chat(quirk_holder, span_purple("Your LustWish gift box is [kit_spot]. Cute!"))

/datum/quirk/bimbo
	/// Where the starter kit ended up, for the message once the player is here
	var/kit_spot

/// Only for players with lewd items on and sex toys allowed in their preferences
/proc/bimbo_kit_allowed(client/client_source)
	if(!bimbo_quirk_allowed(client_source?.prefs) || CONFIG_GET(flag/disable_lewd_items) || CONFIG_GET(flag/disable_erp_preferences))
		return FALSE
	return client_source.prefs.read_preference(/datum/preference/toggle/erp/sex_toy)

/// The starter kit: a few condoms and a vibrator, all from the LustWish
/obj/item/storage/box/bimbo_starter_kit
	name = "LustWish gift box"
	desc = "A little box with a heart-shaped LustWish sticker on the lid. It rattles."

/obj/item/storage/box/bimbo_starter_kit/Initialize(mapload)
	. = ..()
	// The vibrator is a normal-sized item, so it can go back in after you take it out
	atom_storage.max_specific_storage = WEIGHT_CLASS_NORMAL

/obj/item/storage/box/bimbo_starter_kit/PopulateContents()
	for(var/i in 1 to 3)
		new /obj/item/condom_pack(src)
	new /obj/item/clothing/sextoy/vibrator(src)
	new /obj/item/clothing/sextoy/eggvib(src)

/datum/quirk/bimbo/remove()
	UnregisterSignal(quirk_holder, list(COMSIG_LIVING_REVIVE, COMSIG_MOB_LOGIN))
	var/datum/component/bimbo/bimbo = quirk_holder.GetComponent(/datum/component/bimbo)
	bimbo?.set_baseline(0, FALSE)

/datum/preference/numeric/bimbo_intensity
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	savefile_key = "bimbo_intensity"
	savefile_identifier = PREFERENCE_CHARACTER
	can_randomize = FALSE
	minimum = BIMBO_QUIRK_MIN_INTENSITY
	maximum = BIMBO_MAX_INTENSITY
	step = 5

/datum/preference/numeric/bimbo_intensity/create_default_value()
	return BIMBO_QUIRK_MIN_INTENSITY

/datum/preference/numeric/bimbo_intensity/is_accessible(datum/preferences/preferences)
	if(!..())
		return FALSE
	return /datum/quirk/bimbo::name in preferences.all_quirks

/datum/preference/numeric/bimbo_intensity/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return

/datum/preference/color/bimbo_lipstick_color
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	savefile_key = "bimbo_lipstick_color"
	savefile_identifier = PREFERENCE_CHARACTER
	can_randomize = FALSE

/datum/preference/color/bimbo_lipstick_color/create_default_value()
	return BIMBO_DEFAULT_LIPSTICK_COLOR

/datum/preference/color/bimbo_lipstick_color/is_accessible(datum/preferences/preferences)
	if(!..())
		return FALSE
	return /datum/quirk/bimbo::name in preferences.all_quirks

/datum/preference/color/bimbo_lipstick_color/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return

/// Hardcore begins at an unpredictable point early in the shift.
/datum/preference/toggle/bimbo_hardcore
	category = PREFERENCE_CATEGORY_MANUALLY_RENDERED
	savefile_key = "bimbo_hardcore"
	savefile_identifier = PREFERENCE_CHARACTER
	can_randomize = FALSE
	default_value = FALSE

/datum/preference/toggle/bimbo_hardcore/is_accessible(datum/preferences/preferences)
	if(!..())
		return FALSE
	return /datum/quirk/bimbo::name in preferences.all_quirks

/datum/preference/toggle/bimbo_hardcore/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	return

/// Both switches matter. A saved child toggle can outlive its master switch.
/proc/bimbo_quirk_allowed(datum/preferences/prefs)
	return prefs && !CONFIG_GET(flag/disable_erp_preferences) && prefs.read_preference(/datum/preference/toggle/master_erp_preferences) && prefs.read_preference(/datum/preference/toggle/erp/bimbofication)

/// Strip the point credit before ordinary quirk validation. Only drop unaffordable positives.
/datum/preferences/proc/check_bimbo_selection()
	if(!(/datum/quirk/bimbo::name in all_quirks) || bimbo_quirk_allowed(src))
		return
	all_quirks = SSquirks.filter_invalid_quirks(all_quirks - /datum/quirk/bimbo::name, augments)
	to_chat(parent, span_notice("Bimbo requires Bimbofication enabled. Your quirk points have been recalculated."))

/datum/preferences/validate_quirks()
	check_bimbo_selection()
	return ..()

/datum/controller/subsystem/processing/quirks/AssignQuirks(mob/living/user, client/applied_client)
	applied_client.prefs.check_bimbo_selection()
	return ..()

/datum/preference_middleware/quirks/give_quirk(list/params, mob/user)
	if(params["quirk"] == /datum/quirk/bimbo::name && !bimbo_quirk_allowed(preferences))
		to_chat(user, span_warning("Enable Bimbofication in your preferences before choosing Bimbo."))
		tainted = TRUE
		preferences.update_static_data(user, always_instant = TRUE)
		return TRUE
	return ..()

/// With Bimbofication off the quirk still attaches, like any quirk, but does nothing: no change, no kit, no text.
/datum/quirk/bimbo/add_to_holder(mob/living/new_holder, quirk_transfer = FALSE, client/client_source, unique = TRUE, announce = TRUE)
	inert = !bimbo_quirk_allowed(client_source?.prefs || new_holder?.client?.prefs)
	if(inert)
		gain_text = null
		lose_text = null
	return ..()

/datum/quirk/bimbo
	/// Added without the Bimbofication pref. Selection already refuses this, so it only happens if the pref changed later.
	var/inert = FALSE
