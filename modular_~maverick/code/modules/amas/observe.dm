// AMAS units and automatons have no mind and no player, and the observe menu hides mindless mobs
// unless they are bosses, bots and the like. Let ghosts find and follow them like any bot.
// Monsters the game runs by itself, like a wild voidwalker, are listed too.
/datum/orbit_menu/validate_mob_poi(datum/point_of_interest/mob_poi/potential_poi)
	var/mob/potential_mob_poi = potential_poi.target
	if(!potential_mob_poi.mind && !potential_mob_poi.ckey)
		if((potential_mob_poi in SSamas.units) || (potential_mob_poi in SSamas.automatons) || GLOB.amas_pve_brains[potential_mob_poi] || istype(potential_mob_poi.ai_controller, /datum/ai_controller/basic_controller/wild_monster))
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
		add_amas_job_data(serialized, brain.display_job())
		amas_role_display(serialized, brain)
		serialized["amas_stats"] = brain.orbit_stats()
		amas += list(serialized)
		unit_refs[REF(body)] = TRUE
	var/obj/machinery/amas_ai_core/core = SSamas.ai_core
	if(!QDELETED(core))
		var/status = core.dead ? "Offline" : (core.is_operational ? "Online" : "Unpowered")
		amas += list(list(
			"ref" = REF(core),
			"name" = core.name,
			"full_name" = core.name,
			"job" = "AMAS core",
			"mind_job" = "AMAS core",
			// The core shows the AI's job icon, like a crew AI does
			"icon_state" = "borg",
			"mind_job_icon" = SSjob.get_job_type(/datum/job/ai)?.tgui_icon || FA_ICON_EYE,
			"health" = round(100 * core.get_integrity_percentage()),
			"orbiters" = length(core.get_all_orbiters()),
			"amas_color" = "#008888",
			"amas_stats" = list(list("Status", status), list("Location", get_area_name(core, TRUE))),
		))
		unit_refs[REF(core)] = TRUE
	for(var/tab in list("alive", "dead", "npcs", "deadchat_controlled", "misc"))
		var/list/entries = .[tab]
		for(var/list/entry as anything in entries.Copy())
			if(unit_refs[entry["ref"]])
				entries -= list(entry)
	// Antagonists the game runs by itself have no mind, so they landed with the NPCs. A plain antagonist shows as one.
	// Snapshot 81: the wild voidwalker was missing from the antagonists list.
	var/list/npcs = .["npcs"]
	var/list/antagonists = .["antagonists"]
	for(var/list/entry as anything in npcs?.Copy())
		var/mob/living/monster = locate(entry["ref"])
		if(!istype(monster) || monster.stat == DEAD)
			continue
		var/datum/amas_brain/pve/pve_brain = GLOB.amas_pve_brains[monster]
		var/antag_name
		if(pve_brain)
			antag_name = pve_brain.name
		else if(istype(monster.ai_controller, /datum/ai_controller/basic_controller/wild_monster))
			antag_name = capitalize(initial(monster.name))
		if(isnull(antag_name))
			continue
		npcs -= list(entry)
		entry["antag"] = antag_name
		entry["antag_group"] = AMAS_NPC_ANTAG_GROUP
		antagonists += list(entry)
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

/**
 * The crew job a unit stands in for, for the observe menu: its own job, the post it was raised to cover, the job it
 * was dispatched as, or for a cyborg, the job its model works. Snapshot 81: cyborgs raised for a post had no job, so they
 * showed black in the department view and sorted away from their department.
 */
/datum/amas_brain/proc/display_job()
	if(job)
		return job
	var/job_type
	if(standing_key)
		var/list/entry = GLOB.amas.standing_units[standing_key]
		var/list/jobs = entry?[3]
		if(length(jobs))
			job_type = jobs[1]
	if(isnull(job_type))
		job_type = assignment?.dispatch_job
	if(isnull(job_type) && iscyborg(body))
		job_type = amas_cyborg_model_job(body)
	return job_type ? SSjob.get_job_type(job_type) : null

/// The crew job a cyborg model does the work of
/proc/amas_cyborg_model_job(mob/living/silicon/robot/unit)
	var/static/list/model_jobs = list(
		/obj/item/robot_model/engineering = /datum/job/station_engineer,
		/obj/item/robot_model/medical = /datum/job/doctor,
		/obj/item/robot_model/miner = /datum/job/shaft_miner,
		/obj/item/robot_model/janitor = /datum/job/janitor,
		/obj/item/robot_model/cargo = /datum/job/cargo_technician,
		/obj/item/robot_model/service = /datum/job/bartender,
		/obj/item/robot_model/peacekeeper = /datum/job/security_officer,
		/obj/item/robot_model/security = /datum/job/security_officer,
		/obj/item/robot_model/sci = /datum/job/scientist,
		/obj/item/robot_model/clown = /datum/job/clown,
	)
	for(var/model_type in model_jobs)
		if(istype(unit.model, model_type))
			return model_jobs[model_type]
	return null

/// The lines an AMAS body adds under its health in the observe menu's hover card: its charge, if it runs on a cell, and its task
/datum/amas_brain/proc/orbit_stats()
	var/list/stats = list()
	stats += list(list("Role", occupation()))
	if(iscyborg(body))
		stats += list(list("Charge", "[get_charge_percent()]%"))
	stats += list(list("Task", brief_status()))
	return stats

/// Use the chassis or deployment kit for display only. Never change actual access or job assignment.
/datum/orbit_menu/proc/amas_role_display(list/entry, datum/amas_brain/brain)
	var/datum/id_trim/trim
	var/color
	if(iscyborg(brain.body))
		var/mob/living/silicon/robot/unit = brain.body
		if(istype(unit.model, /obj/item/robot_model/service))
			trim = /datum/id_trim/job/bartender
			color = "#139e38"
		else if(istype(unit.model, /obj/item/robot_model/peacekeeper))
			trim = /datum/id_trim/job/security_officer
			color = "#cd201d"
		else if(istype(unit.model, /obj/item/robot_model/sci))
			trim = /datum/id_trim/job/scientist
			color = "#8749ba"
	else if(istype(brain, /datum/amas_brain/security/enforcer))
		var/datum/amas_brain/security/enforcer/responder = brain
		switch(responder.role)
			if(AMAS_WAVE_MARSHAL, AMAS_WAVE_SWAT)
				trim = /datum/id_trim/terragov
				color = "#ffda53"
			if(AMAS_WAVE_ERT_LEAD, AMAS_WAVE_ERT_OFFICER)
				trim = /datum/id_trim/centcom/ert/security
				color = "#216e89"
			if(AMAS_WAVE_COMMANDO)
				trim = /datum/id_trim/centcom/deathsquad
				color = "#8b2335"
			else
				trim = /datum/id_trim/centcom/deathsquad/maxtac
				color = "#2f62d8"
	if(!trim)
		return
	entry["amas_color"] = color
	entry["icon"] = trim::sechud_icon
	entry["icon_state"] = trim::sechud_icon_state
	entry["mind_icon"] = trim::sechud_icon
	entry["mind_icon_state"] = trim::sechud_icon_state

/// A clientless chassis has no player to lay out its palette. Its scroll controls
/// cannot be used by a spectator and should never float over the station.
/datum/hud/robot/show_hud(version = 0, mob/viewmob)
	. = ..()
	if(. && isobserver(viewmob) && !mymob.client && (mymob in SSamas.units))
		viewmob.client.screen -= screen_objects[HUD_MOB_PALETTE_UP]
		viewmob.client.screen -= screen_objects[HUD_MOB_PALETTE_DOWN]
