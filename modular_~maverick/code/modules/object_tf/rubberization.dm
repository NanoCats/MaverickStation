/// Liquid Latex reacts once on exposure. Metabolism must never reapply a removed coating.
/datum/reagent/liquid_latex
	name = "Liquid Latex"
	description = "A LustWish coating that silences speech. Drink for body coverage or spray to include gear. OOC Safe Word removes it."
	color = "#232228"
	taste_description = "rubber"
	penetrates_skin = NONE

/datum/reagent/liquid_latex/expose_mob(mob/living/exposed_mob, methods = TOUCH, reac_volume, show_message = TRUE, touch_protection = 0)
	. = ..()
	if(exposed_mob.stat == DEAD || CONFIG_GET(flag/disable_lewd_items))
		return
	var/external = methods & (TOUCH | VAPOR)
	if(!external && !(methods & (INGEST | INJECT | PATCH)))
		return
	// External latex sticks to the surface, even on a sealed chassis.
	var/dose = reac_volume
	if(dose < 1)
		return
	if(!exposed_mob.mob_consents(/datum/preference/toggle/erp/object_tf))
		return
	var/datum/component/rubberization/coating = exposed_mob.GetComponent(/datum/component/rubberization)
	if(!coating)
		coating = exposed_mob.AddComponent(/datum/component/rubberization)
	coating.expose(dose, external)

/obj/item/reagent_containers/cup/beaker/liquid_latex
	name = "LustWish Liquid Latex"
	desc = "Drink to coat your body. Larger doses spread faster. Spray or splash to include gear. Mutes speech until OOC Safe Word. Requires Object transformation."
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

/// The usual OOC Safe Word verb belongs to humans only.
/mob/living/Initialize(mapload)
	. = ..()
	UNASSIGN_GAME_VERB(src, /mob/living, remove_liquid_latex)

GAME_VERB_DESC(/mob/living, remove_liquid_latex, "OOC Safe Word (Liquid Latex)", "Stop and remove the coating.", "OOC")
	SEND_SIGNAL(src, COMSIG_OOC_ESCAPE)

/// Leave overlays_standing and the shared limb cache untouched. Swap only the displayed copies.
/datum/component/rubberization
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/list/coated[TOTAL_LAYERS]
	var/include_gear = FALSE
	var/total_dose = 0
	var/progress = 0
	var/coverage = 0
	COOLDOWN_DECLARE(muffled_sound)
	var/static/list/body_layers = list(BODYPARTS_LAYER, HAIR_LAYER, EYES_LAYER, NIPPLES_LAYER, PENIS_LAYER, VAGINA_LAYER, ANUS_LAYER)
	var/static/list/gear_layers = list(BODY_LAYER, UNIFORM_LAYER, SUIT_LAYER, HEAD_LAYER, FACEMASK_LAYER, BACK_LAYER, NECK_LAYER, SUIT_STORE_LAYER, BELT_LAYER, GLASSES_LAYER, EARS_LAYER, SHOES_LAYER, GLOVES_LAYER, ID_LAYER, HANDS_LAYER)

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

/datum/component/rubberization/proc/expose(dose, external)
	var/extend = external && !include_gear
	if(extend)
		include_gear = TRUE
	total_dose += dose
	if(!coverage)
		START_PROCESSING(SSprocessing, src)
		update_coverage(1)
	else if(extend)
		update_coverage(coverage)

/// The coating continues after metabolism. Later doses speed up only the remaining spread.
/datum/component/rubberization/process(seconds_per_tick)
	progress += seconds_per_tick * sqrt(min(total_dose, 100)) / 60
	var/next_stage = min(8, 1 + round(progress * 7))
	if(next_stage != coverage)
		update_coverage(next_stage)
	if(coverage == 8)
		return PROCESS_KILL

/datum/component/rubberization/proc/update_coverage(stage)
	var/mob/living/wearer = parent
	if(!coverage)
		wearer.add_mood_event("liquid_latex", /datum/mood_event/latex_spreading)
		to_chat(wearer, span_notice("A cool film clings to you."))
	if(coverage < 4 && stage >= 4 && stage < 8)
		wearer.add_mood_event("liquid_latex", /datum/mood_event/latex_tightening)
		to_chat(wearer, span_warning("The latex tightens around you."))
	if(coverage < 7 && stage >= 7)
		to_chat(wearer, span_warning("The glossy material creeps over your eyes."))
		if(ishuman(wearer))
			var/mob/living/carbon/human/masked = wearer
			RegisterSignal(masked, COMSIG_HUMAN_GET_VISIBLE_NAME, PROC_REF(hide_face))
			masked.update_visible_name()
		wearer.become_blind(REF(src))
		addtimer(CALLBACK(src, PROC_REF(clear_eyes)), 2 SECONDS)
	if(stage == 8 && coverage != 8)
		wearer.add_mood_event("liquid_latex", /datum/mood_event/latex_set)
		to_chat(wearer, span_purple("You relax into the tight embrace."))
		ADD_TRAIT(wearer, TRAIT_MUTE, REF(src))
		RegisterSignal(wearer, COMSIG_MOB_TRY_SPEECH, PROC_REF(muffle))
	coverage = stage
	if(!ishuman(wearer))
		// Single-sprite bodies have no limb cache. Fade from identity to tinted luminance.
		var/mix = stage / 8
		var/keep = 1 - mix
		var/list/tint = list(
			keep + 0.054*mix, 0.048*mix, 0.057*mix, 0,
			0.106*mix, keep + 0.094*mix, 0.112*mix, 0,
			0.020*mix, 0.018*mix, keep + 0.021*mix, 0,
			0, 0, 0, 1,
			0.044*mix, 0.040*mix, 0.053*mix, 0,
		)
		wearer.add_filter("liquid_latex", 10, color_matrix_filter(tint))
		return
	var/mob/living/carbon/human/human = wearer
	for(var/index in body_layers)
		on_apply(human, index, human.overlays_standing[index])
	if(include_gear)
		for(var/index in gear_layers)
			on_apply(human, index, human.overlays_standing[index])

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

/// Leave the worn ID or PDA and administrative identity lookups to get_visible_name().
/datum/component/rubberization/proc/hide_face(mob/living/carbon/human/wearer, list/identity)
	SIGNAL_HANDLER
	if(!identity[VISIBLE_NAME_FORCED])
		identity[VISIBLE_NAME_FACE] = ""

/datum/component/rubberization/proc/muffle(mob/living/wearer, message, ignore_spam, forced)
	SIGNAL_HANDLER
	if(!forced && COOLDOWN_FINISHED(src, muffled_sound))
		COOLDOWN_START(src, muffled_sound, 2 SECONDS)
		wearer.audible_message(span_notice("[wearer] makes a muffled “Mph!”"), hearing_distance = 4, self_message = span_notice("Mph!"))
		conditional_pref_sound(wearer, pick(
			'modular_skyrat/modules/modular_items/lewd_items/sounds/under_moan_f1.ogg',
			'modular_skyrat/modules/modular_items/lewd_items/sounds/under_moan_f2.ogg',
			'modular_skyrat/modules/modular_items/lewd_items/sounds/under_moan_f3.ogg',
			'modular_skyrat/modules/modular_items/lewd_items/sounds/under_moan_f4.ogg',
		), 45, TRUE, -1)
	return COMPONENT_CANNOT_SPEAK

/datum/component/rubberization/proc/release()
	SIGNAL_HANDLER
	qdel(src)

/datum/component/rubberization/UnregisterFromParent()
	var/mob/living/wearer = parent
	STOP_PROCESSING(SSprocessing, src)
	UnregisterSignal(wearer, list(COMSIG_ATOM_EXAMINE, COMSIG_HUMAN_GET_VISIBLE_NAME, COMSIG_MOB_TRY_SPEECH, COMSIG_OOC_ESCAPE, COMSIG_CARBON_APPLY_OVERLAY, COMSIG_CARBON_REMOVE_OVERLAY))
	REMOVE_TRAIT(wearer, TRAIT_MUTE, REF(src))
	if(QDELETED(wearer))
		return
	clear_eyes()
	wearer.clear_mood_event("liquid_latex")
	if(!ishuman(wearer))
		wearer.remove_filter("liquid_latex")
		UNASSIGN_GAME_VERB(wearer, /mob/living, remove_liquid_latex)
		return
	var/mob/living/carbon/human/human = wearer
	if(coverage >= 7)
		human.update_visible_name()
	for(var/index in 1 to TOTAL_LAYERS)
		if(coated[index])
			on_remove(human, index)
			if(human.overlays_standing[index])
				human.add_overlay(human.overlays_standing[index])

/datum/component/rubberization/proc/on_remove(mob/living/carbon/human/wearer, index)
	SIGNAL_HANDLER
	if(coated[index])
		wearer.cut_overlay(coated[index])
		coated[index] = null

/datum/component/rubberization/proc/on_apply(mob/living/carbon/human/wearer, index, original)
	SIGNAL_HANDLER
	if(!(index in body_layers) && !(include_gear && (index in gear_layers)))
		return
	on_remove(wearer, index)
	if(!original)
		return
	// Blinking uses live render sources. Hide the whole eye layer once sealed,
	// without touching organ animation, species settings or the original overlays.
	if(index == EYES_LAYER && coverage < 7)
		return
	var/list/copies = index == EYES_LAYER ? list() : coat_layers(islist(original) ? original : list(original))
	wearer.cut_overlay(original)
	coated[index] = copies
	if(length(copies))
		wearer.add_overlay(copies)

/// Preserve offsets, layers, masks, directions and visibility, including independent organ colors.
/datum/component/rubberization/proc/coat_layers(list/originals)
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
					finish = latex_icon(part.icon, part.icon_state)
				if(coverage < 8)
					// One appearance per source throughout the spread. Drawing both sets
					// on a customized character can overflow MAX_ATOM_OVERLAYS.
					var/icon/upper = icon(part.icon, part.icon_state)
					if(islist(part.color))
						var/list/tint = part.color
						upper.MapColors(arglist(tint))
					else if(part.color)
						upper.Blend(part.color, ICON_MULTIPLY)
					var/split = round(finish.Height() * coverage / 8)
					upper.DrawBox(null, 1, 1, upper.Width(), split)
					finish = new(finish)
					finish.DrawBox(null, 1, split + 1, finish.Width(), finish.Height())
					finish.Blend(upper, ICON_OVERLAY)
				part.icon = finish
				part.icon_state = ""
			part.color = null
			if(length(part.overlays))
				part.overlays = coat_layers(part.overlays)
			if(length(part.underlays))
				part.underlays = coat_layers(part.underlays)
		result += part
	return result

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
/datum/component/rubberization/proc/latex_icon(sheet, state)
	var/static/list/cache = list()
	var/cache_key
	if(isfile(sheet) && length("[sheet]"))
		cache_key = "[sheet]|[state]"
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
		shadow.Shift(SOUTH, is_tail ? 2 : 1)
		shadow.Shift(EAST, 1)
		shadow.Opaque()
		reflection.Blend(shadow, ICON_SUBTRACT)
		reflection.Shift(SOUTH, 1)
		reflection.Blend(base, ICON_MULTIPLY)
		// ICON_ADD multiplies alpha. Only the base should supply transparency.
		var/strength = is_tail ? 0.12 : 0.085
		reflection.MapColors(strength,0,0,0, 0,strength*0.77,0,0, 0,0,strength,0, 0,0,0,0, 0,0,0,1)
		base.Blend("#232228", ICON_MULTIPLY)
		base.Blend(reflection, ICON_ADD)
	if(cache_key)
		if(length(cache) >= 512)
			cache.Cut()
		cache[cache_key] = base
	return base
