/**
 * Standing units: the borgs that are around almost every shift.
 *
 * Cyborgs are the easiest crew to run, so AMAS keeps a baseline of each station model on shift from roundstart, beside
 * any automatons a watchdog sends, rather than only when something runs short. Each one steps back when a player
 * takes the job it stands in for, and comes back if that job empties again. A lost one is rebuilt at the factory.
 * Heads of staff are not in these jobs: a Chief Engineer joining leaves the engineering borgs at work.
 * The clown borg is rare: it only comes on some shifts.
 *
 * The roster is in priority order, since the factory builds one at a time: engineering, then mining, then the rest.
 * Each entry: the cyborg model, the brain that runs it, the jobs whose players it makes way for (one unit per player),
 * the percent chance the shift gets them at all, and how many the baseline has. Atmospheric technicians are
 * automatons, sent by their watchdog, so there is no atmospherics borg here.
 */
/datum/amas_globals/var/list/standing_units = list(
	"engineering" = list(/mob/living/silicon/robot/model/engineering, /datum/amas_brain/engineering, list(/datum/job/station_engineer), 100, 2),
	"mining" = list(/mob/living/silicon/robot/model/miner, /datum/amas_brain/mining, list(/datum/job/shaft_miner), 100, 1),
	"janitor" = list(/mob/living/silicon/robot/model/janitor, /datum/amas_brain/janitor/unit, list(/datum/job/janitor), 100, 1),
	"medical" = list(/mob/living/silicon/robot/model/medical, /datum/amas_brain/medical/unit, list(/datum/job/doctor), 100, 1),
	"security" = list(/mob/living/silicon/robot/model/security, /datum/amas_brain/security/unit, list(/datum/job/security_officer), 100, 1),
	"science" = list(/mob/living/silicon/robot/model/sci, /datum/amas_brain/science, list(/datum/job/scientist), 100, 1),
	"cargo" = list(/mob/living/silicon/robot/model/cargo, /datum/amas_brain/cargo/unit, list(/datum/job/cargo_technician), 100, 1),
	"service" = list(/mob/living/silicon/robot/model/service, /datum/amas_brain/service, list(/datum/job/bartender), 100, 1),
	"peacekeeper" = list(/mob/living/silicon/robot/model/peacekeeper, /datum/amas_brain/patrol_unit, list(), 100, 1),
	"clown" = list(/mob/living/silicon/robot/model/clown, /datum/amas_brain/clown/unit, list(/datum/job/clown), 15, 1),
)

/datum/amas_brain
	/// The standing unit roster entry this cyborg fills, or null for a unit sent for a shortfall
	var/standing_key

/datum/controller/subsystem/amas
	/// Whether this shift gets each rare standing unit at all, rolled once per entry
	var/list/standing_rolls = list()
	/// Set once the first standing units are on shift
	var/standing_units_started = FALSE
	/// A missing standing Security slot must stay vacant before the factory refills it.
	var/security_vacant_at = 0
	var/security_rebuilt_at = 0
	var/security_rebuild_delay = 2 MINUTES

/// The standing units filling a roster entry now
/datum/controller/subsystem/amas/proc/standing_units_for(key)
	. = list()
	for(var/mob/living/silicon/robot/body as anything in units)
		var/datum/amas_brain/brain = units[body]
		if(brain?.standing_key == key && !brain.leaving && body.stat != DEAD)
			. += brain

/// One standing unit filling a roster entry now, or null
/datum/controller/subsystem/amas/proc/standing_unit_for(key)
	var/list/standing = standing_units_for(key)
	return length(standing) ? standing[1] : null

/// How many living players hold any of these jobs, heads of staff never counted
/datum/controller/subsystem/amas/proc/job_player_count(list/job_types)
	. = 0
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD || (player in automatons))
			continue
		if(is_type_in_list(player.mind?.assigned_role, job_types))
			.++

/**
 * A cyborg a watchdog sent for a shortfall that could fill an empty place on the roster instead: same model and brain,
 * on no roster yet. Taking it on means the factory does not build a second one beside it.
 */
/datum/controller/subsystem/amas/proc/adoptable_standing_unit(model_type, brain_type)
	for(var/mob/living/silicon/robot/body as anything in units)
		var/datum/amas_brain/brain = units[body]
		if(brain && !brain.standing_key && !brain.leaving && body.stat != DEAD && body.type == model_type && brain.type == brain_type)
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
		var/baseline = length(entry) >= 5 ? entry[5] : 1
		if(isnull(standing_rolls[key]))
			standing_rolls[key] = prob(chance)
		var/wanted = standing_rolls[key] ? max(0, baseline - (length(jobs) ? job_player_count(jobs) : 0)) : 0
		var/list/standing = standing_units_for(key)
		if(key == "security" && length(standing) >= wanted)
			security_vacant_at = 0
		// More units than the job leaves room for: the ones with no order on them step back
		for(var/datum/amas_brain/extra as anything in standing)
			if(length(standing) <= wanted)
				break
			if(extra.current_task?.ordered || extra.has_head_order())
				continue
			// A revived miner can overlap its replacement. An off-station miner cannot walk to the factory.
			// Release the roster slot, keep working and let the normal trip bring the unit home.
			if(key == "mining" && !is_station_level(extra.body.z))
				extra.standing_key = null
				standing -= extra
				extra.log_activity("Continuing the mining trip as a relief miner.")
				continue
			extra.recall(wanted < baseline ? "a crew member took the job" : "the standing post is already filled")
			standing -= extra
		while(length(standing) < wanted)
			// A unit sent for a shortfall fills the place, rather than the factory building a second one
			var/datum/amas_brain/adopted = adoptable_standing_unit(model_type, brain_type)
			if(adopted)
				adopted.standing_key = key
				standing += adopted
				log_game("AMAS: [adopted.body.real_name] took up standing [key] duty.")
				if(key == "security")
					security_vacant_at = 0
				continue
			if(key == "security" && !first_pass && !security_slot_ready())
				break
			var/datum/job/post_job = length(jobs) ? SSjob.get_job_type(jobs[1]) : null
			if(!can_dispatch_for(post_job ? amas_job_department(post_job) : DEPARTMENT_UNASSIGNED))
				break
			var/obj/machinery/cyborg_factory/factory = pick_factory()
			if(isnull(factory))
				return
			var/turf/post = (first_pass && post_job) ? amas_roundstart_spot(post_job) : null
			if(!post)
				// One at a time from the factory, in roster order, so engineering comes first, then mining
				if(world.time < next_factory_build_at)
					return
				next_factory_build_at = world.time + AMAS_FACTORY_BUILD_GAP
			var/datum/amas_watchdog/watchdog = watchdog_for_brain(brain_type)
			var/mob/living/silicon/robot/unit = factory.build_amas_unit(model_type, brain_type, watchdog, post)
			var/datum/amas_brain/brain = units[unit]
			if(isnull(brain))
				break
			brain.standing_key = key
			if(key == "security" && !first_pass)
				security_vacant_at = 0
				security_rebuilt_at = world.time
			standing += brain
			if(!post)
				minor_announce("Automated unit [unit.real_name] assembled at [get_area_name(factory, TRUE)] for [key] duty.", "Automated Management And Staffing:")
			log_game("AMAS: standing [key] unit [unit.real_name] [post ? "started at [AREACOORD(post)]" : "built at the factory"].")
			if(!post)
				return

/// The clown borg honks at people and walks the halls. Pranks are crimes, and a borg cannot be jailed, so it pulls none.
/datum/amas_brain/clown/unit
	name = "Clown unit"
	answers_to_law = FALSE
	task_types = list(
		/datum/amas_task/recharge,
		/datum/amas_task/patrol,
	)

/// Repeated losses slow only standing replacements. An existing officer can still fill the slot.
/datum/controller/subsystem/amas/proc/security_slot_ready()
	if(!security_vacant_at)
		security_vacant_at = world.time
		if(security_rebuilt_at && world.time < security_rebuilt_at + 10 MINUTES)
			security_rebuild_delay = min(8 MINUTES, security_rebuild_delay * 2)
		else
			security_rebuild_delay = 2 MINUTES
	return world.time >= security_vacant_at + security_rebuild_delay
