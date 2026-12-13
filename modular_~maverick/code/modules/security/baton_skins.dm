/*
 * Stun baton skins. Revived from Bubberstation's abandoned "Torment Nexus" PR (goofball, unmerged,
 * PR #2858), without the prisoner-labor mechanic. Acquisition here is purely cargo-side:
 * - A single briefcase, sold dirt cheap off the cargo goody list to anyone with security access.
 *   TF2 crate/key split: the case is near-worthless on its own, the key is the real cost.
 * - A security department order for a six-pack crate, gated by standard security access like
 *   any other sec gear.
 * Forcing a briefcase open without its key, or emagging it, destroys the contents and the
 * offender's arm. No upstream DM file is touched; everything here is pure addition/override.
 * The one real upstream touch is two small, wrapped CSS additions for the rarity text classes
 * (tgui isn't reachable through the modular/.dme system), see chat-dark.scss / chat-light.scss.
 *
 * Full three-axis roll, ported faithfully from the original PR: a physical model (18 options), a
 * cosmetic skin/pattern (18 options; the original source had "donut" declared twice under the same
 * type path, which in DM just collapses into one type with the second block's values - kept as one
 * here rather than reproducing that as a second, empty-eyed entry), and a wear/condition tier
 * (4 options), each independently weighted, then composited into one icon at spawn time via the
 * same icon math (ICON_MULTIPLY/ADD/SUBTRACT/UNDERLAY) the original used. All the needed icon_states
 * exist in the PR's own baton.dmi, which is why this lives on its own dedicated icon file below
 * instead of touching this repo's existing (and already customized) baton.dmi.
 */

#define BATON_SKIN_ICON 'modular_~maverick/icons/obj/weapons/baton_skins.dmi'

/// Returns whichever of two rarity_hex strings ranks higher, for the "best of model or skin" display rule.
/proc/baton_higher_rarity(hex_a, hex_b)
	var/static/list/rarity_rank = list(
		"baton_common" = 0,
		"baton_uncommon" = 1,
		"baton_rare" = 2,
		"baton_mythical" = 3,
		"baton_legendary" = 4,
		"baton_ancient" = 5,
	)
	if(rarity_rank[hex_b] > rarity_rank[hex_a])
		return hex_b
	return hex_a

// ====================
// Baton models (physical shape)
// ====================

/datum/baton_model
	var/name = "Baton Model Name"
	var/author = "Author Name"
	var/desc = "Baton Description Goes Here"
	/// Likelihood of being rolled, weighted against the other models in the pool
	var/rarity = 100
	/// icon_state in BATON_SKIN_ICON for this model's base shape (plus "_active"/"_nocell"/"_mult"/"_add" siblings)
	var/icon_state = ""
	var/rarity_name = "Greytide"
	var/rarity_hex = "baton_common"
	/// Does this model have a different shape while active? (telebaton folding out, etc.)
	var/uses_active = FALSE
	/// Does this model have its own shock-overlay frame on top of the active sprite?
	var/uses_shock_overlay = FALSE

/datum/baton_model/stun_baton
	name = "stun baton"
	author = "/tg/station development team"
	desc = "The classic, tried and true Stun Baton. Security forces have been using this model for decades. If it ain't broke, don't fix it."
	rarity = 100
	icon_state = "stunbaton"
	rarity_name = "Greytide"
	rarity_hex = "baton_common"

/datum/baton_model/classic_baton
	name = "classic baton"
	author = "/tg/station development team"
	desc = "A take on the classic wooden truncheon baton, but electrified to really hammer the point home."
	rarity = 75
	icon_state = "classic_baton_skin"
	rarity_name = "Engineering-grade"
	rarity_hex = "baton_uncommon"

/datum/baton_model/telebaton
	name = "telebaton"
	author = "/tg/station development team"
	desc = "A collapsable telebaton, upgraded with electricity. Think heads of staff are spiffy with their telebatons? Now you can enjoy one too!"
	rarity = 75
	icon_state = "telebaton_skin"
	rarity_name = "Engineering-grade"
	rarity_hex = "baton_uncommon"
	uses_active = TRUE

/datum/baton_model/blackjack_baton
	name = "blackjack baton"
	author = "INFRARED_BARON"
	desc = "A blackjack baton. Great for knocking out thieves, castle guards, and unobservant security officers."
	rarity = 75
	icon_state = "blackjack_baton"
	rarity_name = "Engineering-grade"
	rarity_hex = "baton_uncommon"

/datum/baton_model/stun_paddle
	name = "stun paddle"
	author = "Dragonfruits"
	desc = "A large, flat paddle-baton. Developed for disciplining new officers during basic training, now used for disciplining assistants!"
	rarity = 50
	icon_state = "stun paddle"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_model/double_stun_baton
	name = "double-headed stun baton"
	author = "Dragonfruits"
	desc = "A double-headed stun baton. Fend off two assailants at once with this ingenious upgrade to the standard baton! After all, two officers are better than one."
	rarity = 50
	icon_state = "double stunbaton"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_model/baseball_bat
	name = "baseball bat-on"
	author = "/tg/station development team"
	desc = "A baseball bat-on. Who's on first, what's on second, greytider's on third!"
	rarity = 50
	icon_state = "baseball_bat"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_model/cat_baton
	name = "stun caton"
	author = "INFRARED_BARON"
	desc = "A stun caton. Built in poor taste as part of Nanotrasen's apology campaign to victims of the 2560 Cloning Incident, colloquially known as \"felinids\"."
	rarity = 50
	icon_state = "cat_baton"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_model/floppy_baton
	name = "floppy baton"
	author = "INFRARED_BARON"
	desc = "A rubberized floppy baton. This model went out of print years ago after the ill-fated attempt to make a baton that could be swung around a corner."
	rarity = 50
	icon_state = "floppy_baton"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_model/mace_baton
	name = "mace baton"
	author = "INFRARED_BARON"
	desc = "A mace baton. Favored by inquisition-qualified officers for smiting evildoers. A tag on the bottom says it's officially approved by the Chaplain."
	rarity = 50
	icon_state = "mace_baton"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_model/contractor_baton
	name = "contractor baton"
	author = "/tg/station development team"
	desc = "A collapsable electrified contractor baton. Any resemblance to the Syndicate Contractor Baton is purely coincidental. This is a wholly original product."
	rarity = 25
	icon_state = "contractor_baton_skin"
	rarity_name = "Deathsquad-issue"
	rarity_hex = "baton_mythical"
	uses_active = TRUE
	uses_shock_overlay = TRUE

/datum/baton_model/stunsword
	name = "stun sword"
	author = "NecromancerAnne"
	desc = "A stun sword. Great for detaining space dragons! Warranty void if used on a space dragon."
	rarity = 25
	icon_state = "stunsword"
	rarity_name = "Deathsquad-issue"
	rarity_hex = "baton_mythical"
	uses_active = TRUE

/datum/baton_model/butterfly_baton
	name = "butterfly baton"
	author = "Dragonfruits"
	desc = "A butterfly baton. Do all kinds of cool tricks, stun yourself by accident, say the baton is defective."
	rarity = 25
	icon_state = "butterfly baton"
	rarity_name = "Deathsquad-issue"
	rarity_hex = "baton_mythical"
	uses_active = TRUE

/datum/baton_model/flip_baton
	name = "flip baton"
	author = "Dragonfruits"
	desc = "A flip baton. Banned in five sectors for being too dangerous."
	rarity = 25
	icon_state = "flip baton"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"
	uses_active = TRUE

/datum/baton_model/stun_lance
	name = "stun lance"
	author = "Fury McFlurry"
	desc = "A stun lance. Great for jousting from SecWays!"
	rarity = 25
	icon_state = "shocklance"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"
	uses_shock_overlay = TRUE

/datum/baton_model/sturambit
	name = "sturambit"
	author = "Dragonfruits"
	desc = "A sturambit. One of the rarest models of baton. Brag about it to your friends!"
	rarity = 25
	icon_state = "sturambit"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"

/datum/baton_model/whip_baton
	name = "stun whip"
	author = "INFRARED_BARON"
	desc = "A stun whip. Used during the crusade against bloodsuckers and haemophilic entities, and is why they're extinct in the Spinward."
	rarity = 25
	icon_state = "whip_baton"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"

/datum/baton_model/stunbaton_4407
	name = "ancient stun baton"
	author = "Goonstation development team"
	desc = "Wow! Where'd you find this relic?"
	rarity = 1
	icon_state = "stunbaton_4407"
	rarity_name = "HoS's Own"
	rarity_hex = "baton_ancient"

// ====================
// Baton skins (cosmetic pattern/texture overlay)
// ====================

/datum/baton_skin
	var/name = "Baton Skin Name"
	var/author = "Author Name"
	var/rarity = 100
	/// icon_state in BATON_SKIN_ICON for this pattern texture
	var/icon_state = ""
	var/rarity_name = "Greytide"
	var/rarity_hex = "baton_common"

/datum/baton_skin/camo
	name = "camo"
	author = "Dragonfruits"
	rarity = 100
	icon_state = "Camo"
	rarity_name = "Greytide"
	rarity_hex = "baton_common"

/datum/baton_skin/water
	name = "water"
	author = "Dragonfruits"
	rarity = 75
	icon_state = "Water"
	rarity_name = "Engineering-grade"
	rarity_hex = "baton_uncommon"

/datum/baton_skin/carpscale
	name = "carpscale"
	author = "Dragonfruits"
	rarity = 75
	icon_state = "Carpscale"
	rarity_name = "Engineering-grade"
	rarity_hex = "baton_uncommon"

/datum/baton_skin/durathread
	name = "durathread"
	author = "Dragonfruits"
	rarity = 75
	icon_state = "Durathread"
	rarity_name = "Engineering-grade"
	rarity_hex = "baton_uncommon"

/datum/baton_skin/blood
	name = "blood"
	author = "Dragonfruits"
	rarity = 50
	icon_state = "Blood"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_skin/ornate
	name = "ornate"
	author = "Dragonfruits"
	rarity = 50
	icon_state = "Ornate"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_skin/lodsemone
	name = "lodesemone"
	author = "Dragonfruits"
	rarity = 50
	icon_state = "Lodesemone"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_skin/nanotrasen
	name = "Nanotrasen"
	author = "Dragonfruits"
	rarity = 50
	icon_state = "NT"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_skin/syndicate
	name = "Syndicate"
	author = "Dragonfruits"
	rarity = 50
	icon_state = "Syndie"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_skin/killer
	name = "killer tomato"
	author = "Dragonfruits"
	rarity = 50
	icon_state = "Killer"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_skin/bluespace
	name = "bluespace"
	author = "Dragonfruits"
	rarity = 10
	icon_state = "Bluespace"
	rarity_name = "Deathsquad-issue"
	rarity_hex = "baton_mythical"

/datum/baton_skin/fade
	name = "fade"
	author = "Dragonfruits"
	rarity = 10
	icon_state = "Fade"
	rarity_name = "Deathsquad-issue"
	rarity_hex = "baton_mythical"

/datum/baton_skin/toolbox
	name = "toolbox"
	author = "Dragonfruits"
	rarity = 10
	icon_state = "Toolbox"
	rarity_name = "Deathsquad-issue"
	rarity_hex = "baton_mythical"

/datum/baton_skin/pneumatic
	name = "pneumatic"
	author = "Dragonfruits"
	rarity = 10
	icon_state = "Pneumatic"
	rarity_name = "Deathsquad-issue"
	rarity_hex = "baton_mythical"

// NOTE: the original PR declared /datum/baton_skin/donut twice (once at rarity 50/ERT-spec, again
// at rarity 5/Robust). Same type path twice in DM doesn't make two types, it just overwrites the
// vars - so in the original this skin only ever existed with the second block's values. Keeping
// that as the one real entry here instead of reproducing the dead first declaration.
/datum/baton_skin/donut
	name = "donut"
	author = "Dragonfruits"
	rarity = 5
	icon_state = "Donut"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"

/datum/baton_skin/plasma
	name = "plasma"
	author = "Dragonfruits"
	rarity = 5
	icon_state = "Plasma"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"

/datum/baton_skin/oldspess
	name = "spess"
	author = "Dragonfruits"
	rarity = 5
	icon_state = "Oldspess"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"

/datum/baton_skin/supermatter
	name = "supermatter"
	author = "Dragonfruits"
	rarity = 5
	icon_state = "Supermatter"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"

/datum/baton_skin/super_ultra_rare_all_blue_sprinkles_blue_gem_donuts
	name = "SUPER ULTRA RARE ALL BLUE SPRINKLES BLUE GEM DONUTS"
	author = "Dragonfruits"
	rarity = 1
	icon_state = "SUPER ULTRA RARE ALL BLUE SPRINKLES BLUE GEM DONUTS"
	rarity_name = "HoS's Own"
	rarity_hex = "baton_ancient"

// ====================
// Wear and tear (condition tier texture)
// ====================

/datum/baton_wear_n_tear
	var/name = "Wear Pattern"
	var/author = "Author Name"
	var/rarity = 100
	/// icon_state in BATON_SKIN_ICON for this wear texture, subtracted off the finished skin
	var/icon_state = ""
	var/rarity_name = "Greytide"
	var/rarity_hex = "baton_common"

/datum/baton_wear_n_tear/robusted
	name = "robusted"
	author = "Dragonfruits"
	rarity = 75
	icon_state = "ROBUSTED"
	rarity_name = "Engineering-grade"
	rarity_hex = "baton_uncommon"

/datum/baton_wear_n_tear/space_tested
	name = "space-tested"
	author = "Dragonfruits"
	rarity = 50
	icon_state = "SPACE TESTED"
	rarity_name = "ERT-spec"
	rarity_hex = "baton_rare"

/datum/baton_wear_n_tear/minimal_use
	name = "minimal use"
	author = "Dragonfruits"
	rarity = 50
	icon_state = "MINIMAL USE"
	rarity_name = "Deathsquad-issue"
	rarity_hex = "baton_mythical"

/datum/baton_wear_n_tear/factory_new
	name = "roundstart"
	author = "Dragonfruits"
	rarity = 25
	icon_state = "FACTORY NEW"
	rarity_name = "Robust"
	rarity_hex = "baton_legendary"

// ====================
// Skinned baton item
// ====================

/obj/item/melee/baton/security/skin
	name = "debug baton"
	desc = "If you see this, ahelp."
	icon = BATON_SKIN_ICON
	preload_cell_type = /obj/item/stock_parts/power_store/cell/high
	/// The model rolled for this particular baton
	var/datum/baton_model/chosen_model
	/// The cosmetic skin rolled for this particular baton
	var/datum/baton_skin/chosen_skin
	/// The wear tier rolled for this particular baton
	var/datum/baton_wear_n_tear/chosen_wear_n_tear
	/// Cached weighted pools, built once per round the first time one of these spawns
	var/list/possible_models = list()
	var/list/possible_skins = list()
	var/list/possible_wears = list()

/obj/item/melee/baton/security/skin/Initialize(mapload, datum/baton_model/model_to_use)
	. = ..()
	if(!length(possible_models))
		for(var/datum/baton_model/model as anything in subtypesof(/datum/baton_model))
			possible_models += list(initial(model.type) = initial(model.rarity))
	if(!length(possible_skins))
		for(var/datum/baton_skin/skin as anything in subtypesof(/datum/baton_skin))
			possible_skins += list(initial(skin.type) = initial(skin.rarity))
	if(!length(possible_wears))
		for(var/datum/baton_wear_n_tear/wear as anything in subtypesof(/datum/baton_wear_n_tear))
			possible_wears += list(initial(wear.type) = initial(wear.rarity))
	var/picked_model = model_to_use || pick_weight(possible_models)
	var/picked_skin = pick_weight(possible_skins)
	var/picked_wear = pick_weight(possible_wears)
	chosen_model = new picked_model
	chosen_skin = new picked_skin
	chosen_wear_n_tear = new picked_wear
	name = "[chosen_wear_n_tear.name] [chosen_skin.name] [chosen_model.name]"
	desc = chosen_model.desc
	build_skin()
	update_appearance(UPDATE_ICON)

/obj/item/melee/baton/security/skin/get_name_chaser(mob/user, list/name_chaser)
	. = ..()
	name_chaser += "Model Rarity: <span class = \"[chosen_model.rarity_hex]\">[chosen_model.rarity_name]</span>\n"
	name_chaser += "Skin Rarity: <span class = \"[chosen_skin.rarity_hex]\">[chosen_skin.rarity_name]</span>\n"
	name_chaser += "Wear Rarity: <span class = \"[chosen_wear_n_tear.rarity_hex]\">[chosen_wear_n_tear.rarity_name]</span>\n"
	name_chaser += "Model Author: [chosen_model.author]\n"
	name_chaser += "Skin Author: [chosen_skin.author]\n"
	name_chaser += "Wear Author: [chosen_wear_n_tear.author]\n"
	return name_chaser

/*
 * Composites the final icon from three layers of BATON_SKIN_ICON:
 * 1. The model's own shape (inactive/active/nocell).
 * 2. The skin's pattern texture, masked to the model's silhouette via that model's own
 *    "_mult"/"_add" paint-mask states (multiply then add), then underlaid onto the model shape.
 * 3. The wear tier's texture, subtracted off the masked skin to show through as "damage".
 * Ported as-is from the original PR; this is just DM's built-in icon blend ops, no new art needed.
 */
/obj/item/melee/baton/security/skin/proc/build_skin()
	var/icon/base_baton_model = icon(BATON_SKIN_ICON, chosen_model.icon_state)
	var/icon/shock_overlay = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_shockoverlay")
	var/icon/base_active_baton_model = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_active")
	var/icon/base_nocell_baton_model = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_nocell")
	var/icon/base_baton_add = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_add")
	var/icon/base_active_baton_add = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_active_add")
	var/icon/base_nocell_baton_add = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_nocell_add")
	var/icon/base_baton_mult = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_mult")
	var/icon/base_active_baton_mult = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_active_mult")
	var/icon/base_nocell_baton_mult = icon(BATON_SKIN_ICON, "[chosen_model.icon_state]_nocell_mult")
	var/icon/baton_skin_icon = icon(BATON_SKIN_ICON, chosen_skin.icon_state)
	var/icon/baton_skin_active_icon = icon(BATON_SKIN_ICON, chosen_skin.icon_state)
	var/icon/baton_skin_nocell_icon = icon(BATON_SKIN_ICON, chosen_skin.icon_state)
	var/icon/wear_n_tear_icon = icon(BATON_SKIN_ICON, chosen_wear_n_tear.icon_state)

	baton_skin_icon.Blend(base_baton_mult, ICON_MULTIPLY)
	baton_skin_icon.Blend(base_baton_add, ICON_ADD)
	baton_skin_icon.Blend(wear_n_tear_icon, ICON_SUBTRACT)
	baton_skin_icon.Blend(base_baton_model, ICON_UNDERLAY)

	baton_skin_active_icon.Blend(base_active_baton_mult, ICON_MULTIPLY)
	baton_skin_active_icon.Blend(base_active_baton_add, ICON_ADD)
	baton_skin_active_icon.Blend(wear_n_tear_icon, ICON_SUBTRACT)
	baton_skin_active_icon.Blend(base_active_baton_model, ICON_UNDERLAY)
	if(chosen_model.uses_shock_overlay)
		baton_skin_active_icon.Blend(shock_overlay, ICON_OVERLAY)

	baton_skin_nocell_icon.Blend(base_nocell_baton_mult, ICON_MULTIPLY)
	baton_skin_nocell_icon.Blend(base_nocell_baton_add, ICON_ADD)
	baton_skin_nocell_icon.Blend(wear_n_tear_icon, ICON_SUBTRACT)
	baton_skin_nocell_icon.Blend(base_nocell_baton_model, ICON_UNDERLAY)

	var/icon/baton_skin_sheet = icon('icons/testing/greyscale_error.dmi', "")
	baton_skin_sheet.Insert(baton_skin_icon, "stunbaton")
	baton_skin_sheet.Insert(baton_skin_active_icon, "stunbaton_active")
	baton_skin_sheet.Insert(baton_skin_nocell_icon, "stunbaton_nocell")
	icon = baton_skin_sheet

// ====================
// The key, sold separately from cargo same as the original PR
// ====================

/obj/item/baton_key
	name = "baton key"
	desc = "Thank you for purchasing a Baton Case Key! You can get cases from Security. No refunds. All sales final. Uncrate responsibly."
	icon = BATON_SKIN_ICON
	icon_state = "casecard(tm)"
	/// Prevents using the same key on two cases at once
	var/being_used = FALSE

// ====================
// The reveal prop. A full override of the base mystery box prop rather than an edit to it, since
// our timing, glow color and sounds differ in every stage.
// ====================

/obj/effect/abstract/mystery_box_item/baton_crate
	name = "Mystery Baton"
	desc = "Ninety-nine percent of unboxers quit before they win a factory new donut sturambit."
	icon = BATON_SKIN_ICON
	icon_state = "stunbaton"
	/// How long the reveal roll runs before locking onto a result
	var/choosing_duration = 6 SECONDS
	/// Weighted pool of models for the spinning preview, cached once per round
	var/list/possible_models = list()
	/// The actual constructed prize once the roll settles - built once in present_item() and handed
	/// off as-is on claim, rather than re-rolled a second time
	var/obj/item/melee/baton/security/skin/rolled_item
	/// Pending scroll frames, cleared once the result shows so a late frame can't paint over it
	var/list/scroll_timers = list()

/obj/effect/abstract/mystery_box_item/baton_crate/Initialize(mapload)
	. = ..()
	if(!length(possible_models))
		for(var/datum/baton_model/model as anything in subtypesof(/datum/baton_model))
			possible_models += list(initial(model.type) = initial(model.rarity))
	add_filter("weapon_rays", 3, list("type" = "rays", "size" = 14, "color" = COLOR_SECURITY_RED))

/obj/effect/abstract/mystery_box_item/baton_crate/Destroy()
	for(var/timer_id in scroll_timers)
		deltimer(timer_id)
	scroll_timers = null
	QDEL_NULL(rolled_item)
	return ..()

/obj/effect/abstract/mystery_box_item/baton_crate/loop_icon_changes()
	var/change_delay = 0.2
	var/change_delay_delta = 0.2
	var/change_counter = 0

	var/matrix/starting = matrix()
	animate(src, pixel_z = 10, transform = starting, time = choosing_duration, easing = QUAD_EASING | EASE_OUT)

	while((change_counter + change_delay_delta + change_delay) < choosing_duration)
		change_delay += change_delay_delta
		change_counter += change_delay
		scroll_timers += addtimer(CALLBACK(src, PROC_REF(update_random_icon), null), change_counter, TIMER_STOPPABLE)

	addtimer(CALLBACK(src, PROC_REF(present_item)), choosing_duration)

/// Our candidates are /datum/baton_model type paths, not atom/movable, so this picks its own weighted
/// model straight from possible_models rather than using the base proc's atom-based lookup.
/obj/effect/abstract/mystery_box_item/baton_crate/update_random_icon(new_item_type)
	var/datum/baton_model/candidate = pick_weight(possible_models)
	icon = BATON_SKIN_ICON
	icon_state = initial(candidate.icon_state)
	playsound(src, 'modular_~maverick/sound/effects/mysterybox/baton_crate_scroll.ogg', 80, FALSE, -1)

/obj/effect/abstract/mystery_box_item/baton_crate/start_animation(atom/parent)
	parent_box = parent
	loop_icon_changes()

/obj/effect/abstract/mystery_box_item/baton_crate/present_item()
	for(var/timer_id in scroll_timers)
		deltimer(timer_id)
	scroll_timers.Cut()
	var/datum/baton_model/final_model = pick_weight(possible_models)
	rolled_item = new /obj/item/melee/baton/security/skin(src, final_model)
	name = rolled_item.name
	desc = rolled_item.desc
	// Show exactly what lands in your hand: the finished skin, in the same state the item is in
	icon = rolled_item.icon
	icon_state = rolled_item.icon_state

	var/highest_rarity = baton_higher_rarity(rolled_item.chosen_model.rarity_hex, rolled_item.chosen_skin.rarity_hex)
	switch(highest_rarity)
		if("baton_common")
			playsound(src, 'modular_~maverick/sound/effects/mysterybox/common.ogg', 80, FALSE, -1)
		if("baton_uncommon")
			playsound(src, 'modular_~maverick/sound/effects/mysterybox/uncommon.ogg', 80, FALSE, -1)
			add_filter("weapon_rays", 3, list("type" = "rays", "size" = 14, "color" = "#6597e2"))
		if("baton_rare")
			playsound(src, 'modular_~maverick/sound/effects/mysterybox/rare.ogg', 80, FALSE, -1)
			add_filter("weapon_rays", 3, list("type" = "rays", "size" = 14, "color" = "#4b69ce"))
		if("baton_mythical")
			playsound(src, 'modular_~maverick/sound/effects/mysterybox/mythical.ogg', 80, FALSE, -1)
			add_filter("weapon_rays", 3, list("type" = "rays", "size" = 28, "color" = "#8847ff"))
		if("baton_legendary")
			playsound(src, 'modular_~maverick/sound/effects/mysterybox/legendary.ogg', 80, FALSE, -1)
			add_filter("weapon_rays", 3, list("type" = "rays", "size" = 28, "color" = "#d42de6"))
		if("baton_ancient")
			playsound(src, 'modular_~maverick/sound/effects/mysterybox/ancient.ogg', 80, FALSE, -1)
			add_filter("weapon_rays", 3, list("type" = "rays", "size" = 42, "color" = "#eb4c4c"))
	add_filter("ready_outline", 2, list("type" = "outline", "color" = COLOR_SECURITY_RED, "size" = 0.2))
	parent_box.present_weapon()
	claimable = TRUE

// ====================
// The small briefcase. While locked it is an ordinary item you can carry, bag or drag around.
// Using the key on it drops it and unfolds the reveal structure below in its place.
// ====================

/obj/item/baton_briefcase
	name = "baton briefcase"
	desc = "A small case bearing a Security crest. A label reads: KEY SOLD SEPARATELY FROM CARGO. \
	<span class='bolddanger'>WARNING: THIS CASE CONTAINS AN ANTI-THEFT EXPLOSIVE. DO NOT FORCE OPEN.</span>"
	icon = 'modular_~maverick/icons/obj/storage/baton_case.dmi'
	icon_state = "baton_case"
	inhand_icon_state = "lockbox"
	lefthand_file = 'icons/mob/inhands/equipment/briefcase_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/briefcase_righthand.dmi'
	w_class = WEIGHT_CLASS_NORMAL
	max_integrity = 250
	/// Prevents two keys working on the case at once
	var/being_opened = FALSE

/obj/item/baton_briefcase/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/baton_key))
		unlock(attacking_item, user)
		return TRUE
	// Only tools and real weapons count as forcing it. Bumping it with a pen or a bag does nothing.
	if(attacking_item.tool_behaviour || attacking_item.force >= 5)
		baton_case_detonate(src, user, attacking_item)
		qdel(src)
		return TRUE
	return ..()

/obj/item/baton_briefcase/emag_act(mob/user, obj/item/card/emag/emag_card)
	baton_case_detonate(src, user, emag_card)
	qdel(src)
	return TRUE

/// Turns the key, then sets the case down and starts the reveal
/obj/item/baton_briefcase/proc/unlock(obj/item/baton_key/key, mob/user)
	if(key.being_used || being_opened)
		return
	key.being_used = TRUE
	being_opened = TRUE
	playsound(src, 'sound/effects/doorcreaky.ogg', 80, FALSE, -1)
	Shake(3, 0, 0.5 SECONDS)
	if(!do_after(user, 3.75 SECONDS, src))
		Shake(3, 0, 0.5 SECONDS)
		key.being_used = FALSE
		being_opened = FALSE
		return
	var/turf/case_turf = get_turf(src)
	if(!case_turf)
		key.being_used = FALSE
		being_opened = FALSE
		return
	qdel(key)
	var/obj/structure/mystery_box/baton_briefcase/opened_case = new(case_turf)
	qdel(src)
	opened_case.open_case(user)

/// Punishes anyone who tries to force a case open without the proper key, or emags it. Shared by the carried case and the opened one.
/proc/baton_case_detonate(atom/case, mob/living/user, obj/item/attacking_item)
	playsound(case, 'sound/effects/explosion/explosion1.ogg', 100, TRUE)
	explosion(case, light_impact_range = 1, flash_range = 2, adminlog = FALSE)
	if(iscarbon(user))
		var/mob/living/carbon/victim = user
		var/held_index = victim.get_held_index_of_item(attacking_item)
		if(held_index)
			var/zone = IS_LEFT_INDEX(held_index) ? BODY_ZONE_L_ARM : BODY_ZONE_R_ARM
			var/obj/item/bodypart/ruined_arm = victim.get_bodypart(zone)
			ruined_arm?.dismember(BRUTE)
	case.visible_message(span_danger("[case] detonates in a shower of shrapnel!"))

/// The opened case. It only exists while the reveal plays out, then breaks down once the baton is taken.
/obj/structure/mystery_box/baton_briefcase
	name = "baton briefcase"
	desc = "An open Security baton case, busy choosing a baton."
	icon = 'modular_~maverick/icons/obj/storage/baton_case.dmi'
	icon_state = "baton_case_open"
	anchored = TRUE
	density = FALSE
	max_integrity = 250
	damage_deflection = 15
	/// Icon state shown once the case has been forced open or emagged
	var/icon_broken = "baton_case_broken"
	/// Direct reference to the floating reveal prop while active, so grant_weapon() need not search for it
	var/obj/effect/abstract/mystery_box_item/baton_crate/reveal_prop

/obj/structure/mystery_box/baton_briefcase/Destroy()
	QDEL_NULL(reveal_prop)
	return ..()

// Deliberately does NOT call ..() - the base class would fall through to its own activate()
// on an empty-hand click, which is exactly the default-open behavior we do not want here.
// Opening is key-only (attackby), claiming is done by clicking the reveal prop once it shows.
/obj/structure/mystery_box/baton_briefcase/attack_hand(mob/living/user, list/modifiers)
	return

/obj/structure/mystery_box/baton_briefcase/attackby(obj/item/attacking_item, mob/user, params)
	. = ..()
	if(attacking_item.tool_behaviour || attacking_item.force >= 5)
		detonate(user, attacking_item)

/obj/structure/mystery_box/baton_briefcase/emag_act(mob/user, obj/item/card/emag/emag_card)
	detonate(user, emag_card)
	return TRUE

/// Case opened properly, start the reveal
/obj/structure/mystery_box/baton_briefcase/proc/open_case(mob/user)
	Shake(3, 0, 0.5 SECONDS)
	playsound(src, 'modular_~maverick/sound/effects/mysterybox/baton_crate_open.ogg', 80, FALSE, -1)
	reveal_prop = new(src)
	reveal_prop.vis_flags = VIS_INHERIT_PLANE
	vis_contents += reveal_prop
	reveal_prop.start_animation(src)

/// Called by the reveal prop once it has something to show. Case doesn't expire, so there is nothing to start a countdown on.
/obj/structure/mystery_box/baton_briefcase/present_weapon()
	visible_message(span_notice("[src] has finished choosing a baton!"), vision_distance = COMBAT_MESSAGE_RANGE)

/// Someone claims the rolled baton from the reveal prop. Reached via the reveal prop's own attack_hand.
/// Hands off the exact item that was built and shown during present_item() - no second roll on claim.
/obj/structure/mystery_box/baton_briefcase/grant_weapon(mob/living/user)
	if(!reveal_prop || !reveal_prop.claimable || !reveal_prop.rolled_item)
		return
	var/obj/item/melee/baton/security/skin/prize = reveal_prop.rolled_item
	reveal_prop.rolled_item = null
	prize.forceMove(loc)
	user.visible_message(span_notice("[user] takes [prize] from [src]."), span_notice("You take [prize] from [src]."), vision_distance = COMBAT_MESSAGE_RANGE)
	user.put_in_hands(prize)
	QDEL_NULL(reveal_prop)
	visible_message(span_notice("[src] breaks down."))
	deconstruct(disassembled = FALSE)

/// Forcing the opened case still sets off the anti-theft charge
/obj/structure/mystery_box/baton_briefcase/proc/detonate(mob/living/user, obj/item/attacking_item)
	baton_case_detonate(src, user, attacking_item)
	icon_state = icon_broken
	deconstruct(disassembled = FALSE)

#undef BATON_SKIN_ICON
