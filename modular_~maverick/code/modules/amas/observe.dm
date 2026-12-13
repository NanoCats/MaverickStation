// AMAS units and automatons have no mind and no player, and the observe menu hides mindless mobs
// unless they are bosses, bots and the like. Let ghosts find and follow them like any bot.
/datum/orbit_menu/validate_mob_poi(datum/point_of_interest/mob_poi/potential_poi)
	var/mob/potential_mob_poi = potential_poi.target
	if(!potential_mob_poi.mind && !potential_mob_poi.ckey && ((potential_mob_poi in SSamas.units) || (potential_mob_poi in SSamas.automatons)))
		return potential_poi.validate()
	return ..()

/**
 * Every AMAS unit and automaton gets its own AMAS tab in the observe menu, with its job and what it is doing, so
 * ghosts can watch the system at work. They are taken out of the other tabs so nobody shows twice.
 */
/datum/orbit_menu/ui_static_data(mob/user)
	. = ..()
	var/list/amas = list()
	var/list/unit_refs = list()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		var/mob/living/body = brain.body
		if(QDELETED(body))
			continue
		var/list/serialized = list()
		serialized["ref"] = REF(body)
		serialized["full_name"] = body.name
		serialized["name"] = body.real_name
		var/orbiter_count = length(body.get_all_orbiters())
		if(orbiter_count)
			serialized["orbiters"] = orbiter_count
		serialized += get_living_data(body)
		if(body.stat == DEAD)
			serialized["extra"] = "[brain.name]: destroyed"
		else
			serialized["extra"] = "[brain.name]: [brain.current_task ? brain.current_task.describe() : "idle"]"
		amas += list(serialized)
		unit_refs[REF(body)] = TRUE
	for(var/tab in list("alive", "dead", "npcs", "deadchat_controlled"))
		var/list/entries = .[tab]
		for(var/list/entry as anything in entries.Copy())
			if(unit_refs[entry["ref"]])
				entries -= list(entry)
	.["amas"] = amas
