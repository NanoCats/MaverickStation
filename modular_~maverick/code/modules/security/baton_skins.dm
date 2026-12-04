/*
 * Stun baton skins. Revived from Bubberstation's abandoned "Torment Nexus" PR (goofball, unmerged,
 * PR #2858), without the prisoner-labor mechanic. Acquisition here is purely cargo-side:
 * - A single briefcase, sold dirt cheap from the cargo request console once it's been hacked.
 * - A security department order for a six-pack crate, gated by standard security access like
 *   any other sec gear.
 * Forcing a briefcase open without its key, or emagging it, destroys the contents and the
 * offender's arm. No upstream file is touched; everything here is pure addition/override.
 *
 * NOTE: the original Torment Nexus PR shipped about seventeen baton models and eight cosmetic
 * skins, each needing its own icon_state in baton.dmi. This repo's baton.dmi only has the state
 * for the plain stun baton. Only that model is wired up below so nothing renders broken. The rest
 * of the original roster is left as commented stubs at the bottom: uncomment and set icon_state
 * once art exists for them.
 */

// ====================
// Baton models (physical variants rolled when a briefcase is opened)
// ====================

/datum/baton_model
	var/name = "Baton Model Name"
	var/author = "Author Name"
	var/desc = "Baton Description Goes Here"
	/// Likelihood of being rolled, weighted against the other models in the pool
	var/rarity = 100
	/// icon_state in icons/obj/weapons/baton.dmi
	var/icon_state = ""
	var/rarity_name = "Greytide"
	var/rarity_hex = "baton_common"

/datum/baton_model/stun_baton
	name = "stun baton"
	author = "/tg/station development team"
	desc = "The classic, tried and true Stun Baton. Security forces have been using this model for decades. If it ain't broke, don't fix it."
	rarity = 100
	icon_state = "stunbaton"
	rarity_name = "Greytide"
	rarity_hex = "baton_common"

// ====================
// Skinned baton item
// ====================

/obj/item/melee/baton/security/skin
	name = "debug baton"
	desc = "If you see this, ahelp."
	/// The model rolled for this particular baton
	var/datum/baton_model/chosen_model
	/// Cached weighted pool, built once per round the first time one of these spawns
	var/list/possible_models = list()

/obj/item/melee/baton/security/skin/Initialize(mapload, datum/baton_model/model_to_use)
	. = ..()
	if(!length(possible_models))
		for(var/datum/baton_model/model as anything in subtypesof(/datum/baton_model))
			possible_models += list(initial(model.type) = initial(model.rarity))
	var/picked_model = model_to_use || pick_weight(possible_models)
	chosen_model = new picked_model
	name = "[chosen_model.name] stun baton"
	desc = chosen_model.desc
	icon_state = chosen_model.icon_state
	update_appearance(UPDATE_ICON)

/obj/item/melee/baton/security/skin/get_name_chaser(mob/user, list/name_chaser)
	. = ..()
	name_chaser += "Model Rarity: <span class = \"[chosen_model.rarity_hex]\">[chosen_model.rarity_name]</span>\n"
	name_chaser += "Model Author: [chosen_model.author]\n"
	return name_chaser

// ====================
// The key, sold separately from cargo same as the original PR
// ====================

/obj/item/baton_key
	name = "baton key"
	desc = "Thank you for purchasing a Baton Case Key! You can get cases from Security. No refunds. All sales final. Uncrate responsibly."
	icon = 'icons/obj/weapons/baton.dmi'
	icon_state = "stunbaton"
	/// Prevents using the same key on two cases at once
	var/being_used = FALSE

// ====================
// The reveal prop. A full override of the base mystery box prop rather than an edit to it, since
// our timing, glow color and sounds differ in every stage.
// ====================

/obj/effect/abstract/mystery_box_item/baton_crate
	name = "Mystery Baton"
	desc = "Ninety-nine percent of unboxers quit before they win a factory new sturambit."
	icon = 'icons/obj/weapons/baton.dmi'
	icon_state = "stunbaton"
	/// How long the reveal roll runs before locking onto a result
	var/choosing_duration = 6 SECONDS

/obj/effect/abstract/mystery_box_item/baton_crate/Initialize(mapload)
	. = ..()
	add_filter("weapon_rays", 3, list("type" = "rays", "size" = 14, "color" = COLOR_SECURITY_RED))

/obj/effect/abstract/mystery_box_item/baton_crate/loop_icon_changes()
	var/change_delay = 0.2
	var/change_delay_delta = 0.2
	var/change_counter = 0

	var/matrix/starting = matrix()
	animate(src, pixel_z = 10, transform = starting, time = choosing_duration, easing = QUAD_EASING | EASE_OUT)

	while((change_counter + change_delay_delta + change_delay) < choosing_duration)
		change_delay += change_delay_delta
		change_counter += change_delay
		selected_path = pick(parent_box.valid_types)
		addtimer(CALLBACK(src, PROC_REF(update_random_icon), selected_path), change_counter)

	addtimer(CALLBACK(src, PROC_REF(present_item)), choosing_duration)

/// Our candidates are /datum/baton_model type paths, not atom/movable, so we read the icon_state
/// straight off the datum rather than using the base proc's atom-based lookup.
/obj/effect/abstract/mystery_box_item/baton_crate/update_random_icon(new_item_type)
	var/datum/baton_model/candidate = new_item_type
	icon = 'icons/obj/weapons/baton.dmi'
	icon_state = initial(candidate.icon_state)
	playsound(src, 'modular_~maverick/sound/effects/mysterybox/baton_crate_scroll.ogg', 80, FALSE, -1)

/obj/effect/abstract/mystery_box_item/baton_crate/start_animation(atom/parent)
	parent_box = parent
	loop_icon_changes()

/obj/effect/abstract/mystery_box_item/baton_crate/present_item()
	var/datum/baton_model/rolled = selected_path
	name = "[initial(rolled.name)] stun baton"
	var/highest_rarity = initial(rolled.rarity_hex)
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
// The small briefcase. Fully stands on its own, nothing here edits the base mystery_box class.
// ====================

/obj/structure/mystery_box/baton_briefcase
	name = "baton briefcase"
	desc = "A small case bearing a Security crest. A label reads: KEY SOLD SEPARATELY FROM CARGO. \
	[span_bolddanger("WARNING: THIS CASE CONTAINS AN ANTI-THEFT EXPLOSIVE. DO NOT FORCE OPEN.")]"
	icon = 'icons/obj/storage/case.dmi'
	icon_state = "lockbox+l"
	anchored = FALSE
	max_integrity = 250
	damage_deflection = 15
	/// Icon state shown once the case has been forced open or emagged
	var/icon_broken = "lockbox+b"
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
	if(istype(attacking_item, /obj/item/baton_key))
		var/obj/item/baton_key/key = attacking_item
		if(key.being_used)
			return
		key.being_used = TRUE
		playsound(src, 'sound/effects/doorcreaky.ogg', 80, FALSE, -1)
		Shake(3, 0, 0.5 SECONDS)
		if(do_after(user, 3.75 SECONDS, src))
			qdel(attacking_item)
			open_case(user)
		else
			Shake(3, 0, 0.5 SECONDS)
			key.being_used = FALSE
		return
	detonate(user, attacking_item)

/obj/structure/mystery_box/baton_briefcase/emag_act(mob/user, obj/item/card/emag/emag_card)
	detonate(user, emag_card)
	return TRUE

/// Case opened properly, start the reveal
/obj/structure/mystery_box/baton_briefcase/proc/open_case(mob/user)
	anchored = TRUE
	Shake(3, 0, 0.5 SECONDS)
	playsound(src, 'modular_~maverick/sound/effects/mysterybox/baton_crate_open.ogg', 80, FALSE, -1)
	reveal_prop = new(src)
	reveal_prop.vis_flags = VIS_INHERIT_PLANE
	vis_contents += reveal_prop
	reveal_prop.start_animation(src)

/// Called by the reveal prop once it has something to show. Case doesn't expire, so there is nothing to start a countdown on.
/obj/structure/mystery_box/baton_briefcase/proc/present_weapon()
	visible_message(span_notice("[src] has finished choosing a baton!"), vision_distance = COMBAT_MESSAGE_RANGE)

/// Someone claims the rolled baton from the reveal prop. Reached via the reveal prop's own attack_hand.
/obj/structure/mystery_box/baton_briefcase/proc/grant_weapon(mob/living/user)
	if(!reveal_prop || !reveal_prop.claimable)
		return
	var/datum/baton_model/rolled = reveal_prop.selected_path
	var/obj/item/melee/baton/security/skin/prize = new(loc, rolled)
	user.visible_message(span_notice("[user] takes [prize] from [src]."), span_notice("You take [prize] from [src]."), vision_distance = COMBAT_MESSAGE_RANGE)
	user.put_in_hands(prize)
	QDEL_NULL(reveal_prop)
	visible_message(span_notice("[src] breaks down."))
	deconstruct(disassembled = FALSE)

/// Punishes anyone who tries to force the case open without the proper key, or emags it. Tools or emag alike.
/obj/structure/mystery_box/baton_briefcase/proc/detonate(mob/living/user, obj/item/attacking_item)
	playsound(src, 'sound/effects/explosion/explosion1.ogg', 100, TRUE)
	explosion(src, light_impact_range = 1, flash_range = 2, adminlog = FALSE)

	if(iscarbon(user))
		var/mob/living/carbon/victim = user
		var/held_index = victim.get_held_index_of_item(attacking_item)
		var/zone = IS_LEFT_INDEX(held_index) ? BODY_ZONE_L_ARM : BODY_ZONE_R_ARM
		var/obj/item/bodypart/ruined_arm = victim.get_bodypart(zone)
		ruined_arm?.dismember(BRUTE)

	icon_state = icon_broken
	visible_message(span_danger("[src] detonates in a shower of shrapnel!"))
	deconstruct(disassembled = FALSE)

/*
 * Rest of the original Torment Nexus roster. Every one of these needs a matching icon_state added
 * to icons/obj/weapons/baton.dmi before it can be enabled; none of those states exist in this repo
 * yet. Uncomment and fill in icon_state once art exists.

/datum/baton_model/classic_baton
	name = "classic baton"
	...

*/
