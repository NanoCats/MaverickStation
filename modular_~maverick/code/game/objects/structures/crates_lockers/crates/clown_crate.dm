/**
 * The clown crate, from Aeri's own sprites (made for Monkestation).
 *
 * A crate only a clown can open. Hit it and it squirts lube around itself. Break it and it bursts open in a cloud of glitter.
 * It holds the gear of whoever rolls a 4 on a die of fate, it is the clown's toy box, and the standard costume crate
 * arrives in one.
 */
/obj/structure/closet/crate/clown
	name = "clown crate"
	desc = "A loud pink crate with a honking lock. Only a clown can get it open. Anyone else has to break it."
	icon = 'modular_~maverick/icons/obj/storage/clown_crate.dmi'
	icon_state = "clown_crate"
	base_icon_state = "clown_crate"
	paint_jobs = null
	open_sound = 'sound/items/bikehorn.ogg'
	open_sound_volume = 50
	/// The glitter this crate bursts into, by weight
	var/list/glitter_colors = list("#ff7ad9" = 3, "#fde793" = 3, "#7df2ff" = 2, "#9587c2" = 2)
	/// How far from the crate the glitter lands
	var/glitter_range = 2
	/// Stops one flurry of hits from lubing the floor over and over
	COOLDOWN_DECLARE(lube_cooldown)

/obj/structure/closet/crate/clown/update_icon_state()
	. = ..()
	icon_state = base_icon_state

/obj/structure/closet/crate/clown/closet_update_overlays(list/new_overlays)
	. = ..()
	. += "[base_icon_state][opened ? "_open" : "_door"]"
	// The clown lock is a job check, not the locked var, so the parent never lights it. Closed means locked.
	if(!opened && !broken && !locked && !secure)
		. += "securecrater"
	// Our icon file has no manifest sprite, so borrow the regular crate's
	if(manifest)
		. -= "manifest"
		. += mutable_appearance('icons/obj/storage/crates.dmi', "manifest")

/obj/structure/closet/crate/clown/examine(mob/user)
	. = ..()
	if(!opened)
		. += span_notice("Hitting it makes it squirt lube. Breaking it makes a glittery mess.")

/obj/structure/closet/crate/clown/can_open(mob/living/user, force = FALSE)
	if(!force && !opened && !is_clown(user))
		if(user)
			balloon_alert(user, "only a clown can open it!")
			playsound(src, 'sound/items/bikehorn.ogg', 30, TRUE)
		return FALSE
	return ..()

/// Whether this person counts as a clown for the lock
/obj/structure/closet/crate/clown/proc/is_clown(mob/living/user)
	return is_clown_job(user?.mind?.assigned_role)

/obj/structure/closet/crate/clown/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, attack_dir, armour_penetration = 0)
	. = ..()
	if(. && !QDELETED(src) && !opened)
		squirt_lube()

/// Hit it, and it squirts lube onto the floor around it
/obj/structure/closet/crate/clown/proc/squirt_lube()
	if(!COOLDOWN_FINISHED(src, lube_cooldown))
		return
	COOLDOWN_START(src, lube_cooldown, 5 SECONDS)
	playsound(src, 'sound/effects/spray.ogg', 50, TRUE)
	visible_message(span_warning("[src] squirts lube everywhere!"))
	for(var/turf/open/lubed in range(1, src))
		lubed.MakeSlippery(TURF_WET_LUBE, min_wet_time = 10 SECONDS, wet_time_to_add = 5 SECONDS)

/obj/structure/closet/crate/clown/atom_break(damage_flag)
	var/was_closed = !opened
	. = ..()
	if(was_closed)
		glitter_burst()

/// Break it open, and it bursts into glitter
/obj/structure/closet/crate/clown/proc/glitter_burst()
	playsound(src, 'sound/items/party_horn.ogg', 50, TRUE)
	visible_message(span_warning("[src] bursts open in a cloud of glitter!"))
	for(var/turf/open/sparkly in range(glitter_range, src))
		if(prob(70))
			sparkly.spawn_glitter(glitter_colors)

/// The clown's toy box. Same toys as the old wooden one, now in a clown crate.
/obj/structure/closet/crate/clown/toybox
	name = "toy box"
	desc = "A loud pink crate with a honking lock. It has the words \"Clown + Mime\" written underneath it in marker, but the lock only answers to clowns."

/obj/structure/closet/crate/clown/toybox/PopulateContents()
	. = ..()
	new /obj/item/megaphone/clown(src)
	new /obj/item/reagent_containers/cup/soda_cans/canned_laughter(src)
	new /obj/item/pneumatic_cannon/pie(src)
	new /obj/item/food/pie/cream(src)
	new /obj/item/storage/crayons(src)

// The wooden toy box on the maps turns into the clown's toy box when the map loads
/obj/structure/closet/crate/wooden/toy/Initialize(mapload)
	. = ..()
	if(type == /obj/structure/closet/crate/wooden/toy && isturf(loc))
		new /obj/structure/closet/crate/clown/toybox(loc)
		return INITIALIZE_HINT_QDEL

// The standard costume crate (clown and mime outfits) arrives in a clown crate
/datum/supply_pack/costumes_toys/costume
	crate_type = /obj/structure/closet/crate/clown
