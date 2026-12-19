/**
 * Standing units: the borgs that are around almost every shift.
 *
 * Cyborgs are the easiest crew to run, so AMAS keeps one of each station model on shift from roundstart, beside any
 * automatons a watchdog sends, rather than only when something runs short. Each one steps back when a player takes
 * the job it stands in for, and comes back if that job empties again. A lost one is rebuilt at the factory.
 * The clown borg is rare: it only comes on some shifts.
 *
 * Each entry: the cyborg model, the brain that runs it, the jobs whose players it makes way for, and the percent
 * chance the shift gets one at all.
 */
/datum/amas_globals/var/list/standing_units = list(
	"engineering" = list(/mob/living/silicon/robot/model/engineering, /datum/amas_brain/engineering, list(/datum/job/station_engineer, /datum/job/chief_engineer), 100),
	"atmospherics" = list(/mob/living/silicon/robot/model/engineering, /datum/amas_brain/atmospherics, list(/datum/job/atmospheric_technician), 100),
	"janitor" = list(/mob/living/silicon/robot/model/janitor, /datum/amas_brain/janitor/unit, list(/datum/job/janitor), 100),
	"medical" = list(/mob/living/silicon/robot/model/medical, /datum/amas_brain/medical/unit, list(/datum/job/doctor, /datum/job/chief_medical_officer), 100),
	"mining" = list(/mob/living/silicon/robot/model/miner, /datum/amas_brain/mining, list(/datum/job/shaft_miner), 100),
	"security" = list(/mob/living/silicon/robot/model/security, /datum/amas_brain/security/unit, list(/datum/job/security_officer, /datum/job/head_of_security), 100),
	"science" = list(/mob/living/silicon/robot/model/sci, /datum/amas_brain/science, list(/datum/job/scientist, /datum/job/research_director), 100),
	"cargo" = list(/mob/living/silicon/robot/model/cargo, /datum/amas_brain/cargo/unit, list(/datum/job/cargo_technician, /datum/job/quartermaster), 100),
	"service" = list(/mob/living/silicon/robot/model/service, /datum/amas_brain/service, list(/datum/job/bartender), 100),
	"peacekeeper" = list(/mob/living/silicon/robot/model/peacekeeper, /datum/amas_brain/patrol_unit, list(), 100),
	"clown" = list(/mob/living/silicon/robot/model/clown, /datum/amas_brain/clown/unit, list(/datum/job/clown), 15),
)

/datum/amas_brain
	/// The standing unit roster entry this cyborg fills, or null for a unit sent for a shortfall
	var/standing_key

/datum/controller/subsystem/amas
	/// Whether this shift gets each rare standing unit at all, rolled once per entry
	var/list/standing_rolls = list()
	/// Set once the first standing units are on shift
	var/standing_units_started = FALSE

/// The standing unit filling a roster entry now, or null
/datum/controller/subsystem/amas/proc/standing_unit_for(key)
	for(var/mob/living/silicon/robot/body as anything in units)
		var/datum/amas_brain/brain = units[body]
		if(brain?.standing_key == key && !brain.leaving && body.stat != DEAD)
			return brain
	return null

/// The watchdog whose work a brain type does, so a standing unit counts toward that work
/datum/controller/subsystem/amas/proc/watchdog_for_brain(brain_type)
	for(var/watchdog_type in watchdogs)
		var/datum/amas_watchdog/watchdog = watchdogs[watchdog_type]
		if(watchdog.dispatch_brain == brain_type)
			return watchdog
	return null

/// Whether a watchdog already has a standing cyborg on its work, so what it sends next is an automaton
/datum/amas_watchdog/proc/has_standing_unit()
	for(var/datum/amas_brain/brain as anything in SSamas.all_brains())
		if(brain.assignment == src && brain.standing_key && !brain.leaving && brain.body.stat != DEAD)
			return TRUE
	return FALSE

/**
 * Keeps the standing units on shift. The first pass puts every one at its department's post at once. After that a
 * lost one is rebuilt at the factory, one at a time. A unit whose job a player holds steps back to the factory.
 */
/datum/controller/subsystem/amas/proc/keep_standing_units()
	if(!roundstart_staffing_done)
		return
	var/first_pass = !standing_units_started
	standing_units_started = TRUE
	for(var/key in GLOB.amas.standing_units)
		var/list/entry = GLOB.amas.standing_units[key]
		var/model_type = entry[1]
		var/brain_type = entry[2]
		var/list/jobs = entry[3]
		var/chance = entry[4]
		var/datum/amas_brain/standing = standing_unit_for(key)
		if(length(jobs) && job_has_players(jobs))
			if(standing && !standing.current_task?.ordered)
				standing.recall("a crew member took the job")
			continue
		if(standing)
			continue
		if(isnull(standing_rolls[key]))
			standing_rolls[key] = prob(chance)
		if(!standing_rolls[key])
			continue
		var/datum/job/post_job = length(jobs) ? SSjob.get_job_type(jobs[1]) : null
		if(!can_dispatch_for(post_job ? amas_job_department(post_job) : DEPARTMENT_UNASSIGNED))
			continue
		var/obj/machinery/cyborg_factory/factory = pick_factory()
		if(isnull(factory))
			return
		var/turf/post = (first_pass && post_job) ? amas_roundstart_spot(post_job) : null
		if(!post)
			if(world.time < next_factory_build_at)
				continue
			next_factory_build_at = world.time + AMAS_FACTORY_BUILD_GAP
		var/datum/amas_watchdog/watchdog = watchdog_for_brain(brain_type)
		var/mob/living/silicon/robot/unit = factory.build_amas_unit(model_type, brain_type, watchdog, post)
		var/datum/amas_brain/brain = units[unit]
		if(brain)
			brain.standing_key = key
		if(!post)
			minor_announce("Automated unit [unit.real_name] assembled at [get_area_name(factory, TRUE)] for [key] duty.", "Automated Management And Staffing:")
		log_game("AMAS: standing [key] unit [unit.real_name] [post ? "started at [AREACOORD(post)]" : "built at the factory"].")

/// The clown borg honks at people and walks the halls. Pranks are crimes, and a borg cannot be jailed, so it pulls none.
/datum/amas_brain/clown/unit
	name = "Clown unit"
	answers_to_law = FALSE
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/patrol,
	)
