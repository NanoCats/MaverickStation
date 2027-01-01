ADMIN_VERB(amas_status, R_DEBUG, "AMAS Status", "Show what each AMAS watchdog measures and every automaton in the round.", ADMIN_CATEGORY_DEBUG)
	if(!SSamas.initialized || !SSamas.can_fire)
		to_chat(user, span_warning("AMAS is not running."))
		return

	var/list/lines = list("<b>AMAS watchdogs</b>")
	for(var/watchdog_type in SSamas.watchdogs)
		var/datum/amas_watchdog/watchdog = SSamas.watchdogs[watchdog_type]
		lines += watchdog.get_status_line()

	lines += "<b>Units: [length(SSamas.units)]</b>"
	for(var/mob/living/silicon/robot/unit as anything in SSamas.units)
		var/datum/amas_brain/brain = SSamas.units[unit]
		lines += "[unit.real_name]: [brain ? brain.doing_now() : "no brain"], cell [unit.cell ? round(unit.cell.percent()) : 0]% at [AREACOORD(unit)]"

	lines += "<b>Automatons: [length(SSamas.automatons)]</b>"
	for(var/mob/living/carbon/human/automaton as anything in SSamas.automatons)
		var/datum/amas_brain/brain = SSamas.automatons[automaton]
		lines += "[automaton.real_name] ([automaton.job]): [brain ? brain.doing_now() : "no brain"] at [AREACOORD(automaton)]"

	to_chat(user, boxed_message(jointext(lines, "\n")))
	BLACKBOX_LOG_ADMIN_VERB("AMAS Status")

ADMIN_VERB(amas_spawn_automaton, R_SPAWN, "Spawn AMAS Automaton", "Build an AMAS automaton for a job where you stand. Takes no job slot.", ADMIN_CATEGORY_DEBUG)
	var/list/jobs_by_title = list()
	for(var/datum/job/job as anything in SSjob.joinable_occupations)
		jobs_by_title[job.title] = job

	var/picked_title = tgui_input_list(user, "Which job?", "Spawn AMAS Automaton", sort_list(jobs_by_title))
	var/datum/job/picked_job = jobs_by_title[picked_title]
	if(isnull(picked_job) || isnull(user.mob))
		return

	var/mob/living/carbon/human/automaton = create_amas_automaton(get_turf(user.mob), picked_job)
	log_admin("[key_name(user)] spawned AMAS automaton [automaton.real_name] ([picked_job.title]) at [AREACOORD(automaton)].")
	message_admins("[key_name_admin(user)] spawned AMAS automaton [automaton.real_name] ([picked_job.title]) at [ADMIN_VERBOSEJMP(automaton)].")
	BLACKBOX_LOG_ADMIN_VERB("Spawn AMAS Automaton")

ADMIN_VERB(amas_build_unit, R_SPAWN, "Build AMAS Unit", "Have AMAS build a cyborg right now: one for a watchdog, skipping its warmup and grace period, or a patrol unit of any station model.", ADMIN_CATEGORY_DEBUG)
	var/list/choices = list()
	for(var/watchdog_type in SSamas.watchdogs)
		var/datum/amas_watchdog/watchdog = SSamas.watchdogs[watchdog_type]
		if(watchdog.dispatch_unit_model)
			choices["Work: [watchdog.name]"] = watchdog
	for(var/model_type in GLOB.amas.patrol_models)
		choices["Patrol: [replacetext(copytext("[model_type]", length("[/mob/living/silicon/robot/model]/") + 1), "_", " ")]"] = model_type

	var/picked_name = tgui_input_list(user, "Build which unit?", "Build AMAS Unit", sort_list(choices))
	var/picked = choices[picked_name]
	if(isnull(picked))
		return

	var/mob/living/silicon/robot/unit
	if(istype(picked, /datum/amas_watchdog))
		unit = SSamas.dispatch_unit(picked)
	else
		unit = SSamas.build_patrol_unit(picked)
	if(isnull(unit))
		to_chat(user, span_warning("AMAS built nothing. A unit for that work may already be on it, or there is no powered AMAS factory."))
		return
	log_admin("[key_name(user)] had AMAS build [unit.real_name] ([picked_name]).")
	message_admins("[key_name_admin(user)] had AMAS build [unit.real_name] ([picked_name]) at [ADMIN_VERBOSEJMP(unit)].")
	BLACKBOX_LOG_ADMIN_VERB("Build AMAS Unit")

ADMIN_VERB(amas_dispatch_automaton, R_SPAWN, "Dispatch AMAS Automaton", "Have AMAS send the automaton for a watchdog right now, skipping its warmup and grace period. It arrives on the shuttle like a real hire.", ADMIN_CATEGORY_DEBUG)
	var/list/watchdogs_by_name = list()
	for(var/watchdog_type in SSamas.watchdogs)
		var/datum/amas_watchdog/watchdog = SSamas.watchdogs[watchdog_type]
		if(watchdog.dispatch_automaton_brain)
			watchdogs_by_name[watchdog.name] = watchdog
	if(!length(watchdogs_by_name))
		to_chat(user, span_warning("No AMAS watchdog sends automatons yet."))
		return

	var/picked_name = tgui_input_list(user, "Send an automaton for which function?", "Dispatch AMAS Automaton", sort_list(watchdogs_by_name))
	var/datum/amas_watchdog/picked = watchdogs_by_name[picked_name]
	if(isnull(picked))
		return

	var/mob/living/carbon/human/automaton = SSamas.dispatch_automaton(picked)
	if(isnull(automaton))
		to_chat(user, span_warning("AMAS sent nobody. One may already be working on [picked.name], or every arrivals seat is in view of a player."))
		return
	log_admin("[key_name(user)] had AMAS send [automaton.real_name] for [picked.name].")
	message_admins("[key_name_admin(user)] had AMAS send [automaton.real_name] for [picked.name] at [ADMIN_VERBOSEJMP(automaton)].")
	BLACKBOX_LOG_ADMIN_VERB("Dispatch AMAS Automaton")

ADMIN_VERB(amas_set_wanted, R_ADMIN, "AMAS Set Wanted Level", "Set how many stars AMAS security has on someone, from 0 to 6. Six locks the Justice Enforcer Team on them. 0 clears them.", ADMIN_CATEGORY_DEBUG)
	var/list/people = list()
	for(var/mob/living/person as anything in GLOB.mob_living_list)
		if(person.stat == DEAD || !amas_is_lawful_subject(person) || SSamas.brain_of(person))
			continue
		people["[person.real_name] ([amas_seen_name(person)], [SSamas.stars_on(person)] stars)"] = person
	var/picked_name = tgui_input_list(user, "Whose wanted level?", "AMAS Set Wanted Level", sort_list(people))
	var/mob/living/picked = people[picked_name]
	if(isnull(picked))
		return
	var/stars = tgui_input_number(user, "How many stars? 0 clears them, 6 locks on the Justice Enforcer Team.", "AMAS Set Wanted Level", SSamas.stars_on(picked), AMAS_STARS_MAX, 0)
	if(isnull(stars) || QDELETED(picked))
		return
	var/datum/amas_wanted/entry = stars ? SSamas.get_or_make_wanted(picked) : SSamas.find_wanted(picked)
	if(isnull(entry))
		return
	entry.seen(picked)
	entry.set_stars(stars, "Set by an admin")
	log_admin("[key_name(user)] set [key_name(picked)]'s AMAS wanted level to [stars].")
	message_admins("[key_name_admin(user)] set [ADMIN_LOOKUPFLW(picked)]'s AMAS wanted level to [stars].")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Set Wanted Level")

ADMIN_VERB(amas_freeze_wanted, R_ADMIN, "AMAS Freeze Wanted System", "Stop or restart AMAS security: while frozen, no new charges are laid and officers chase nobody. Good for combat tests.", ADMIN_CATEGORY_DEBUG)
	SSamas.wanted_frozen = !SSamas.wanted_frozen
	log_admin("[key_name(user)] [SSamas.wanted_frozen ? "froze" : "unfroze"] the AMAS wanted system.")
	message_admins("[key_name_admin(user)] [SSamas.wanted_frozen ? "froze" : "unfroze"] the AMAS wanted system.")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Freeze Wanted System")

ADMIN_VERB(amas_security_banner, R_ADMIN, "AMAS Security Banner", "Force the banner across everyone's screen, or hand it back to the wanted system.", ADMIN_CATEGORY_DEBUG)
	var/list/choices = list(
		"Automatic" = null,
		"Security assault (yellow)" = AMAS_BANNER_ASSAULT,
		"Locked on (red)" = AMAS_BANNER_LOCKED_ON,
		"Target lost (yellow)" = AMAS_BANNER_TARGET_LOST,
		"All clear (green)" = AMAS_BANNER_ALL_CLEAR,
	)
	var/picked = tgui_input_list(user, "Which banner?", "AMAS Security Banner", choices)
	if(isnull(picked))
		return
	SSamas.banner_override = choices[picked]
	SSamas.banner_state = "refresh"
	SSamas.update_banner()
	log_admin("[key_name(user)] set the AMAS security banner to [picked].")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Security Banner")

ADMIN_VERB(amas_lift_irredeemable, R_ADMIN, "AMAS Lift Irredeemable", "Take the irredeemable mark off someone AMAS marked by mistake, so AMAS medics revive them again.", ADMIN_CATEGORY_DEBUG)
	var/list/people = list()
	for(var/mob/living/person as anything in GLOB.mob_living_list)
		if(amas_is_irredeemable(person))
			people["[person.real_name] ([amas_irredeemable_reason(person)])"] = person
	if(!length(people))
		to_chat(user, span_notice("Nobody is marked irredeemable."))
		return
	var/picked_name = tgui_input_list(user, "Whose mark should come off?", "AMAS Lift Irredeemable", sort_list(people))
	var/mob/living/picked = people[picked_name]
	if(isnull(picked) || !SSamas.lift_irredeemable(picked))
		return
	log_admin("[key_name(user)] lifted the AMAS irredeemable mark from [key_name(picked)].")
	message_admins("[key_name_admin(user)] lifted the AMAS irredeemable mark from [ADMIN_LOOKUPFLW(picked)].")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Lift Irredeemable")

ADMIN_VERB(amas_track_down_time, R_ADMIN, "AMAS Track Down Time", "Set how long someone on the run with four stars or more may sit still off the station before a kill squad drops on them.", ADMIN_CATEGORY_DEBUG)
	var/minutes = tgui_input_number(user, "Minutes before a kill squad comes for someone sitting still off the station:", "AMAS Track Down Time", SSamas.track_down_time / (1 MINUTES), 60, 1)
	if(isnull(minutes))
		return
	SSamas.track_down_time = minutes MINUTES
	log_admin("[key_name(user)] set the AMAS track down time to [minutes] minutes.")
	BLACKBOX_LOG_ADMIN_VERB("AMAS Track Down Time")

/**
 * Blows the station's supermatter right now, at a size the admin picks, for testing how the crew and AMAS handle the
 * aftermath (Aeri, Jan 1). "As it stands" uses the crystal's own state, the size a real delamination would have now.
 */
ADMIN_VERB(amas_delaminate_supermatter, R_FUN, "Delaminate Supermatter", "Blow the station's supermatter now, as it stands or as a bigger blast, to test the aftermath.", ADMIN_CATEGORY_FUN)
	var/obj/machinery/power/supermatter_crystal/crystal = GLOB.main_supermatter_engine
	if(QDELETED(crystal))
		to_chat(user, span_warning("The station has no supermatter engine right now."))
		return
	var/static/list/sizes = list(
		"As it stands" = 0,
		"Medium (about an 11 tile heavy blast)" = 0.25,
		"Large (about a 19 tile heavy blast)" = 0.5,
		"Huge (about a 37 tile heavy blast)" = 1,
	)
	var/picked = tgui_input_list(user, "How big a blast?", "Delaminate Supermatter", sizes)
	if(isnull(picked) || QDELETED(crystal))
		return
	if(tgui_alert(user, "Blow [crystal] at [get_area_name(crystal, TRUE)] now?", "Delaminate Supermatter", list("Blow it", "Cancel")) != "Blow it")
		return
	if(sizes[picked])
		crystal.gas_heat_power_generation = max(crystal.gas_heat_power_generation, sizes[picked])
	log_admin("[key_name(user)] delaminated the supermatter at [AREACOORD(crystal)] ([picked]).")
	message_admins("[key_name_admin(user)] delaminated the supermatter at [ADMIN_VERBOSEJMP(crystal)] ([picked]).")
	crystal.investigate_log("was delaminated by [key_name(user)] ([picked]).", INVESTIGATE_ENGINE)
	var/datum/sm_delam/explosive/delam = new
	INVOKE_ASYNC(delam, TYPE_PROC_REF(/datum/sm_delam, delaminate), crystal)
	BLACKBOX_LOG_ADMIN_VERB("Delaminate Supermatter")
