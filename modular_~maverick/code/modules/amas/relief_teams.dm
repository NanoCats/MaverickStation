/**
 * Relief teams: Central Command's friendly response to a disaster, as opposed to the hunt for a killer.
 *
 * Leadership's direction, Dec 26: "the crews we dispatch to deal with Murderface Killfuck, with 20 decapitations to his
 * name, are different from the friendly boys we send to help the crew with a blob". A rampage goes up the wanted ladder
 * (assault_waves.dm). A casualty event with nobody to blame, like a blob, a meteor storm or an engine accident, gets an
 * Emergency Response Team of medics and an engineer instead. They come by pod to arrivals, look after the wounded and
 * the damage with the station's own medical and engineering know-how, and go home once things are under control.
 *
 * The team is only sent while no killer is loose at five stars or more: that one is the hunt's to deal with, and the
 * casualties come from them.
 *
 * Who comes depends on who is down (Aeri, Dec 31): mostly organic casualties bring medics, mostly synthetic ones bring
 * ERT roboticists, a mix brings both, a mass casualty event brings both at full strength, and several destroyed AMAS
 * units bring a dedicated Robotics response even when few crew are down.
 */

/// The roles in a relief team, and what each one wears, does and is called. Names go "Medic Rifler", like a real ERT's "Commander Rifler".
/datum/amas_globals/var/list/relief_kits = list(
	AMAS_RELIEF_MEDIC = list(/datum/outfit/centcom/ert/medic/amas_relief, /datum/amas_brain/paramedic, /datum/job/paramedic, "Medic"),
	AMAS_RELIEF_ENGINEER = list(/datum/outfit/centcom/ert/engineer/amas_relief, /datum/amas_brain/engineering/automaton, /datum/job/station_engineer, "Engineer"),
	AMAS_RELIEF_ROBOTICIST = list(/datum/outfit/centcom/ert/roboticist, /datum/amas_brain/robotics/ert, /datum/job/roboticist, "Roboticist"),
)

/datum/controller/subsystem/amas
	/// When the casualties first passed the mark for a relief team, or 0
	var/casualty_event_since = 0
	/// When the next relief team may be sent
	var/next_relief_team_at = 0
	/// The relief team on station, as weakrefs
	var/list/datum/weakref/relief_team = list()
	/// When things last looked out of hand, so the team knows when to go home
	var/relief_needed_at = 0
	/// What the last look at casualties found, for the status readout
	var/relief_note = "No casualty event"
	/// Set while a relief team we sent is out, until it stands down or is lost
	var/relief_team_out = FALSE
	/// When the last relief team was lost, or 0, and how many were down then, to see whether things got better since
	var/relief_lost_at = 0
	var/relief_lost_down = 0
	/// Teams sent this casualty event to replace one that was lost
	var/relief_followups = 0
	/// Whether the team out has come down on the station yet. Until it has, it cannot have been lost.
	var/relief_team_landed = FALSE

/// Crew down on the station and left where they fell: dead or in critical condition, not yet in a bed or the morgue
/proc/amas_station_casualties()
	. = 0
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(!is_station_level(person.z) || !isturf(person.loc) || (isnull(person.mind) && !(person in SSamas.automatons)))
			continue
		if(person.stat < SOFT_CRIT)
			continue
		if(amas_on_treatment_spot(person) && amas_in_medbay(person))
			continue
		.++

/// Whether a disaster is under way that has no culprit to hunt: a blob, or many crew down with no killer loose
/datum/controller/subsystem/amas/proc/casualty_event_reason()
	for(var/datum/amas_wanted/entry as anything in wanted)
		if(entry.active && !entry.jailed && entry.stars >= AMAS_STARS_REINFORCEMENTS)
			return null
	if(length(GLOB.overminds))
		return "a blob outbreak"
	var/list/census = amas_casualty_census()
	var/down = census[1] + census[2]
	if(down >= AMAS_RELIEF_CASUALTIES)
		return "[down] crew down"
	if(census[3] >= AMAS_RELIEF_LOST_UNITS)
		return "[census[3]] AMAS units destroyed"
	return null

/// Looked at every few seconds: sends a relief team once a casualty event has lasted a while, and sends it home after
/datum/controller/subsystem/amas/proc/check_casualty_event()
	var/reason = casualty_event_reason()
	if(reason)
		relief_needed_at = world.time
		if(!casualty_event_since)
			casualty_event_since = world.time
	else
		casualty_event_since = 0
	relief_note = reason ? "Casualty event: [reason]" : "No casualty event"
	if(!reason)
		relief_lost_at = 0
		relief_followups = 0
	if(relief_team_on_station())
		if(world.time - relief_needed_at > AMAS_RELIEF_STAND_DOWN)
			stand_down_relief_team()
		return
	if(relief_team_out)
		relief_team_lost(reason)
	if(!reason || wanted_frozen)
		return
	if(world.time - casualty_event_since >= AMAS_RELIEF_GRACE && world.time >= next_relief_team_at)
		send_relief_team(reason)
		return
	check_relief_followup(reason)

/**
 * Snapshot 177: the relief team was killed and nobody came after it (Aeri: "If the situation shows no signs of
 * improvement for a time the system should consider helping them out"). A lost team is noted with how many were down.
 * If that number has not come down after AMAS_RELIEF_FOLLOWUP, another team is sent without waiting out the cooldown,
 * up to AMAS_RELIEF_MAX_FOLLOWUPS per casualty event. Fewer down restarts the wait from the new number.
 */
/datum/controller/subsystem/amas/proc/relief_team_lost(reason)
	// Still mustering or on its way down: not lost, only not here yet. Snapshot 189 logged a team lost before it landed.
	if(!relief_team_landed)
		return
	relief_team_landed = FALSE
	relief_team_out = FALSE
	var/list/census = amas_casualty_census()
	relief_lost_at = world.time
	relief_lost_down = census[1] + census[2]
	log_game("AMAS: the relief team was lost[reason ? " during [reason]" : ""].")
	message_admins("AMAS: the relief team was lost[reason ? " during [reason]" : ""]. Another follows if nothing improves.")

/datum/controller/subsystem/amas/proc/check_relief_followup(reason)
	if(!relief_lost_at || relief_followups >= AMAS_RELIEF_MAX_FOLLOWUPS)
		return
	var/list/census = amas_casualty_census()
	var/down = census[1] + census[2]
	if(down < relief_lost_down)
		relief_lost_down = down
		relief_lost_at = world.time
		return
	if(world.time - relief_lost_at < AMAS_RELIEF_FOLLOWUP)
		return
	relief_followups++
	relief_lost_at = 0
	send_relief_team(reason, followup = TRUE)

/// Whether a relief team member is still at work on the station
/datum/controller/subsystem/amas/proc/relief_team_on_station()
	for(var/datum/weakref/member_ref as anything in relief_team.Copy())
		var/mob/living/member = member_ref.resolve()
		var/datum/amas_brain/brain = member ? brain_of(member) : null
		// A dead member is no help to anyone. Snapshot 177: a dead team still counted and kept the next one away.
		if(QDELETED(member) || isnull(brain) || brain.leaving || member.stat == DEAD)
			relief_team -= member_ref
			continue
		return TRUE
	return FALSE

/// Calls a relief team, picked for who is down, by pod to arrivals after a short wait
/datum/controller/subsystem/amas/proc/send_relief_team(reason, followup = FALSE)
	next_relief_team_at = world.time + AMAS_RELIEF_COOLDOWN
	relief_team_out = TRUE
	relief_team_landed = FALSE
	var/list/roles = amas_relief_roles(amas_casualty_census())
	var/team_words = amas_relief_team_words(roles)
	if(followup)
		priority_announce("Central Command has lost contact with its response team. Another team of [team_words] is being sent.", "Central Command Emergency Services")
	else
		priority_announce("Central Command is aware of [reason] aboard the station. An Emergency Response Team of [team_words] is being sent to assist the crew.", "Central Command Emergency Services")
	log_game("AMAS: relief team of [team_words] called for [reason].")
	message_admins("AMAS: a relief team of [team_words] is on its way for [reason].")
	addtimer(CALLBACK(src, PROC_REF(drop_relief_team), reason, roles), AMAS_RELIEF_MUSTER)

/datum/controller/subsystem/amas/proc/drop_relief_team(reason, list/roles = list(AMAS_RELIEF_MEDIC, AMAS_RELIEF_MEDIC, AMAS_RELIEF_ENGINEER))
	var/turf/arrivals = amas_arrivals_turf()
	if(isnull(arrivals))
		log_game("AMAS: the relief team for [reason] had nowhere to land.")
		relief_team_out = FALSE
		return
	var/list/spots = amas_landing_spots(arrivals, length(roles))
	var/list/team = list()
	for(var/i in 1 to length(spots))
		var/mob/living/carbon/human/member = make_relief_member(spots[i], roles[i])
		if(isnull(member))
			continue
		team += member
		relief_team += WEAKREF(member)
		podspawn(list(
			"target" = spots[i],
			"style" = /datum/pod_style/centcom,
			"spawn" = member,
		))
	if(!length(team))
		relief_team_out = FALSE
		return
	relief_team_landed = TRUE
	var/mob/living/lead = team[1]
	notify_ghosts(
		"Emergency Response Team of [amas_relief_team_words(roles)] sent to help with [reason]. Take a look?",
		source = lead,
		header = "Relief team sent",
		notify_flags = NOTIFY_CATEGORY_NOFLASH,
	)

/**
 * Who is down on the station, as a list: organic crew down, synthetic crew down (synths, androids, automatons and
 * cyborgs), and AMAS units destroyed or left without a controller. Crew already laid out for treatment do not count.
 */
/proc/amas_casualty_census()
	var/organic = 0
	var/synthetic = 0
	var/lost = 0
	for(var/mob/living/carbon/human/person as anything in GLOB.human_list)
		if(!is_station_level(person.z) || !isturf(person.loc))
			continue
		var/automaton = (person in SSamas.automatons)
		if(isnull(person.mind) && !automaton)
			continue
		if(automaton && (person.stat >= SOFT_CRIT || isnull(SSamas.automatons[person])))
			lost++
		if(person.stat < SOFT_CRIT)
			continue
		if(amas_is_robotic(person))
			if(!(amas_on_treatment_spot(person) && amas_in_robotics(person)))
				synthetic++
		else if(!(amas_on_treatment_spot(person) && amas_in_medbay(person)))
			organic++
	for(var/mob/living/silicon/robot/unit in GLOB.silicon_mobs)
		if(!is_station_level(unit.z) || unit.stat != DEAD)
			continue
		if(!isnull(unit.mind) || (unit in SSamas.units))
			synthetic++
		if(unit in SSamas.units)
			lost++
	return list(organic, synthetic, lost)

/// The relief team's roles for a casualty census, as amas_casualty_census() gives it
/proc/amas_relief_roles(list/census)
	var/organic = census[1]
	var/synthetic = census[2]
	var/lost = census[3]
	var/down = organic + synthetic
	if(down >= AMAS_RELIEF_MASS_CASUALTIES && organic && synthetic)
		return list(AMAS_RELIEF_MEDIC, AMAS_RELIEF_MEDIC, AMAS_RELIEF_ROBOTICIST, AMAS_RELIEF_ROBOTICIST, AMAS_RELIEF_ENGINEER)
	if(!down)
		// Machines lost with hardly anyone down: a dedicated Robotics response. Nobody down at all, as early in a blob: medics.
		if(lost >= AMAS_RELIEF_LOST_UNITS)
			return list(AMAS_RELIEF_ROBOTICIST, AMAS_RELIEF_ROBOTICIST, AMAS_RELIEF_ENGINEER)
		return list(AMAS_RELIEF_MEDIC, AMAS_RELIEF_MEDIC, AMAS_RELIEF_ENGINEER)
	if(synthetic / down >= AMAS_RELIEF_MAJORITY)
		return list(AMAS_RELIEF_ROBOTICIST, AMAS_RELIEF_ROBOTICIST, AMAS_RELIEF_ENGINEER)
	if(organic / down >= AMAS_RELIEF_MAJORITY)
		var/list/roles = list(AMAS_RELIEF_MEDIC, AMAS_RELIEF_MEDIC, AMAS_RELIEF_ENGINEER)
		if(lost >= AMAS_RELIEF_LOST_UNITS)
			roles += AMAS_RELIEF_ROBOTICIST
		return roles
	return list(AMAS_RELIEF_MEDIC, AMAS_RELIEF_ROBOTICIST, AMAS_RELIEF_ENGINEER)

/// The team in words for the announcement: "medics, roboticists and an engineer"
/proc/amas_relief_team_words(list/roles)
	var/list/counts = list()
	for(var/role in roles)
		counts[role] += 1
	var/list/words = list()
	for(var/role in list(AMAS_RELIEF_MEDIC, AMAS_RELIEF_ROBOTICIST, AMAS_RELIEF_ENGINEER))
		var/count = counts[role]
		if(!count)
			continue
		var/noun = role == AMAS_RELIEF_MEDIC ? "medic" : (role == AMAS_RELIEF_ROBOTICIST ? "roboticist" : "engineer")
		words += count > 1 ? "[noun]s" : "[noun == "engineer" ? "an" : "a"] [noun]"
	return english_list(words)

/// One relief team member: the ERT kit for the role, and the station brain that does that work
/datum/controller/subsystem/amas/proc/make_relief_member(turf/spot, role)
	var/list/kit = GLOB.amas.relief_kits[role]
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

/// Everything is under control: the team says so and heads home
/datum/controller/subsystem/amas/proc/stand_down_relief_team()
	for(var/datum/weakref/member_ref as anything in relief_team.Copy())
		var/mob/living/member = member_ref.resolve()
		var/datum/amas_brain/brain = member ? brain_of(member) : null
		brain?.recall("the casualty event is under control")
	relief_team.Cut()
	relief_team_out = FALSE
	relief_team_landed = FALSE
	log_game("AMAS: the relief team is standing down.")

/datum/amas_brain
	/// For a relief team member, the role they came to do, or null
	var/relief_role

/// ERT kit for a relief team member, who already carries their station job's skillchips
/datum/outfit/centcom/ert/medic/amas_relief
	name = "AMAS Relief: ERT Medic"
	skillchips = null

/datum/outfit/centcom/ert/engineer/amas_relief
	name = "AMAS Relief: ERT Engineer"
	skillchips = null
