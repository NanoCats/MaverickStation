/// The observe menu's group for antagonists the game runs itself. Aeri's call: "NPC", not "AI".
#define AMAS_NPC_ANTAG_GROUP "NPC antagonists"

/**
 * Every antagonist the game runs itself goes in the observe menu's "NPC antagonists" group, mind or not.
 * The AMAS observe code moves mindless ones there from the NPCs. One with a mind, like the AI space wizard, could still
 * go missing (Snapshot 111: the wizard was not in the menu), so each is looked up by its body here and listed once.
 */
/datum/orbit_menu/ui_static_data(mob/user)
	. = ..()
	var/list/antagonists = .["antagonists"]
	if(isnull(antagonists))
		antagonists = list()
		.["antagonists"] = antagonists
	var/list/antag_entries = list()
	for(var/list/entry as anything in antagonists)
		antag_entries[entry["ref"]] = entry
		// The AMAS observe code files a wild monster, like the voidwalker, under the old name
		if(entry["antag_group"] == "AI antagonists")
			entry["antag_group"] = AMAS_NPC_ANTAG_GROUP
	for(var/mob/living/pve_body as anything in GLOB.amas_pve_brains)
		var/datum/amas_brain/pve/pve_brain = GLOB.amas_pve_brains[pve_body]
		if(QDELETED(pve_body) || QDELETED(pve_brain) || pve_body.stat == DEAD || isnull(pve_body.loc))
			continue
		var/body_ref = REF(pve_body)
		var/list/entry = antag_entries[body_ref]
		if(isnull(entry))
			for(var/tab in list("alive", "npcs", "misc", "amas"))
				var/list/entries = .[tab]
				for(var/list/other as anything in entries?.Copy())
					if(other["ref"] == body_ref)
						entries -= list(other)
			entry = list("ref" = body_ref, "full_name" = pve_body.name, "name" = pve_body.real_name)
			var/orbiter_count = length(pve_body.get_all_orbiters())
			if(orbiter_count)
				entry["orbiters"] = orbiter_count
			entry += get_living_data(pve_body)
			antagonists += list(entry)
			antag_entries[body_ref] = entry
		entry["antag"] = pve_brain.name
		entry["antag_group"] = AMAS_NPC_ANTAG_GROUP

#undef AMAS_NPC_ANTAG_GROUP
