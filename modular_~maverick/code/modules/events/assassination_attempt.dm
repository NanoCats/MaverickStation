/**
 * The Syndicate's assassination squad picks from the whole station, AMAS automatons included.
 * Upstream only picks from players, so a lone player on a station staffed by automatons was always the target.
 * Every candidate gets the same chance, player or automaton. (Aeri)
 */
/datum/round_event_control/syndicate_assassination_attempt/find_victim()
	var/list/candidates = possible_victims()
	return length(candidates) ? pick(candidates) : null

/// Everyone the squad could be sent after: anyone on the station who is not on the Syndicate's side
/datum/round_event_control/syndicate_assassination_attempt/proc/possible_victims()
	. = list()
	for(var/mob/living/carbon/human/person as anything in assassination_candidates())
		if(person.has_faction(ROLE_SYNDICATE) || person.has_faction(ROLE_SYNDICATE_INFILTRATOR) || person.has_faction(ROLE_LONE_OPERATIVE) || person.has_faction(ROLE_OPERATIVE) || person.has_faction(ROLE_TRAITOR))
			continue
		. += person

/datum/round_event/syndicate_assassination_attempt/pick_fake_victim()
	var/list/candidates = assassination_candidates()
	return length(candidates) ? pick(candidates) : null

/// Living humans on the station who could be marked for death: players, and automatons that are not on their way out
/proc/assassination_candidates()
	. = list()
	var/list/people = GLOB.player_list.Copy()
	for(var/mob/living/carbon/human/automaton as anything in SSamas.automatons)
		var/datum/amas_brain/brain = SSamas.automatons[automaton]
		if(brain?.leaving)
			continue
		people |= automaton
	for(var/mob/living/carbon/human/person in people)
		if(person.stat == DEAD)
			continue
		if(!is_station_level(person.z))
			continue
		if(is_type_in_list(get_area(person), GLOB.expected_erp_areas))
			continue
		. += person
