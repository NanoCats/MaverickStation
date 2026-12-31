// The Frontier Field Kit: an orange toolbox sized for the Skyrat colony tools.
// Cargo sells it full under Akh Frontier imports, and the RCF prints it empty.
// The first ID swiped on it claims it. After that only that ID locks and unlocks it.

/obj/item/storage/toolbox/frontier
	name = "frontier field kit"
	desc = "A rugged orange toolbox with foam cut for a full set of colony tools."
	icon = 'modular_~maverick/icons/obj/storage/frontier_toolbox.dmi'
	icon_state = "frontier_toolbox"
	base_icon_state = "frontier_toolbox"
	inhand_icon_state = "frontier_toolbox"
	lefthand_file = 'modular_~maverick/icons/mob/inhands/frontier_toolbox_lefthand.dmi'
	righthand_file = 'modular_~maverick/icons/mob/inhands/frontier_toolbox_righthand.dmi'
	has_latches = FALSE
	material_flags = MATERIAL_EFFECTS | MATERIAL_AFFECT_STATISTICS
	storage_type = /datum/storage/toolbox/frontier
	/// Registered name on the ID that claimed this kit, null until someone swipes one
	var/owner_name
	/// An emag fried the lock, so it stays open for good
	var/lock_broken = FALSE

/obj/item/storage/toolbox/frontier/update_icon_state()
	. = ..()
	var/datum/storage/toolbox/frontier/kit_storage = atom_storage
	icon_state = "[base_icon_state][istype(kit_storage) && LAZYLEN(kit_storage.viewers) ? "_open" : ""]"

/obj/item/storage/toolbox/frontier/update_overlays()
	. = ..()
	if(lock_broken)
		. += "[base_icon_state]_broken"
	else if(owner_name)
		. += "[base_icon_state]_[atom_storage?.locked ? "locked" : "unlocked"]"

/obj/item/storage/toolbox/frontier/examine(mob/user)
	. = ..()
	if(lock_broken)
		. += span_warning("The little digital display on the lid flickers random characters. The lock is fried.")
	else if(owner_name)
		. += span_notice("The little digital display on the lid reads \"PROPERTY OF [uppertext(owner_name)]\". It is [atom_storage.locked ? "locked" : "unlocked"].")
	else
		. += span_notice("The little digital display on the lid reads \"UNCLAIMED\". Swipe an ID to claim it and lock it to that ID.")

/obj/item/storage/toolbox/frontier/tool_act(mob/living/user, obj/item/tool, list/modifiers)
	var/obj/item/card/id/card = tool.GetID()
	if(isnull(card))
		return ..()
	if(lock_broken)
		balloon_alert(user, "lock is broken!")
		return ITEM_INTERACT_BLOCKING
	if(!card.registered_name)
		balloon_alert(user, "no name on that ID!")
		return ITEM_INTERACT_BLOCKING
	if(isnull(owner_name))
		owner_name = card.registered_name
		atom_storage.set_locked(STORAGE_FULLY_LOCKED)
		balloon_alert(user, "claimed and locked")
		playsound(src, 'sound/machines/beep/beep.ogg', 30, TRUE)
		update_appearance(UPDATE_OVERLAYS)
		return ITEM_INTERACT_SUCCESS
	if(card.registered_name != owner_name)
		balloon_alert(user, "not your kit!")
		return ITEM_INTERACT_BLOCKING
	atom_storage.set_locked(atom_storage.locked ? STORAGE_NOT_LOCKED : STORAGE_FULLY_LOCKED)
	balloon_alert(user, atom_storage.locked ? "locked" : "unlocked")
	playsound(src, 'sound/machines/beep/beep.ogg', 30, TRUE)
	update_appearance(UPDATE_OVERLAYS)
	return ITEM_INTERACT_SUCCESS

// The quick tool radial reaches straight into the contents, so it has to respect the lock
/obj/item/storage/toolbox/frontier/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(atom_storage?.locked)
		return NONE
	return ..()

/obj/item/storage/toolbox/frontier/emag_act(mob/user, obj/item/card/emag/emag_card)
	if(lock_broken)
		return FALSE
	lock_broken = TRUE
	atom_storage.set_locked(STORAGE_NOT_LOCKED)
	balloon_alert(user, "lock fried")
	update_appearance(UPDATE_OVERLAYS)
	return TRUE

/obj/item/storage/toolbox/frontier/full

/obj/item/storage/toolbox/frontier/full/PopulateContents()
	new /obj/item/screwdriver/omni_drill(src)
	new /obj/item/crowbar/large/colony_prybar(src)
	new /obj/item/weldingtool/electric/arc_welder(src)
	new /obj/item/pickaxe/drill/compact(src)
	new /obj/item/multitool/colony(src)
	new /obj/item/stack/cable_coil(src)

/// Room for the five colony tools and a cable coil, with one slot to spare.
/datum/storage/toolbox/frontier
	max_slots = 7
	max_total_storage = 18
	/// Mobs looking inside, so the lid shows open while someone is
	var/list/mob/viewers

/datum/storage/toolbox/frontier/show_contents(mob/to_show)
	. = ..()
	if(!.)
		return
	LAZYOR(viewers, to_show)
	parent.update_appearance(UPDATE_ICON_STATE)

/datum/storage/toolbox/frontier/hide_contents(mob/to_hide)
	. = ..()
	LAZYREMOVE(viewers, to_hide)
	parent?.update_appearance(UPDATE_ICON_STATE)

/datum/storage/toolbox/frontier/Destroy()
	viewers = null
	return ..()

/datum/design/frontier_field_kit
	name = "Frontier Field Kit"
	desc = "An empty orange toolbox that holds a full set of colony tools."
	build_type = COLONY_FABRICATOR
	build_path = /obj/item/storage/toolbox/frontier
	materials = list(/datum/material/iron = SHEET_MATERIAL_AMOUNT * 0.5)
	category = list(
		RND_CATEGORY_INITIAL,
		RND_CATEGORY_TOOLS + RND_SUBCATEGORY_TOOLS_ENGINEERING,
	)

/datum/techweb_node/colony_fabricator_special_tools/New()
	unlocked_designs += list(/datum/design/frontier_field_kit)
	return ..()
