// Omniborg: an admin-spawned test cyborg. Its model menu offers every cyborg model, restricted ones included,
// and it installs every upgrade that fits the model it picks. Nothing spawns it in a round.
// To pick again, set its model to Default in the Borg Panel.

/mob/living/silicon/robot/omniborg
	name = "Omniborg"
	scrambledcodes = TRUE // keeps it off the robotics console and the station's borg lists

/mob/living/silicon/robot/omniborg/pick_model()
	if(model.type != /obj/item/robot_model)
		return
	if(lockcharge)
		to_chat(src, span_userdanger("ERROR: Lockdown is engaged. Please disengage lockdown to pick module."))
		return
	var/list/choices = list()
	for(var/model_type in subtypesof(/obj/item/robot_model))
		var/obj/item/robot_model/model_path = model_type
		var/label = "[initial(model_path.name)]"
		if(choices[label])
			label = "[label] ([model_type])"
		choices[label] = model_type
	var/picked = tgui_input_list(src, "Pick any cyborg model.", "Omniborg", sort_list(choices))
	if(!picked || QDELETED(src) || model.type != /obj/item/robot_model)
		return
	// Upgrades left over from the last model (a Borg Panel reset to Default keeps them) would block fresh installs
	for(var/obj/item/borg/upgrade/old_upgrade in upgrades)
		qdel(old_upgrade)
	var/obj/item/robot_model/new_model = model.transform_to(choices[picked])
	if(!istype(new_model))
		return
	omniborg_install_upgrades()

/// Upgrades the omniborg never installs: model changes, size changes, one-shot firmware, AI links, contraband unlocks,
/// and mining gun mods and swaps, which conflict with each other
GLOBAL_LIST_INIT(omniborg_skipped_upgrades, typecacheof(list(
	/obj/item/borg/upgrade/ai,
	/obj/item/borg/upgrade/borg_shapeshifter,
	/obj/item/borg/upgrade/expand,
	/obj/item/borg/upgrade/hypospray,
	/obj/item/borg/upgrade/kinetic_accelerator,
	/obj/item/borg/upgrade/modkit,
	/obj/item/borg/upgrade/rename,
	/obj/item/borg/upgrade/shrink,
	/obj/item/borg/upgrade/syndicate,
	/obj/item/borg/upgrade/syndicate_access,
	/obj/item/borg/upgrade/transform,
)))

/// Upgrades that fit any model and that the omniborg installs as well as the model ones (leadership's call, Dec 27 2026)
GLOBAL_LIST_INIT(omniborg_extra_upgrades, typecacheof(list(
	/obj/item/borg/upgrade/affectionmodule,
	/obj/item/borg/upgrade/dominatrixmodule,
	/obj/item/borg/upgrade/obediencemodule,
)))

/// Installs every model upgrade that fits this cyborg's model
/mob/living/silicon/robot/omniborg/proc/omniborg_install_upgrades()
	var/installed = 0
	for(var/upgrade_type in subtypesof(/obj/item/borg/upgrade))
		if(is_type_in_typecache(upgrade_type, GLOB.omniborg_skipped_upgrades))
			continue
		var/obj/item/borg/upgrade/upgrade_path = upgrade_type
		if(initial(upgrade_path.one_use))
			continue
		if(!initial(upgrade_path.require_model) && !is_type_in_typecache(upgrade_type, GLOB.omniborg_extra_upgrades))
			continue
		var/obj/item/borg/upgrade/new_upgrade = new upgrade_type(src)
		if(new_upgrade.model_type && !is_type_in_list(model, new_upgrade.model_type))
			qdel(new_upgrade)
			continue
		if(!new_upgrade.action(src, src))
			qdel(new_upgrade)
			continue
		add_to_upgrades(new_upgrade)
		installed++
	to_chat(src, span_notice("Omniborg: installed [installed] upgrade\s for [model]."))

// A model reset deletes the installed upgrades instead of dropping a pile of them on the floor
/mob/living/silicon/robot/omniborg/ResetModel()
	for(var/obj/item/borg/upgrade/installed_upgrade in upgrades)
		qdel(installed_upgrade)
	return ..()
