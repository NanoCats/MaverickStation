// AMAS units and automatons have no mind and no player, and the observe menu hides mindless mobs
// unless they are bosses, bots and the like. Let ghosts find and follow them like any bot.
// Monsters the game runs by itself, like a wild voidwalker, are listed too.
/datum/orbit_menu/validate_mob_poi(datum/point_of_interest/mob_poi/potential_poi)
	var/mob/potential_mob_poi = potential_poi.target
	if(!potential_mob_poi.mind && !potential_mob_poi.ckey)
		if((potential_mob_poi in SSamas.units) || (potential_mob_poi in SSamas.automatons) || istype(potential_mob_poi.ai_controller, /datum/ai_controller/basic_controller/wild_monster))
			return potential_poi.validate()
	return ..()

/**
 * Every AMAS unit and automaton gets its own AMAS tab in the observe menu, so ghosts can watch the system at work.
 * Hovering one shows its Last Known Data like any crewmember: name, job and health, then its charge and what it is doing. They are taken out of the other tabs so nobody shows twice.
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
		add_amas_job_data(serialized, brain.job)
		serialized["amas_stats"] = brain.orbit_stats()
		amas += list(serialized)
		unit_refs[REF(body)] = TRUE
	for(var/tab in list("alive", "dead", "npcs", "deadchat_controlled"))
		var/list/entries = .[tab]
		for(var/list/entry as anything in entries.Copy())
			if(unit_refs[entry["ref"]])
				entries -= list(entry)
	.["amas"] = amas

/// Gives an AMAS body the job, job icon and department color of the crew job it stands in for, like a crewmember with that ID
/datum/orbit_menu/proc/add_amas_job_data(list/serialized, datum/job/job)
	if(isnull(job))
		return
	serialized["job"] = job.title
	serialized["mind_job"] = job.title
	serialized["mind_job_icon"] = job.tgui_icon || FA_ICON_QUESTION
	var/datum/outfit/outfit = job.get_outfit()
	var/datum/id_trim/trim = outfit?.id_trim
	if(isnull(trim))
		return
	// Cyborgs show the job's ID icon too, not the blank cyborg square
	serialized["icon"] = trim::sechud_icon
	serialized["icon_state"] = trim::sechud_icon_state

/// The lines an AMAS body adds under its health in the observe menu's hover card: its charge, if it runs on a cell, and its task
/datum/amas_brain/proc/orbit_stats()
	var/list/stats = list()
	stats += list(list("Role", occupation()))
	if(iscyborg(body))
		stats += list(list("Charge", "[get_charge_percent()]%"))
	stats += list(list("Task", brief_status()))
	return stats
