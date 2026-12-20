/**
 * Antagonist objectives aim at minds, and automatons have none, so no traitor, heretic or revolutionary could ever be sent after one.
 *
 * Each automaton on the manifest gets a stand-in mind for objectives to aim at. The body never wears it:
 * its own mind stays empty, so nothing that tells players from automatons by their mind changes.
 * The stand-in follows the body through current, and the body's locked record points at it, which is where crew minds are listed from.
 */

/datum/controller/subsystem/amas
	/// Each automaton on the manifest and the stand-in mind antagonist objectives aim at for it
	var/list/mob/living/carbon/human/objective_minds = list()

/// Makes the stand-in mind for an automaton and returns it
/datum/controller/subsystem/amas/proc/make_objective_mind(mob/living/carbon/human/automaton)
	var/datum/mind/stand_in = objective_minds[automaton]
	if(stand_in)
		return stand_in
	stand_in = new
	stand_in.name = automaton.real_name
	var/datum/job/job = SSjob.get_job(automaton.job)
	if(job)
		stand_in.set_assigned_role(job)
	stand_in.set_current(automaton)
	objective_minds[automaton] = stand_in
	return stand_in

/// Whether a mind is an automaton's stand-in
/datum/controller/subsystem/amas/proc/is_objective_mind(datum/mind/mind)
	return !isnull(mind?.current) && objective_minds[mind.current] == mind

/// A body that is gone takes its stand-in's current with it. Objectives aimed at it read that as the automaton being dead.
/datum/controller/subsystem/amas/proc/drop_objective_mind(mob/living/carbon/human/automaton)
	var/datum/mind/stand_in = objective_minds[automaton]
	objective_minds -= automaton
	stand_in?.set_current(null)

/**
 * An automaton leaving the station alive is out of reach, like crew who go to cryo, so objectives aimed at it find someone else.
 * Revolutionary objectives against a head who left are dropped, as cryo does.
 */
/datum/controller/subsystem/amas/proc/objective_target_left(mob/living/carbon/human/automaton)
	var/datum/mind/stand_in = objective_minds[automaton]
	if(isnull(stand_in))
		return
	for(var/datum/objective/objective as anything in GLOB.objectives)
		if(objective.target != stand_in)
			continue
		if(istype(objective, /datum/objective/mutiny))
			if(objective.team)
				objective.team.objectives -= objective
				for(var/datum/mind/member as anything in objective.team.members)
					to_chat(member.current, "<BR>[span_userdanger("Your target is no longer within reach. Objective removed!")]")
					member.announce_objectives()
			qdel(objective)
			continue
		objective.target = null
		objective.find_target(null, list(stand_in))
		var/list/datum/mind/owners = objective.get_owners()
		if(isnull(objective.target))
			for(var/datum/mind/owner as anything in owners)
				for(var/datum/antagonist/antag as anything in owner.antag_datums)
					antag.objectives -= objective
				to_chat(owner.current, "<BR>[span_userdanger("Your target is no longer within reach. Objective removed!")]")
				owner.announce_objectives()
			continue
		// find_target already rewrote the explanation for the new target
		for(var/datum/mind/owner as anything in owners)
			to_chat(owner.current, "<BR>[span_userdanger("You get the feeling your target is no longer within reach. Time for Plan [pick("A","B","C","D","X","Y","Z")]. Objectives updated!")]")
			owner.announce_objectives()
