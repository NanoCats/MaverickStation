/// Liquid Latex reacts once on exposure. Metabolism must never reapply a removed coating.
/datum/reagent/liquid_latex
	name = "Liquid Latex"
	description = "A self-spreading black latex that clings to skin, fabric and metal. Larger doses spread faster."
	color = "#232228"
	taste_description = "bitter rubber with a sharp ammonia aftertaste"
	penetrates_skin = NONE

/datum/reagent/liquid_latex/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume, show_message = TRUE, touch_protection = 0)
	. = ..()
	if(exposed_mob.stat == DEAD || CONFIG_GET(flag/disable_lewd_items))
		return
	// Any route coats the outside, even on a sealed chassis.
	if(!(methods & (TOUCH | VAPOR | INGEST | INJECT | PATCH)))
		return
	var/dose = reac_volume
	if(dose < 1)
		return
	if(!exposed_mob.mob_consents(/datum/preference/toggle/erp/object_tf))
		return
	var/datum/component/rubberization/coating = exposed_mob.GetComponent(/datum/component/rubberization)
	if(!coating)
		coating = exposed_mob.AddComponent(/datum/component/rubberization)
	coating.expose(dose)

/obj/item/reagent_containers/cup/beaker/liquid_latex
	name = "LustWish Liquid Latex"
	desc = "Thick black latex clings to the glass. The fine print promises a glossy, seamless finish from head to toe."
	list_reagents = list(/datum/reagent/liquid_latex = 50)

/datum/mood_event/latex_spreading
	description = span_warning("It's still spreading. I can feel every inch of it.")
	mood_change = -2

/datum/mood_event/latex_tightening
	description = span_warning("It's getting tight. How much further is it going to go?")
	mood_change = -4

/datum/mood_event/latex_set
	description = span_purple("I could slip out of this. I think I'd rather let it hold me.")
	mood_change = 3

/// The usual OOC Safe Word verb belongs to humans only. Other coated bodies get this one
/// while the coating lasts. A proc verb, so no other mob carries it.
GAME_VERB_PROC_DESC(/mob/living, remove_liquid_latex, "OOC Safe Word (Liquid Latex)", "Stop and remove the coating.", "OOC")
	log_message("[key_name(src)] used the Liquid Latex OOC Safe Word verb.", LOG_ATTACK)
	SEND_SIGNAL(src, COMSIG_OOC_ESCAPE)

/// Leave overlays_standing and the shared limb cache untouched. Swap only the displayed copies.
/datum/component/rubberization
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/list/coated[TOTAL_LAYERS]
	/// Share identical named parts on this wearer while spreading, including across redraws.
	var/list/spread_sheets = list()
	/// Weak references follow the exposed items, never their replacements.
	var/list/exposed_gear = list()
	var/total_dose = 0
	var/progress = 0
	/// Trigger once per interval, even if another dose changes the speed.
	var/next_bubble = 0
	var/coverage = 0
	var/spread_frame = 1
	var/step_count = 0
	var/drain_elapsed = 0
	/// Original and applied sizes keyed by the actual organ, never by slot.
	var/list/original_sizes = list()
	var/list/applied_sizes = list()
	COOLDOWN_DECLARE(muffled_sound)
	/// The gagged line and the tick it was spoken, kept so accents in treat_message can't add to it.
	var/list/muffled_line
	var/static/list/body_layers = list(BODYPARTS_LAYER, BODY_LAYER, HAIR_LAYER, EYES_LAYER, NIPPLES_LAYER, PENIS_LAYER, VAGINA_LAYER, ANUS_LAYER)
	var/static/list/gear_layers = list(UNIFORM_LAYER, SUIT_LAYER, HEAD_LAYER, FACEMASK_LAYER, BACK_LAYER, NECK_LAYER, SUIT_STORE_LAYER, BELT_LAYER, GLASSES_LAYER, EARS_LAYER, SHOES_LAYER, GLOVES_LAYER, ID_LAYER, HANDS_LAYER)

/datum/component/rubberization/Initialize()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/rubberization/RegisterWithParent()
	var/mob/living/wearer = parent
	RegisterSignal(wearer, COMSIG_OOC_ESCAPE, PROC_REF(release))
	RegisterSignal(wearer, COMSIG_ATOM_EXAMINE, PROC_REF(on_examine))
	if(!ishuman(wearer))
		ASSIGN_GAME_VERB(wearer, /mob/living, remove_liquid_latex)
		return
	RegisterSignal(wearer, COMSIG_CARBON_APPLY_OVERLAY, PROC_REF(on_apply))
	RegisterSignal(wearer, COMSIG_CARBON_REMOVE_OVERLAY, PROC_REF(on_remove))
	RegisterSignal(wearer, COMSIG_MOB_EQUIPPED_ITEM, PROC_REF(on_equip))
	RegisterSignal(wearer, COMSIG_MOB_UNEQUIPPED_ITEM, PROC_REF(on_unequip))

/datum/component/rubberization/proc/expose(dose)
	var/added_gear = FALSE
	if(ishuman(parent))
		var/mob/living/carbon/human/human = parent
		var/old_count = length(exposed_gear)
		for(var/obj/item/item in human.get_equipped_items(INCLUDE_HELD))
			exposed_gear |= WEAKREF(item)
		if(human.s_store)
			exposed_gear |= WEAKREF(human.s_store)
		added_gear = length(exposed_gear) > old_count
	total_dose += dose
	if(!coverage)
		START_PROCESSING(SSfastprocess, src)
		spread_frame = 1
		update_coverage(1)
	else if(added_gear)
		var/mob/living/carbon/human/human = parent
		for(var/index in gear_layers)
			refresh_layer(human, index, human.overlays_standing[index], FALSE)
		tint_carried_items()

/// Fully coated at once, gear included, with no spread. For the Latexified quirk.
/datum/component/rubberization/proc/start_sealed()
	if(coverage)
		return
	if(ishuman(parent))
		var/mob/living/carbon/human/human = parent
		for(var/obj/item/item in human.get_equipped_items(INCLUDE_HELD))
			exposed_gear |= WEAKREF(item)
	progress = 1
	spread_frame = 32
	update_coverage(8, quiet = TRUE)

/// The coating continues after metabolism. Later doses speed up only the remaining spread.
/datum/component/rubberization/process(seconds_per_tick)
	if(coverage == 8)
		return PROCESS_KILL
	var/mob/living/wearer = parent
	drain_elapsed += seconds_per_tick
	if(drain_elapsed >= 1)
		var/drain = min(2 * drain_elapsed, 45 - wearer.get_stamina_loss())
		if(drain > 0 && wearer.stat != DEAD)
			wearer.adjust_stamina_loss(drain)
		drain_elapsed = 0
	progress = min(1, progress + seconds_per_tick * sqrt(min(total_dose, 100)) / 90)
	// Leave room for the stretch at 4/7 and the final seal. Skip missed cues on lag.
	if(progress >= next_bubble && progress < 0.84)
		if(progress < 0.48 || progress >= 0.7)
			conditional_pref_sound(wearer, pick(
				'modular_~maverick/sound/latex/bubble1.ogg',
				'modular_~maverick/sound/latex/bubble2.ogg',
				'modular_~maverick/sound/latex/bubble3.ogg',
			), 20, TRUE, -3)
		if(progress < 0.30)
			next_bubble = rand(38, 45) / 100
		else if(progress < 0.7)
			next_bubble = rand(70, 79) / 100
		else
			next_bubble = 1
	var/next_stage = min(8, 1 + round(progress * 7))
	// Even if processing lags, give the sealed-eye stage at least one tick.
	if(coverage < 7 && next_stage == 8)
		next_stage = 7
	var/frame = min(32, 1 + round(progress * 32))
	if(next_stage != coverage || frame != spread_frame)
		spread_frame = frame
		update_coverage(next_stage)
	if(coverage == 8)
		return PROCESS_KILL

/// quiet skips the chat lines and sounds, for a body that starts the round already sealed.
/datum/component/rubberization/proc/update_coverage(stage, quiet = FALSE)
	var/mob/living/wearer = parent
	if(!coverage && !quiet)
		next_bubble = rand(16, 25) / 100
		conditional_pref_sound(wearer, 'modular_~maverick/sound/latex/contact.ogg', 22, TRUE, -3)
		wearer.add_mood_event("liquid_latex", /datum/mood_event/latex_spreading)
		to_chat(wearer, span_notice("A cool film clings to you."))
	if(coverage < 4 && stage >= 4 && stage < 8)
		wearer.add_mood_event("liquid_latex", /datum/mood_event/latex_tightening)
		to_chat(wearer, span_warning("The latex tightens around you."))
	if(coverage < 5 && stage >= 5 && ishuman(wearer))
		enhance_figure(wearer, quiet)
	if(coverage < 6 && stage >= 6)
		RegisterSignal(wearer, COMSIG_MOB_SAY, PROC_REF(muffle))
		RegisterSignal(wearer, COMSIG_LIVING_TREAT_MESSAGE, PROC_REF(keep_muffled))
	if(coverage < 7 && stage >= 7)
		if(!quiet)
			to_chat(wearer, span_warning("The glossy material creeps over your eyes."))
		if(ishuman(wearer))
			var/mob/living/carbon/human/masked = wearer
			RegisterSignal(masked, COMSIG_HUMAN_GET_VISIBLE_NAME, PROC_REF(hide_face))
			masked.update_visible_name()
		wearer.become_blind(REF(src))
	if(stage == 8 && coverage != 8)
		spread_sheets.Cut()
		clear_eyes()
		wearer.add_mood_event("liquid_latex", /datum/mood_event/latex_set)
		if(!quiet)
			conditional_pref_sound(wearer, 'modular_~maverick/sound/latex/seal.ogg', 18, TRUE, -3)
			to_chat(wearer, span_purple("You relax into the tight embrace."))
		// Sealed in, so there is nothing to breathe through.
		ADD_TRAIT(wearer, TRAIT_NOBREATH, REF(src))
		if(ishuman(wearer))
			ADD_TRAIT(wearer, TRAIT_SILENT_FOOTSTEPS, REF(src))
			RegisterSignal(wearer, COMSIG_MOVABLE_MOVED, PROC_REF(heel_step))
	coverage = stage
	if(!ishuman(wearer))
		// Single-sprite bodies have no limb cache. Fade from identity to tinted luminance.
		wearer.add_filter("liquid_latex", 10, color_matrix_filter(latex_tint()))
		return
	var/mob/living/carbon/human/human = wearer
	for(var/index in body_layers)
		refresh_layer(human, index, human.overlays_standing[index], TRUE)
	for(var/index in gear_layers)
		refresh_layer(human, index, human.overlays_standing[index], TRUE)
	tint_carried_items()

/// Fade from identity to tinted luminance as the coating spreads. Used where there is no limb cache to redraw.
/datum/component/rubberization/proc/latex_tint()
	var/mix = coverage == 8 ? 1 : spread_frame / 33
	var/keep = 1 - mix
	return list(
		keep + 0.054*mix, 0.048*mix, 0.057*mix, 0,
		0.106*mix, keep + 0.094*mix, 0.112*mix, 0,
		0.020*mix, 0.018*mix, keep + 0.021*mix, 0,
		0, 0, 0, 1,
		0.044*mix, 0.040*mix, 0.053*mix, 0,
	)

/// The worn copies are redrawn, but the items' own sprites show in the inventory and hands. Tint those too.
/datum/component/rubberization/proc/tint_carried_items()
	var/mob/living/carbon/human/wearer = parent
	var/list/tint = latex_tint()
	for(var/obj/item/item as anything in wearer.get_equipped_items(INCLUDE_HELD))
		if(WEAKREF(item) in exposed_gear)
			item.add_filter("liquid_latex", 10, color_matrix_filter(tint))

/datum/component/rubberization/proc/on_equip(mob/living/carbon/human/wearer, obj/item/item, slot)
	SIGNAL_HANDLER
	if(WEAKREF(item) in exposed_gear)
		item.add_filter("liquid_latex", 10, color_matrix_filter(latex_tint()))

/// The coating stays on the wearer. An item that leaves them looks like itself again, until it comes back.
/datum/component/rubberization/proc/on_unequip(mob/living/carbon/human/wearer, obj/item/item)
	SIGNAL_HANDLER
	item.remove_filter("liquid_latex")

/// Use the same two enlargement preferences as the station's existing size reagents.
/datum/component/rubberization/proc/enhance_figure(mob/living/carbon/human/wearer, quiet = FALSE)
	if(wearer.mob_consents(/datum/preference/toggle/erp/breast_enlargement))
		grow_existing(wearer.get_organ_slot(ORGAN_SLOT_BREASTS), LIQUID_LATEX_BREAST_MAX, LIQUID_LATEX_BREAST_MAX)
		grow_existing(wearer.get_organ_slot(ORGAN_SLOT_BUTT), LIQUID_LATEX_BUTT_MAX, LIQUID_LATEX_BUTT_MAX)
	if(wearer.mob_consents(/datum/preference/toggle/erp/penis_enlargement))
		grow_existing(wearer.get_organ_slot(ORGAN_SLOT_PENIS), LIQUID_LATEX_PENIS_MAX, LIQUID_LATEX_PENIS_MAX)
		grow_existing(wearer.get_organ_slot(ORGAN_SLOT_TESTICLES), 1, LIQUID_LATEX_TESTICLES_MAX)
	if(length(applied_sizes))
		wearer.update_body()
		if(!quiet)
			conditional_pref_sound(wearer, 'modular_zubbers/sound/lewd/rubber2.ogg', 24, TRUE, -3)

/datum/component/rubberization/proc/grow_existing(obj/item/organ/genital/organ, amount, limit)
	if(QDELETED(organ) || organ.genital_size <= 0 || organ.genital_size >= limit || (organ in applied_sizes))
		return
	original_sizes[organ] = organ.genital_size
	organ.set_size(min(limit, organ.genital_size + amount))
	applied_sizes[organ] = organ.genital_size
	RegisterSignal(organ, COMSIG_ORGAN_REMOVED, PROC_REF(restore_size))

/// Don't overwrite a later change by another system or resize a replacement organ.
/datum/component/rubberization/proc/restore_size(obj/item/organ/genital/organ)
	SIGNAL_HANDLER
	if(!QDELETED(organ))
		UnregisterSignal(organ, COMSIG_ORGAN_REMOVED)
		if(organ.genital_size == applied_sizes[organ])
			organ.set_size(original_sizes[organ])
	original_sizes -= organ
	applied_sizes -= organ

/datum/component/rubberization/proc/clear_eyes()
	var/mob/living/wearer = parent
	if(!QDELETED(wearer))
		wearer.cure_blind(REF(src))

/datum/component/rubberization/proc/on_examine(mob/living/wearer, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(coverage == 8)
		examine_list += span_purple("[wearer.p_They()] [wearer.p_are()] coated in a thick layer of glossy black latex.")
	else if(coverage)
		examine_list += span_notice("Glossy black latex is creeping over [wearer.p_them()].")

/// An unknown face beside a worn ID reads "Unknown (as Name)". Admin lookups still see the real name.
/datum/component/rubberization/proc/hide_face(mob/living/carbon/human/wearer, list/identity)
	SIGNAL_HANDLER
	if(!identity[VISIBLE_NAME_FORCED])
		identity[VISIBLE_NAME_FACE] = "Unknown"

/// Replace speech through the same signal as a ball gag, including radio speech.
/datum/component/rubberization/proc/muffle(mob/living/wearer, list/speech_args)
	SIGNAL_HANDLER
	var/line = prob(5) ? pick("Mhgm...", "Hmmmp!...", "GMmmhp!") : pick("Mmmph...", "Hmmphh", "Mmmfhg", "Gmmmh...")
	muffled_line = list(line, world.time)
	speech_args[SPEECH_MESSAGE] = line
	// treat_message runs next. Re-register so this handler runs after any accent added since the gag set in.
	UnregisterSignal(wearer, COMSIG_LIVING_TREAT_MESSAGE)
	RegisterSignal(wearer, COMSIG_LIVING_TREAT_MESSAGE, PROC_REF(keep_muffled))
	if(COOLDOWN_FINISHED(src, muffled_sound))
		COOLDOWN_START(src, muffled_sound, 2 SECONDS)
		conditional_pref_sound(wearer, pick(
			'modular_skyrat/modules/modular_items/lewd_items/sounds/under_moan_f1.ogg',
			'modular_skyrat/modules/modular_items/lewd_items/sounds/under_moan_f2.ogg',
			'modular_skyrat/modules/modular_items/lewd_items/sounds/under_moan_f3.ogg',
			'modular_skyrat/modules/modular_items/lewd_items/sounds/under_moan_f4.ogg',
		), 45, TRUE, -1)

/// Accents like bimbo speech hook treat_message, which runs after the gag. Put the gagged line back.
/// Only lines spoken this tick: a console announcement typed by hand stays as typed.
/datum/component/rubberization/proc/keep_muffled(mob/living/wearer, list/message_data)
	SIGNAL_HANDLER
	if(!muffled_line || muffled_line[2] != world.time)
		return
	message_data[TREAT_MESSAGE_ARG] = muffled_line[1]
	message_data[TREAT_TTS_MESSAGE_ARG] = muffled_line[1]
	muffled_line = null

/// Replace normal footfalls only during the sealed phase. Keep stealth and movement rules.
/datum/component/rubberization/proc/heel_step(mob/living/carbon/human/wearer, atom/oldloc, direction, forced, list/old_locs, momentum_change)
	SIGNAL_HANDLER
	if(forced || !momentum_change || wearer.body_position == LYING_DOWN || !isturf(wearer.loc))
		return
	if(SHOULD_ATOM_DISABLE_FOOTSTEPS(wearer) || SHOULD_MOB_DISABLE_FOOTSTEPS(wearer) || HAS_TRAIT_NOT_FROM(wearer, TRAIT_SILENT_FOOTSTEPS, REF(src)))
		return
	if(!wearer.has_gravity() || !wearer.num_legs || (++step_count % 2))
		return
	playsound(wearer, pick(
		'modular_zubbers/sound/effects/footstep/highheel1.ogg',
		'modular_zubbers/sound/effects/footstep/highheel2.ogg',
		'modular_zubbers/sound/effects/footstep/highheel3.ogg',
		'modular_zubbers/sound/effects/footstep/highheel4.ogg',
	), 35, TRUE, -7)

/datum/component/rubberization/proc/release()
	SIGNAL_HANDLER
	qdel(src)

/datum/component/rubberization/UnregisterFromParent()
	var/mob/living/wearer = parent
	STOP_PROCESSING(SSfastprocess, src)
	UnregisterSignal(wearer, list(COMSIG_MOVABLE_MOVED, COMSIG_ATOM_EXAMINE, COMSIG_HUMAN_GET_VISIBLE_NAME, COMSIG_MOB_SAY, COMSIG_LIVING_TREAT_MESSAGE, COMSIG_OOC_ESCAPE, COMSIG_CARBON_APPLY_OVERLAY, COMSIG_CARBON_REMOVE_OVERLAY, COMSIG_MOB_EQUIPPED_ITEM, COMSIG_MOB_UNEQUIPPED_ITEM))
	REMOVE_TRAIT(wearer, TRAIT_SILENT_FOOTSTEPS, REF(src))
	REMOVE_TRAIT(wearer, TRAIT_NOBREATH, REF(src))
	if(QDELETED(wearer))
		return
	clear_eyes()
	wearer.clear_mood_event("liquid_latex")
	if(!ishuman(wearer))
		wearer.remove_filter("liquid_latex")
		UNASSIGN_GAME_VERB(wearer, /mob/living, remove_liquid_latex)
		return
	var/mob/living/carbon/human/human = wearer
	for(var/datum/weakref/ref as anything in exposed_gear)
		var/obj/item/item = ref.resolve()
		item?.remove_filter("liquid_latex")
	if(coverage >= 7)
		human.update_visible_name()
	for(var/index in 1 to TOTAL_LAYERS)
		if(coated[index])
			on_remove(human, index)
			if(human.overlays_standing[index])
				human.add_overlay(human.overlays_standing[index])
	if(length(applied_sizes))
		for(var/obj/item/organ/genital/organ as anything in applied_sizes.Copy())
			restore_size(organ)
		human.update_body()

/datum/component/rubberization/proc/on_remove(mob/living/carbon/human/wearer, index)
	SIGNAL_HANDLER
	if(coated[index])
		wearer.cut_overlay(coated[index])
		coated[index] = null

/datum/component/rubberization/proc/on_apply(mob/living/carbon/human/wearer, index, original)
	SIGNAL_HANDLER
	refresh_layer(wearer, index, original, FALSE)

/datum/component/rubberization/proc/worn_item(mob/living/carbon/human/wearer, index)
	switch(index)
		if(UNIFORM_LAYER)
			return wearer.w_uniform
		if(SUIT_LAYER)
			return wearer.wear_suit
		if(HEAD_LAYER)
			return wearer.head
		if(FACEMASK_LAYER)
			return wearer.wear_mask
		if(BACK_LAYER)
			return wearer.back
		if(NECK_LAYER)
			return wearer.wear_neck
		if(SUIT_STORE_LAYER)
			return wearer.s_store
		if(BELT_LAYER)
			return wearer.belt
		if(GLASSES_LAYER)
			return wearer.glasses
		if(EARS_LAYER)
			return wearer.ears
		if(SHOES_LAYER)
			return wearer.shoes
		if(GLOVES_LAYER)
			return wearer.gloves
		if(ID_LAYER)
			return wearer.wear_id

/// get_held_overlays emits one appearance per occupied hand, skipping empty hands.
/datum/component/rubberization/proc/coat_hands(mob/living/carbon/human/wearer, list/original, list/previous)
	var/list/result = list()
	var/position = 0
	for(var/obj/item/item in wearer.held_items)
		position++
		if(position > length(original))
			return
		if(!(WEAKREF(item) in exposed_gear))
			result += original[position]
		else if(previous)
			result += advance_layers(list(previous[position]))
		else
			result += coat_layers(list(original[position]), TRUE)
	return position == length(original) ? result : null

/// Reuse the sheet between steps. Equipment or body changes arrive through on_apply
/// and always rebuild from the new source, even during the spread.
/datum/component/rubberization/proc/refresh_layer(mob/living/carbon/human/wearer, index, original, advancing)
	if(!(index in body_layers) && !(index in gear_layers))
		return
	if(!original)
		on_remove(wearer, index)
		return
	// Blinking uses live render sources. Hide the whole eye layer once sealed,
	// without touching organ animation, species settings or the original overlays.
	if(index == EYES_LAYER && coverage < 7)
		return
	var/list/previous = coated[index]
	var/list/copies = list()
	if(index == HANDS_LAYER)
		copies = coat_hands(wearer, original, advancing ? previous : null)
		if(!copies)
			return
	else if(index != EYES_LAYER)
		if(index in gear_layers)
			var/obj/item/item = worn_item(wearer, index)
			if(!item || !(WEAKREF(item) in exposed_gear))
				return
		if(advancing && previous)
			copies = advance_layers(previous)
		else
			copies = coat_layers(islist(original) ? original : list(original), index in gear_layers)
	// Prepare before detaching. Never display both sets against the overlay limit.
	if(previous)
		wearer.cut_overlay(previous)
	if(!advancing || !previous)
		wearer.cut_overlay(original)
	coated[index] = copies
	if(length(copies))
		wearer.add_overlay(copies)

/// Change only the selected state, preserving nested clothing and body overlays.
/datum/component/rubberization/proc/advance_layers(list/previous)
	var/list/result = list()
	for(var/source in previous)
		var/mutable_appearance/part = new(source)
		var/true_plane = PLANE_TO_TRUE(part.plane)
		if(part.plane == FLOAT_PLANE || true_plane == FLOAT_PLANE || true_plane == GAME_PLANE)
			if(part.icon)
				part.icon_state = coverage == 8 ? "" : "spread[spread_frame]"
			if(length(part.overlays))
				part.overlays = advance_layers(part.overlays)
			if(length(part.underlays))
				part.underlays = advance_layers(part.underlays)
		result += part
	return result

/// Preserve offsets, layers, masks, directions and visibility, including independent organ colors.
/datum/component/rubberization/proc/coat_layers(list/originals, gear = FALSE)
	var/list/result = list()
	for(var/source in originals)
		var/mutable_appearance/part = new(source)
		var/true_plane = PLANE_TO_TRUE(part.plane)
		if(part.plane == FLOAT_PLANE || true_plane == FLOAT_PLANE || true_plane == GAME_PLANE)
			if(part.icon)
				var/icon/finish
				if(abs(part.layer) == HAIR_LAYER || abs(part.layer) == OUTER_HAIR_LAYER)
					finish = icon(part.icon, part.icon_state)
					finish.GrayScale()
					var/icon/fade = icon('icons/mob/human/species/hair_gradients.dmi', "fadeup")
					fade.Blend(finish, ICON_ADD)
					fade.Blend("#39333E", ICON_MULTIPLY)
					finish.Blend("#232228", ICON_MULTIPLY)
					finish.Blend(fade, ICON_OVERLAY)
				else
					finish = latex_icon(part.icon, part.icon_state, gear)
				if(coverage < 8)
					// One appearance per source throughout the spread. Drawing both sets
					// on a customized character can overflow MAX_ATOM_OVERLAYS.
					part.icon = spread_sheet(part, finish, gear)
					part.icon_state = "spread[spread_frame]"
				else
					part.icon = finish
					part.icon_state = ""
			part.color = null
			if(length(part.overlays))
				part.overlays = coat_layers(part.overlays, gear)
			if(length(part.underlays))
				part.underlays = coat_layers(part.underlays, gear)
		result += part
	return result

/datum/component/rubberization/proc/spread_sheet(mutable_appearance/part, icon/finish, gear)
	var/key
	if(isfile(part.icon) && length("[part.icon]"))
		key = "[part.icon]|[part.icon_state]|[part.layer]|[gear]|[json_encode(part.color)]"
		if(spread_sheets[key])
			return spread_sheets[key]
	var/icon/upper = icon(part.icon, part.icon_state)
	if(islist(part.color))
		var/list/tint = part.color
		upper.MapColors(arglist(tint))
	else if(part.color)
		upper.Blend(part.color, ICON_MULTIPLY)
	// Stream one resource with all states, including the finished coating.
	// Flatten generated sources before reusing them in 32 composite states.
	// Otherwise BYOND retains every nested blend operation for every frame.
	finish = icon(fcopy_rsc(finish))
	upper = icon(fcopy_rsc(upper))
	var/list/masks = spread_masks(finish.Width(), finish.Height())
	var/icon/inside = new(finish)
	var/icon/outside = new(upper)
	for(var/frame in 1 to 32)
		inside.Insert(finish, "spread[frame]")
		outside.Insert(upper, "spread[frame]")
	// Blend matching states in bulk. The default state is the finished coating.
	inside.Blend(masks[1], ICON_MULTIPLY)
	outside.Blend(masks[2], ICON_MULTIPLY)
	inside.Blend(outside, ICON_OVERLAY)
	var/resource = fcopy_rsc(inside)
	if(key && length(spread_sheets) < MAX_ATOM_OVERLAYS)
		spread_sheets[key] = resource
	return resource

/// Complementary elliptical masks are shared by all parts of the same size and frame.
/datum/component/rubberization/proc/spread_masks(width, height)
	var/static/list/cache = list()
	var/key = "[width]|[height]"
	if(cache[key])
		return cache[key]
	var/icon/inside = icon('icons/mob/human/bodyparts_greyscale.dmi', "human_r_leg", SOUTH, 1)
	inside.Scale(width, height)
	inside.DrawBox(null, 1, 1, width, height)
	var/icon/outside = new(inside)
	outside.DrawBox(COLOR_WHITE, 1, 1, width, height)
	var/icon/covered_frames = new(outside)
	var/icon/bare_frames = new(inside)
	for(var/frame in 1 to 32)
		var/icon/covered = new(inside)
		var/icon/bare = new(outside)
		var/fraction = frame / 32
		var/radius = 1 + 12 * fraction + 3 * (fraction ** 6)
		for(var/y in 1 to height)
			var/dy = (y - (height + 1) / 2) * 32 / height
			var/remainder = radius * radius - dy * dy
			if(remainder <= 0)
				continue
			var/half_width = min(width / 2, round(sqrt(remainder / 0.55) + 0.5))
			if(half_width < 1)
				continue
			var/left = 1 + round(width / 2 - half_width)
			var/right = round(width / 2 + half_width)
			covered.DrawBox(COLOR_WHITE, left, y, right, y)
			bare.DrawBox(null, left, y, right, y)
		covered_frames.Insert(fcopy_rsc(covered), "spread[frame]")
		bare_frames.Insert(fcopy_rsc(bare), "spread[frame]")
	if(length(cache) >= 32)
		cache.Cut()
	cache[key] = list(fcopy_rsc(covered_frames), fcopy_rsc(bare_frames))
	return cache[key]

/// Match the existing Body Gloss markings on standard and digitigrade limbs.
/datum/component/rubberization/proc/gloss_state(state)
	if(!state)
		return
	for(var/zone in list("r_leg", "l_leg", "l_arm", "r_arm", "chest_f", "chest_m"))
		if(copytext(state, -length(zone) - 1) == "_[zone]")
			if(findtext(state, "digitigrade") && findtext(zone, "leg"))
				return "gloss_digitigrade_1_[zone]"
			return "gloss_[zone]"
	if(findtext(state, "_head_") || copytext(state, -5) == "_head")
		return "gloss_head"

/// Cache only named resources. Generated icons can share a state without sharing pixels.
/datum/component/rubberization/proc/latex_icon(sheet, state, gear = FALSE)
	var/static/list/cache = list()
	var/cache_key
	if(isfile(sheet) && length("[sheet]"))
		cache_key = "[sheet]|[state]|[gear]"
		if(cache[cache_key])
			return cache[cache_key]
	var/icon/base = icon(sheet, state)
	base.GrayScale()
	var/marking = gloss_state(state)
	var/icon/reflection
	if(marking && base.Width() == 32 && base.Height() == 32)
		reflection = icon('modular_zubbers/icons/customization/body_markings/glossy.dmi', marking)
		reflection.Blend("#39333E", ICON_MULTIPLY)
		base.Blend("#232228", ICON_MULTIPLY)
		var/icon/mask = new(base)
		mask.MapColors(0,0,0, 0,0,0, 0,0,0, 1,1,1)
		base.Blend(reflection, ICON_OVERLAY)
		base.Blend(mask, ICON_MULTIPLY)
	else
		// Bring the reflection inside the contour. A wider band follows the tail's curve.
		var/is_tail = findtext(state, "tail")
		reflection = new(base)
		var/icon/shadow = new(base)
		shadow.Shift(SOUTH, (is_tail || gear) ? 2 : 1)
		shadow.Shift(EAST, 1)
		shadow.Opaque()
		reflection.Blend(shadow, ICON_SUBTRACT)
		reflection.Shift(SOUTH, 1)
		reflection.Blend(base, ICON_MULTIPLY)
		// ICON_ADD multiplies alpha. Only the base should supply transparency.
		var/strength = gear ? 0.18 : (is_tail ? 0.12 : 0.085)
		reflection.MapColors(strength,0,0,0, 0,strength*0.77,0,0, 0,0,strength,0, 0,0,0,0, 0,0,0,1)
		base.Blend("#232228", ICON_MULTIPLY)
		base.Blend(reflection, ICON_ADD)
	if(cache_key)
		if(length(cache) >= 512)
			cache.Cut()
		cache[cache_key] = base
	return base

/// Cut coated copies the same way an outside effect cuts the originals. A later redraw brings them back.
/datum/component/rubberization/proc/hide_layers(list/indices)
	var/mob/living/carbon/human/wearer = parent
	for(var/index in indices)
		on_remove(wearer, index)

/// Skyrat's sleeping bag hides these layers by cutting the cached overlays directly, which
/// would leave the coated copies poking out of the bag. Hide those too.
/obj/item/clothing/suit/straight_jacket/kinky_sleepbag/equipped(mob/user, slot)
	. = ..()
	if(!ishuman(user) || !(slot & ITEM_SLOT_OCLOTHING))
		return
	var/datum/component/rubberization/coating = user.GetComponent(/datum/component/rubberization)
	if(!coating)
		return
	var/list/hidden = list(SHOES_LAYER, BELT_LAYER, NECK_LAYER, BACK_LAYER)
	if(bag_state == "inflated")
		hidden += list(HEAD_LAYER, HAIR_LAYER)
	coating.hide_layers(hidden)

/// Use the same exposure as a splash, with the normal opt-in and Safe Word.
/datum/smite/latexify
	name = "Latexify"

/datum/smite/latexify/effect(client/user, mob/living/target)
	if(!isliving(target) || target.stat == DEAD || CONFIG_GET(flag/disable_lewd_items) || !target.mob_consents(/datum/preference/toggle/erp/object_tf))
		to_chat(user, span_warning("Liquid Latex unavailable or declined."), confidential = TRUE)
		return
	. = ..()
	var/zone = "body"
	if(iscarbon(target))
		var/mob/living/carbon/wearer = target
		if(length(wearer.bodyparts))
			var/obj/item/bodypart/part = pick(wearer.bodyparts)
			zone = parse_zone(part.body_zone)
	to_chat(target, span_notice("You feel a cold, viscous gel smeared on your [zone]."))
	var/datum/reagent/liquid_latex/latex = GLOB.chemical_reagents_list[/datum/reagent/liquid_latex]
	latex.expose_mob(target, TOUCH, 10)
