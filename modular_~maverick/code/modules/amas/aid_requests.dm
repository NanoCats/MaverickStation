/**
 * Requests for help from the bridge, answered by AMAS.
 *
 * Upstream, nothing answers the bridge with no admins on. TG's "Message CentCom" only reaches admins, and the three
 * Terran Government 911 buttons (Skyrat's goofsec module, Bubber's buttons) only ask ghosts to join, once a shift.
 *
 * Here the console gets a support menu: department, then team, then a short reason (Aeri, Dec 31). CentCom weighs the
 * request against what it can know through the station's own systems: the crew records and wanted stars, whether
 * security answers them, suit sensors, blobs, the station alerts and hull damage. A fair request gets the team, an
 * oversized one gets the right size, and one with nothing behind it gets a one-line refusal. The 911 buttons work the
 * same way, answered by the Terran Government, which fines the station for a false call.
 *
 * Ghosts get the first pick of a team. Automatons fill whatever places nobody took (Aeri: robots where we don't have
 * human staff). Teams go home when the job is done or when their time is up, with a line saying so.
 *
 * Security teams climb the same ladder as the hunt (assault_waves.dm): a requested ERT counts as the ERT rung, so a
 * lost team brings the next one up. MaxTac and the Deathsquad can never be requested.
 */

/// The teams the bridge can ask for: department, name, what comes, and who answers
/datum/amas_globals/var/list/aid_teams = list(
	AMAS_AID_TEAM_SWAT = list(AMAS_AID_SECURITY, "SWAT team", "Two officers in SWAT gear", AMAS_AID_CENTCOM),
	AMAS_AID_TEAM_ERT = list(AMAS_AID_SECURITY, "Emergency Response Team", "A commander and three officers", AMAS_AID_CENTCOM),
	AMAS_AID_TEAM_PARAMEDICS = list(AMAS_AID_MEDICAL, "Paramedic squad", "Three ERT medics", AMAS_AID_CENTCOM),
	AMAS_AID_TEAM_ENGINEERS = list(AMAS_AID_ENGINEERING, "Engineering ERT", "Two engineers and an atmospherics technician", AMAS_AID_CENTCOM),
	AMAS_AID_TEAM_MARSHALS = list(AMAS_AID_SECURITY, "Marshals team", "A Marshal and three SWAT", AMAS_AID_TERRAGOV),
	AMAS_AID_TEAM_EMTS = list(AMAS_AID_MEDICAL, "EMT squad", "Three EMTs", AMAS_AID_TERRAGOV),
	AMAS_AID_TEAM_ATMOS = list(AMAS_AID_ENGINEERING, "Advanced Atmospherics team", "One to three atmospherics technicians", AMAS_AID_TERRAGOV),
)

/// Medical and engineering roles: outfit, brain, job, name prefix, and the antagonist datum a ghost who takes the place gets
/datum/amas_globals/var/list/aid_kits = list(
	AMAS_AID_ERT_MEDIC = list(/datum/outfit/centcom/ert/medic/amas_relief, /datum/amas_brain/paramedic, /datum/job/paramedic, "ERT Medic", /datum/antagonist/ert/medic),
	AMAS_AID_ERT_ENGINEER = list(/datum/outfit/centcom/ert/engineer/amas_relief, /datum/amas_brain/engineering/automaton, /datum/job/station_engineer, "ERT Engineer", /datum/antagonist/ert/engineer),
	AMAS_AID_ERT_ATMOS = list(/datum/outfit/centcom/ert/engineer/amas_relief, /datum/amas_brain/atmospherics/automaton, /datum/job/atmospheric_technician, "ERT Atmos Tech", /datum/antagonist/ert/engineer),
	AMAS_AID_EMT = list(/datum/outfit/request_911/emt, /datum/amas_brain/paramedic, /datum/job/paramedic, "EMT", /datum/antagonist/ert/request_911/emt),
	AMAS_AID_TG_ATMOS = list(/datum/outfit/request_911/atmos, /datum/amas_brain/atmospherics/automaton, /datum/job/atmospheric_technician, "Atmos Tech", /datum/antagonist/ert/request_911/atmos),
)

/// What a ghost who takes a place on a security team becomes, by wave role
/datum/amas_globals/var/list/aid_security_antags = list(
	AMAS_WAVE_ERT_LEAD = /datum/antagonist/ert/commander/red,
	AMAS_WAVE_ERT_OFFICER = /datum/antagonist/ert/security/red,
	AMAS_WAVE_MARSHAL = /datum/antagonist/ert/request_911/police,
	AMAS_WAVE_SWAT = /datum/antagonist/ert/request_911/condom_destroyer,
	AMAS_AID_TEAM_SWAT = /datum/antagonist/ert/security,
)

/// One request the bridge sent, from the answer to the team going home
/datum/amas_aid_request
	/// An AMAS_AID_TEAM_ define
	var/team_id
	var/department
	var/agency
	/// Who asked, and why, in their words
	var/requester
	var/reason
	/// For a security team, the suspect it was sent for
	var/datum/weakref/entry_ref
	/// The roles still to fill when the team sets off
	var/list/roles = list()
	/// Automatons on the team, as weakrefs
	var/list/datum/weakref/members = list()
	/// Players on the team, as weakrefs
	var/list/datum/weakref/players = list()
	/// Ghosts who signed up, waiting for the team to set off, as weakrefs
	var/list/datum/weakref/volunteers = list()
	/// Whether ghosts are still being asked
	var/polling = FALSE
	/// When CentCom said yes
	var/created_at = 0
	/// Whether the team has set off
	var/dispatched = FALSE
	/// Whether anyone from the team has reached the station's side yet
	var/arrived = FALSE
	/// When the team must go home
	var/leave_at = 0
	/// When the problem was first seen solved, or 0
	var/solved_since = 0
	/// Set once the request is over
	var/closed = FALSE

/datum/amas_aid_request/New(team_id, requester, reason)
	src.team_id = team_id
	var/list/team = GLOB.amas.aid_teams[team_id]
	department = team[1]
	agency = team[4]
	src.requester = requester
	src.reason = reason
	created_at = world.time

/datum/amas_aid_request/Destroy()
	volunteers.Cut()
	members.Cut()
	players.Cut()
	entry_ref = null
	return ..()

/// The team's name
/datum/amas_aid_request/proc/team_name()
	var/list/team = GLOB.amas.aid_teams[team_id]
	return team[2]

/// Every automaton and player on the team who is still on the job
/datum/amas_aid_request/proc/standing_members(players_only = FALSE)
	. = list()
	for(var/datum/weakref/member_ref as anything in (players_only ? players : (members + players)))
		var/mob/living/member = member_ref.resolve()
		if(QDELETED(member) || member.stat == DEAD)
			continue
		if(member_ref in players)
			if(member.stat == STABLE && member.client)
				. += member
			continue
		var/datum/amas_brain/brain = SSamas.brain_of(member)
		if(brain && !brain.leaving)
			. += member

/datum/controller/subsystem/amas
	/// Requests the bridge sent this round that are still open
	var/list/datum/amas_aid_request/aid_requests = list()
	/// When each department may ask again, as department to world.time
	var/list/aid_cooldowns = list()

/datum/controller/subsystem/amas/fire(resumed)
	. = ..()
	check_aid_requests()

/// Whether AMAS answers the bridge. With AMAS off or paused, requests go to admins the upstream way.
/datum/controller/subsystem/amas/proc/answers_aid()
	return can_fire && !paused

/// How long a department still waits before it may ask again, or 0
/datum/controller/subsystem/amas/proc/aid_wait(department)
	return max(0, (aid_cooldowns[department] || 0) - world.time)

/// What the console's support menu shows
/datum/controller/subsystem/amas/proc/aid_ui_data()
	var/list/teams = list()
	for(var/team_id in GLOB.amas.aid_teams)
		var/list/team = GLOB.amas.aid_teams[team_id]
		if(team[4] != AMAS_AID_CENTCOM)
			continue
		teams += list(list("id" = team_id, "department" = team[1], "name" = team[2], "desc" = team[3]))
	var/list/waits = list()
	for(var/department in list(AMAS_AID_SECURITY, AMAS_AID_MEDICAL, AMAS_AID_ENGINEERING))
		waits[department] = round(aid_wait(department) / 10)
	return list("teams" = teams, "waits" = waits)

/// The open request for a department, if any
/datum/controller/subsystem/amas/proc/open_aid_request(department)
	for(var/datum/amas_aid_request/request as anything in aid_requests)
		if(!request.closed && request.department == department)
			return request
	return null

/// The most dangerous suspect at large: the most stars, active, not in a cell, and still standing
/datum/controller/subsystem/amas/proc/worst_wanted()
	var/datum/amas_wanted/worst
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(!entry.active || entry.jailed)
			continue
		var/mob/living/person = entry.get_person()
		if(isnull(person) || amas_is_neutralized(person) || amas_in_cuffs(person))
			continue
		if(isnull(worst) || entry.stars > worst.stars)
			worst = entry
	return worst

/// Whether a killer the hunt deals with is loose
/datum/controller/subsystem/amas/proc/manhunt_on()
	var/datum/amas_wanted/worst = worst_wanted()
	return worst && worst.stars >= AMAS_STARS_REINFORCEMENTS

/// Rooms the station alerts show losing air or burning
/datum/controller/subsystem/amas/proc/aid_damaged_rooms()
	if(isnull(canary))
		return 0
	return length(canary_rooms(ALARM_ATMOS) | canary_rooms(ALARM_FIRE))

/**
 * What CentCom makes of a security request, as a list: the verdict, the team to send, and the line to answer with.
 * worst is the most dangerous suspect at large, failing whether security is letting trouble go unanswered.
 * Lethal teams come only for suspects lethal force is already authorized against, or when backup is already down there.
 */
/proc/amas_aid_security_verdict(team_id, datum/amas_wanted/worst, failing)
	var/terragov = team_id == AMAS_AID_TEAM_MARSHALS
	if(isnull(worst) || worst.stars < AMAS_AID_SWAT_STARS_FAILING)
		return list(terragov ? AMAS_AID_FALSE_CALL : AMAS_AID_DENY, null, terragov ? "aid_false_call" : "aid_deny_no_threat")
	var/lethal_fair = worst.stars >= AMAS_AID_LETHAL_STARS || worst.wave == AMAS_WAVE_OFFICERS
	var/swat_fair = worst.stars >= AMAS_AID_SWAT_STARS || failing
	switch(team_id)
		if(AMAS_AID_TEAM_MARSHALS)
			if(worst.wave >= AMAS_WAVE_SOLGOV)
				return list(AMAS_AID_DENY, null, "aid_deny_already")
			if(lethal_fair || worst.wave == AMAS_WAVE_RESPONSE)
				return list(AMAS_AID_SEND, AMAS_AID_TEAM_MARSHALS, "aid_send_marshals")
			return list(AMAS_AID_DENY, null, "aid_deny_terragov")
		if(AMAS_AID_TEAM_ERT)
			if(worst.wave >= AMAS_WAVE_RESPONSE)
				return list(AMAS_AID_DENY, null, "aid_deny_already")
			if(lethal_fair)
				return list(AMAS_AID_SEND, AMAS_AID_TEAM_ERT, "aid_send_ert")
			if(swat_fair && worst.wave == AMAS_WAVE_NONE && !worst.reinforcements_sent)
				return list(AMAS_AID_DOWNGRADE, AMAS_AID_TEAM_SWAT, "aid_send_downgrade")
			return list(AMAS_AID_DENY, null, "aid_deny_handled")
		if(AMAS_AID_TEAM_SWAT)
			if(worst.wave != AMAS_WAVE_NONE || worst.reinforcements_sent)
				return list(AMAS_AID_DENY, null, "aid_deny_already")
			if(swat_fair)
				return list(AMAS_AID_SEND, AMAS_AID_TEAM_SWAT, "aid_send_swat")
			return list(AMAS_AID_DENY, null, "aid_deny_handled")
	return list(AMAS_AID_DENY, null, "aid_deny_no_threat")

/// What CentCom or the Terran Government make of a medical request
/proc/amas_aid_medical_verdict(team_id, casualties, blob, manhunt, team_aboard)
	var/terragov = team_id == AMAS_AID_TEAM_EMTS
	if(team_aboard)
		return list(AMAS_AID_DENY, null, "aid_deny_already")
	if(manhunt)
		return list(AMAS_AID_DENY, null, "aid_deny_manhunt")
	if(blob || casualties >= AMAS_AID_CASUALTIES)
		return list(AMAS_AID_SEND, team_id, terragov ? "aid_send_emts" : (blob && casualties < AMAS_AID_CASUALTIES ? "aid_send_paramedics_blob" : "aid_send_paramedics"))
	if(!casualties)
		return list(terragov ? AMAS_AID_FALSE_CALL : AMAS_AID_DENY, null, terragov ? "aid_false_call" : "aid_deny_no_casualties")
	return list(AMAS_AID_DENY, null, terragov ? "aid_deny_terragov" : "aid_deny_one_casualty")

/// What CentCom or the Terran Government make of an engineering request
/proc/amas_aid_engineering_verdict(team_id, damaged_rooms, hull_faults)
	var/terragov = team_id == AMAS_AID_TEAM_ATMOS
	if(damaged_rooms >= AMAS_AID_DAMAGED_ROOMS || hull_faults >= AMAS_AID_HULL_FAULTS || (damaged_rooms && hull_faults))
		return list(AMAS_AID_SEND, team_id, terragov ? "aid_send_atmos" : "aid_send_engineers")
	if(!damaged_rooms && !hull_faults)
		return list(terragov ? AMAS_AID_FALSE_CALL : AMAS_AID_DENY, null, terragov ? "aid_false_call" : "aid_deny_no_damage")
	return list(AMAS_AID_DENY, null, terragov ? "aid_deny_terragov" : "aid_deny_small_damage")

/// A line from the pool, filled in
/proc/amas_aid_line(key, list/fill)
	var/list/pool = GLOB.amas.lines[key]
	if(!length(pool))
		CRASH("AMAS line pool [key] is empty")
	return amas_fill_line(pick(pool), fill)

/**
 * The bridge asks for a team. Answers on the console that asked, and sends the team if the answer is yes.
 * team_size is how many technicians an 811 call asked for. Returns the verdict.
 */
/datum/controller/subsystem/amas/proc/request_aid(team_id, mob/user, reason, obj/machinery/computer/communications/console, team_size = 3)
	var/list/team = GLOB.amas.aid_teams[team_id]
	if(isnull(team))
		return AMAS_AID_DENY
	var/department = team[1]
	var/agency = team[4]
	var/requester = user ? user.real_name : "the bridge"
	log_game("AMAS: [key_name(user)] asked [agency] for a [team[2]]: [reason]")
	message_admins("[user ? ADMIN_LOOKUPFLW(user) : "The bridge"] asked [agency] for a [team[2]]: [html_encode(reason)]. AMAS is answering.")
	deadchat_broadcast(" asked [agency] for a [team[2]]: \"[reason]\"", span_name("[requester]"), user, message_type = DEADCHAT_ANNOUNCEMENT)

	var/wait = aid_wait(department)
	if(wait)
		aid_reply(console, user, agency, amas_aid_line("aid_deny_cooldown", list("%team%" = team[2], "%time%" = DisplayTimeText(wait))), AMAS_AID_DENY, team_id)
		return AMAS_AID_DENY

	var/list/verdict
	var/datum/amas_wanted/worst = worst_wanted()
	switch(department)
		if(AMAS_AID_SECURITY)
			verdict = amas_aid_security_verdict(team_id, worst, security_failing())
		if(AMAS_AID_MEDICAL)
			var/team_aboard = relief_team_on_station() || open_aid_request(AMAS_AID_MEDICAL)
			verdict = amas_aid_medical_verdict(team_id, amas_station_casualties(), length(GLOB.overminds), manhunt_on(), team_aboard)
		if(AMAS_AID_ENGINEERING)
			if(open_aid_request(AMAS_AID_ENGINEERING))
				verdict = list(AMAS_AID_DENY, null, "aid_deny_already")
			else
				verdict = amas_aid_engineering_verdict(team_id, aid_damaged_rooms(), length(hull_faults()))

	var/outcome = verdict[1]
	var/list/fill = list("%name%" = worst ? worst.spoken_name() : "the suspect", "%count%" = amas_station_casualties())
	if(outcome == AMAS_AID_FALSE_CALL)
		var/datum/bank_account/cargo = SSeconomy.get_dep_account(ACCOUNT_CAR)
		var/fine = cargo ? min(AMAS_AID_FALSE_CALL_FINE, cargo.account_balance) : 0
		if(fine)
			cargo.adjust_money(-fine, "Terran Government: false 911 call")
		fill["%count%"] = AMAS_AID_FALSE_CALL_FINE
		log_game("AMAS: the Terran Government fined the station [fine] credits for a false 911 call by [key_name(user)].")
	if(outcome == AMAS_AID_DENY || outcome == AMAS_AID_FALSE_CALL)
		aid_cooldowns[department] = world.time + AMAS_AID_DENIED_COOLDOWN
		aid_reply(console, user, agency, amas_aid_line(verdict[3], fill), outcome, team_id)
		return outcome

	var/sent_id = verdict[2]
	var/datum/amas_aid_request/request = new(sent_id, requester, reason)
	request.agency = agency
	if(department == AMAS_AID_SECURITY)
		request.entry_ref = WEAKREF(worst)
	request.roles = aid_roles(sent_id, team_size)
	if(sent_id == AMAS_AID_TEAM_ATMOS)
		fill["%count%"] = abs(GLOB.terragov_tech_charge) * length(request.roles)
	aid_requests += request
	aid_reply(console, user, agency, amas_aid_line(verdict[3], fill), outcome, sent_id)
	start_aid_team(request, worst)
	return outcome

/// The roles a team brings, in order. The first is its lead.
/datum/controller/subsystem/amas/proc/aid_roles(team_id, team_size = 3)
	switch(team_id)
		if(AMAS_AID_TEAM_SWAT)
			return list(AMAS_AID_TEAM_SWAT, AMAS_AID_TEAM_SWAT)
		if(AMAS_AID_TEAM_ERT)
			return list(AMAS_WAVE_ERT_LEAD, AMAS_WAVE_ERT_OFFICER, AMAS_WAVE_ERT_OFFICER, AMAS_WAVE_ERT_OFFICER)
		if(AMAS_AID_TEAM_MARSHALS)
			return list(AMAS_WAVE_MARSHAL, AMAS_WAVE_SWAT, AMAS_WAVE_SWAT, AMAS_WAVE_SWAT)
		if(AMAS_AID_TEAM_PARAMEDICS)
			return list(AMAS_AID_ERT_MEDIC, AMAS_AID_ERT_MEDIC, AMAS_AID_ERT_MEDIC)
		if(AMAS_AID_TEAM_ENGINEERS)
			return list(AMAS_AID_ERT_ENGINEER, AMAS_AID_ERT_ENGINEER, AMAS_AID_ERT_ATMOS)
		if(AMAS_AID_TEAM_EMTS)
			return list(AMAS_AID_EMT, AMAS_AID_EMT, AMAS_AID_EMT)
		if(AMAS_AID_TEAM_ATMOS)
			var/list/techs = list()
			for(var/i in 1 to clamp(team_size, 1, 3))
				techs += AMAS_AID_TG_ATMOS
			return techs
	return list()

/// Answers the bridge: a yes goes out to the whole station, a no only to the console that asked
/datum/controller/subsystem/amas/proc/aid_reply(obj/machinery/computer/communications/console, mob/user, agency, line, outcome, team_id)
	log_game("AMAS: [agency] answered [outcome]: [line]")
	message_admins("AMAS: [agency] answered the bridge ([outcome]): [line]")
	if(outcome == AMAS_AID_SEND || outcome == AMAS_AID_DOWNGRADE)
		var/sender = agency == AMAS_AID_TERRAGOV ? "Terran Government Dispatch" : (GLOB.amas.aid_teams[team_id][1] == AMAS_AID_SECURITY ? "Central Command Security Directive" : "Central Command Emergency Services")
		if(agency == AMAS_AID_TERRAGOV)
			priority_announce(line, sender, 'sound/effects/families_police.ogg', has_important_message = TRUE)
		else
			priority_announce(line, sender, has_important_message = TRUE)
		return
	if(outcome == AMAS_AID_FALSE_CALL)
		minor_announce(line, "Terran Government Dispatch")
	if(console)
		console.say(line)
		playsound(console, 'sound/machines/terminal/terminal_prompt_deny.ogg', 50, FALSE)
	if(user)
		to_chat(user, span_warning("[agency]: [line]"))

/// Sets the team in motion: ghosts are asked, the security ladder is told, and the team sets off after it musters
/datum/controller/subsystem/amas/proc/start_aid_team(datum/amas_aid_request/request, datum/amas_wanted/worst)
	if(request.department == AMAS_AID_SECURITY && worst)
		// Backup at five stars is already beyond this team, so the hunt does not send it on top
		worst.reinforcements_sent = TRUE
		switch(request.team_id)
			if(AMAS_AID_TEAM_SWAT)
				start_wave(worst, AMAS_WAVE_OFFICERS)
			if(AMAS_AID_TEAM_ERT)
				start_wave(worst, AMAS_WAVE_RESPONSE)
			if(AMAS_AID_TEAM_MARSHALS)
				start_wave(worst, AMAS_WAVE_SOLGOV)
		note_squad(worst, "[request.team_name()] requested by the bridge")
		if(request.team_id != AMAS_AID_TEAM_SWAT)
			request_alert(SEC_LEVEL_RED, "the bridge asked for a [request.team_name()] for [worst.name]")
	INVOKE_ASYNC(src, PROC_REF(poll_aid_volunteers), request)
	if(request.department == AMAS_AID_SECURITY && worst)
		var/min_wait = request.team_id == AMAS_AID_TEAM_SWAT ? AMAS_MUSTER_REINFORCEMENTS_MIN : AMAS_MUSTER_ENFORCERS_MIN
		var/max_wait = request.team_id == AMAS_AID_TEAM_SWAT ? AMAS_MUSTER_REINFORCEMENTS_MAX : AMAS_MUSTER_ENFORCERS_MAX
		after_muster(worst, min_wait, max_wait, CALLBACK(src, PROC_REF(dispatch_aid_team), request))
		return
	if(instant_response)
		dispatch_aid_team(request)
		return
	addtimer(CALLBACK(src, PROC_REF(dispatch_aid_team), request), AMAS_AID_RELIEF_MUSTER)

/// Asks ghosts who wants a place on the team. Skipped when nobody is watching, so an empty server does not wait.
/datum/controller/subsystem/amas/proc/poll_aid_volunteers(datum/amas_aid_request/request)
	var/ghosts = 0
	for(var/mob/dead/observer/ghost in GLOB.player_list)
		if(ghost.client)
			ghosts++
	if(!ghosts || instant_response)
		return
	request.polling = TRUE
	var/list/candidates = SSpolling.poll_ghost_candidates(
		"[request.agency] is sending a [request.team_name()] to the station. Will you go?",
		check_jobban = ROLE_DEATHSQUAD,
		poll_time = AMAS_AID_POLL_TIME,
		alert_pic = request.agency == AMAS_AID_TERRAGOV ? /obj/item/card/id/advanced/terragov : /obj/item/card/id/advanced/centcom/ert,
		role_name_text = request.team_name(),
	)
	request.polling = FALSE
	if(QDELETED(request) || request.closed)
		return
	shuffle_inplace(candidates)
	for(var/mob/dead/observer/candidate as anything in candidates)
		if(length(request.volunteers) >= length(request.roles))
			break
		request.volunteers += WEAKREF(candidate)

/// The team has mustered: players take their places first, automatons fill the rest, and everyone sets off
/datum/controller/subsystem/amas/proc/dispatch_aid_team(datum/amas_aid_request/request)
	if(QDELETED(request) || request.closed || request.dispatched)
		return
	// Ghosts are still answering. Wait for them rather than fill their places with automatons.
	if(request.polling)
		addtimer(CALLBACK(src, PROC_REF(dispatch_aid_team), request), 5 SECONDS)
		return
	request.dispatched = TRUE
	request.leave_at = world.time + (request.department == AMAS_AID_SECURITY ? AMAS_AID_SECURITY_STAY : AMAS_AID_RELIEF_STAY)
	var/datum/amas_wanted/entry = request.entry_ref?.resolve()
	if(request.department == AMAS_AID_SECURITY && (QDELETED(entry) || !entry.active || entry.jailed))
		log_game("AMAS: the [request.team_name()] the bridge asked for stood down before setting off. The suspect is no longer wanted.")
		close_aid_request(request)
		return
	if(request.department != AMAS_AID_SECURITY)
		// The automatic relief team waits while this one is aboard
		next_relief_team_at = max(next_relief_team_at, request.leave_at)

	var/turf/landing = amas_arrivals_turf()
	if(entry && entry.last_seen_turf && !is_station_level(entry.last_seen_turf.z))
		landing = entry.last_seen_turf
	var/list/open_roles = request.roles.Copy()
	var/list/player_bodies = list()
	if(length(request.volunteers) && landing)
		var/list/spots = amas_landing_spots(landing, length(request.volunteers))
		var/datum/team/ert/player_team = new_aid_player_team(request)
		for(var/datum/weakref/volunteer_ref as anything in request.volunteers)
			if(!length(open_roles) || !length(spots))
				break
			var/mob/dead/observer/volunteer = volunteer_ref.resolve()
			if(!istype(volunteer) || !volunteer.client)
				continue
			var/mob/living/carbon/human/body = spawn_aid_player(volunteer, spots[1], open_roles[1], request, player_team)
			if(isnull(body))
				continue
			player_bodies += body
			podspawn(list("target" = spots[1], "style" = /datum/pod_style/centcom, "spawn" = body))
			spots.Cut(1, 2)
			open_roles.Cut(1, 2)
	request.volunteers.Cut()
	if(request.team_id == AMAS_AID_TEAM_ATMOS)
		var/datum/bank_account/cargo = SSeconomy.get_dep_account(ACCOUNT_CAR)
		cargo?.adjust_money(GLOB.terragov_tech_charge * length(request.roles), "Terran Government: Advanced Atmospherics call-out")
	if(length(open_roles))
		if(request.department == AMAS_AID_SECURITY)
			send_aid_security_automatons(request, entry, open_roles)
		else
			send_aid_relief_automatons(request, open_roles, landing)
	log_game("AMAS: the [request.team_name()] the bridge asked for set off with [length(player_bodies)] players and [length(open_roles)] automatons.")
	message_admins("AMAS: the [request.team_name()] the bridge asked for is on its way ([length(player_bodies)] players, [length(open_roles)] automatons).")

/// Security automatons come the way the hunt's own teams do: by strike shuttle, or by pod
/datum/controller/subsystem/amas/proc/send_aid_security_automatons(datum/amas_aid_request/request, datum/amas_wanted/entry, list/roles)
	var/turf/near = entry.last_seen_turf || get_turf(entry.get_person())
	var/brain_type = request.team_id == AMAS_AID_TEAM_SWAT ? /datum/amas_brain/security/reinforcement : /datum/amas_brain/security/enforcer/wave/requested
	var/list/kit_roles = request.team_id == AMAS_AID_TEAM_SWAT ? AMAS_MAXTAC_SQUAD_ROLES : roles
	var/datum/callback/on_arrival = CALLBACK(src, PROC_REF(aid_team_arrived), request, entry)
	if((isnull(near) || is_station_level(near.z)) && fly_team_in(entry, length(roles), brain_type, kit_roles, on_arrival))
		return
	var/turf/landing = (near && !is_station_level(near.z)) ? near : (amas_arrivals_turf() || near)
	on_arrival.Invoke(drop_team(entry, length(roles), landing, brain_type, kit_roles))

/// The automatons of a security team are on their way: they count as the team's, and the first radios in
/datum/controller/subsystem/amas/proc/aid_team_arrived(datum/amas_aid_request/request, datum/amas_wanted/entry, list/team)
	for(var/mob/living/member as anything in team)
		request.members += WEAKREF(member)
	if(length(team))
		request.arrived = TRUE
	if(request.team_id == AMAS_AID_TEAM_SWAT)
		announce_reinforcements(entry, team)

/// Medical and engineering automatons drop by pod at arrivals and get to work with the station's own know-how
/datum/controller/subsystem/amas/proc/send_aid_relief_automatons(datum/amas_aid_request/request, list/roles, turf/landing)
	if(isnull(landing))
		log_game("AMAS: the [request.team_name()] the bridge asked for had nowhere to land.")
		return
	var/list/spots = amas_landing_spots(landing, length(roles))
	var/list/team = list()
	for(var/i in 1 to length(spots))
		var/mob/living/carbon/human/member = make_aid_member(spots[i], roles[i])
		if(isnull(member))
			continue
		team += member
		request.members += WEAKREF(member)
		request.arrived = TRUE
		podspawn(list(
			"target" = spots[i],
			"style" = /datum/pod_style/centcom,
			"spawn" = member,
		))
	if(length(team))
		notify_ghosts(
			"[request.agency] sent a [request.team_name()] at the bridge's request. Take a look?",
			source = team[1],
			header = "[request.team_name()] sent",
			notify_flags = NOTIFY_CATEGORY_NOFLASH,
		)

/// One medical or engineering automaton: the kit for the role and the station brain that does that work
/datum/controller/subsystem/amas/proc/make_aid_member(turf/spot, role)
	var/list/kit = GLOB.amas.aid_kits[role]
	if(isnull(kit))
		return null
	var/datum/job/job = SSjob.get_job_type(kit[3])
	var/mob/living/carbon/human/member = create_amas_automaton(spot, job)
	member.fully_replace_character_name(member.real_name, "[kit[4]] [pick(GLOB.last_names)]")
	member.delete_equipment()
	member.equipOutfit(kit[1])
	amas_name_id(member)
	var/brain_type = kit[2]
	var/datum/amas_brain/brain = new brain_type(member, spot, null, job)
	brain.relief_role = role
	return member

/// The team ghosts join, with the bridge's request as its mission
/datum/controller/subsystem/amas/proc/new_aid_player_team(datum/amas_aid_request/request)
	var/datum/team/ert/player_team = new
	player_team.name = request.team_name()
	var/datum/objective/mission = new
	mission.team = player_team
	mission.explanation_text = "[request.requester] asked for help aboard [station_name()]: \"[request.reason]\". Help them, and leave once the job is done."
	mission.completed = TRUE
	player_team.objectives += mission
	player_team.mission = mission
	return player_team

/// A ghost takes a place on the team: a body in the role's kit, the role's antagonist datum, on the way in by pod
/datum/controller/subsystem/amas/proc/spawn_aid_player(mob/dead/observer/volunteer, turf/spot, role, datum/amas_aid_request/request, datum/team/ert/player_team)
	var/antag_type = GLOB.amas.aid_security_antags[role]
	var/list/kit = GLOB.amas.aid_kits[role]
	if(isnull(antag_type))
		antag_type = kit ? kit[5] : null
	if(isnull(antag_type))
		return null
	var/mob/living/carbon/human/body = new(spot)
	volunteer.client.prefs.safe_transfer_prefs_to(body, is_antag = TRUE)
	body.PossessByPlayer(volunteer.key)
	var/datum/antagonist/ert/antag = new antag_type
	if(ispath(antag_type, /datum/antagonist/ert/request_911))
		body.mind.add_antag_datum(antag)
		var/obj/item/gangster_cellphone/phone = new
		phone.gang_id = "911"
		phone.name = "911 branded cell phone"
		phone.w_class = WEIGHT_CLASS_SMALL
		if(!phone.equip_to_best_slot(body))
			phone.forceMove(get_turf(body))
	else
		body.mind.add_antag_datum(antag, player_team)
	body.mind.set_assigned_role(SSjob.get_job_type(antag.ert_job_path))
	body.grant_language(/datum/language/common, source = LANGUAGE_SPAWNER)
	request.players += WEAKREF(body)
	request.arrived = TRUE
	log_game("AMAS: [key_name(body)] took a place on the [request.team_name()] the bridge asked for, as [role].")
	return body

/// Checks every open request: a team whose job is done, whose time is up, or who are all down goes home
/datum/controller/subsystem/amas/proc/check_aid_requests()
	for(var/datum/amas_aid_request/request as anything in aid_requests.Copy())
		if(request.closed)
			aid_requests -= request
			continue
		if(!request.dispatched)
			// The suspect stopped being wanted while the team mustered, so it never set off
			if(world.time > request.created_at + AMAS_AID_STALE_TIME)
				close_aid_request(request)
			continue
		check_aid_request(request)

/datum/controller/subsystem/amas/proc/check_aid_request(datum/amas_aid_request/request)
	var/list/standing = request.standing_members()
	if(!length(standing))
		// A team still on its way in has nobody to count yet
		if(request.arrived || world.time > request.created_at + AMAS_AID_STALE_TIME)
			log_game("AMAS: nobody from the [request.team_name()] the bridge asked for is still on the job.")
			close_aid_request(request)
		return
	if(request.department == AMAS_AID_SECURITY)
		var/datum/amas_wanted/entry = request.entry_ref?.resolve()
		var/mob/living/person = entry?.get_person()
		if(QDELETED(entry) || !entry.active || entry.jailed || isnull(person) || amas_is_neutralized(person))
			// The brains stand down by themselves. Players get told.
			pull_out_aid_team(request, "aid_leave_solved", "the suspect they came for is dealt with", automatons = FALSE)
			return
		if(world.time >= request.leave_at)
			if(entry.stars >= AMAS_STARS_REINFORCEMENTS)
				// The hunt has reached the ladder's own rungs. The team stays on as part of it.
				log_game("AMAS: the [request.team_name()] the bridge asked for has reached its time with [entry.name] at [entry.stars] stars. The hunt keeps it.")
				close_aid_request(request)
				return
			pull_out_aid_team(request, "aid_leave_timeout", "its time on the station is up")
			// A team that went home was not lost, so the ladder starts over if the hunt gets that far
			if(entry.wave != AMAS_WAVE_NONE && entry.stars < AMAS_STARS_REINFORCEMENTS)
				entry.wave = AMAS_WAVE_NONE
				entry.wave_team = list()
				entry.reinforcements_sent = FALSE
		return
	var/solved
	var/solved_key
	if(request.department == AMAS_AID_MEDICAL)
		solved = !amas_station_casualties() && !length(GLOB.overminds)
		solved_key = "aid_leave_solved_medical"
	else
		solved = !aid_damaged_rooms() && !length(hull_faults())
		solved_key = "aid_leave_solved_engineering"
	if(!solved)
		request.solved_since = 0
	else if(!request.solved_since)
		request.solved_since = world.time
	if(request.solved_since && world.time - request.solved_since >= AMAS_AID_SOLVED_TIME)
		pull_out_aid_team(request, solved_key, "the job they came for is done")
	else if(world.time >= request.leave_at)
		pull_out_aid_team(request, "aid_leave_timeout", "its time on the station is up")

/// The team goes home. Each automaton says so and leaves. Players are told and left to it.
/datum/controller/subsystem/amas/proc/pull_out_aid_team(datum/amas_aid_request/request, line_key, reason, automatons = TRUE)
	var/line = amas_aid_line(line_key)
	for(var/mob/living/member as anything in request.standing_members())
		var/datum/weakref/member_ref = WEAKREF(member)
		if(member_ref in request.players)
			to_chat(member, span_notice("Your team is pulling out: [reason]. You are free to head home."))
			continue
		if(automatons)
			amas_aid_pull_out(member, line, reason)
			line = amas_aid_line(line_key)
	log_game("AMAS: the [request.team_name()] the bridge asked for is pulling out: [reason].")
	close_aid_request(request)

/// One automaton goes home with its own line rather than the one a recalled crew automaton says
/proc/amas_aid_pull_out(mob/living/member, line, reason)
	var/datum/amas_brain/brain = SSamas.brain_of(member)
	if(isnull(brain) || brain.leaving)
		return
	if(istype(brain, /datum/amas_brain/security))
		var/datum/amas_brain/security/officer = brain
		officer.stand_down(line, reason)
		return
	brain.leaving = TRUE
	brain.end_task()
	if(member.stat == STABLE)
		member.say(line, forced = "AMAS aid team")
	brain.log_activity("Pulling out: [reason].")
	log_game("AMAS: [member.real_name] is pulling out: [reason].")
	brain.leave_station()

/// The request is over. The department may ask again after a while.
/datum/controller/subsystem/amas/proc/close_aid_request(datum/amas_aid_request/request)
	if(request.closed)
		return
	request.closed = TRUE
	aid_cooldowns[request.department] = max(aid_cooldowns[request.department] || 0, world.time + AMAS_AID_TEAM_COOLDOWN)

/// Players on a requested team count as the wave still standing, so the ladder does not send the next rung over them
/datum/controller/subsystem/amas/wave_standing(datum/amas_wanted/entry)
	. = ..()
	if(.)
		return
	for(var/datum/amas_aid_request/request as anything in aid_requests)
		if(request.closed || request.entry_ref?.resolve() != entry)
			continue
		if(length(request.standing_members(players_only = TRUE)))
			return TRUE

/**
 * An ERT or Marshals team the bridge asked for. It hunts like the ladder's own teams and shoots to kill like them,
 * and stays while the suspect is wanted for something lethal force is authorized against, not only at five stars.
 */
/datum/amas_brain/security/enforcer/wave/requested
	name = "Requested response team"

/datum/amas_brain/security/enforcer/wave/requested/still_wanted(datum/amas_wanted/entry)
	return ..() || (entry.active && !entry.jailed && entry.stars >= AMAS_AID_LETHAL_STARS)

/// The console: a support menu answered by AMAS, and the 911 buttons answered by the Terran Government

/obj/machinery/computer/communications/ui_data(mob/user)
	. = ..()
	.["maverickSupport"] = SSamas.aid_ui_data()

/obj/machinery/computer/communications/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/ui_state)
	. = ..()
	if(action != "maverickRequestSupport")
		return .
	// The upstream switch has no case for this one, so check what its own checks would have
	if(!ui || ui.status != UI_INTERACTIVE || !has_communication() || syndicate || (obj_flags & EMAGGED))
		return TRUE
	var/mob/user = ui.user
	if(!authenticated_as_ai_or_captain(user))
		return TRUE
	var/team_id = params["team"]
	var/list/team = GLOB.amas.aid_teams[team_id]
	if(isnull(team) || team[4] != AMAS_AID_CENTCOM)
		return TRUE
	var/reason = trim(html_encode(params["reason"]), AMAS_AID_REASON_LENGTH)
	if(!length(reason))
		to_chat(user, span_warning("Give Central Command a reason for the request."))
		return TRUE
	playsound(src, 'sound/machines/terminal/terminal_prompt_confirm.ogg', 50, FALSE)
	user.log_talk(reason, LOG_SAY, tag = "request to CentCom for a [team[2]]")
	if(!SSamas.answers_aid())
		// With AMAS off, the request reaches admins the upstream way
		message_centcom("Requesting a [team[2]]: [reason]", user)
		to_chat(user, span_notice("Request transmitted to Central Command."))
		return TRUE
	SSamas.request_aid(team_id, user, reason, src)
	return TRUE

/obj/machinery/computer/communications/call_911(ordered_team)
	var/team_id
	switch(ordered_team)
		if(AMAS_AID_911_POLICE)
			team_id = AMAS_AID_TEAM_MARSHALS
		if(AMAS_AID_911_ATMOS)
			team_id = AMAS_AID_TEAM_ATMOS
		if(AMAS_AID_911_EMT)
			team_id = AMAS_AID_TEAM_EMTS
	if(isnull(team_id) || !SSamas.answers_aid())
		return ..()
	var/team_size = 3
	if(team_id == AMAS_AID_TEAM_ATMOS)
		team_size = tgui_input_number(usr, "How many techs would you like dispatched?", "How badly did you screw up?", 3, 3, 1) || 1
	SSamas.request_aid(team_id, usr, GLOB.call_911_msg, src, team_size)
	// AMAS answers every call on its merits, so the call does not use up the shift's one 911 call
	GLOB.cops_arrived = FALSE
	return TRUE
