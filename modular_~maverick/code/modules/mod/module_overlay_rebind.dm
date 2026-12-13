// on_install() hooks a module's worn overlay (like the nuke ops visor) to the suit parts that exist right then.
// set_up_parts() throws those parts away and makes new ones, so a theme change (protean assimilation, platings)
// left modules drawing on parts nobody wears. Hook them to the new parts after every rebuild.

/datum/mod_theme/set_up_parts(obj/item/mod/control/mod, skin)
	. = ..()
	for(var/obj/item/mod/module/module in mod.modules)
		module.rebind_worn_overlay()

/// Points this module's worn overlay at the suit's current parts, the same way on_install() does
/obj/item/mod/module/proc/rebind_worn_overlay()
	if(isnull(mod))
		return
	if(mask_worn_overlay)
		for(var/obj/item/part as anything in mod.get_parts(all = TRUE))
			RegisterSignal(part, COMSIG_ITEM_GET_SEPARATE_WORN_OVERLAYS, PROC_REF(add_module_overlay), override = TRUE)
		return
	// Overlays drawn on the control unit itself stay hooked, since the control unit is never replaced
	if(!length(required_slots))
		return
	var/obj/item/part = mod.get_part_from_slot(required_slots[1])
	if(part)
		RegisterSignal(part, COMSIG_ITEM_GET_SEPARATE_WORN_OVERLAYS, PROC_REF(add_module_overlay), override = TRUE)
