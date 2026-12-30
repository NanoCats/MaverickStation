/**
 * Crew get out of the way of an obvious threat.
 *
 * Security already books anyone in threat gear on sight (threats.dm), and everyone runs from a monster (monsters.dm).
 * Until now the rest of the crew only ran from someone once that person had hurt them, so a nukie or a wizard could walk
 * up to a botanist untroubled. Now a crew unit that sees someone close by who is visibly a threat (a wizard in robes, a
 * syndicate hardsuit, a changeling's arm blade, a nightmare's light eater) gets away from them, and fights back only when
 * cornered. Security keeps its own rules and goes toward them instead.
 */
/datum/amas_brain/proc/closest_visible_threat(range)
	var/mob/living/carbon/human/closest
	for(var/mob/living/carbon/human/person in view(range, body))
		if(person == body || person.stat == DEAD || IS_UNCONSCIOUS_OR_CRIT(person) || HAS_TRAIT(person, TRAIT_RESTRAINED))
			continue
		if(SSamas.brain_of(person))
			continue
		var/datum/amas_threat/threat = amas_threat_on(person)
		if(isnull(threat) || SSamas.threat_pardons["[REF(person)]|[threat.name]"])
			continue
		if(isnull(closest) || get_dist(body, person) < get_dist(body, closest))
			closest = person
	return closest
