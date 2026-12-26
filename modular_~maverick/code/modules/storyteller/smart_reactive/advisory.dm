/**
 * Spinward Sector threat advisories for Smart Reactive.
 *
 * The roundstart Central Command report carries a forecast of how rough the shift is likely to be, worked out from
 * what Smart Reactive actually steers by: intensity, the crew's appetite for fighting, readiness and roundstart
 * antagonists. It is per head, so a big AMAS crew alone does not push it up.
 *
 * The advisory only informs. It never feeds back into event picks, and it gives the crew a codename and a few
 * broad lines, never event names, timings, numbers or anyone's preferences.
 */

/// Advisory text for each level. The levels the dynamic tiers still carry are read from them, so they stay in step.
/proc/smart_reactive_advisory_text(level)
	switch(level)
		if(SMART_REACTIVE_ADVISORY_WHITE_DWARF)
			return "Advisory Level: <b>White Dwarf</b></center><BR>\
				Your sector's advisory level is White Dwarf. \
				Our surveillance has ruled out any and all potential threats known in our database, \
				eliminating most risks to our assets in the Spinward Sector. \
				We advise a lower level of security, alongside distributing resources on potential profit."
		if(SMART_REACTIVE_ADVISORY_GREEN)
			var/datum/dynamic_tier/tier = /datum/dynamic_tier/greenshift
			return initial(tier.advisory_report)
		if(SMART_REACTIVE_ADVISORY_YELLOW)
			var/datum/dynamic_tier/tier = /datum/dynamic_tier/low
			return initial(tier.advisory_report)
		if(SMART_REACTIVE_ADVISORY_ORANGE)
			return "Advisory Level: <b>Orange Star</b></center><BR>\
				Your sector's advisory level is Orange Star. \
				Upon reviewing your sector's intelligence, the Department has determined that the risk of enemy activity is moderate to severe. \
				At this advisory, we recommend maintaining a higher degree of security and reviewing red alert protocols with command and the crew."
		if(SMART_REACTIVE_ADVISORY_RED)
			var/datum/dynamic_tier/tier = /datum/dynamic_tier/lowmedium
			return initial(tier.advisory_report)
		if(SMART_REACTIVE_ADVISORY_BLACK_ORBIT)
			var/datum/dynamic_tier/tier = /datum/dynamic_tier/mediumhigh
			return initial(tier.advisory_report)
		if(SMART_REACTIVE_ADVISORY_MIDNIGHT_SUN)
			var/datum/dynamic_tier/tier = /datum/dynamic_tier/high
			return initial(tier.advisory_report)
		if(SMART_REACTIVE_ADVISORY_CERTAIN_DEATH)
			return "Advisory Level: <b>Certain Death</b></center><BR>\
				Your sector's advisory level is Certain Death. \
				Every surveillance asset the Department still has in the Spinward Sector reports hostile activity on a scale we have no record of. \
				Do not expect reinforcements. All personnel are advised to arm themselves, secure critical systems \
				and prepare to hold the station by any means available."
	return "Advisory Level: <b>Pulsar Star</b></center><BR>\
		Your sector's advisory level is Pulsar Star. \
		A large, unknown electromagnetic field has stormed through nearby surveillance equipment, causing major data loss. \
		Partial data was recovered and showed no credible threats to Nanotrasen assets within the Spinward Sector; \
		however, the Department of Intelligence advises maintaining high alert against potential threats due to the lack of complete data."

/// How rough the shift looks per head: the target with the headcount taken out. About 1 for an ordinary shift.
/proc/smart_reactive_severity(datum/smart_reactive_reading/forecast_reading, forecast_target)
	return forecast_target / (SMART_REACTIVE_TARGET_PER_ROOT_HEAD * sqrt(max(forecast_reading.headcount, 1)))

/**
 * The advisory level and how sure the forecast is, before any garbling.
 * Returns list("level", "confidence", "severity"). Confidence is how far the severity sits from the edges of its band.
 */
/proc/smart_reactive_forecast(datum/smart_reactive_reading/forecast_reading, forecast_target, roundstart_antags = 0)
	var/severity = smart_reactive_severity(forecast_reading, forecast_target)
	if(forecast_target <= 0 && !roundstart_antags)
		return list("level" = SMART_REACTIVE_ADVISORY_WHITE_DWARF, "confidence" = "High", "severity" = 0)
	var/list/bands = SMART_REACTIVE_ADVISORY_BANDS
	var/level
	var/lower = 0
	var/upper
	for(var/band in bands)
		if(severity >= bands[band])
			level = band
			lower = bands[band]
			upper = null
		else if(isnull(upper))
			upper = bands[band]
	// Antagonists already aboard are real intelligence: never call that shift clear
	if(roundstart_antags && level == SMART_REACTIVE_ADVISORY_GREEN)
		level = SMART_REACTIVE_ADVISORY_YELLOW
	var/margin = severity - lower
	if(!isnull(upper))
		margin = min(margin, upper - severity)
	margin /= max(severity, 0.1)
	var/confidence = "Moderate"
	if(margin >= 0.25)
		confidence = "High"
	else if(margin < 0.08)
		confidence = "Low"
	return list("level" = level, "confidence" = confidence, "severity" = round(severity, 0.01))

/**
 * Works out this round's advisory and remembers it. Returns list("level", "text") for the report.
 * The text has the codename, the advisory, a few broad intelligence lines and the forecast confidence.
 */
/datum/storyteller/smart_reactive/proc/make_advisory()
	var/datum/smart_reactive_reading/forecast_reading = reading
	if(isnull(forecast_reading))
		forecast_reading = new
		forecast_reading.take(src)
	var/forecast_target = forecast_reading.target_for(intensity())
	var/list/forecast = smart_reactive_forecast(forecast_reading, forecast_target, roundstart_antags)
	var/level = forecast["level"]
	var/advisory_text
	var/confidence = forecast["confidence"]
	if(!forecast_reading.headcount || prob(SMART_REACTIVE_PULSAR_CHANCE))
		// Garbled. A station trait may have a joke advisory of its own for this.
		confidence = "Unavailable"
		level = SMART_REACTIVE_ADVISORY_PULSAR
		for(var/datum/station_trait/trait as anything in shuffle(SSstation.station_traits))
			var/pulsar_message = trait.get_pulsar_message()
			if(length(pulsar_message))
				advisory_text = pulsar_message
				var/list/codename = findtext(pulsar_message, "<b>") ? splittext(splittext(pulsar_message, "<b>")[2], "</b>") : null
				if(length(codename))
					level = codename[1]
				break
	if(isnull(advisory_text))
		advisory_text = smart_reactive_advisory_text(level)
	var/list/lines = list()
	var/hostiles_known = roundstart_antags > 0
	if(prob(SMART_REACTIVE_ADVISORY_FALSE_INTEL_CHANCE))
		hostiles_known = !hostiles_known
	if(hostiles_known && level != SMART_REACTIVE_ADVISORY_WHITE_DWARF)
		lines += "Signals intelligence indicates that hostile personnel may already be operating in your sector."
	if(forecast_reading.headcount && !forecast_reading.security)
		lines += "Your station has no security personnel on shift. Review your defensive arrangements."
	lines += "Forecast confidence: [confidence]."
	advisory = level
	note("Advisory: [level] (forecast [forecast["level"]], severity [forecast["severity"]], confidence [confidence], target [forecast_target], [roundstart_antags] roundstart antagonist events).")
	log_dynamic("Smart Reactive advisory: [level] (forecast [forecast["level"]], severity [forecast["severity"]], confidence [confidence]).")
	return list(
		"level" = level,
		"text" = "<hr><center><b>Spinward Sector Threat Advisory</b><BR>[advisory_text]<BR><BR>[lines.Join("<BR>")]<BR>",
	)

/datum/controller/subsystem/gamemode
	/// Whether this round's Central Command Status Summary went out. It rolls station goals, so it must only run once.
	var/maverick_trait_report_sent = FALSE

/// The threat advisory for the roundstart report, or null when Smart Reactive is not the storyteller this round
/datum/controller/subsystem/gamemode/proc/maverick_advisory_section()
	var/datum/storyteller/smart_reactive/director = storyteller
	if(!istype(director))
		return null
	return director.make_advisory()

/**
 * Replaces the modular_zubbers report so the threat advisory can go in it. Keep in step with
 * modular_zubbers/code/modules/storyteller/divergency_report.dm when that changes.
 * Also fixes the old report wiping out its goals when there were no shift divergencies.
 */
/datum/controller/subsystem/gamemode/send_trait_report()
	if(maverick_trait_report_sent)
		return FALSE
	maverick_trait_report_sent = TRUE
	var/report = "<b><i>Central Command Status Summary</i></b><hr>"
	// We don't want to roll all three goals every shift, so randomly choose how many we'll do, weighted towards doing none.
	var/list/total_goal_weights = list(
		"0" = 65,
		"1" = 20,
		"2" = 10,
		"3" = 5)
	SSstation.generate_station_goals(text2num(pick_weight(total_goal_weights)))

	var/list/station_goals = SSstation.get_station_goals()
	if(!length(station_goals))
		report += "<hr><b>No assigned goals.</b><BR>"
	else
		report += generate_station_goal_report(station_goals)
	if(!length(SSstation.station_traits))
		report += "<hr><b>No identified shift divergencies.</b><BR>"
	else
		report += generate_station_trait_report()

	var/advisory_level
	var/list/advisory = maverick_advisory_section()
	if(advisory)
		advisory_level = advisory["level"]
		report += advisory["text"]

	report += "<hr>This concludes your shift-start evaluation. Have a secure shift!<hr>\
	<p style=\"color: grey; text-align: justify;\">This label certifies an Intern has reviewed the above before sending. This document is the property of Nanotrasen Corporation.</p>"

	print_command_report(report, "Central Command Status Summary", announce = FALSE)
	var/advisory_line = advisory_level ? " Your sector's threat advisory is [advisory_level]." : ""
	priority_announce("Hello, crew of [station_name()]. Our intern has finished their shift-start divergency and goals evaluation, which has been sent to your communications console.[advisory_line] Have a secure shift!", "Divergency Report", SSstation.announcer.get_rand_report_sound())
	return report
