/**
 * Reporting dangerous wildlife at work, and security answering it.
 *
 * A worker who leaves its work over a creature tells security on its radio, the way a crewmember would. Security gets
 * one report per creature, however many workers see it. A free officer says it is on it, goes to where the creature
 * was last seen and looks. A creature in sight gets put down. With no sign of it the report stays open, marked
 * unresolved, for another look later. A report is cleared once the creature is dead or gone, and lapses if nobody
 * has seen the creature for a long while.
 *
 * Until a report is cleared or lapses, workers keep away from where the creature was last seen, so a creature that
 * wandered out of sight is not taken as gone.
 */
/datum/amas_hazard_report
	/// The creature, as long as it lasts
	var/datum/weakref/creature_ref
	/// What it is called, for the radio and the panel
	var/what
	/// Where it was last seen
	var/turf/last_seen
	/// When it was first reported and last seen
	var/reported_at = 0
	var/seen_at = 0
	/// An AMAS_HAZARD_REPORT_ state
	var/state = AMAS_HAZARD_REPORT_UNASSIGNED
	/// The officer on it, if any
	var/datum/weakref/officer_ref
	/// Who reported it, by name
	var/list/witnesses = list()
	/// When an officer may look again after a look that found nothing
	var/next_look_at = 0
	/// When it was cleared, kept a little while for the panel
	var/cleared_at = 0

/datum/amas_hazard_report/New(mob/living/creature, turf/where, mob/living/witness)
	creature_ref = WEAKREF(creature)
	what = amas_spoken_name(creature)
	last_seen = where
	reported_at = world.time
	seen_at = world.time
	witnesses += witness.real_name

/datum/amas_hazard_report/Destroy()
	last_seen = null
	return ..()

/// Whether the report still needs someone: not cleared and not lapsed
/// The key an officer who could not reach this report skips it under
/datum/amas_hazard_report/proc/skip_key()
	return "hazard_report:[REF(src)]"

/datum/amas_hazard_report/proc/is_open()
	return state != AMAS_HAZARD_REPORT_CLEARED

/// In a few words, for the panel
/datum/amas_hazard_report/proc/describe()
	var/mob/living/officer = officer_ref?.resolve()
	. = "[capitalize(what)] at [get_area_name(last_seen, TRUE)]: [state]"
	if(officer && state != AMAS_HAZARD_REPORT_CLEARED)
		. += ", [officer.real_name]"
	. += ", reported by [english_list(witnesses)] [DisplayTimeText(world.time - reported_at, 1)] ago, last seen [DisplayTimeText(world.time - seen_at, 1)] ago"

/datum/controller/subsystem/amas
	/// Reports of dangerous creatures at work
	var/list/datum/amas_hazard_report/hazard_reports = list()

/// The open report on a creature, if there is one
/datum/controller/subsystem/amas/proc/hazard_report_on(mob/living/creature)
	for(var/datum/amas_hazard_report/report as anything in hazard_reports)
		if(report.is_open() && report.creature_ref?.resolve() == creature)
			return report
	return null

/**
 * A worker tells security about a creature at its work. A creature already reported gets its sighting updated and
 * nothing goes out on the radio. Returns the report.
 */
/datum/controller/subsystem/amas/proc/report_hazard(datum/amas_brain/witness, mob/living/creature)
	if(!witness.is_crew())
		witness.note_crew_leak("report_hazard")
		return null
	prune_hazard_reports()
	var/turf/where = get_turf(creature)
	if(isnull(where))
		return null
	var/datum/amas_hazard_report/report = hazard_report_on(creature)
	if(report)
		report.last_seen = where
		report.seen_at = world.time
		report.witnesses |= witness.body.real_name
		return report
	report = new(creature, where, witness.body)
	hazard_reports += report
	var/place = get_area_name(where, TRUE)
	dispatch_radio(witness.body, witness.amas_line("hazard_report", list("%what%" = report.what, "%What%" = capitalize(report.what), "%place%" = place)), RADIO_CHANNEL_SECURITY)
	witness.log_activity("Reported [report.what] in [place] to security.")
	log_game("AMAS: [witness.body.real_name] reported [report.what] at [AREACOORD(where)] to security.")
	return report

/// Clears reports on creatures that are dead or gone, and drops old ones. Cheap: a handful of reports at most.
/datum/controller/subsystem/amas/proc/prune_hazard_reports()
	for(var/datum/amas_hazard_report/report as anything in hazard_reports.Copy())
		if(!report.is_open())
			if(world.time > report.cleared_at + AMAS_HAZARD_REPORT_KEEP)
				hazard_reports -= report
				qdel(report)
			continue
		var/mob/living/creature = report.creature_ref?.resolve()
		if(QDELETED(creature) || creature.stat == DEAD)
			clear_hazard_report(report, "dealt with")
			continue
		if(world.time > report.seen_at + AMAS_HAZARD_REPORT_LAPSE)
			clear_hazard_report(report, "lapsed")

/// Closes a report. The officer on it, if any, says so on the radio.
/datum/controller/subsystem/amas/proc/clear_hazard_report(datum/amas_hazard_report/report, why)
	report.state = AMAS_HAZARD_REPORT_CLEARED
	report.cleared_at = world.time
	var/mob/living/officer = report.officer_ref?.resolve()
	var/datum/amas_brain/brain = officer && brain_of(officer)
	if(brain && why == "dealt with" && officer.stat == STABLE)
		dispatch_radio(officer, brain.amas_line("hazard_clear", list("%what%" = report.what, "%What%" = capitalize(report.what), "%place%" = get_area_name(report.last_seen, TRUE))), RADIO_CHANNEL_SECURITY)
	log_game("AMAS: report of [report.what] at [AREACOORD(report.last_seen)] [why].")

/// Whether an open report puts a creature near this spot
/datum/controller/subsystem/amas/proc/hazard_reported_near(atom/spot)
	var/turf/there = get_turf(spot)
	if(isnull(there) || !length(hazard_reports))
		return FALSE
	prune_hazard_reports()
	for(var/datum/amas_hazard_report/report as anything in hazard_reports)
		if(report.is_open() && report.last_seen?.z == there.z && get_dist(report.last_seen, there) <= AMAS_HAZARD_RADIUS)
			return TRUE
	return FALSE

/// The report a free officer should look into next, closest first, or null
/datum/amas_brain/security/proc/hazard_report_to_check()
	SSamas.prune_hazard_reports()
	var/datum/amas_hazard_report/best
	var/best_distance = INFINITY
	for(var/datum/amas_hazard_report/report as anything in SSamas.hazard_reports)
		if(!report.is_open() || world.time < report.next_look_at || report.last_seen?.z != body.z)
			continue
		if(skip_until[report.skip_key()] > world.time)
			continue // We could not get there last time
		var/mob/living/officer = report.officer_ref?.resolve()
		var/datum/amas_brain/other = officer && officer != body ? SSamas.brain_of(officer) : null
		if(other && (istype(other.current_task, /datum/amas_task/check_hazard_report) || istype(other.current_task, /datum/amas_task/cull_wildlife)))
			continue // Someone else is already on it
		var/distance = get_dist(body, report.last_seen)
		if(distance < best_distance)
			best_distance = distance
			best = report
	return best

/// A reported creature we can see right now, to put down even if it is minding its own business
/datum/amas_brain/security/proc/reported_creature_in_sight()
	for(var/datum/amas_hazard_report/report as anything in SSamas.hazard_reports)
		if(!report.is_open())
			continue
		var/mob/living/creature = report.creature_ref?.resolve()
		if(QDELETED(creature) || creature.stat == DEAD || creature.z != body.z || get_dist(body, creature) > AMAS_WITNESS_RANGE)
			continue
		if(!is_reachable(creature) || !(creature in view(AMAS_WITNESS_RANGE, body)))
			continue
		report.last_seen = get_turf(creature)
		report.seen_at = world.time
		report.officer_ref = WEAKREF(body)
		report.state = AMAS_HAZARD_REPORT_INVESTIGATING
		return creature
	return null

/**
 * An officer going to where a reported creature was last seen. On the way, the creature in sight gets put down.
 * Arriving to find no sign of it leaves the report unresolved for another look later.
 */
/datum/amas_task/check_hazard_report
	name = "Checking a report of a creature"
	hazard_exempt = TRUE
	work_time = 2 SECONDS
	/// The report we are answering
	var/datum/amas_hazard_report/report
	/// Set when we gave up because we could not get there
	var/route_failed = FALSE

/datum/amas_task/check_hazard_report/Destroy()
	report = null
	return ..()

/datum/amas_task/check_hazard_report/pick_target()
	return FALSE // Given out by the officer itself when it is free

/datum/amas_task/check_hazard_report/still_needed()
	return !QDELETED(report) && report.is_open() && report.officer_ref?.resolve() == brain.body

/// Dropped before getting there, like a cell we cannot walk into: let the report go for a while instead of taking it
/// straight back. Round 70: a security cyborg took the same report 32 times and gave up on reaching it each time.
/datum/amas_task/check_hazard_report/on_end(mob/living/worker)
	if(QDELETED(report) || !report.is_open() || report.officer_ref?.resolve() != worker)
		return
	report.officer_ref = null
	report.state = AMAS_HAZARD_REPORT_UNRESOLVED
	// Our way there was blocked: that says nothing about the next officer's way, so only we leave it for a while.
	// Before, the whole report went quiet and a second officer skipped it (snapshot 80 handoff).
	if(route_failed)
		brain.skip_until[report.skip_key()] = world.time + AMAS_HAZARD_REPORT_RELOOK
		SSamas.security_radio(worker, "Can't get through to [get_area_name(report.last_seen, TRUE)]. Report of [report.what] is open for anyone closer.")
		return
	report.next_look_at = world.time + AMAS_HAZARD_REPORT_RELOOK

/datum/amas_task/check_hazard_report/on_unreachable(mob/living/worker)
	route_failed = TRUE

/datum/amas_task/check_hazard_report/describe()
	return "checking a report of [report?.what || "a creature"] in [get_area_name(target, TRUE)]"

/datum/amas_task/check_hazard_report/start_job(mob/living/worker)
	report.state = AMAS_HAZARD_REPORT_INVESTIGATING

/datum/amas_task/check_hazard_report/do_job(mob/living/worker)
	// Still here and in sight, the officer's next look at its surroundings goes after it
	var/mob/living/creature = report.creature_ref?.resolve()
	if(creature && creature.stat != DEAD && (creature in view(AMAS_WITNESS_RANGE, worker)))
		return
	report.state = AMAS_HAZARD_REPORT_UNRESOLVED
	report.next_look_at = world.time + AMAS_HAZARD_REPORT_RELOOK
	report.officer_ref = null
	brain.log_activity("No sign of [report.what] in [get_area_name(target, TRUE)].")
	SSamas.dispatch_radio(worker, brain.amas_line("hazard_unresolved", list("%what%" = report.what, "%What%" = capitalize(report.what), "%place%" = get_area_name(target, TRUE))), RADIO_CHANNEL_SECURITY)

/// A free officer takes the closest open report. Returns TRUE if it took one.
/datum/amas_brain/security/proc/take_hazard_report()
	if(current_task && !istype(current_task, /datum/amas_task/patrol))
		return FALSE
	if(world.time < next_report_check)
		return FALSE
	next_report_check = world.time + AMAS_HAZARD_REPORT_POLL
	var/datum/amas_hazard_report/report = hazard_report_to_check()
	if(isnull(report))
		return FALSE
	var/datum/amas_task/check_hazard_report/check = new(src)
	check.report = report
	check.target = report.last_seen
	report.officer_ref = WEAKREF(body)
	if(report.state == AMAS_HAZARD_REPORT_UNASSIGNED)
		report.state = AMAS_HAZARD_REPORT_ACKNOWLEDGED
	give_task(check)
	log_activity("Taking the report of [report.what] in [get_area_name(report.last_seen, TRUE)].")
	SSamas.dispatch_radio(body, amas_line("hazard_ack", list("%what%" = report.what, "%What%" = capitalize(report.what), "%place%" = get_area_name(report.last_seen, TRUE))), RADIO_CHANNEL_SECURITY)
	return TRUE

/datum/amas_brain/security
	/// When this officer next looks at the open reports
	var/next_report_check = 0

/// An open report of a dangerous creature is work: an officer on standby gets up and goes to look
/datum/amas_brain/security/has_real_work()
	. = ..()
	if(. || emag_master_ref)
		return
	return !isnull(hazard_report_to_check())
