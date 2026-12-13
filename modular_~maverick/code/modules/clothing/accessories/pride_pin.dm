// The pride pin gets two reskin sets: the base game one, then a downstream one with more flags.
// They fold into one component, and the later one wins but turns single use, so the loadout's pick
// (made against the base game set) misses the component and the pin can only be reskinned once.
// Keep one set, the full downstream one, reusable, and point the loadout at the same set.

/obj/item/clothing/accessory/pride/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/reskinable_item, /datum/atom_skin/pride, infinite = TRUE)

/datum/loadout_item/accessory/pride
	reskin_datum = /datum/atom_skin/pride

// Same name as the base game flag, so a saved "Gay Pride" pick still finds it.
/datum/atom_skin/pride/mlm
	preview_name = "Gay Pride"
