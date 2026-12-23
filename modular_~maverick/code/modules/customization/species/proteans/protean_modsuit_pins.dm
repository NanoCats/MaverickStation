// Taking in a suit moves its modules over one by one, and moving a module drops its pins.
// A protean given a suit by an outfit never wore it either, so the suit's default pins never happened.
// Pin the same modules on the protean suit once they have moved over.

/datum/species/protean/assimilate_modsuit(mob/living/user, obj/item/mod/control/to_assimilate, forced = FALSE)
	var/list/types_to_pin = list()
	if(user && to_assimilate && !species_modsuit?.stored_modsuit)
		var/user_ref = REF(user)
		for(var/obj/item/mod/module/module in to_assimilate.modules)
			if(module.pinned_to[user_ref])
				types_to_pin |= module.type
		if(istype(to_assimilate, /obj/item/mod/control/pre_equipped))
			var/obj/item/mod/control/pre_equipped/preset = to_assimilate
			for(var/module_type in preset.default_pins)
				types_to_pin |= module_type
	. = ..()
	if(!length(types_to_pin) || species_modsuit?.stored_modsuit != to_assimilate)
		return
	var/user_ref = REF(user)
	for(var/obj/item/mod/module/module in species_modsuit.modules)
		if(!(module.type in types_to_pin) || module.pinned_to[user_ref])
			continue
		module.pin(user)
