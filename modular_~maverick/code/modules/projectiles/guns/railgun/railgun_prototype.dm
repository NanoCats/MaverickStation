/// Fire delay. Each slug's own form_time decides how soon the next one is ready.
#define RAILGUN_PROTOTYPE_SYNTH_TIME (1.5 SECONDS)
/// Fixed swap time for a loaded slug, independent of post-shot printing.
#define RAILGUN_PROTOTYPE_SWITCH_TIME (2 SECONDS)
/// Bullet armour (0-100) at or above which a target gets the iridium penetrator.
#define RAILGUN_PROTOTYPE_ARMOR_HEAVY 30
/// Bullet armour (0-100) at or below which a carbon target gets the mauler slug.
#define RAILGUN_PROTOTYPE_ARMOR_LIGHT 10
/// The XR-0 will not fire an HEDP slug at anything this close (in tiles). The blast would reach the wielder.
#define RAILGUN_PROTOTYPE_HEDP_SAFE_DISTANCE 2
/// Refactory metal (in sheets) a protean wielder gives up for each slug, when she has it to spare.
#define RAILGUN_PROTOTYPE_METAL_PER_SLUG 0.25
/// The gun only takes metal while the refactory holds more than this, so it never starves her.
#define RAILGUN_PROTOTYPE_METAL_RESERVE 3
/// Sound played as a slug forms in the rails.
#define RAILGUN_PROTOTYPE_SYNTH_SOUND 'sound/items/modsuit/loader_charge.ogg'
/// Maker mark, in the same style as the manufacturer strings in manufacturer_strings.dm.
#define COMPANY_AERI "It has a cyan label inscribed with \"property of <b style='color:#00a8cc; text-shadow: 0 0 6px #7df2ff'>Aeri Consultations and Services</b>\"."

/**
 * The FLUX XR-0
 *
 * Aeri's experimental railgun from Flux Arms Division, whose slug cartridge is fused to the frame. It forms its own
 * slugs in the rails with nanites, so it never needs ammunition. A protean feeds it material and powers it from
 * their own body, the way they power a MODsuit, so the nanite link in its firing pin only answers to proteans.
 *
 * It fires whatever slug is waiting in the rails, and forms the same kind again after each shot.
 * Right-click a target and the targeting computer re-forms the waiting slug to suit it. Alt-click opens a
 * menu to pick one by hand. Either takes as long as one crank of a laser musket. Forming and re-forming
 * both show a progress bar but run on a timer, so the wielder can keep moving and fighting.
 * The exotic slugs exist only here, and the complicated ones take longer to form.
 */
/obj/item/gun/railgun_prototype
	name = "FLUX XR-0"
	desc = "An experimental FLUX railgun extensively modified with an integrated nanite-fed ammunition fabrication system. Capable of synthesizing a variety of specialized projectiles, some of which are conspicuously absent from the manufacturer's catalogue, as is the weapon itself. The weapon requires a protean as a source of power and materials to operate and would be functionally worthless to anyone else."
	icon = 'modular_~maverick/icons/obj/weapons/guns/railgun_prototype.dmi'
	icon_state = "railgun_prototype"
	inhand_icon_state = "railgun_prototype"
	worn_icon_state = "railgun_prototype"
	lefthand_file = 'modular_~maverick/icons/mob/inhands/weapons/railgun_prototype_lefthand.dmi'
	righthand_file = 'modular_~maverick/icons/mob/inhands/weapons/railgun_prototype_righthand.dmi'
	worn_icon = 'modular_~maverick/icons/mob/clothing/back/railgun_prototype.dmi'
	SET_BASE_PIXEL(-8, 0) // 48 pixels wide, like the Lanca
	w_class = WEIGHT_CLASS_BULKY
	weapon_weight = WEAPON_HEAVY
	slot_flags = ITEM_SLOT_BACK | ITEM_SLOT_SUITSTORE
	resistance_flags = FIRE_PROOF | ACID_PROOF
	pin = /obj/item/firing_pin/protean
	fire_sound = 'modular_skyrat/modules/sec_haul/sound/rail.ogg'
	fire_sound_volume = 90
	fire_delay = RAILGUN_PROTOTYPE_SYNTH_TIME
	light_color = COLOR_WHITE
	/// TRUE while the next slug is forming after a shot. The gun cannot fire until it finishes.
	var/synthesizing = FALSE
	/// TRUE while the wielder is re-forming the slug for a new target.
	var/switching = FALSE
	/// If FALSE, neither targeting nor manual selection offers ion (EMP) slugs.
	var/allow_ion = TRUE
	/// If FALSE, the targeting computer never forms iconoclast (antimagic) slugs.
	var/allow_iconoclast = TRUE
	/// Slugs the wielder can pick by hand with alt-click.
	var/static/list/manual_slugs = list(
		/obj/projectile/bullet/railgun,
		/obj/projectile/bullet/railgun/hammer,
		/obj/projectile/bullet/railgun/mauler,
		/obj/projectile/bullet/railgun/iridium,
		/obj/projectile/bullet/railgun/frangible,
		/obj/projectile/bullet/railgun/hedp,
		/obj/projectile/bullet/railgun/ion,
		/obj/projectile/bullet/railgun/iconoclast,
	)
	/// Visible occult gear that makes the targeting computer reach for an iconoclast slug.
	var/static/list/occult_gear = typecacheof(list(
		/obj/item/clothing/suit/hooded/cultrobes,
		/obj/item/clothing/head/hooded/cult_hoodie,
		/obj/item/clothing/suit/wizrobe,
		/obj/item/clothing/head/wizard,
		/obj/item/clothing/neck/heretic_focus,
		/obj/item/clothing/neck/eldritch_amulet,
	)) - typecacheof(list(
		/obj/item/clothing/suit/wizrobe/fake,
		/obj/item/clothing/head/wizard/fake,
	))
	/// Casters the targeting computer knows on sight, that wear no regalia it could read: the iconoclast slug is for them too.
	var/static/list/occult_mobs = typecacheof(list(
		/mob/living/basic/wizard,
	))
	/// The slug type being formed by the current re-form, if any.
	var/pending_slug
	/// Who started the current re-form, so they can be told when it lands.
	var/datum/weakref/switch_user_ref
	/// Progress bar for the slug forming after a shot.
	var/datum/progressbar/railgun/synth_bar
	/// Progress bar for the current re-form.
	var/datum/progressbar/railgun/switch_bar
	/// Soft hum while the gun is in someone's hand.
	var/datum/looping_sound/railgun_hum/hum
	/// Timer for the slug forming after a shot, so it can be paused when the protean lets go.
	var/synth_timer
	/// Timer for the current re-form.
	var/switch_timer

/obj/item/gun/railgun_prototype/Initialize(mapload)
	. = ..()
	chambered = new /obj/item/ammo_casing/railgun_slug/prototype(src)
	update_appearance()
	AddElement(/datum/element/update_icon_updates_onmob)
	hum = new(src)
	hum.volume = 9
	RegisterSignal(src, COMSIG_ITEM_WEAPON_LABEL_READOUT, PROC_REF(add_slug_notes))

/// Adds the waiting slug to the "See combat information" readout, the way other guns report their ammunition.
/obj/item/gun/railgun_prototype/proc/add_slug_notes(datum/source, list/readout)
	SIGNAL_HANDLER
	if(isnull(chambered))
		return
	var/obj/projectile/bullet/railgun/slug = chambered.projectile_type
	readout += "\nThe rails are set for <b style='color:[initial(slug.slug_color)]'>[initial(slug.slug_name)]</b> slugs."
	readout += chambered.add_notes_ammo()

/obj/item/gun/railgun_prototype/equipped(mob/user, slot, initial)
	. = ..()
	update_railgun_hum(src, hum)
	update_nanite_link()

/obj/item/gun/railgun_prototype/dropped(mob/user, silent)
	. = ..()
	update_railgun_hum(src, hum)
	update_nanite_link()

/// TRUE while a protean is holding the gun in a hand. The rails run on the wielder's nanites, so no slug forms otherwise.
/obj/item/gun/railgun_prototype/proc/held_by_protean()
	var/mob/living/holder = loc
	return istype(holder) && holder.is_holding(src) && is_species(holder, /datum/species/protean)

/**
 * Pauses or resumes the rails when the gun changes hands.
 *
 * Let go of it and any slug that was forming stops, and a re-form is called off. A protean picking it back up
 * starts the slug that was forming over again from the beginning.
 */
/obj/item/gun/railgun_prototype/proc/update_nanite_link()
	if(held_by_protean())
		if(synthesizing && !synth_timer)
			start_synthesis()
		return
	if(synth_timer)
		deltimer(synth_timer)
		synth_timer = null
		QDEL_NULL(synth_bar)
	if(switching)
		deltimer(switch_timer)
		switch_timer = null
		QDEL_NULL(switch_bar)
		switching = FALSE
		pending_slug = null
		switch_user_ref = null
	update_appearance()

/obj/item/gun/railgun_prototype/fire_sounds()
	. = ..()
	play_railgun_report(src)

/obj/item/gun/railgun_prototype/Destroy()
	QDEL_NULL(hum)
	QDEL_NULL(synth_bar)
	QDEL_NULL(switch_bar)
	switch_user_ref = null
	return ..()

/obj/item/gun/railgun_prototype/give_manufacturer_examine()
	AddElement(/datum/element/manufacturer_examine, COMPANY_AERI)

/obj/item/gun/railgun_prototype/examine(mob/user)
	. = ..()
	var/obj/projectile/bullet/railgun/slug = switching ? pending_slug : chambered?.projectile_type
	var/slug_text = "<b style='color:[initial(slug.slug_color)]'>[initial(slug.slug_name)]</b>"
	var/mob/living/holder = loc
	if(istype(holder) && holder.is_holding(src) && !held_by_protean())
		. += "It does not seem to have a round chambered." // no nanites, no slugs: to anyone else it is simply empty
	else if(synthesizing || switching || !chambered?.loaded_projectile)
		. += "It does not seem to have a round chambered. A [slug_text] slug is forming in the rails."
	else
		. += "It has a [slug_text] slug chambered."
	. += span_notice("Right click a target to automatically select an optimal projectile, or alt click for manual selection.")

/obj/item/gun/railgun_prototype/examine_more(mob/user)
	. = ..()
	. += "An experimental Flux Arms Division prototype, built for Aeri Consultations and Services. The slug cartridge is fused to the frame, and the rails spin each slug out of it and of the wielder. A protean powers it from their own body, the way they power a MODsuit, and feeds it material: the nanite link only answers to proteans, and one with mass to spare will feel the gun sip a little of it."
	. += "Its targeting computer knows eight slugs, and the more complicated ones take longer to form. Tungsten for people in ordinary armour, mauler for the unarmoured, iridium-alloy piercing for heavy armour, silicons and exosuits, hammer for creatures, frangible for doors, windows and machines, and HEDP for vehicles, walls and anything huge. It saves its rare ion slug for cyborgs and the things that truly fear an EMP, and reaches for its iconoclast slug when it sees occult regalia."

/obj/item/gun/railgun_prototype/can_shoot()
	return !synthesizing && !switching && !isnull(chambered?.loaded_projectile)

/obj/item/gun/railgun_prototype/shoot_with_empty_chamber(mob/living/user)
	if(!held_by_protean())
		return ..() // just a dry click, as if it were out of ammo
	if(switching)
		balloon_alert(user, "re-forming slug!")
		return
	if(synthesizing)
		balloon_alert(user, "slug forming!")
		return
	return ..()

/obj/item/gun/railgun_prototype/fire_gun(atom/target, mob/living/user, flag, params)
	if(can_shoot() && istype(chambered?.loaded_projectile, /obj/projectile/bullet/railgun/hedp) && get_dist(user, target) <= RAILGUN_PROTOTYPE_HEDP_SAFE_DISTANCE)
		balloon_alert(user, "too close for HEDP!")
		return NONE
	return ..()

/obj/item/gun/railgun_prototype/handle_chamber(empty_chamber = TRUE, from_firing = TRUE, chamber_next_round = TRUE)
	if(!from_firing)
		return
	start_synthesis()

/// How long the given slug type takes to form.
/obj/item/gun/railgun_prototype/proc/form_time_of(slug_type)
	var/obj/projectile/bullet/railgun/slug = slug_type
	return initial(slug.form_time)

/**
 * Clears the rails and starts forming the next slug, of the same kind as the last one.
 *
 * Only runs while a protean holds the gun. Otherwise the rails wait, and update_nanite_link() starts them
 * when one picks it up.
 */
/obj/item/gun/railgun_prototype/proc/start_synthesis()
	synthesizing = TRUE
	update_appearance()
	if(!held_by_protean())
		return
	var/duration = form_time_of(chambered.projectile_type)
	playsound(src, RAILGUN_PROTOTYPE_SYNTH_SOUND, 35, TRUE)
	QDEL_NULL(synth_bar)
	synth_bar = show_work_bar(duration)
	synth_timer = addtimer(CALLBACK(src, PROC_REF(finish_synthesis)), duration, TIMER_UNIQUE | TIMER_STOPPABLE)

/obj/item/gun/railgun_prototype/proc/finish_synthesis()
	synth_timer = null
	synthesizing = FALSE
	finish_work_bar(synth_bar)
	synth_bar = null
	chambered?.newshot()
	sip_protean_metal()
	update_appearance()

/**
 * Shows a progress bar over the wielder for duration, and returns it.
 *
 * Unlike do_after, nothing the wielder does cancels it: the timer that started it decides when the work ends.
 * Returns null if nobody with a client is holding the gun.
 */
/obj/item/gun/railgun_prototype/proc/show_work_bar(duration)
	var/mob/living/holder = loc
	if(!istype(holder) || !holder.client)
		return null
	var/datum/progressbar/railgun/bar = new(holder, duration, holder)
	return QDELETED(bar) ? null : bar

/// Fills and fades out a bar made by show_work_bar.
/obj/item/gun/railgun_prototype/proc/finish_work_bar(datum/progressbar/railgun/bar)
	if(QDELETED(bar))
		return
	bar.update(bar.goal)
	bar.end_progress()

/**
 * Takes RAILGUN_PROTOTYPE_METAL_PER_SLUG sheets from a protean holder's refactory.
 *
 * Never blocks a shot: at or below RAILGUN_PROTOTYPE_METAL_RESERVE the slug is free.
 */
/obj/item/gun/railgun_prototype/proc/sip_protean_metal()
	if(!is_species(loc, /datum/species/protean))
		return
	var/mob/living/carbon/human/protean = loc
	var/obj/item/organ/stomach/protean/refactory = protean.get_organ_slot(ORGAN_SLOT_STOMACH)
	if(!istype(refactory))
		return
	var/obj/projectile/bullet/railgun/slug = chambered?.projectile_type
	var/cost = RAILGUN_PROTOTYPE_METAL_PER_SLUG * (slug ? initial(slug.metal_multiplier) : 1)
	if(refactory.metal - cost < RAILGUN_PROTOTYPE_METAL_RESERVE)
		return
	refactory.metal -= cost

// Right-click: re-form the slug for whatever was clicked. This replaces holding people up and gun bashing.

/obj/item/gun/railgun_prototype/ranged_interact_with_atom_secondary(atom/interacting_with, mob/living/user, list/modifiers)
	reform_for_target(interacting_with, user)
	return ITEM_INTERACT_SUCCESS

/obj/item/gun/railgun_prototype/interact_with_atom_secondary(atom/interacting_with, mob/living/user, list/modifiers)
	reform_for_target(interacting_with, user)
	return ITEM_INTERACT_SUCCESS

/// Reads the target, then re-forms the waiting slug to suit it.
/obj/item/gun/railgun_prototype/proc/reform_for_target(atom/target, mob/living/user)
	if(QDELETED(target) || !can_reform(user))
		return
	reform_slug(classify_target(target, user), user)

/// Alt-click: pick the slug by hand from a menu. Same one crank as a right-click.
/obj/item/gun/railgun_prototype/click_alt(mob/user)
	if(!isliving(user) || !can_reform(user))
		return CLICK_ACTION_BLOCKING
	var/list/choices = list()
	var/list/slug_by_name = list()
	for(var/obj/projectile/bullet/railgun/slug_type as anything in manual_slugs)
		if(slug_type == /obj/projectile/bullet/railgun/ion && !allow_ion)
			continue
		var/slug_name = initial(slug_type.slug_name)
		var/datum/radial_menu_choice/choice = new()
		choice.name = "[slug_name] (print [initial(slug_type.form_time) / 10]s)"
		choice.image = image(icon = 'modular_~maverick/icons/obj/weapons/guns/railgun_ammo.dmi', icon_state = initial(slug_type.radial_icon_state))
		choice.info = span_boldnotice(initial(slug_type.slug_info))
		choices[slug_name] = choice
		slug_by_name[slug_name] = slug_type
	var/picked = show_radial_menu(user, src, choices, require_near = TRUE, tooltips = TRUE)
	if(!picked || !can_reform(user))
		return CLICK_ACTION_BLOCKING
	reform_slug(slug_by_name[picked], user)
	return CLICK_ACTION_SUCCESS

/// TRUE if the user may re-form the slug right now. A protean is told why not; anyone else gets nothing.
/obj/item/gun/railgun_prototype/proc/can_reform(mob/living/user)
	if(switching || !istype(user) || !held_by_protean())
		return FALSE // in anyone else's hands it acts like an empty gun, with nothing to say
	if(!pin?.pin_auth(user))
		balloon_alert(user, pin?.fail_message || "no firing pin!")
		return FALSE
	return TRUE

/**
 * Re-forms the waiting slug as wanted_slug. Swapping takes one crank regardless of slug type.
 *
 * Runs on a timer with a progress bar, so the wielder can keep moving: right-click a target, then run.
 * Letting go of the gun calls it off.
 */
/obj/item/gun/railgun_prototype/proc/reform_slug(wanted_slug, mob/living/user)
	// An empty chamber must finish printing before a swap can start.
	if(synthesizing || !chambered.loaded_projectile)
		balloon_alert(user, "slug forming!")
		return
	if(chambered.projectile_type == wanted_slug)
		var/obj/projectile/bullet/railgun/same = chambered.loaded_projectile
		balloon_alert(user, "[same.slug_name] already loaded")
		return
	switching = TRUE
	pending_slug = wanted_slug
	switch_user_ref = WEAKREF(user)
	update_appearance()
	playsound(src, RAILGUN_PROTOTYPE_SYNTH_SOUND, 35, TRUE)
	QDEL_NULL(switch_bar)
	var/duration = RAILGUN_PROTOTYPE_SWITCH_TIME
	switch_bar = show_work_bar(duration)
	switch_timer = addtimer(CALLBACK(src, PROC_REF(finish_reform)), duration, TIMER_UNIQUE | TIMER_STOPPABLE)

/// Lands the re-form started by reform_slug.
/obj/item/gun/railgun_prototype/proc/finish_reform()
	switch_timer = null
	switching = FALSE
	finish_work_bar(switch_bar)
	switch_bar = null
	var/mob/living/user = switch_user_ref?.resolve()
	switch_user_ref = null
	if(!pending_slug)
		update_appearance()
		return
	chambered.projectile_type = pending_slug
	pending_slug = null
	QDEL_NULL(chambered.loaded_projectile)
	chambered.newshot()
	sip_protean_metal()
	var/obj/projectile/bullet/railgun/slug = chambered.loaded_projectile
	if(user && loc == user)
		to_chat(user, span_notice("A [slug.slug_name] slug materializes in the barrel."))
		balloon_alert(user, slug.slug_name)
	update_appearance()

/**
 * Picks the slug that suits the clicked atom. Returns a projectile typepath, never null.
 *
 * Clicking an open floor reads whatever stands on it, so aiming at a tile still reads the person there.
 */
/obj/item/gun/railgun_prototype/proc/classify_target(atom/target, mob/living/user)
	if(isturf(target))
		return classify_turf(target, user)
	if(isliving(target))
		return classify_living(target, user)
	if(emp_weak(target))
		return ion_or(/obj/projectile/bullet/railgun/frangible)
	if(ismecha(target))
		return /obj/projectile/bullet/railgun/iridium
	if(istype(target, /obj/vehicle))
		return /obj/projectile/bullet/railgun/hedp
	if(istype(target, /obj/structure/spacevine))
		return /obj/projectile/bullet/railgun // the quickest slug: any slug tears through every vine in its path
	if(istype(target, /obj/machinery) || istype(target, /obj/structure))
		return /obj/projectile/bullet/railgun/frangible
	return /obj/projectile/bullet/railgun

/// Turfs: walls get HEDP slugs, floors defer to whatever is on them.
/obj/item/gun/railgun_prototype/proc/classify_turf(turf/target_turf, mob/living/user)
	if(isclosedturf(target_turf))
		return /obj/projectile/bullet/railgun/hedp
	for(var/mob/living/occupant in target_turf)
		if(occupant.stat != DEAD)
			return classify_living(occupant, user)
	for(var/atom/movable/thing in target_turf)
		if(ismecha(thing) || istype(thing, /obj/vehicle) || istype(thing, /obj/machinery/door) || istype(thing, /obj/structure/window) || emp_weak(thing))
			return classify_target(thing, user)
	return /obj/projectile/bullet/railgun

/// Living things.
/obj/item/gun/railgun_prototype/proc/classify_living(mob/living/target, mob/living/user)
	if(target.stat == DEAD)
		return /obj/projectile/bullet/railgun
	if(emp_weak(target))
		return ion_or(/obj/projectile/bullet/railgun/iridium)
	if(allow_iconoclast && (wears_occult_gear(target) || is_type_in_typecache(target, occult_mobs)))
		return /obj/projectile/bullet/railgun/iconoclast
	if(target.mob_size >= MOB_SIZE_LARGE)
		return /obj/projectile/bullet/railgun/hedp
	if(issilicon(target))
		return /obj/projectile/bullet/railgun/iridium
	if(!iscarbon(target))
		return /obj/projectile/bullet/railgun/hammer // basic mobs: no limbs to wound, no armour to beat
	var/armor = target.getarmor(user.zone_selected, BULLET)
	if(armor >= RAILGUN_PROTOTYPE_ARMOR_HEAVY)
		return /obj/projectile/bullet/railgun/iridium
	if(armor <= RAILGUN_PROTOTYPE_ARMOR_LIGHT)
		return /obj/projectile/bullet/railgun/mauler
	return /obj/projectile/bullet/railgun

/// TRUE if the target is openly wearing occult regalia: cult robes, a wizard's robe or hat, or a heretic's focus.
/// Only the outer, visible slots count, so a robe hidden under a suit does not.
/obj/item/gun/railgun_prototype/proc/wears_occult_gear(mob/living/target)
	if(!ishuman(target))
		return FALSE
	var/mob/living/carbon/human/human_target = target
	for(var/obj/item/worn as anything in list(human_target.wear_suit, human_target.head, human_target.wear_neck))
		if(worn && is_type_in_typecache(worn, occult_gear))
			return TRUE
	return FALSE

/// TRUE for the few things the ion slug is for: cyborgs, and the fleshmind (Bubber) and its corrupted machines.
/obj/item/gun/railgun_prototype/proc/emp_weak(atom/target)
	if(iscyborg(target))
		return TRUE
	if(istype(target, /mob/living/basic/fleshmind) || istype(target, /obj/structure/fleshmind))
		return TRUE
	if(istype(target, /obj/machinery) && target.GetComponent(/datum/component/machine_corruption))
		return TRUE
	return FALSE

/// The ion slug if it is allowed and ready, otherwise the fallback slug.
/obj/item/gun/railgun_prototype/proc/ion_or(fallback)
	if(allow_ion)
		return /obj/projectile/bullet/railgun/ion
	return fallback

/obj/item/gun/railgun_prototype/update_overlays()
	. = ..()
	// Amber flashing while re-forming to another slug, red flashing while forming the next one after a shot.
	var/light_state = switching ? "[icon_state]_switch" : (synthesizing ? "[icon_state]_synth" : "[icon_state]_ready")
	. += light_state
	. += emissive_appearance(icon, light_state, src, alpha = min(src.alpha, 90), effect_type = EMISSIVE_NO_BLOOM) // a faint glow in the dark, not a lamp

/obj/item/gun/railgun_prototype/worn_overlays(mutable_appearance/standing, isinhands, icon_file, bodyshape = NONE)
	. = ..()
	var/base_state = isinhands ? inhand_icon_state : worn_icon_state
	var/light_state = switching ? "[base_state]_lights_switch" : (synthesizing ? "[base_state]_lights_synth" : "[base_state]_lights")
	. += mutable_appearance(icon_file, light_state)
	. += emissive_appearance(icon_file, light_state, src, alpha = min(src.alpha, 90), effect_type = EMISSIVE_NO_BLOOM) // a faint glow in the dark, not a lamp

/// A progress bar that fills on its own over a set time, for the XR-0's timed work. It follows the wielder around.
/datum/progressbar/railgun
	/// world.time when the bar started.
	var/started_at

/datum/progressbar/railgun/New(mob/User, goal_number, atom/target, starting_amount)
	. = ..()
	if(QDELETED(src))
		return
	started_at = world.time
	START_PROCESSING(SSfastprocess, src)

/datum/progressbar/railgun/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/datum/progressbar/railgun/process(seconds_per_tick)
	update(world.time - started_at)

/datum/progressbar/railgun/end_progress()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/// The fused cartridge. It never leaves the gun and cannot be printed.
/obj/item/ammo_casing/railgun_slug/prototype
	name = "fused slug cartridge"
	desc = "The slug cartridge of a FLUX XR-0, fused to its frame."
	can_be_printed = FALSE
	caseless = FALSE // it stays in the gun and forms every slug

// Firing pin. Built in and not removable; any protean can fire it.

/obj/item/firing_pin/protean
	name = "nanite-link firing pin"
	desc = "A firing pin that reads the wielder's body for protean nanite signatures."
	fail_message = "nanite link failed!"
	pin_removable = FALSE

/obj/item/firing_pin/protean/pin_auth(mob/living/user)
	return is_species(user, /datum/species/protean)

/// No nanite link means no power and no slug, so to anyone else the gun just dry clicks like an empty one.
/obj/item/firing_pin/protean/auth_fail(mob/living/user)
	gun?.shoot_with_empty_chamber(user)

#undef RAILGUN_PROTOTYPE_SYNTH_TIME
#undef RAILGUN_PROTOTYPE_SWITCH_TIME
#undef RAILGUN_PROTOTYPE_ARMOR_HEAVY
#undef RAILGUN_PROTOTYPE_ARMOR_LIGHT
#undef RAILGUN_PROTOTYPE_HEDP_SAFE_DISTANCE
#undef RAILGUN_PROTOTYPE_METAL_PER_SLUG
#undef RAILGUN_PROTOTYPE_METAL_RESERVE
#undef RAILGUN_PROTOTYPE_SYNTH_SOUND
#undef COMPANY_AERI
