// Tech shell boxes: the boxes for the shells you craft from a technological shell (pulse, FRAG-12, ion, meteor).
// A shell box is the ammo workbench's key for its round, so these boxes must not come cheap.
// You refit any empty shotgun shell box with a screwdriver, the same way the improvised shell box is made,
// and calibrate the new chip with a full box worth of live shells of that type. The shells go into the new box,
// so you end with one full box of them, with the right chip.
// Spent casings never count: the refit is refused while one of that type is in reach.
// The spent buckshot box from cargo is the cheap box to start from.
// Dangerous rounds still need a hacked bench or the ammo disk before they print.

/// A full shotgun shell box: the live shells a refit needs, which come back packed in the new box
#define TECH_SHELL_BOX_SAMPLES 7

/datum/crafting_recipe/tech_shell_box
	abstract_type = /datum/crafting_recipe/tech_shell_box
	tool_behaviors = list(TOOL_SCREWDRIVER, TOOL_MULTITOOL)
	blacklist = list(/obj/item/ammo_box/advanced/s12gauge/junk)
	steps = list(
		"Start with an empty shotgun shell box",
		"Bring a full box worth of live shells, they get packed into the new box",
		"Keep spent shells of that kind out of reach",
	)
	time = 5 SECONDS
	category = CAT_WEAPON_AMMO
	// the box you started with decides the materials, so there's no fixed value to match
	crafting_flags = CRAFT_CHECK_DENSITY | CRAFT_COLLECT_REQUIREMENTS | CRAFT_SKIP_MATERIALS_PARITY

// refuse while any box in reach still has shells, so nobody loses a box of buckshot to this,
// and while any sample casing in reach is spent, since crafting can't choose which casings it uses up
/datum/crafting_recipe/tech_shell_box/check_requirements(mob/user, list/collected_requirements)
	for(var/obj/item/ammo_box/box as anything in collected_requirements[/obj/item/ammo_box/advanced/s12gauge])
		if(length(box.stored_ammo))
			return FALSE
	for(var/requirement_path in reqs)
		if(!ispath(requirement_path, /obj/item/ammo_casing))
			continue
		for(var/obj/item/ammo_casing/casing as anything in collected_requirements[requirement_path])
			if(!casing.loaded_projectile)
				return FALSE
	return TRUE

/datum/crafting_recipe/tech_shell_box/pulse
	name = "Pulse Slug Box"
	desc = "Rechip an empty shotgun shell box and pack it with a full load of pulse slugs."
	result = /obj/item/ammo_box/advanced/s12gauge/pulse
	reqs = list(
		/obj/item/ammo_box/advanced/s12gauge = 1,
		/obj/item/ammo_casing/shotgun/pulseslug = TECH_SHELL_BOX_SAMPLES,
	)

/datum/crafting_recipe/tech_shell_box/frag12
	name = "FRAG-12 Slug Box"
	desc = "Rechip an empty shotgun shell box and pack it with a full load of FRAG-12 slugs."
	result = /obj/item/ammo_box/advanced/s12gauge/frag12
	reqs = list(
		/obj/item/ammo_box/advanced/s12gauge = 1,
		/obj/item/ammo_casing/shotgun/frag12 = TECH_SHELL_BOX_SAMPLES,
	)

/datum/crafting_recipe/tech_shell_box/ion
	name = "Ion Shell Box"
	desc = "Rechip an empty shotgun shell box and pack it with a full load of ion scatter shells."
	result = /obj/item/ammo_box/advanced/s12gauge/ion
	reqs = list(
		/obj/item/ammo_box/advanced/s12gauge = 1,
		/obj/item/ammo_casing/shotgun/ion = TECH_SHELL_BOX_SAMPLES,
	)

/datum/crafting_recipe/tech_shell_box/meteor
	name = "Meteor Slug Box"
	desc = "Rechip an empty shotgun shell box and pack it with a full load of meteor slugs."
	result = /obj/item/ammo_box/advanced/s12gauge/meteor
	reqs = list(
		/obj/item/ammo_box/advanced/s12gauge = 1,
		/obj/item/ammo_casing/shotgun/meteorslug = TECH_SHELL_BOX_SAMPLES,
	)

#undef TECH_SHELL_BOX_SAMPLES
