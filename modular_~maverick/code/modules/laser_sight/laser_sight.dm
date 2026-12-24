/*
 * Laser sight items, and where to get them.
 *
 * Click any item with a laser sight to attach it; the item gets /datum/component/laser_sight.
 * Multitool: beam colour (hex, colour wheel, or the secret rainbow code). Screwdriver on the item: detach.
 *
 * Sources: loadout (Toys), a cargo goody and a security six-pack, the security protolathe (Security Equipment node),
 * and a black market version in the uplink.
 */

/obj/item/laser_sight
	name = "laser sight"
	desc = "A Cybersun Industries tactical laser sight module. A smart-adhesive mount lets it stick to any armament, \
		or frankly any other item you feel deserves one, picatinny rail or not. Shows everyone exactly where you are pointing."
	icon = 'modular_~maverick/icons/obj/weapons/laser_sight.dmi'
	icon_state = "laser_sight"
	w_class = WEIGHT_CLASS_TINY
	slot_flags = ITEM_SLOT_POCKETS
	custom_materials = list(/datum/material/iron = SMALL_MATERIAL_AMOUNT * 10, /datum/material/glass = SMALL_MATERIAL_AMOUNT * 5)

	/// Beam colour, carried through detach and reattach
	var/saved_color = LASER_SIGHT_DEFAULT_COLOR
	/// Rainbow mode, carried through detach and reattach
	var/saved_rainbow = FALSE
	/// Rainbow hue on the loose item, 0 to 359
	var/saved_rainbow_hue = 0
	/// Black market sights are steadier
	var/saved_is_syndicate = FALSE

/obj/item/laser_sight/Initialize(mapload)
	. = ..()
	update_appearance()

/obj/item/laser_sight/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/obj/item/laser_sight/update_overlays()
	. = ..()
	var/mutable_appearance/beam = mutable_appearance(icon, "laser_sight_beam")
	beam.color = saved_rainbow ? laser_sight_hue_to_rgb(saved_rainbow_hue) : saved_color
	. += beam

/obj/item/laser_sight/examine(mob/user)
	. = ..()
	if(saved_rainbow)
		. += span_notice("Its beam cycles through every colour.")
	else
		. += span_notice("Its beam colour is <font color='[saved_color]'>[saved_color]</font>.")
	. += span_notice("Use it on an item to attach it. Use a <b>multitool</b> on it to change the beam colour.")

/// Cycles the colour on a loose sight in rainbow mode
/obj/item/laser_sight/process(seconds_per_tick)
	if(!saved_rainbow)
		return PROCESS_KILL
	saved_rainbow_hue = (saved_rainbow_hue + 10) % 360
	update_appearance()

/obj/item/laser_sight/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(!isitem(interacting_with) || interacting_with == src)
		return NONE
	var/obj/item/target_item = interacting_with
	if(istype(target_item, /obj/item/storage) || istype(target_item, /obj/item/mod/module) || istype(target_item, /obj/item/laser_sight))
		balloon_alert(user, "doesn't fit!")
		return ITEM_INTERACT_BLOCKING
	if(target_item.GetComponent(/datum/component/laser_sight))
		balloon_alert(user, "already has one!")
		return ITEM_INTERACT_BLOCKING
	var/datum/component/laser_sight/sight = target_item.AddComponent(/datum/component/laser_sight, saved_color, saved_is_syndicate, saved_rainbow)
	if(sight)
		sight.rainbow_hue = saved_rainbow_hue
	playsound(user, 'sound/machines/click.ogg', 50, TRUE)
	balloon_alert(user, "attached")
	qdel(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/laser_sight/multitool_act(mob/living/user, obj/item/tool)
	INVOKE_ASYNC(src, PROC_REF(pick_color), user)
	return ITEM_INTERACT_SUCCESS

/obj/item/laser_sight/proc/pick_color(mob/user)
	var/new_color = laser_sight_pick_color(user, saved_color, saved_is_syndicate)
	if(isnull(new_color) || QDELETED(src))
		return
	if(new_color == LASER_SIGHT_RAINBOW_MAGIC)
		saved_rainbow = !saved_rainbow
		if(saved_rainbow)
			START_PROCESSING(SSfastprocess, src)
			to_chat(user, span_warning("RNBW_ENGAGE"))
		update_appearance()
		return
	saved_rainbow = FALSE
	saved_color = new_color
	update_appearance()
	balloon_alert(user, "colour set")

/obj/item/laser_sight/syndicate
	name = "advanced tactical laser sight"
	desc = "A black-market Cybersun Industries laser sight, precision-calibrated for a steadier aim than the civilian model."
	saved_color = "#8B0000"
	saved_is_syndicate = TRUE

// Loadout

/datum/loadout_item/toys/laser_sight
	name = "Laser Sight"
	group = "Tactical Toys"
	item_path = /obj/item/laser_sight

// Cargo

/datum/supply_pack/goody/laser_sight_single
	name = "Laser Sight"
	desc = "A Cybersun Industries tactical laser sight module. Sticks to anything."
	cost = PAYCHECK_CREW
	contains = list(/obj/item/laser_sight)

/datum/supply_pack/security/laser_sight_team
	name = "Laser Sight Team Pack"
	desc = "Six Cybersun Industries tactical laser sight modules, enough for a full response team."
	cost = PAYCHECK_CREW * 5
	crate_name = "laser sight crate"
	contains = list(/obj/item/laser_sight = 6)

// Research

/datum/design/laser_sight
	name = "Laser Sight"
	desc = "A Cybersun Industries laser sight module. Shows where a gun is pointed and steadies the aim a little."
	build_type = PROTOLATHE | AWAY_LATHE
	materials = list(
		/datum/material/iron = SMALL_MATERIAL_AMOUNT * 10,
		/datum/material/glass = SMALL_MATERIAL_AMOUNT * 5,
	)
	build_path = /obj/item/laser_sight
	category = list(
		RND_CATEGORY_EQUIPMENT + RND_SUBCATEGORY_EQUIPMENT_SECURITY
	)
	departmental_flags = DEPARTMENT_BITFLAG_SECURITY

/datum/techweb_node/sec_equip/New()
	unlocked_designs += list(
		/datum/design/laser_sight,
	)
	. = ..()

// Uplink

/datum/uplink_item/device_tools/laser_sight_syndie
	name = "Advanced Tactical Laser Sight"
	desc = "A black-market Cybersun laser sight, calibrated for a much steadier aim than the civilian model. Sticks to anything."
	item = /obj/item/laser_sight/syndicate
	cost = 1
	surplus = 60
	uplink_item_flags = SYNDIE_ILLEGAL_TECH | SYNDIE_TRIPS_CONTRABAND
