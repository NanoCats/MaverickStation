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
 */

/// The roles in a relief team, and what each one wears, does and is called
/datum/amas_globals/var/list/relief_kits = list(
	AMAS_RELIEF_MEDIC = list(/datum/outfit/centcom/ert/medic/amas_relief, /datum/amas_brain/paramedic, /datum/job/paramedic, "ERT Medic"),
	AMAS_RELIEF_ENGINEER = list(/datum/outfit/centcom/ert/engineer/amas_relief, /datum/amas_brain/engineering/automaton, /datum/job/station_engineer, "ERT Engineer"),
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
	var/down = amas_station_casualties()
	if(down >= AMAS_RELIEF_CASUALTIES)
		return "[down] crew down"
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
	if(relief_team_on_station())
		if(world.time - relief_needed_at > AMAS_RELIEF_STAND_DOWN)
			stand_down_relief_team()
		return
	if(reason && world.time - casualty_event_since >= AMAS_RELIEF_GRACE && world.time >= next_relief_team_at && !wanted_frozen)
		send_relief_team(reason)

/// Whether a relief team member is still at work on the station
/datum/controller/subsystem/amas/proc/relief_team_on_station()
	for(var/datum/weakref/member_ref as anything in relief_team.Copy())
		var/mob/living/member = member_ref.resolve()
		var/datum/amas_brain/brain = member ? brain_of(member) : null
		if(QDELETED(member) || isnull(brain) || brain.leaving)
			relief_team -= member_ref
			continue
		return TRUE
	return FALSE

/// Calls a relief team: two medics and an engineer, by pod to arrivals after a short wait
/datum/controller/subsystem/amas/proc/send_relief_team(reason)
	next_relief_team_at = world.time + AMAS_RELIEF_COOLDOWN
	priority_announce("Central Command is aware of [reason] aboard the station. An Emergency Response Team of medics and engineers is being sent to assist the crew.", "Central Command Emergency Services")
	log_game("AMAS: relief team called for [reason].")
	message_admins("AMAS: a relief team of medics and engineers is on its way for [reason].")
	addtimer(CALLBACK(src, PROC_REF(drop_relief_team), reason), AMAS_RELIEF_MUSTER)

/datum/controller/subsystem/amas/proc/drop_relief_team(reason)
	var/turf/arrivals = amas_arrivals_turf()
	if(isnull(arrivals))
		log_game("AMAS: the relief team for [reason] had nowhere to land.")
		return
	var/list/roles = list(AMAS_RELIEF_MEDIC, AMAS_RELIEF_MEDIC, AMAS_RELIEF_ENGINEER)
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
		return
	var/mob/living/lead = team[1]
	notify_ghosts(
		"Emergency Response Team of medics and engineers sent to help with [reason]. Take a look?",
		source = lead,
		header = "Relief team sent",
		notify_flags = NOTIFY_CATEGORY_NOFLASH,
	)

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
