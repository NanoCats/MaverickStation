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
	// Light it like a secure crate: red while a department delivery lock keeps it shut, green once it can open.
	if(opened || broken || locked || secure)
		return
	. += frontier_crate_delivery_locked(src) ? "securecrater" : "securecrateg"

/// The delivery lock opens once the crate reaches its goal area, so the light has to follow the crate around
/obj/structure/closet/crate/frontier/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(get_area(old_loc) != get_area(src))
		update_appearance(UPDATE_OVERLAYS)

/// TRUE while a department order's delivery lock would refuse to open this crate where it stands
/proc/frontier_crate_delivery_locked(obj/structure/closet/crate)
	var/goal = mule_custom_get_crate_goal(crate)
	if(!goal)
		return FALSE
	var/area/here = get_area(crate)
	return here?.type != goal

/obj/structure/closet/crate/secure/frontier
	name = "secure frontier crate"
	desc = "A rugged orange crate for frontier supplies, with a lock."
	icon = 'modular_~maverick/icons/obj/storage/frontier_crate.dmi'
	icon_state = "frontier_crate"
	base_icon_state = "frontier_crate"
