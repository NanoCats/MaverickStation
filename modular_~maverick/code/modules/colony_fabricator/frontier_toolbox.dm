// The Frontier Field Kit: an orange toolbox sized for the Skyrat colony tools.
// Cargo sells it full under Akh Frontier imports, and the RCF prints it empty.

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

/obj/item/storage/toolbox/frontier/update_icon_state()
	. = ..()
	var/datum/storage/toolbox/frontier/kit_storage = atom_storage
	icon_state = "[base_icon_state][istype(kit_storage) && LAZYLEN(kit_storage.viewers) ? "_open" : ""]"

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

/datum/supply_pack/company_import/akh_frontier/basic/field_kit
	item_type = /obj/item/storage/toolbox/frontier/full
	name = "Frontier Field Kit"
	desc = "A field kit with every Akh Frontier colony tool and a cable coil, for a little less than buying the tools one by one."
	cost = PAYCHECK_CREW * 18 // The five tools cost 18 crew paychecks and a command one separately
