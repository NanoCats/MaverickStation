// Frontier crates. Aeri's orange crate sprite for the colony gear packs, which come from Skyrat's colony_fabricator module.
// The icon carries its own lock light, manifest and weld states because crate overlays look them up in the crate's own icon file.

/obj/structure/closet/crate/frontier
	name = "frontier crate"
	desc = "A rugged orange crate for frontier supplies."
	icon = 'modular_~maverick/icons/obj/storage/frontier_crate.dmi'
	icon_state = "frontier_crate"
	base_icon_state = "frontier_crate"

/obj/structure/closet/crate/frontier/closet_update_overlays(list/new_overlays)
	. = ..()
	// The sprite has a lock panel, but a plain crate is never locked or secure, so the parent leaves it dark.
	// Light it green while closed, the same as an unlocked secure crate.
	if(!opened && !broken && !locked && !secure)
		. += "securecrateg"

/obj/structure/closet/crate/secure/frontier
	name = "secure frontier crate"
	desc = "A rugged orange crate for frontier supplies, with a lock."
	icon = 'modular_~maverick/icons/obj/storage/frontier_crate.dmi'
	icon_state = "frontier_crate"
	base_icon_state = "frontier_crate"
